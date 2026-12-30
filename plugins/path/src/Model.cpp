#include "Model.h"
#include "Foreign.h"
#include "Outline.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <map>
#include <memory>
#include <numeric>
#include <unordered_map>
#define CGLTF_IMPLEMENTATION
#include "../third_party/cgltf.h"
#include "../third_party/meshoptimizer/meshoptimizer.h"

namespace
{
const size_t kMostTriangles = 1000000;
const size_t kPlenty = 250000;    ///< Triangles. A file with more is thinned down to about this many: on a stage nobody sees the difference.
const size_t kCrowd = 48000;      ///< The same for many copies at once, each of them small on the screen.
const size_t kAbsurd = 20000000;  ///< A part with more than this is not read at all,
const size_t kPatience = 60000000;///< nor is anything after so many in all: a small file can name the same long list thousands of times.
const size_t kMostCuts = 600000;  ///< So many triangles may be added by cutting long ones, or a few megabytes could grow to gigabytes.
const int kMostPixels = 2048;

struct V3
{
	float x = 0, y = 0, z = 0;
};
V3 operator-( V3 a, V3 b ) { return { a.x - b.x, a.y - b.y, a.z - b.z }; }
V3 operator+( V3 a, V3 b ) { return { a.x + b.x, a.y + b.y, a.z + b.z }; }
V3 operator*( V3 a, float s ) { return { a.x * s, a.y * s, a.z * s }; }
V3 Cross( V3 a, V3 b ) { return { a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x }; }
float Dot( V3 a, V3 b ) { return a.x * b.x + a.y * b.y + a.z * b.z; }
float Length( V3 a ) { return std::sqrt( Dot( a, a ) ); }
V3 Unit( V3 a )
{
	const float l = Length( a );
	return l > 1e-12f ? a * ( 1.0f / l ) : V3{ 0, 1, 0 };
}
V3 Of( const float* p ) { return { p[ 0 ], p[ 1 ], p[ 2 ] }; }
void Put( float* p, V3 v ) { p[ 0 ] = v.x, p[ 1 ] = v.y, p[ 2 ] = v.z; }
V3 Column( const M4& a, int i ) { return Of( a.m + 4 * i ); }
V3 Point( const M4& a, V3 p ) { return Column( a, 0 ) * p.x + Column( a, 1 ) * p.y + Column( a, 2 ) * p.z + Column( a, 3 ); }

/// Normals turn with the cofactors of a matrix; a mirrored one turns them round as well.
V3 Normal( const M4& a, V3 n )
{
	const V3 c0 = Column( a, 0 ), c1 = Column( a, 1 ), c2 = Column( a, 2 ), k = Cross( c1, c2 );
	return Unit( ( k * n.x + Cross( c2, c0 ) * n.y + Cross( c0, c1 ) * n.z ) * ( Dot( c0, k ) < 0 ? -1.0f : 1.0f ) );
}

M4 Inverse( const M4& a )
{
	const V3 c0 = Column( a, 0 ), c1 = Column( a, 1 ), c2 = Column( a, 2 ), at = Column( a, 3 );
	const V3 r0 = Cross( c1, c2 ), r1 = Cross( c2, c0 ), r2 = Cross( c0, c1 );
	const float d = Dot( c0, r0 ), s = std::fabs( d ) > 1e-30f ? 1.0f / d : 0.0f;
	M4 out;
	const V3 rows[] = { r0 * s, r1 * s, r2 * s };
	for( int i = 0; i < 3; ++i )
	{
		out.m[ i ] = rows[ i ].x;
		out.m[ 4 + i ] = rows[ i ].y;
		out.m[ 8 + i ] = rows[ i ].z;
		out.m[ 12 + i ] = -Dot( rows[ i ], at );
	}
	return out;
}

M4 Local( const Model::Node& n )
{
	if( n.fixed )
		return n.matrix;
	const float x = n.turn[ 0 ], y = n.turn[ 1 ], z = n.turn[ 2 ], w = n.turn[ 3 ];
	M4 out;
	Put( out.m, V3{ 1 - 2 * ( y * y + z * z ), 2 * ( x * y + w * z ), 2 * ( x * z - w * y ) } * n.size[ 0 ] );
	Put( out.m + 4, V3{ 2 * ( x * y - w * z ), 1 - 2 * ( x * x + z * z ), 2 * ( y * z + w * x ) } * n.size[ 1 ] );
	Put( out.m + 8, V3{ 2 * ( x * z + w * y ), 2 * ( y * z - w * x ), 1 - 2 * ( x * x + y * y ) } * n.size[ 2 ] );
	Put( out.m + 12, Of( n.move ) );
	return out;
}

std::vector< M4 > Worlds( const std::vector< Model::Node >& nodes )
{
	std::vector< M4 > out( nodes.size() );
	std::vector< char > done( nodes.size() );
	std::vector< int > path;
	for( size_t i = 0; i < nodes.size(); ++i )
	{
		path.clear();
		for( int k = int( i ); k >= 0 && !done[ k ] && path.size() <= nodes.size(); k = nodes[ k ].parent )
			path.push_back( k );
		for( size_t j = path.size(); j-- > 0; )
		{
			const int k = path[ j ], up = nodes[ k ].parent;
			out[ k ] = up >= 0 ? out[ up ] * Local( nodes[ k ] ) : Local( nodes[ k ] );
			done[ k ] = 1;
		}
	}
	return out;
}

void Sample( const Model::Track& t, float at, float* out )
{
	const int wide = t.what == 1 ? 4 : 3, stride = t.form == 2 ? 3 * wide : wide;
	const size_t last = t.times.size() - 1;
	const size_t j = size_t( std::upper_bound( t.times.begin(), t.times.end(), at ) - t.times.begin() ), i = j ? std::min( j - 1, last ) : 0, k = std::min( i + 1, last );
	const float span = t.times[ k ] - t.times[ i ], f = span > 0 ? std::min( std::max( ( at - t.times[ i ] ) / span, 0.0f ), 1.0f ) : 0.0f;
	const float *a = &t.values[ i * stride ], *b = &t.values[ k * stride ];
	if( t.form == 2 )//Each key holds the slope before it, the value and the slope after it.
	{
		const float f2 = f * f, f3 = f2 * f;
		for( int c = 0; c < wide; ++c )
			out[ c ] = ( 2 * f3 - 3 * f2 + 1 ) * a[ wide + c ] + ( f3 - 2 * f2 + f ) * span * a[ 2 * wide + c ] + ( 3 * f2 - 2 * f3 ) * b[ wide + c ] + ( f3 - f2 ) * span * b[ c ];
	}
	else
	{
		float dot = 0;
		for( int c = 0; c < wide; ++c )
			dot += a[ c ] * b[ c ];
		const float sign = wide == 4 && dot < 0 ? -1.0f : 1.0f, g = t.form == 1 ? ( f >= 1.0f ? 1.0f : 0.0f ) : f;
		float left = 1.0f - g, right = g;
		if( wide == 4 && std::fabs( dot ) < 0.9995f )//Along the arc, or a wide turn would hurry in the middle.
		{
			const float arc = std::acos( std::fabs( dot ) ), whole = std::sin( arc );
			left = std::sin( left * arc ) / whole;
			right = std::sin( right * arc ) / whole;
		}
		for( int c = 0; c < wide; ++c )
			out[ c ] = left * a[ c ] + right * sign * b[ c ];
	}
	if( wide == 4 )
	{
		const float l = std::sqrt( out[ 0 ] * out[ 0 ] + out[ 1 ] * out[ 1 ] + out[ 2 ] * out[ 2 ] + out[ 3 ] * out[ 3 ] );
		for( int c = 0; c < 4; ++c )
			out[ c ] = l > 1e-9f ? out[ c ] / l : float( c == 3 );
	}
}

uint32_t Pack( V3 n )
{
	const auto part = []( float v ) { return uint32_t( std::lround( std::min( std::max( v, -1.0f ), 1.0f ) * 511.0f ) ) & 1023u; };
	return part( n.x ) | part( n.y ) << 10 | part( n.z ) << 20;
}
void Pack( int16_t* p, V3 v )
{
	const float c[] = { v.x, v.y, v.z };
	for( int i = 0; i < 3; ++i )
		p[ i ] = int16_t( std::lround( std::min( std::max( c[ i ], -1.0f ), 1.0f ) * 32767.0f ) );
}

/// While a file is being read its corners carry more than the finished ones.
struct Corner
{
	V3 at, normal;
	float uv[ 2 ] = {}, colour[ 4 ] = { 1, 1, 1, 1 }, weight[ 4 ] = { 1, 0, 0, 0 };
	int joint[ 4 ] = {};
};
struct Heap
{
	const cgltf_material* material = nullptr;
	std::vector< Corner > corners;
};

struct Reading
{
	Model& model;
	const cgltf_data* data;
	size_t plenty;
	const std::string& path;
	std::map< std::array< size_t, 3 >, int > images;///< By picture, by what it is for and by what lies beyond its edges.
	std::vector< Heap > heaps;
	size_t corners = 0;
	bool moves = false;
	std::vector< int > skin_of;///< For each joint, the mesh in the scene that it moves.
	int placed = -1;           ///< The meshes placed so far, less one.
	double keep = -1.0;///< The share of the triangles that stays.
	std::map< const cgltf_primitive*, std::vector< uint32_t > > thinned;
	size_t seen = 0;///< Triangles read for thinning so far.

	/// The corners of the triangles, in order, whichever way the file lists them.
	static size_t Triangles( const cgltf_primitive& p )
	{
		size_t points = 0;
		for( size_t i = 0; i < p.attributes_count; ++i )
			if( p.attributes[ i ].type == cgltf_attribute_type_position )
				points = p.attributes[ i ].data->count;
		const size_t given = p.indices ? p.indices->count : points;
		return p.type == cgltf_primitive_type_triangles ? given / 3 : p.type == cgltf_primitive_type_triangle_strip || p.type == cgltf_primitive_type_triangle_fan ? ( given > 2 ? given - 2 : 0 ) : 0;
	}
	static size_t Order( const cgltf_primitive& p, size_t i )
	{
		const size_t t = i / 3, c = i % 3;
		const size_t k = p.type == cgltf_primitive_type_triangle_strip ? t + ( t % 2 && c < 2 ? 1 - c : c ) : p.type == cgltf_primitive_type_triangle_fan ? ( c == 0 ? 0 : t + c ) : i;
		return p.indices ? cgltf_accessor_read_index( p.indices, k ) : k;
	}

	/// Fewer triangles for a mesh that has too many. The shape, its edges and the places in the picture weigh most.
	const std::vector< uint32_t >* Thin( const cgltf_primitive& p, const cgltf_accessor* position, const cgltf_accessor* normal, const cgltf_accessor* uv )
	{
		if( keep < 0.0 )
		{
			size_t all = 0;
			for( size_t i = 0; i < data->nodes_count; ++i )
				if( const cgltf_mesh* m = data->nodes[ i ].mesh )
					for( size_t k = 0; k < m->primitives_count; ++k )
						all += Triangles( m->primitives[ k ] );
			keep = all > plenty * 5 / 4 ? double( plenty ) / double( all ) : 1.0;
		}
		const size_t count = Triangles( p ), points = position->count;
		if( keep >= 1.0 || count < 1500 || points > 0xfffffffeu )
			return nullptr;
		const auto known = thinned.find( &p );
		if( known != thinned.end() )
			return &known->second;
		std::vector< float > at( points * 3 ), extra( points * 5 );
		float low[ 3 ] = { 1e30f, 1e30f, 1e30f }, high[ 3 ] = { -1e30f, -1e30f, -1e30f };
		for( size_t i = 0; i < points; ++i )
		{
			float a[ 4 ] = {};
			cgltf_accessor_read_float( position, i, a, 3 );
			for( int c = 0; c < 3; ++c )
			{
				at[ 3 * i + c ] = a[ c ] = std::isfinite( a[ c ] ) ? a[ c ] : 0.0f;
				low[ c ] = std::min( low[ c ], a[ c ] );
				high[ c ] = std::max( high[ c ], a[ c ] );
			}
			float n[ 4 ] = {}, t[ 4 ] = {};
			if( normal )
				cgltf_accessor_read_float( normal, i, n, 3 );
			if( uv )
				cgltf_accessor_read_float( uv, i, t, 2 );
			const float five[] = { n[ 0 ], n[ 1 ], n[ 2 ], t[ 0 ], t[ 1 ] };
			for( int c = 0; c < 5; ++c )
				extra[ 5 * i + c ] = std::isfinite( five[ c ] ) ? five[ c ] : 0.0f;
		}
		std::vector< uint32_t > all;
		all.reserve( count * 3 );
		for( size_t t = 0; t < count; ++t )
		{
			size_t three[ 3 ];
			for( size_t c = 0; c < 3; ++c )
				three[ c ] = Order( p, 3 * t + c );
			if( three[ 0 ] < points && three[ 1 ] < points && three[ 2 ] < points )
				for( const size_t k : three )
					all.push_back( uint32_t( k ) );
		}
		seen += count;
		const size_t aim = std::max< size_t >( 1000, size_t( double( count ) * keep ) ) * 3;
		const float weights[] = { 0.4f, 0.4f, 0.4f, 0.8f, 0.8f };
		std::vector< uint32_t > out( all.size() );
		size_t got = meshopt_simplifyWithAttributes( out.data(), all.data(), all.size(), at.data(), points, 12, extra.data(), 20, weights, 5, nullptr, aim, 0.02f, meshopt_SimplifyPrune, nullptr );
		//Scans whose picture is cut into thousands of islands do not get small that way: then the seams may move too.
		if( got > aim * 3 / 2 )
			got = meshopt_simplifyWithAttributes( out.data(), all.data(), all.size(), at.data(), points, 12, extra.data(), 20, weights, 5, nullptr, aim, 0.05f, meshopt_SimplifyPrune | meshopt_SimplifyPermissive, nullptr );
		out.resize( got );
		Warn( "it has " + std::to_string( count ) + " triangles and was thinned to " + std::to_string( got / 3 ) );
		return &( thinned[ &p ] = std::move( out ) );
	}

	void Warn( const std::string& what )
	{
		if( model.warning.find( what ) == std::string::npos )
			model.warning += ( model.warning.empty() ? "" : ", " ) + what;
	}

	int AddImage( const cgltf_texture_view& view, bool colour, bool bumps = false )
	{
		if( !view.texture )
			return -1;
		//A file can bring the same picture twice, for old readers and for new ones.
		const cgltf_image* image = view.texture->image ? view.texture->image : view.texture->webp_image ? view.texture->webp_image : view.texture->basisu_image;
		const cgltf_sampler* sampler = view.texture->sampler;
		std::array< size_t, 3 > key = {};
		if( image )//Before a file beside the model is read: many materials may share one.
		{
			key = { size_t( image - data->images ), bumps ? size_t( 2 ) : size_t( colour ), sampler ? size_t( sampler->wrap_s ) << 32 | size_t( sampler->wrap_t ) : 0 };
			const auto found = images.find( key );
			if( found != images.end() )
				return found->second;
		}
		std::vector< char > beside;
		const bool inside = image && image->buffer_view && cgltf_buffer_view_data( image->buffer_view );
		if( image && !inside && image->uri && !IsInside( path ) )
			beside = PictureOf( path, image->uri );
		if( !inside && beside.empty() )
		{
			Warn( image && image->uri ? "a picture is missing: put it beside the model" : "a picture is in a format it cannot read (use PNG or JPEG)" );
			return image ? images[ key ] = -1 : -1;
		}
		Image full = inside ? ReadImage( cgltf_buffer_view_data( image->buffer_view ), image->buffer_view->size, 8192 ) : ReadImage( reinterpret_cast< const unsigned char* >( beside.data() ), beside.size(), 8192 );
		if( !full.error.empty() )
		{
			Warn( "a picture " + full.error );
			return images[ key ] = -1;
		}
		model.textures.push_back( Shrink( std::move( full ), colour ) );
		if( bumps )
			model.textures.back().packing = Packing::Pair;
		if( sampler )
			for( int i = 0; i < 2; ++i )
			{
				const auto wrap = i ? sampler->wrap_t : sampler->wrap_s;
				model.textures.back().edge[ i ] = wrap == cgltf_wrap_mode_clamp_to_edge ? 1 : wrap == cgltf_wrap_mode_mirrored_repeat ? 2 : 0;
			}
		return images[ key ] = int( model.textures.size() ) - 1;
	}

	/// Every smaller copy, made here and not by the graphics card, which would stop the show for it. Colours are averaged as light.
	static Model::Texture Shrink( Image full, bool colour )
	{
		//Never taken apart: a thread may still be reading when the program ends.
		static const std::vector< float >& light = *new std::vector< float >( [] {
			std::vector< float > t( 256 );
			for( int i = 0; i < 256; ++i )
				t[ i ] = i <= 10 ? i / 255.0f / 12.92f : std::pow( ( i / 255.0f + 0.055f ) / 1.055f, 2.4f );
			return t;
		}() );
		static const std::vector< unsigned char >& paint = *new std::vector< unsigned char >( [] {
			std::vector< unsigned char > t( 4097 );
			for( int i = 0; i <= 4096; ++i )
			{
				const float v = i / 4096.0f;
				t[ i ] = ( unsigned char )( std::lround( 255.0f * ( v <= 0.0031308f ? 12.92f * v : 1.055f * std::pow( v, 1.0f / 2.4f ) - 0.055f ) ) );
			}
			return t;
		}() );
		Model::Texture out;
		out.colour = colour;
		int w = full.width, h = full.height;
		std::vector< unsigned char > now = std::move( full.pixels );
		for( ;; )
		{
			if( w <= kMostPixels && h <= kMostPixels )
			{
				if( out.levels.empty() )
					out.width = w, out.height = h;
				if( w == 1 && h == 1 )
				{
					out.levels.push_back( std::move( now ) );
					return out;
				}
				out.levels.push_back( now );
			}
			else if( w == 1 && h == 1 )
				return out;
			const int nw = std::max( 1, w / 2 ), nh = std::max( 1, h / 2 );
			std::vector< unsigned char > half( size_t( nw ) * nh * 4 );
			const float* L = light.data();
			const unsigned char* P = paint.data();
			const size_t rowBytes = size_t( w ) * 4;
			const int safeW = w >= 2 ? nw : 0, safeH = h >= 2 ? nh : 0;
			for( int y = 0; y < nh; ++y )
			{
				const unsigned char* r0 = now.data() + size_t( 2 * y ) * rowBytes;
				const unsigned char* r1 = y < safeH ? r0 + rowBytes : r0;
				unsigned char* dst = half.data() + size_t( y ) * nw * 4;
				for( int x = 0; x < safeW; ++x )
				{
					const unsigned char* p0 = r0 + size_t( x ) * 8;
					const unsigned char* p1 = p0 + 4;
					const unsigned char* p2 = r1 + size_t( x ) * 8;
					const unsigned char* p3 = p2 + 4;
					unsigned char* d = dst + size_t( x ) * 4;
					if( colour )
					{
						d[ 0 ] = P[ int( ( L[ p0[ 0 ] ] + L[ p1[ 0 ] ] + L[ p2[ 0 ] ] + L[ p3[ 0 ] ] ) * 1024.0f + 0.5f ) ];
						d[ 1 ] = P[ int( ( L[ p0[ 1 ] ] + L[ p1[ 1 ] ] + L[ p2[ 1 ] ] + L[ p3[ 1 ] ] ) * 1024.0f + 0.5f ) ];
						d[ 2 ] = P[ int( ( L[ p0[ 2 ] ] + L[ p1[ 2 ] ] + L[ p2[ 2 ] ] + L[ p3[ 2 ] ] ) * 1024.0f + 0.5f ) ];
						d[ 3 ] = ( unsigned char )( ( p0[ 3 ] + p1[ 3 ] + p2[ 3 ] + p3[ 3 ] + 2 ) >> 2 );
					}
					else
					{
						d[ 0 ] = ( unsigned char )( ( p0[ 0 ] + p1[ 0 ] + p2[ 0 ] + p3[ 0 ] + 2 ) >> 2 );
						d[ 1 ] = ( unsigned char )( ( p0[ 1 ] + p1[ 1 ] + p2[ 1 ] + p3[ 1 ] + 2 ) >> 2 );
						d[ 2 ] = ( unsigned char )( ( p0[ 2 ] + p1[ 2 ] + p2[ 2 ] + p3[ 2 ] + 2 ) >> 2 );
						d[ 3 ] = ( unsigned char )( ( p0[ 3 ] + p1[ 3 ] + p2[ 3 ] + p3[ 3 ] + 2 ) >> 2 );
					}
				}
				if( safeW == 0 )
				{
					for( int k = 0; k < 4; ++k )
						dst[ k ] = colour && k < 3
							? P[ int( ( L[ r0[ k ] ] + L[ r1[ k ] ] ) * 2048.0f + 0.5f ) ]
							: ( unsigned char )( ( r0[ k ] + r0[ k ] + r1[ k ] + r1[ k ] + 2 ) >> 2 );
				}
			}
			now.swap( half );
			w = nw;
			h = nh;
		}
	}

	/// The joint that takes corners from where they are stored to where the node puts them.
	int AddJoint( int node, const M4& stored )
	{
		model.joints.push_back( { node, stored } );
		skin_of.push_back( placed );
		return int( model.joints.size() ) - 1;
	}

	void AddMesh( const cgltf_node& node )
	{
		const cgltf_mesh& mesh = *node.mesh;
		const cgltf_skin* skin = node.skin;
		const int self = int( &node - data->nodes );
		std::vector< int > joints;
		++placed;
		if( skin )
			for( size_t i = 0; i < skin->joints_count; ++i )
			{
				M4 inverse;
				if( skin->inverse_bind_matrices && i < skin->inverse_bind_matrices->count )
					cgltf_accessor_read_float( skin->inverse_bind_matrices, i, inverse.m, 16 );
				joints.push_back( AddJoint( int( skin->joints[ i ] - data->nodes ), inverse ) );
			}
		if( joints.empty() )//No skin, or a skin without joints: it hangs on its node.
			joints.push_back( AddJoint( self, M4() ) );
		if( node.has_mesh_gpu_instancing )
			Warn( "instanced copies are left out" );
		for( size_t i = 0; i < mesh.primitives_count; ++i )
			AddPrimitive( mesh.primitives[ i ], joints, skin != nullptr && skin->joints_count > 0 );
	}

	void AddPrimitive( const cgltf_primitive& p, const std::vector< int >& joints, bool skinned )
	{
		const cgltf_accessor *position = nullptr, *normal = nullptr, *uv = nullptr, *colour = nullptr, *joint = nullptr, *weight = nullptr;
		const cgltf_texture_view* view = p.material ? ( p.material->has_pbr_specular_glossiness ? &p.material->pbr_specular_glossiness.diffuse_texture : &p.material->pbr_metallic_roughness.base_color_texture ) : nullptr;
		const int set = view && view->texture ? ( view->has_transform && view->transform.has_texcoord ? view->transform.texcoord : view->texcoord ) : 0;
		for( size_t i = 0; i < p.attributes_count; ++i )
		{
			const cgltf_attribute& a = p.attributes[ i ];
			if( !a.data->buffer_view && !a.data->is_sparse )
				continue;//Nothing but zeros.
			switch( a.type )
			{
			case cgltf_attribute_type_position: position = a.data; break;
			case cgltf_attribute_type_normal: normal = a.data; break;
			case cgltf_attribute_type_texcoord: uv = a.index == set || !uv ? a.data : uv; break;
			case cgltf_attribute_type_color: colour = a.index == 0 ? a.data : colour; break;
			case cgltf_attribute_type_joints: joint = a.index == 0 ? a.data : joint; break;
			case cgltf_attribute_type_weights: weight = a.index == 0 ? a.data : weight; break;
			default: break;
			}
		}
		const bool known = p.type == cgltf_primitive_type_triangles || p.type == cgltf_primitive_type_triangle_strip || p.type == cgltf_primitive_type_triangle_fan;
		if( !position || !known )
			return;
		if( p.targets_count )
			Warn( "shape keys (morph targets) stay still" );
		if( Triangles( p ) > kAbsurd )
		{
			Warn( "more than 20 million triangles: some are left out" );
			return;
		}
		if( position->count > 3 * kAbsurd )//Room is made for every point before a triangle is looked at.
		{
			Warn( "more than 60 million points: some are left out" );
			return;
		}
		if( seen > kPatience )
		{
			Warn( "more than 60 million triangles: some are left out" );
			return;
		}
		const std::vector< uint32_t >* thin = Thin( p, position, normal, uv );
		const size_t count = thin ? thin->size() : Triangles( p ) * 3;
		if( count == 0 )
			return;
		if( ( corners + count ) / 3 > kMostTriangles )
		{
			Warn( "more than a million triangles: some are left out" );
			return;
		}
		corners += count;
		Heap* heap = nullptr;
		for( Heap& h : heaps )
			if( h.material == p.material )
				heap = &h;
		if( !heap )
		{
			heaps.emplace_back();
			heap = &heaps.back();
			heap->material = p.material;
		}
		const size_t first = heap->corners.size();
		heap->corners.resize( first + count );
		for( size_t i = 0; i < count; ++i )
		{
			const size_t k = thin ? ( *thin )[ i ] : Order( p, i );
			Corner& v = heap->corners[ first + i ];
			v.joint[ 0 ] = joints[ 0 ];
			if( k >= position->count )
				continue;
			float a[ 4 ] = {}, n[ 4 ] = {};
			cgltf_accessor_read_float( position, k, a, 3 );
			v.at = std::isfinite( a[ 0 ] + a[ 1 ] + a[ 2 ] ) ? Of( a ) : V3();
			if( normal && cgltf_accessor_read_float( normal, k, n, 3 ) && std::isfinite( n[ 0 ] + n[ 1 ] + n[ 2 ] ) )
				v.normal = Of( n );
			if( uv )
				cgltf_accessor_read_float( uv, k, v.uv, 2 );
			if( view && view->has_transform )
			{
				const float co = std::cos( view->transform.rotation ), si = std::sin( view->transform.rotation ), x = v.uv[ 0 ] * view->transform.scale[ 0 ], y = v.uv[ 1 ] * view->transform.scale[ 1 ];
				v.uv[ 0 ] = co * x + si * y + view->transform.offset[ 0 ];
				v.uv[ 1 ] = -si * x + co * y + view->transform.offset[ 1 ];
			}
			if( colour )
				cgltf_accessor_read_float( colour, k, v.colour, std::min< cgltf_size >( 4, cgltf_num_components( colour->type ) ) );//A file may call anything a colour.
			for( float& u : v.uv )
				u = std::isfinite( u ) ? u : 0.0f;
			for( float& c3 : v.colour )
				c3 = std::isfinite( c3 ) ? c3 : 0.0f;
			if( skinned && joint && weight )
			{
				cgltf_uint j[ 4 ] = {};
				float w[ 4 ] = {}, sum = 0;
				cgltf_accessor_read_uint( joint, k, j, 4 );
				cgltf_accessor_read_float( weight, k, w, 4 );
				for( int c2 = 0; c2 < 4; ++c2 )
					sum += w[ c2 ] = std::isfinite( w[ c2 ] ) && w[ c2 ] > 0 ? w[ c2 ] : 0.0f;
				for( int c2 = 0; c2 < 4 && sum > 0; ++c2 )
				{
					v.joint[ c2 ] = joints[ std::min( size_t( j[ c2 ] ), joints.size() - 1 ) ];
					v.weight[ c2 ] = w[ c2 ] / sum;
				}
			}
		}
		if( !normal && thin )//Few and large ones look faceted: round them off.
		{
			std::vector< V3 > sum( position->count );
			for( size_t i = 0; i < count; i += 3 )
			{
				const Corner* t = &heap->corners[ first + i ];
				const V3 n = Cross( t[ 1 ].at - t[ 0 ].at, t[ 2 ].at - t[ 0 ].at );
				for( size_t c = 0; c < 3; ++c )
					sum[ ( *thin )[ i + c ] ] = sum[ ( *thin )[ i + c ] ] + n;
			}
			for( size_t i = 0; i < count; ++i )
				heap->corners[ first + i ].normal = Unit( sum[ ( *thin )[ i ] ] );
		}
		else if( !normal )
			for( size_t i = first; i < heap->corners.size(); i += 3 )
			{
				Corner* t = &heap->corners[ i ];
				t[ 0 ].normal = t[ 1 ].normal = t[ 2 ].normal = Unit( Cross( t[ 1 ].at - t[ 0 ].at, t[ 2 ].at - t[ 0 ].at ) );
			}
	}

	Model::Batch Material( const cgltf_material* m )
	{
		Model::Batch b;
		if( !m )
		{
			b.metal = 0;
			return b;
		}
		if( m->has_pbr_specular_glossiness )
		{
			const cgltf_pbr_specular_glossiness& old = m->pbr_specular_glossiness;
			std::copy( old.diffuse_factor, old.diffuse_factor + 4, b.colour );
			b.colourImage = AddImage( old.diffuse_texture, true );
			b.metal = 0;
			b.rough = 1.0f - old.glossiness_factor;
		}
		else if( m->has_pbr_metallic_roughness )
		{
			const cgltf_pbr_metallic_roughness& pbr = m->pbr_metallic_roughness;
			std::copy( pbr.base_color_factor, pbr.base_color_factor + 4, b.colour );
			b.metal = pbr.metallic_factor;
			b.rough = pbr.roughness_factor;
			b.colourImage = AddImage( pbr.base_color_texture, true );
			b.metalImage = AddImage( pbr.metallic_roughness_texture, false );
			if( m->occlusion_texture.texture && pbr.metallic_roughness_texture.texture && m->occlusion_texture.texture->image == pbr.metallic_roughness_texture.texture->image )
				b.shadow = m->occlusion_texture.scale;
		}
		const float strength = m->has_emissive_strength ? m->emissive_strength.emissive_strength : 1.0f;
		for( int i = 0; i < 3; ++i )
			b.glow[ i ] = m->emissive_factor[ i ] * strength;
		if( b.glow[ 0 ] + b.glow[ 1 ] + b.glow[ 2 ] > 0 )
			b.glowImage = AddImage( m->emissive_texture, true );
		b.bumpImage = AddImage( m->normal_texture, false, true );
		b.bump = m->normal_texture.scale;
		b.cutoff = m->alpha_mode == cgltf_alpha_mode_mask ? m->alpha_cutoff : 0.0f;
		b.glass = m->alpha_mode == cgltf_alpha_mode_blend;
		b.unlit = m->unlit != 0;
		std::string name = m->name ? m->name : "";
		std::transform( name.begin(), name.end(), name.begin(), []( char c ) { return char( std::tolower( ( unsigned char )( c ) ) ); } );
		b.screen = name.find( "screen" ) != std::string::npos;
		b.wall = name.find( "screens" ) != std::string::npos;
		//Glass that does not bend light cannot be seen at all: a program wrote it that meant something solid. With a picture of where it is clear, most of it is solid too.
		const bool meant = ( !m->has_ior || m->ior.ior > 1.001f ) && !m->transmission.transmission_texture.texture;
		if( m->has_transmission && m->transmission.transmission_factor > 0.1f && meant )
		{
			b.glass = true;
			b.colour[ 3 ] *= 1.0f - 0.75f * m->transmission.transmission_factor;
		}
		return b;
	}

	void ReadDances()
	{
		for( size_t i = 0; i < data->animations_count && model.dances.size() < size_t( Model::kDances ); ++i )
		{
			const cgltf_animation& a = data->animations[ i ];
			Model::Dance dance;
			dance.name = a.name ? a.name : "";
			for( size_t k = 0; k < a.channels_count; ++k )
			{
				const cgltf_animation_channel& c = a.channels[ k ];
				Model::Track t;
				if( c.target_path == cgltf_animation_path_type_translation )
					t.what = 0;
				else if( c.target_path == cgltf_animation_path_type_rotation )
					t.what = 1;
				else if( c.target_path == cgltf_animation_path_type_scale )
					t.what = 2;
				else
					continue;
				const cgltf_accessor *in = c.sampler->input, *out = c.sampler->output;
				t.form = c.sampler->interpolation == cgltf_interpolation_type_step ? 1 : c.sampler->interpolation == cgltf_interpolation_type_cubic_spline ? 2 : 0;
				const size_t wide = t.what == 1 ? 4 : 3, need = in->count * ( t.form == 2 ? 3 : 1 );
				if( !c.target_node || in->count == 0 || out->count < need || !in->buffer_view || !out->buffer_view )
					continue;
				t.node = int( c.target_node - data->nodes );
				t.times.resize( in->count );
				t.values.resize( need * wide );
				bool rising = true;//A key is searched for by its time: every one has to be a number, and none before the last.
				for( size_t j = 0; j < in->count; ++j )
				{
					cgltf_accessor_read_float( in, j, &t.times[ j ], 1 );
					rising = rising && std::isfinite( t.times[ j ] ) && ( j == 0 || t.times[ j ] >= t.times[ j - 1 ] );
				}
				if( !rising )
					continue;
				for( size_t j = 0; j < need; ++j )
					cgltf_accessor_read_float( out, j, &t.values[ j * wide ], wide );
				for( float& v : t.values )
					v = std::isfinite( v ) ? v : 0.0f;
				dance.seconds = std::max( dance.seconds, t.times.back() );
				dance.tracks.push_back( std::move( t ) );
			}
			if( !dance.tracks.empty() && dance.seconds > 0 )
				model.dances.push_back( std::move( dance ) );
		}
	}

	bool Read()
	{
		model.nodes.resize( data->nodes_count );
		for( size_t i = 0; i < data->nodes_count; ++i )
		{
			const cgltf_node& from = data->nodes[ i ];
			Model::Node& to = model.nodes[ i ];
			to.parent = from.parent ? int( from.parent - data->nodes ) : -1;
			to.fixed = from.has_matrix != 0;
			if( to.fixed )
				std::copy( from.matrix, from.matrix + 16, to.matrix.m );
			if( from.has_translation )
				std::copy( from.translation, from.translation + 3, to.move );
			if( from.has_rotation )
				std::copy( from.rotation, from.rotation + 4, to.turn );
			if( from.has_scale )
				std::copy( from.scale, from.scale + 3, to.size );
		}
		ReadDances();
		//Only what the file's own scene shows. A file without a scene shows everything.
		const cgltf_scene* scene = data->scene ? data->scene : data->scenes_count ? data->scenes : nullptr;
		std::vector< const cgltf_node* > todo;
		if( scene )
			todo.assign( scene->nodes, scene->nodes + scene->nodes_count );
		else
			for( size_t i = 0; i < data->nodes_count; ++i )
				if( !data->nodes[ i ].parent )
					todo.push_back( &data->nodes[ i ] );
		for( size_t i = 0; i < todo.size() && i < data->nodes_count; ++i )
		{
			if( todo[ i ]->mesh )
				AddMesh( *todo[ i ] );
			for( size_t k = 0; k < todo[ i ]->children_count; ++k )
				todo.push_back( todo[ i ]->children[ k ] );
		}
		if( !model.error.empty() )
			return false;
		if( corners == 0 )
		{
			model.error = "holds no triangles";
			return false;
		}
		Finish();
		return model.error.empty();
	}

	void Finish();
};

M4 Blend( const Corner& c, const std::vector< M4 >& pose )
{
	M4 out;
	for( int i = 0; i < 16; ++i )
	{
		out.m[ i ] = 0;
		for( int k = 0; k < 4; ++k )
			if( c.weight[ k ] > 0 )
				out.m[ i ] += c.weight[ k ] * pose[ c.joint[ k ] ].m[ i ];
	}
	return out;
}

/// By key, equal ones in the order they came: eleven bits at a time, many times faster than comparing.
template< class R >
void SortByKey( std::vector< R >& rows )
{
	std::vector< R > other( rows.size() );
	for( int shift = 0; shift < 64; shift += 11 )
	{
		size_t count[ 2049 ] = {};
		for( const R& r : rows )
			++count[ ( static_cast< unsigned long long >( r.key ) >> shift & 2047 ) + 1 ];
		if( *std::max_element( count, count + 2049 ) == rows.size() )
			continue;//All the same here.
		for( int i = 0; i < 2048; ++i )
			count[ i + 1 ] += count[ i ];
		for( const R& r : rows )
			other[ count[ static_cast< unsigned long long >( r.key ) >> shift & 2047 ]++ ] = r;
		rows.swap( other );
	}
}

/// Pieces that do not touch each other fly apart on their own, as in an exploded drawing. A model made of one piece,
/// or of dust, is cut into blocks. Also smooths the normals across seams and picks the edges a draughtsman would draw.
void FindParts( Model& model )
{
	const size_t triangles = model.vertices.size() / 3;
	std::vector< int > parent( triangles );
	std::iota( parent.begin(), parent.end(), 0 );
	auto root = [ & ]( int i ) {
		while( parent[ i ] != i )
			i = parent[ i ] = parent[ parent[ i ] ];
		return i;
	};
	const auto at = [ & ]( size_t i ) { return Of( model.vertices[ i ].position ); };
	struct Place
	{
		long long key;
		int corner;
	};
	std::vector< Place > places( model.vertices.size() );
	for( size_t i = 0; i < places.size(); ++i )
	{
		long long key = 0;
		for( int k = 0; k < 3; ++k )
			key = key * 2097152 + ( long long )( std::lround( ( std::min( std::max( model.vertices[ i ].position[ k ], -4.0f ), 4.0f ) + 4.0f ) * 100000.0f ) );
		places[ i ] = { key, int( i ) };
	}
	SortByKey( places );

	std::vector< V3 > face( triangles ), faceUnit( triangles ), triMid( triangles );
	for( size_t t = 0; t < triangles; ++t )
	{
		const V3 a = at( 3 * t ), b = at( 3 * t + 1 ), c = at( 3 * t + 2 );
		face[ t ] = Cross( b - a, c - a );//As long as twice the area: large faces weigh more.
		faceUnit[ t ] = Unit( face[ t ] );
		triMid[ t ] = ( a + b + c ) * ( 1.0f / 3.0f );
	}
	std::vector< int > spot( model.vertices.size() );
	for( size_t i = 0, j; i < places.size(); i = j )
	{
		V3 sum;
		for( j = i; j < places.size() && places[ j ].key == places[ i ].key; ++j )
		{
			sum = sum + face[ places[ j ].corner / 3 ];
			spot[ places[ j ].corner ] = int( i );
			parent[ root( places[ j ].corner / 3 ) ] = root( places[ i ].corner / 3 );
		}
		const uint32_t smooth = Length( sum ) > 1e-12f ? Pack( Unit( sum ) ) : model.vertices[ places[ i ].corner ].normal;
		for( size_t k = i; k < j; ++k )
			model.vertices[ places[ k ].corner ].smooth = smooth;
	}

	//An edge is worth drawing where the surface ends or folds by more than twelve degrees.
	struct Edge
	{
		long long key;
		int triangle, side;
		bool flip;
	};
	std::vector< Edge > edges( triangles * 3 );
	double vol6 = 0.0;
	for( size_t t = 0; t < triangles; ++t )
	{
		const V3 a0 = at( 3 * t ), b0 = at( 3 * t + 1 ), c0 = at( 3 * t + 2 );
		vol6 += double( Dot( a0, Cross( b0, c0 ) ) );
		for( int k = 0; k < 3; ++k )//Side k lies opposite corner k.
		{
			const long long a = spot[ 3 * t + ( k + 1 ) % 3 ], b = spot[ 3 * t + ( k + 2 ) % 3 ];
			edges[ 3 * t + k ] = { std::min( a, b ) * ( long long )( places.size() ) + std::max( a, b ), int( t ), k, a > b };
		}
	}
	SortByKey( edges );
	std::vector< unsigned char > drawn( triangles );
	bool isClosed = triangles > 0;
	for( size_t i = 0, j; i < edges.size(); i = j )
	{
		bool flat = true;
		const V3 ref = faceUnit[ edges[ i ].triangle ];
		for( j = i; j < edges.size() && edges[ j ].key == edges[ i ].key; ++j )
			flat = flat && std::fabs( Dot( faceUnit[ edges[ j ].triangle ], ref ) ) > 0.978f;
		if( j - i != 2 || edges[ i ].flip == edges[ i + 1 ].flip )
			isClosed = false;
		if( j - i < 2 || !flat )
			for( size_t k = i; k < j; ++k )
				drawn[ edges[ k ].triangle ] |= 1 << edges[ k ].side;
	}
	model.closed = isClosed && vol6 > 1e-6;

	std::vector< int > part( triangles );
	std::vector< int > sizes( triangles, 0 );
	int partCount = 0, largest = 0;
	for( size_t t = 0; t < triangles; ++t )
	{
		const int r = part[ t ] = root( int( t ) );
		if( sizes[ r ] == 0 )
			++partCount;
		largest = std::max( largest, ++sizes[ r ] );
	}
	const auto nearest = [ & ]( const std::vector< V3 >& seeds, std::vector< int >& to ) {
		Share( triangles, [ & ]( size_t from, size_t end ) {
			for( size_t t = from; t < end; ++t )
			{
				float best = 1e30f;
				for( size_t i = 0; i < seeds.size(); ++i )
				{
					const V3 d = triMid[ t ] - seeds[ i ];
					const float dist = Dot( d, d );
					if( dist < best )
						best = dist, to[ t ] = int( i );
				}
			}
		} );
	};
	int slots = int( triangles );
	if( partCount < 2 || partCount > 2000 || largest > int( triangles * 9 / 10 ) )
	{
		//Crooked blocks: every triangle goes with the nearest of 120 points scattered over the model.
		std::vector< V3 > seeds;
		seeds.reserve( 120 );
		for( int i = 0; i < 120; ++i )
			seeds.push_back( triMid[ size_t( ( i * 0.6180339887498949 - std::floor( i * 0.6180339887498949 ) ) * triangles ) ] );
		nearest( seeds, part );
		slots = 120;
	}
	//Plates: like a dropped vase, every triangle goes with the nearest of 240 points scattered evenly over the surface.
	std::vector< int > plate( triangles );
	{
		std::vector< double > sum( triangles );
		double all = 0;
		for( size_t t = 0; t < triangles; ++t )
			sum[ t ] = all += Length( face[ t ] );
		std::vector< V3 > seeds;
		for( int i = 0; i < 240; ++i )
			seeds.push_back( triMid[ std::min( triangles - 1, size_t( std::lower_bound( sum.begin(), sum.end(), all * ( ( i * 0.6180339887498949 ) - std::floor( i * 0.6180339887498949 ) ) ) - sum.begin() ) ) ] );
		std::vector< V3 > total( seeds.size() );
		std::vector< float > weight( seeds.size() );
		nearest( seeds, plate );
		for( size_t t = 0; t < triangles; ++t )
		{
			total[ plate[ t ] ] = total[ plate[ t ] ] + triMid[ t ];
			++weight[ plate[ t ] ];
		}
		for( size_t t = 0; t < triangles; ++t )
			for( int k = 0; k < 3; ++k )
				Pack( model.vertices[ 3 * t + k ].plate, total[ plate[ t ] ] * ( 0.5f / weight[ plate[ t ] ] ) );
	}
	std::vector< V3 > midSum( static_cast< size_t >( slots ) );
	std::vector< int > midCnt( size_t( slots ), 0 );
	for( size_t t = 0; t < triangles; ++t )
	{
		const int p = part[ t ];
		midSum[ p ] = midSum[ p ] + triMid[ t ];
		++midCnt[ p ];
	}
	for( size_t t = 0; t < triangles; ++t )
	{
		const int p = part[ t ];
		int16_t packedPart[ 4 ] = {}, packedMid[ 4 ] = {};
		Pack( packedPart, midSum[ p ] * ( 0.5f / midCnt[ p ] ) );
		Pack( packedMid, triMid[ t ] * 0.5f );
		packedMid[ 3 ] = drawn[ t ];
		for( int k = 0; k < 3; ++k )
		{
			Model::Vertex& v = model.vertices[ 3 * t + k ];
			std::copy( packedPart, packedPart + 4, v.part );
			std::copy( packedMid, packedMid + 4, v.middle );
		}
	}
}

/// Builds a vertex-cache-optimized index buffer per batch referencing deduplicated vertices (ignoring per-triangle `middle`).
void BuildIndices( Model& model )
{
	const size_t total = model.batches.empty() ? 0 : size_t( model.batches.back().first + model.batches.back().count );
	if( total == 0 )
		return;
	model.indices.resize( total );
	const bool hasSkin = !model.skins.empty();
	struct Key
	{
		float pos[ 3 ];
		uint32_t normal, smooth;
		float uv[ 2 ];
		int16_t part[ 4 ], plate[ 4 ];
		uint8_t colour[ 4 ];
		uint16_t joint[ 4 ];
		uint8_t weight[ 4 ];
		bool operator==( const Key& o ) const { return std::memcmp( this, &o, sizeof( Key ) ) == 0; }
	};
	struct KeyHash
	{
		size_t operator()( const Key& k ) const
		{
			uint64_t h = 14695981039346656037ull;
			const auto* p = reinterpret_cast< const uint8_t* >( &k );
			for( size_t i = 0; i < sizeof( Key ); ++i )
				h = ( h ^ p[ i ] ) * 1099511628211ull;
			return size_t( h );
		}
	};

	for( const Model::Batch& b : model.batches )
	{
		const size_t nTris = size_t( b.count ) / 3;
		if( nTris == 0 )
			continue;
		std::unordered_map< Key, uint32_t, KeyHash > unique;
		unique.reserve( size_t( b.count ) );
		std::vector< uint32_t > local( size_t( b.count ) ), origVert;
		origVert.reserve( size_t( b.count ) );
		for( int i = 0; i < b.count; ++i )
		{
			const uint32_t gi = uint32_t( b.first + i );
			const Model::Vertex& v = model.vertices[ gi ];
			Key k = {};
			std::memcpy( k.pos, v.position, sizeof( k.pos ) );
			k.normal = v.normal;
			k.smooth = v.smooth;
			std::memcpy( k.uv, v.uv, sizeof( k.uv ) );
			std::memcpy( k.part, v.part, sizeof( k.part ) );
			std::memcpy( k.plate, v.plate, sizeof( k.plate ) );
			std::memcpy( k.colour, v.colour, sizeof( k.colour ) );
			if( hasSkin )
			{
				std::memcpy( k.joint, model.skins[ gi ].joint, sizeof( k.joint ) );
				std::memcpy( k.weight, model.skins[ gi ].weight, sizeof( k.weight ) );
			}
			const auto [ it, inserted ] = unique.emplace( k, uint32_t( origVert.size() ) );
			if( inserted )
				origVert.push_back( gi );
			local[ size_t( i ) ] = it->second;
		}
		const size_t nVerts = origVert.size();
		std::vector< uint32_t > valence( nVerts, 0 ), offset( nVerts + 1, 0 );
		for( const uint32_t v : local )
			++valence[ v ];
		for( size_t v = 0; v < nVerts; ++v )
			offset[ v + 1 ] = offset[ v ] + valence[ v ];
		std::vector< uint32_t > adj( size_t( b.count ) ), cursor( offset.begin(), offset.begin() + nVerts );
		for( size_t t = 0; t < nTris; ++t )
			for( int c = 0; c < 3; ++c )
				adj[ cursor[ local[ 3 * t + c ] ]++ ] = uint32_t( t );

		// Tipsify-style 32-entry vertex cache triangle reordering.
		const uint32_t kCache = 32;
		std::vector< uint32_t > stamp( nVerts, 0 ), deadEnd;
		deadEnd.reserve( 256 );
		std::vector< uint8_t > emitted( nTris, 0 );
		uint32_t tick = kCache + 1, scan = 0;
		size_t outPos = size_t( b.first );
		int currentV = 0;
		for( size_t done = 0; done < nTris; )
		{
			while( currentV < 0 || valence[ size_t( currentV ) ] == 0 )
			{
				currentV = -1;
				while( !deadEnd.empty() )
				{
					const uint32_t cand = deadEnd.back();
					deadEnd.pop_back();
					if( valence[ cand ] > 0 )
					{
						currentV = int( cand );
						break;
					}
				}
				if( currentV < 0 )
				{
					while( scan < nVerts && valence[ scan ] == 0 )
						++scan;
					if( scan < nVerts )
						currentV = int( scan );
					else
						break;
				}
			}
			if( currentV < 0 )
				break;
			const uint32_t begin = offset[ size_t( currentV ) ], end = offset[ size_t( currentV ) + 1 ];
			int nextV = -1, bestPriority = -1;
			for( uint32_t e = begin; e < end; ++e )
			{
				const uint32_t t = adj[ e ];
				if( emitted[ t ] )
					continue;
				emitted[ t ] = 1;
				++done;
				for( int c = 0; c < 3; ++c )
				{
					const uint32_t v = local[ 3 * t + c ];
					model.indices[ outPos++ ] = origVert[ v ];
					--valence[ v ];
					deadEnd.push_back( v );
					if( tick - stamp[ v ] > kCache )
						stamp[ v ] = tick++;
				}
			}
			for( uint32_t e = begin; e < end; ++e )
			{
				const uint32_t t = adj[ e ];
				for( int c = 0; c < 3; ++c )
				{
					const uint32_t v = local[ 3 * t + c ];
					if( valence[ v ] == 0 )
						continue;
					int prio = -1;
					if( tick - stamp[ v ] + 2 * valence[ v ] <= kCache )
						prio = int( tick - stamp[ v ] );
					if( prio > bestPriority )
					{
						bestPriority = prio;
						nextV = int( v );
					}
				}
			}
			currentV = nextV;
		}
	}
}

/// Cuts triangles where two slices meet, so that the slices can part. Everything a corner carries is cut along with it.
/// `spare` is how many triangles may still be added; after that they stay whole.
void Slice( std::vector< Corner >& corners, V3 axis, float length, size_t& spare )
{
	const float n = float( Model::kSlices );
	const auto place = [ & ]( const Corner& c ) { return ( Dot( c.at, axis ) / length + 1.0f ) * 0.5f * n; };
	const auto cut = []( const Corner& a, const Corner& b, float t ) {
		Corner c = a;
		c.at = a.at + ( b.at - a.at ) * t;
		c.normal = a.normal + ( b.normal - a.normal ) * t;
		for( int k = 0; k < 2; ++k )
			c.uv[ k ] += ( b.uv[ k ] - a.uv[ k ] ) * t;
		for( int k = 0; k < 4; ++k )
			c.colour[ k ] += ( b.colour[ k ] - a.colour[ k ] ) * t;
		return c;
	};
	std::vector< Corner > out;
	out.reserve( corners.size() + corners.size() / 3 );
	std::vector< Corner > shape, kept;
	for( size_t t = 0; t + 2 < corners.size(); t += 3 )
	{
		const float a = place( corners[ t ] ), b = place( corners[ t + 1 ] ), c = place( corners[ t + 2 ] );
		const int first = std::max( 0, int( std::floor( std::min( { a, b, c } ) + 1e-4f ) ) ), last = std::min( Model::kSlices - 1, int( std::ceil( std::max( { a, b, c } ) - 1e-4f ) ) - 1 );
		const size_t more = first >= last ? 0 : size_t( last - first ) * 2;//One slice more adds two triangles at most.
		if( more == 0 || more > spare )
		{
			out.insert( out.end(), corners.begin() + t, corners.begin() + t + 3 );
			continue;
		}
		spare -= more;
		for( int slice = first; slice <= last; ++slice )
		{
			shape.assign( corners.begin() + t, corners.begin() + t + 3 );
			for( int side = 0; side < 2; ++side )
			{
				const auto inside = [ & ]( const Corner& q ) { return side ? float( slice + 1 ) - place( q ) : place( q ) - float( slice ); };
				if( slice == ( side ? last : first ) )
					continue;
				kept.clear();
				for( size_t i = 0; i < shape.size(); ++i )
				{
					const Corner &p = shape[ i ], &q = shape[ ( i + 1 ) % shape.size() ];
					const float u = inside( p ), v = inside( q );
					if( u >= 0 )
						kept.push_back( p );
					if( ( u < 0 ) != ( v < 0 ) )//Cut from the lower end, whichever triangle asks: neighbours must meet in the same place.
						kept.push_back( place( p ) < place( q ) ? cut( p, q, u / ( u - v ) ) : cut( q, p, v / ( v - u ) ) );
				}
				shape.swap( kept );
			}
			for( size_t i = 2; i < shape.size(); ++i )
			{
				out.push_back( shape[ 0 ] );
				out.push_back( shape[ i - 1 ] );
				out.push_back( shape[ i ] );
			}
		}
	}
	corners.swap( out );
}

/// How a picture lies on a screen: upright, filling it, cut off where the shapes differ. Seen from the side it faces.
void Face( Model::Batch& b, const std::vector< Model::Vertex >& vertices )
{
	V3 n;
	float area = 0.0f;
	for( size_t i = b.first; i + 2 < vertices.size(); i += 3 )
	{
		const V3 one = Cross( Of( vertices[ i + 1 ].position ) - Of( vertices[ i ].position ), Of( vertices[ i + 2 ].position ) - Of( vertices[ i ].position ) );
		n = n + one, area += Length( one );
	}
	//Letters have a front and a back that cancel out. What rounding leaves of that says nothing.
	n = Length( n ) > std::max( 1e-9f, 1e-4f * area ) ? Unit( n ) : V3{ 0, 0, 1 };
	const V3 across = Unit( std::fabs( n.y ) > 0.95f ? V3{ 1, 0, 0 } : Cross( V3{ 0, 1, 0 }, n ) ), up = Cross( n, across );
	float low[ 2 ] = { 1e30f, 1e30f }, high[ 2 ] = { -1e30f, -1e30f };
	for( size_t i = b.first; i < vertices.size(); ++i )
	{
		const float at[] = { Dot( Of( vertices[ i ].position ), across ), Dot( Of( vertices[ i ].position ), up ) };
		for( int k = 0; k < 2; ++k )
			low[ k ] = std::min( low[ k ], at[ k ] ), high[ k ] = std::max( high[ k ], at[ k ] );
	}
	const float wide = std::max( high[ 0 ] - low[ 0 ], 1e-6f ), tall = std::max( high[ 1 ] - low[ 1 ], 1e-6f );
	const float size = std::max( wide / 16.0f, tall / 9.0f );
	const float u = 1.0f / ( 16.0f * size ), v = 1.0f / ( 9.0f * size );
	Put( b.across, across * u );
	Put( b.up, up * v );
	b.across[ 3 ] = 0.5f - 0.5f * ( low[ 0 ] + high[ 0 ] ) * u;
	b.up[ 3 ] = 0.5f - 0.5f * ( low[ 1 ] + high[ 1 ] ) * v;
}

/// Eighty thousand points spread evenly over the surface. Each is a corner like any other, with the colour of its place,
/// so whatever bends the model bends the cloud. (Even spreading as in MoveEhr by Amrit Rosell, public domain.)
void Sprinkle( Model& model )
{
	const size_t corners = model.vertices.size(), triangles = corners / 3;
	std::vector< double > sum( triangles );
	double all = 0;
	const auto at = [ & ]( size_t i ) { return Of( model.vertices[ i ].position ); };
	for( size_t t = 0; t < triangles; ++t )
		sum[ t ] = all += Length( Cross( at( 3 * t + 1 ) - at( 3 * t ), at( 3 * t + 2 ) - at( 3 * t ) ) );
	if( !( all > 0 ) )
		return;
	const int count = 80000;
	model.dots = int( corners );
	model.dotCount = count;
	model.vertices.reserve( corners + count );
	if( !model.skins.empty() )
		model.skins.reserve( corners + count );
	size_t batch = 0;
	uint32_t seed = 24681357u;
	const auto chance = [ & ]() {
		seed = seed * 1664525u + 1013904223u;
		return ( ( seed ^ seed >> 15 ) & 0xffffffu ) / 16777216.0;
	};
	for( int i = 0; i < count; ++i )
	{
		const size_t t = std::min( triangles - 1, size_t( std::lower_bound( sum.begin(), sum.end(), all * ( i + chance() ) / count ) - sum.begin() ) );
		while( batch + 1 < model.batches.size() && int( 3 * t ) >= model.batches[ batch + 1 ].first )
			++batch;
		const Model::Batch& b = model.batches[ batch ];
		const float s = float( std::sqrt( chance() ) ), v = float( chance() ), w[] = { 1 - s, s * ( 1 - v ), s * v };
		int nearest = w[ 1 ] > w[ 0 ] ? 1 : 0;
		nearest = w[ 2 ] > w[ nearest ] ? 2 : nearest;
		Model::Vertex p = model.vertices[ 3 * t + nearest ];
		V3 place;
		float uv[ 2 ] = {};
		for( int k = 0; k < 3; ++k )
		{
			place = place + at( 3 * t + k ) * w[ k ];
			for( int c = 0; c < 2; ++c )
				uv[ c ] += model.vertices[ 3 * t + k ].uv[ c ] * w[ k ];
		}
		Put( p.position, place );
		Pack( p.middle, place * 0.5f );//Dust is made of points then.
		float colour[] = { p.colour[ 0 ] / 255.0f * b.colour[ 0 ], p.colour[ 1 ] / 255.0f * b.colour[ 1 ], p.colour[ 2 ] / 255.0f * b.colour[ 2 ] };
		if( b.colourImage >= 0 && !model.textures[ b.colourImage ].levels.empty() )
		{
			const Model::Texture& picture = model.textures[ b.colourImage ];
			const auto wrap = []( float x, int size ) { return std::min( size - 1, std::max( 0, int( ( x - std::floor( x ) ) * size ) ) ); };
			const unsigned char* q = picture.levels[ 0 ].data() + ( size_t( wrap( uv[ 1 ], picture.height ) ) * picture.width + wrap( uv[ 0 ], picture.width ) ) * 4;
			for( int c = 0; c < 3; ++c )
				colour[ c ] *= std::pow( q[ c ] / 255.0f, 2.2f );
		}
		for( int c = 0; c < 3; ++c )//Stored as a picture would store it, so that dark colours keep their steps.
			p.colour[ c ] = uint8_t( std::lround( 255.0f * std::pow( std::min( std::max( colour[ c ] + b.glow[ c ], 0.0f ), 1.0f ), 1.0f / 2.2f ) ) );
		p.colour[ 3 ] = 255;
		model.vertices.push_back( p );
		if( !model.skins.empty() )
			model.skins.push_back( model.skins[ 3 * t + nearest ] );
	}
	//They were made in the order of the surface, and with many copies only the first quarter or sixth is drawn: so they are
	//put in an order in which any beginning is spread over all of it. Place j takes point j * 49443 % count, which is each
	//point once, as the two numbers share no divisor. Every sixteenth place still takes a sixteenth point, for Tie().
	const auto spread = [ & ]( auto& all ) {
		const std::decay_t< decltype( all ) > made( all.begin() + corners, all.end() );//The points only, not the triangles.
		for( size_t j = 0; j < size_t( count ); ++j )
			all[ corners + j ] = made[ j * 49443 % count ];
	};
	spread( model.vertices );
	if( !model.skins.empty() )
		spread( model.skins );
}

/// Strings from point to point over the surface: every sixteenth point is tied to a few of its nearest ones.
void Tie( Model& model )
{
	const int step = 16, n = model.dotCount / step, ties = 4;
	std::vector< V3 > at( n );
	for( int i = 0; i < n; ++i )
		at[ i ] = Of( model.vertices[ size_t( model.dots ) + size_t( i ) * step ].position );
	std::vector< int > to( size_t( n ) * ties, -1 );
	Share( size_t( n ), [ & ]( size_t from, size_t end ) {
		for( size_t i = from; i < end; ++i )
		{
			std::pair< float, int > closest[ 9 ];
			std::fill( closest, closest + 9, std::make_pair( 1e30f, -1 ) );
			for( int j = 0; j < n; ++j )
			{
				const V3 d = at[ j ] - at[ i ];
				const float dist = Dot( d, d );
				if( dist >= closest[ 8 ].first || j == int( i ) )
					continue;
				int k = 8;
				for( ; k > 0 && closest[ k - 1 ].first > dist; --k )
					closest[ k ] = closest[ k - 1 ];
				closest[ k ] = { dist, j };
			}
			for( int k = 0; k < ties; ++k )//The two nearest, and two a little further off: a web rather than a chain.
				to[ i * ties + k ] = closest[ k < 2 ? k : 3 * k - 2 ].second;
		}
	} );
	std::vector< std::pair< int, int > > all;
	for( int i = 0; i < n; ++i )
		for( int k = 0; k < ties; ++k )
			if( const int j = to[ size_t( i ) * ties + k ]; j >= 0 )
				all.push_back( { std::min( i, j ), std::max( i, j ) } );
	std::sort( all.begin(), all.end() );
	all.erase( std::unique( all.begin(), all.end() ), all.end() );
	for( const auto& a : all )
	{
		model.strings.push_back( uint32_t( model.dots + a.first * step ) );
		model.strings.push_back( uint32_t( model.dots + a.second * step ) );
	}
}

void Reading::Finish()
{
	if( !model.dances.empty() && model.joints.size() > 16384 )//They travel to the card as rows of a picture.
	{
		model.dances.clear();
		Warn( "too many joints to move" );
	}
	moves = !model.dances.empty();
	//How large is it? With a dance, look at some corners at five moments of the first one.
	V3 low{ 1e30f, 1e30f, 1e30f }, high{ -1e30f, -1e30f, -1e30f };
	std::vector< V3 > seen;
	const size_t step = moves ? std::max< size_t >( 1, corners / 20000 ) : 1;
	const std::vector< M4 > rest = model.Pose( -1, 0 );
	for( int moment = 0; moment < ( moves ? 5 : 1 ); ++moment )
	{
		const std::vector< M4 > pose = moves ? model.Pose( 0, model.dances[ 0 ].seconds * moment / 5.0 ) : rest;
		for( const Heap& h : heaps )
			for( size_t i = 0; i < h.corners.size(); i += step )
			{
				const V3 p = Point( Blend( h.corners[ i ], pose ), h.corners[ i ].at );
				if( !std::isfinite( p.x + p.y + p.z ) )
					continue;
				low = { std::min( low.x, p.x ), std::min( low.y, p.y ), std::min( low.z, p.z ) };
				high = { std::max( high.x, p.x ), std::max( high.y, p.y ), std::max( high.z, p.z ) };
				seen.push_back( p );
			}
	}
	const V3 centre = ( low + high ) * 0.5f;
	float radius = 0;
	for( const V3& p : seen )
		radius = std::max( radius, Length( p - centre ) );
	if( !( radius > 1e-12f ) || !std::isfinite( radius ) )
	{
		model.error = "has no size";
		return;
	}
	const float s = 1.0f / radius;
	const V3 half = ( high - low ) * ( 0.5f * s );
	const int longest = half.y >= half.x && half.y >= half.z ? 1 : half.x >= half.z ? 0 : 2;
	const float length = longest == 1 ? half.y : longest == 0 ? half.x : half.z;
	for( int k = 0; k < 3; ++k )
		model.axis[ k ] = float( k == longest );
	model.axis[ 3 ] = length;
	model.fit.m[ 0 ] = model.fit.m[ 5 ] = model.fit.m[ 10 ] = s;
	Put( model.fit.m + 12, centre * -s );
	model.core *= s;

	//What moves is stored where it stands at rest, and a mesh as one piece: placed by the joint that carries most of it, since
	//several joints whose rest pose is not the one they were tied to the mesh in would mix it out of shape for good.
	std::vector< M4 > stands( moves ? model.joints.size() : 0 );
	if( moves )
	{
		std::vector< double > carries( stands.size() );
		for( const Heap& h : heaps )
			for( const Corner& c : h.corners )
				for( int k = 0; k < 4; ++k )
					carries[ c.joint[ k ] ] += c.weight[ k ];
		std::vector< int > leader( size_t( placed ) + 1, -1 );
		for( size_t i = 0; i < stands.size(); ++i )
		{
			const float size = Dot( Column( rest[ i ], 0 ), Cross( Column( rest[ i ], 1 ), Column( rest[ i ], 2 ) ) );
			int& first = leader[ skin_of[ i ] ];
			if( std::isfinite( size ) && std::fabs( size ) > 1e-18f && ( first < 0 || carries[ i ] > carries[ first ] ) )
				first = int( i );
		}
		for( size_t i = 0; i < stands.size(); ++i )
			if( leader[ skin_of[ i ] ] >= 0 )//Else its size is nothing at rest: it stays as the file has it.
				stands[ i ] = rest[ leader[ skin_of[ i ] ] ];
	}

	size_t spare = kMostCuts;
	model.vertices.reserve( corners );
	if( moves )
		model.skins.reserve( corners );
	for( Heap& h : heaps )
	{
		Model::Batch b = Material( h.material );
		b.first = int( model.vertices.size() );
		for( size_t i = 0; i + 2 < h.corners.size(); i += 3 )//A mirrored node turns its triangles inside out: turn them back.
		{
			const M4 stand = moves ? stands[ h.corners[ i ].joint[ 0 ] ] : Blend( h.corners[ i ], rest );
			if( Dot( Column( stand, 0 ), Cross( Column( stand, 1 ), Column( stand, 2 ) ) ) < 0 )
				std::swap( h.corners[ i + 1 ], h.corners[ i + 2 ] );
		}
		if( !moves )
		{
			for( Corner& c : h.corners )//From here on they lie where they stand.
			{
				const M4 stand = model.fit * Blend( c, rest );
				c.at = Point( stand, c.at );
				c.normal = Normal( stand, c.normal );
			}
			Slice( h.corners, Of( model.axis ), length, spare );
		}
		b.count = int( h.corners.size() );
		for( const Corner& c : h.corners )
		{
			//Corners are stored where they stand: one place, one size, one way of cutting for the whole model.
			const M4 stand = moves ? model.fit * stands[ c.joint[ 0 ] ] : M4();
			Model::Vertex v = {};
			Put( v.position, Point( stand, c.at ) );
			v.normal = Pack( Normal( stand, c.normal ) );
			std::copy( c.uv, c.uv + 2, v.uv );
			for( int k = 0; k < 4; ++k )
				v.colour[ k ] = uint8_t( std::lround( std::min( std::max( c.colour[ k ], 0.0f ), 1.0f ) * 255.0f ) );
			model.vertices.push_back( v );
			if( moves )
			{
				Model::Skin sk = {};
				int most = 0, sum = 0;
				for( int k = 0; k < 4; ++k )
				{
					sk.joint[ k ] = uint16_t( std::min( c.joint[ k ], 65535 ) );
					sum += sk.weight[ k ] = uint8_t( std::lround( c.weight[ k ] * 255.0f ) );
					most = c.weight[ k ] > c.weight[ most ] ? k : most;
				}
				sk.weight[ most ] = uint8_t( sk.weight[ most ] + 255 - sum );
				model.skins.push_back( sk );
			}
		}
		if( b.screen )
			Face( b, model.vertices );
		model.batches.push_back( b );
		std::vector< Corner >().swap( h.corners );
	}
	FindParts( model );
	BuildIndices( model );
	Sprinkle( model );
	Tie( model );
	if( !moves )
	{
		model.nodes.clear();
		model.joints.clear();
		return;
	}
	//From where it is stored back to where the file kept the corner, and on to the pose of the moment.
	const M4 back = Inverse( model.fit );
	for( size_t i = 0; i < model.joints.size(); ++i )
		model.joints[ i ].stored = model.joints[ i ].stored * Inverse( stands[ i ] ) * back;
}

/// Whether `count` pieces of `size` bytes, `step` apart from `offset` on, lie within `room`. Divided, never multiplied: a file may
/// name any number, and a product of it can come round to a small one.
bool Within( cgltf_size room, cgltf_size offset, cgltf_size step, cgltf_size size, cgltf_size count )
{
	return count == 0 || ( step > 0 && offset <= room && size <= room - offset && count - 1 <= ( room - offset - size ) / step );
}

/// cgltf_validate adds and multiplies without looking for overflow, and reads with what comes of it. So this is asked first.
bool Within( const cgltf_data* data )
{
	for( size_t i = 0; i < data->buffer_views_count; ++i )
		if( const cgltf_buffer_view& v = data->buffer_views[ i ]; v.buffer && ( v.offset > v.buffer->size || v.size > v.buffer->size - v.offset ) )
			return false;
	for( size_t i = 0; i < data->accessors_count; ++i )
	{
		const cgltf_accessor& a = data->accessors[ i ];
		if( a.buffer_view && !Within( a.buffer_view->size, a.offset, a.stride, 0, a.count ) )
			return false;
		if( !a.is_sparse )
			continue;
		const cgltf_accessor_sparse& s = a.sparse;
		const cgltf_size index = cgltf_component_size( s.indices_component_type ), value = cgltf_calc_size( a.type, a.component_type );
		//cgltf takes the values as far apart as the accessor's own, not close together.
		if( s.count > a.count || index == 0 || value == 0 || !Within( s.indices_buffer_view->size, s.indices_byte_offset, index, index, s.count )
			|| !Within( s.values_buffer_view->size, s.values_byte_offset, std::max( a.stride, value ), value, s.count ) )
			return false;
	}
	return true;
}
}// namespace

M4 operator*( const M4& a, const M4& b )
{
	M4 out;
	for( int c = 0; c < 4; ++c )
		for( int r = 0; r < 4; ++r )
			out.m[ 4 * c + r ] = a.m[ r ] * b.m[ 4 * c ] + a.m[ 4 + r ] * b.m[ 4 * c + 1 ] + a.m[ 8 + r ] * b.m[ 4 * c + 2 ] + a.m[ 12 + r ] * b.m[ 4 * c + 3 ];
	return out;
}

std::vector< M4 > Model::Pose( int dance, double seconds ) const
{
	std::vector< Node > now = nodes;
	if( dance >= 0 && dance < int( dances.size() ) )
		for( const Track& t : dances[ dance ].tracks )
		{
			Node& n = now[ t.node ];
			n.fixed = false;
			Sample( t, float( seconds ), t.what == 0 ? n.move : t.what == 1 ? n.turn : n.size );
		}
	const std::vector< M4 > worlds = Worlds( now );
	std::vector< M4 > out( joints.size() );
	for( size_t i = 0; i < joints.size(); ++i )
		out[ i ] = fit * worlds[ joints[ i ].node ] * joints[ i ].stored;
	return out;
}

void Model::Stand()
{
	const auto placed = [ & ]( size_t i, const std::vector< M4 >& bones ) {
		const float* at = vertices[ i ].position;
		V3 p{ at[ 0 ], at[ 1 ], at[ 2 ] };
		if( bones.empty() || i >= skins.size() )
			return p;
		V3 sum{ 0, 0, 0 };
		for( int k = 0; k < 4; ++k )
			if( skins[ i ].weight[ k ] && skins[ i ].joint[ k ] < bones.size() )
				sum = sum + Point( bones[ skins[ i ].joint[ k ] ], p ) * ( skins[ i ].weight[ k ] / 255.0f );
		return sum;
	};
	//A model without dances holds still. A dance is looked at in sixteen moments, on some thousand corners: the floor belongs
	//where its feet come down, however high it jumps.
	const int many = std::max( 1, std::min( int( dances.size() ), kDances ) );
	const size_t step = dances.empty() ? 1 : std::max< size_t >( 1, vertices.size() / 8000 );
	for( int d = 0; d < many; ++d )
	{
		float lowest = 1e9f;
		//The furthest place in each of 128 directions, spread evenly.
		static const int kWays = 128;
		static const std::vector< V3 >& ways = *new std::vector< V3 >( [] {
			std::vector< V3 > all;
			for( int i = 0; i < kWays; ++i )
			{
				const float y = 1.0f - 2.0f * ( i + 0.5f ) / kWays, q = std::sqrt( 1.0f - y * y );
				all.push_back( { q * std::cos( 2.399963f * i ), y, q * std::sin( 2.399963f * i ) } );
			}
			return all;
		}() );
		std::vector< float > reach( kWays, -1e9f );
		brim[ d ].assign( kWays, { 0.0f, 0.0f, 0.0f } );
		for( int moment = 0; moment < ( dances.empty() ? 1 : 16 ); ++moment )
		{
			const std::vector< M4 > bones = dances.empty() ? std::vector< M4 >() : Pose( d, dances[ d ].seconds * moment / 16.0 );
			for( size_t i = 0; i < vertices.size(); i += step )
			{
				const V3 p = placed( i, bones );
				if( !std::isfinite( p.x + p.y + p.z ) )
					continue;
				lowest = std::min( lowest, p.y );
				if( dances.empty() && i % std::max< size_t >( 1, vertices.size() / 60000 ) )
					continue;
				for( int w = 0; w < kWays; ++w )
					if( const float out = p.x * ways[ w ].x + p.y * ways[ w ].y + p.z * ways[ w ].z; out > reach[ w ] )
						reach[ w ] = out, brim[ d ][ w ] = { p.x, p.y, p.z };
			}
		}
		foot[ d ] = lowest < 1e8f ? lowest : -1.0f;
	}
	const std::vector< M4 > bones = dances.empty() ? std::vector< M4 >() : Pose( 0, 0.0 );
	double all = 0.0;
	for( size_t i = 0; i + 1 < strings.size(); i += 2 )
		if( const float length = Length( placed( strings[ i ], bones ) - placed( strings[ i + 1 ], bones ) ); std::isfinite( length ) )
			all += length;
	thread = float( all );
}

float Model::Lowest( int dance, float x, float y, float z ) const
{
	if( y > 0.99999f )
		return foot[ dance ];
	float low = 0.0f;
	for( const auto& p : brim[ dance ] )
		low = std::min( low, p[ 0 ] * x + p[ 1 ] * y + p[ 2 ] * z );
	return low;
}

std::shared_ptr< Model > LoadModel( const std::string& path, bool forCrowd )
{
	auto model = std::make_shared< Model >();
	const bool made = IsMade( path );
	std::vector< char > bytes = made ? std::vector< char >() : ReadFileBytes( path );
	if( bytes.empty() && !made )
	{
		model->error = "cannot be read";
		return model;
	}
	bytes = AsGlb( path, std::move( bytes ), model->error, &model->core );
	if( !model->error.empty() )
		return model;
	cgltf_options options = {};
	ReadBeside( options, path );
	cgltf_data* data = nullptr;
	Unpacked held;
	const cgltf_result parsed = cgltf_parse( &options, bytes.data(), bytes.size(), &data );
	const std::unique_ptr< cgltf_data, void ( * )( cgltf_data* ) > owned( data, cgltf_free );//Also when reading runs out of memory.
	if( parsed != cgltf_result_success )
		model->error = "is not a 3D file it can read (use .glb, .gltf, .fbx, .obj, .stl or .svg)";
	else if( cgltf_load_buffers( &options, data, path.c_str() ) != cgltf_result_success )
		model->error = "keeps its data in another file (a .bin) that is not beside it";
	else if( !Within( data ) || cgltf_validate( data ) != cgltf_result_success || !Unpack( data, held ) )
		model->error = "is damaged";
	else
		Reading{ *model, data, forCrowd ? kCrowd : kPlenty, path }.Read();
	return model;
}
