#include "Foreign.h"
#include "Files.h"
#include "Outline.h"
#include "../third_party/cgltf.h"
#include "../third_party/meshoptimizer/meshoptimizer.h"
#include "../third_party/ufbx/ufbx.h"
#include <array>
#include <charconv>
#include <cmath>
#include <cstring>
#include <limits>
#include <map>
#include <memory>
#include <numeric>
#include <set>
#include <tuple>
#pragma warning( push, 0 )
#include "draco/compression/decode.h"
#pragma warning( pop )
namespace fs = std::filesystem;

namespace
{
const size_t kMostCorners = 60000000;///< Of all the parts of a file together.
const size_t kMostPicture = size_t( 256 ) << 20;

std::string Number( double v )
{
	char text[ 40 ];//Not printf: it writes a comma where the computer is set to.
	const float clean = std::isfinite( float( v ) ) ? float( v ) : 0.0f;
#ifdef _WIN32
	return std::string( text, std::to_chars( text, text + sizeof( text ), clean ).ptr );
#else
	return std::string( text, mac::ToText( text, text + sizeof( text ), clean ) );
#endif
}
template< class T >
std::string Numbers( const T* v, size_t count )
{
	std::string all = "[";
	for( size_t i = 0; i < count; ++i )
		all += ( i ? "," : "" ) + Number( double( v[ i ] ) );
	return all + "]";
}
std::string Quoted( const char* text, size_t length )
{
	std::string all = "\"";
	for( size_t i = 0; i < length && i < 200; ++i )
	{
		const unsigned char c = static_cast< unsigned char >( text[ i ] );
		if( c == '"' || c == '\\' )
			all += '\\';
		all += c < 32 || c > 126 ? '_' : char( c );
	}
	return all + "\"";
}

/// A .glb file while it is being written.
struct Glb
{
	std::vector< char > bin;
	std::string views, accessors;
	int viewCount = 0, accessorCount = 0;

	int View( const void* data, size_t size )
	{
		if( bin.size() + size > 0xf0000000u )
			throw std::length_error( "too large" );
		views += std::string( viewCount ? "," : "" ) + "{\"buffer\":0,\"byteOffset\":" + std::to_string( bin.size() ) + ",\"byteLength\":" + std::to_string( size ) + "}";
		const char* from = static_cast< const char* >( data );
		bin.insert( bin.end(), from, from + size );
		bin.resize( ( bin.size() + 3 ) & ~size_t( 3 ) );
		return viewCount++;
	}
	int Accessor( const void* data, size_t count, size_t bytes, int component, const char* type )
	{
		accessors += std::string( accessorCount ? "," : "" ) + "{\"bufferView\":" + std::to_string( View( data, count * bytes ) ) + ",\"componentType\":" + std::to_string( component ) + ",\"count\":" + std::to_string( count ) + ",\"type\":\"" + type + "\"}";
		return accessorCount++;
	}
	int Floats( const std::vector< float >& v, int wide )
	{
		static const char* const names[] = { "", "SCALAR", "VEC2", "VEC3", "VEC4" };
		return Accessor( v.data(), v.size() / wide, size_t( wide ) * 4, 5126, wide == 16 ? "MAT4" : names[ wide ] );
	}
	std::vector< char > Finish( const std::string& rest ) const
	{
		std::string json = "{\"asset\":{\"version\":\"2.0\"},\"buffers\":[{\"byteLength\":" + std::to_string( bin.size() ) + "}],\"bufferViews\":[" + views + "],\"accessors\":[" + accessors + "]" + rest + "}";
		json.resize( ( json.size() + 3 ) & ~size_t( 3 ), ' ' );
		std::vector< char > out;
		out.reserve( 28 + json.size() + bin.size() );
		const auto put = [ & ]( uint32_t v ) { out.insert( out.end(), reinterpret_cast< const char* >( &v ), reinterpret_cast< const char* >( &v ) + 4 ); };
		put( 0x46546c67 ), put( 2 ), put( uint32_t( 28 + json.size() + bin.size() ) );
		put( uint32_t( json.size() ) ), put( 0x4e4f534a );
		out.insert( out.end(), json.begin(), json.end() );
		put( uint32_t( bin.size() ) ), put( 0x004e4942 );
		out.insert( out.end(), bin.begin(), bin.end() );
		return out;
	}
};

struct Point
{
	float at[ 3 ], normal[ 3 ], uv[ 2 ], colour[ 4 ], weight[ 4 ];
	uint16_t joint[ 4 ];
};

/// One part of a mesh: its corners, three by three, become a list of points and a list of their numbers.
std::string Primitive( Glb& out, std::vector< Point >& corners, bool uvs, bool colours, bool skinned, int material )
{
	std::vector< uint32_t > indices( corners.size() );
	const ufbx_vertex_stream stream = { corners.data(), corners.size(), sizeof( Point ) };
	ufbx_error error;
	const size_t points = ufbx_generate_indices( &stream, 1, indices.data(), indices.size(), nullptr, &error );
	if( points == 0 )
		return {};
	std::vector< float > at, normal, uv, colour, weight;
	std::vector< uint16_t > joint;
	for( size_t i = 0; i < points; ++i )
	{
		const Point& p = corners[ i ];
		at.insert( at.end(), p.at, p.at + 3 );
		normal.insert( normal.end(), p.normal, p.normal + 3 );
		if( uvs )
			uv.insert( uv.end(), p.uv, p.uv + 2 );
		if( colours )
			colour.insert( colour.end(), p.colour, p.colour + 4 );
		if( skinned )
		{
			weight.insert( weight.end(), p.weight, p.weight + 4 );
			joint.insert( joint.end(), p.joint, p.joint + 4 );
		}
	}
	std::string text = "{\"attributes\":{\"POSITION\":" + std::to_string( out.Floats( at, 3 ) ) + ",\"NORMAL\":" + std::to_string( out.Floats( normal, 3 ) );
	if( uvs )
		text += ",\"TEXCOORD_0\":" + std::to_string( out.Floats( uv, 2 ) );
	if( colours )
		text += ",\"COLOR_0\":" + std::to_string( out.Floats( colour, 4 ) );
	if( skinned )
		text += ",\"JOINTS_0\":" + std::to_string( out.Accessor( joint.data(), points, 8, 5123, "VEC4" ) ) + ",\"WEIGHTS_0\":" + std::to_string( out.Floats( weight, 4 ) );
	text += "},\"indices\":" + std::to_string( out.Accessor( indices.data(), indices.size(), 4, 5125, "SCALAR" ) );
	return text + ( material >= 0 ? ",\"material\":" + std::to_string( material ) : "" ) + "}";
}

float Light( float v )
{
	return !( v > 0.0f ) ? 0.0f : v <= 0.04045f ? v / 12.92f : std::pow( ( std::min( v, 1.0f ) + 0.055f ) / 1.055f, 2.4f );
}

std::string Lower( std::string text )
{
	for( char& c : text )
		c = char( std::tolower( static_cast< unsigned char >( c ) ) );
	return text;
}

/// The file of that name beside a model or in a folder of pictures, there or one floor up. The path that the name brings along counts
/// only as far as it leads further down: a file from the internet must not make this computer look somewhere else.
std::vector< char > Beside( const std::string& model, std::string name )
{
	std::replace( name.begin(), name.end(), '\\', '/' );
	std::error_code failed;
	const fs::path file = PathOf( model ), folder = file.parent_path();
	fs::path given = PathOf( name );
	std::vector< fs::path > places;
	bool strays = given.has_root_path();
	for( const fs::path& part : given )
		strays = strays || part == L"..";
	if( !strays )
		places.push_back( folder / given );
	given = given.filename();
	if( given.empty() )
		return {};
	for( const fs::path& home : Homes( file ) )
		places.push_back( home / given );
	for( const fs::path& place : places )
		if( fs::is_regular_file( place, failed ) && fs::file_size( place, failed ) < kMostPicture )
			return ReadFileBytes( place.u8string() );
	return {};
}

/// A picture as the plainest file there is (.tga), for pictures that are put together here.
std::vector< char > Written( const Image& picture )
{
	std::vector< char > out( 18 + picture.pixels.size() );
	out[ 2 ] = 2;
	for( int i = 0; i < 2; ++i )
		out[ 12 + i ] = char( picture.width >> ( 8 * i ) ), out[ 14 + i ] = char( picture.height >> ( 8 * i ) );
	out[ 16 ] = 32;
	out[ 17 ] = 0x28;//From the top down, with eight bits of alpha.
	for( size_t i = 0; i < picture.pixels.size(); ++i )
		out[ 18 + i ] = char( picture.pixels[ i % 4 == 3 ? i : i - i % 4 + 2 - i % 4 ] );
	return out;
}
const unsigned char* Pixel( const Image& of, int x, int y, const Image& in )
{
	return &of.pixels[ ( size_t( int64_t( y ) * of.height / in.height ) * of.width + size_t( int64_t( x ) * of.width / in.width ) ) * 4 ];
}

std::string Text( const ufbx_string& s ) { return std::string( s.data, s.length ); }

struct FromUfbx
{
	const ufbx_scene& scene;
	const std::string& path;
	Glb out;
	std::string materials, textures, images, meshes, skins, dances;
	int materialCount = 0, textureCount = 0, meshCount = 0, skinCount = 0;
	std::map< std::tuple< int, const ufbx_texture*, const ufbx_texture* >, std::pair< int, bool > > known;///< How it is made and of what, and whether it is there.
	std::map< const ufbx_texture*, std::vector< char > > read;
	std::map< const ufbx_material*, int > painted;
	size_t corners = 0;
	bool tooLarge = false;///< Something was left out for being over kMostCorners.

	static const ufbx_texture* File( const ufbx_material_map& map )
	{
		if( !map.texture || !map.texture_enabled )
			return nullptr;
		return map.texture->type == UFBX_TEXTURE_FILE ? map.texture : map.texture->file_textures.count ? map.texture->file_textures.data[ 0 ] : nullptr;
	}
	const std::vector< char >& Bytes( const ufbx_texture* t )
	{
		const auto old = read.find( t );
		if( old != read.end() )
			return old->second;
		std::vector< char > bytes( static_cast< const char* >( t->content.data ), static_cast< const char* >( t->content.data ) + t->content.size );
		if( bytes.empty() )
			bytes = Beside( path, Text( t->relative_filename.length ? t->relative_filename : t->filename ) );
		return read[ t ] = std::move( bytes );
	}
	Image Seen( const ufbx_texture* t )
	{
		if( !t || Bytes( t ).empty() )
			return {};
		Image picture = ReadImage( reinterpret_cast< const unsigned char* >( Bytes( t ).data() ), Bytes( t ).size(), 2048 );
		return picture.error.empty() ? picture : Image();
	}
	/// "" when there is none. `there` is false for a picture that cannot be found: it stays in the list, so that the reader can
	/// say so, but the colours of the material must do without it.
	template< class Make >
	std::string Texture( const char* name, int how, const ufbx_texture* first, const ufbx_texture* second, bool& there, Make make )
	{
		const ufbx_texture* t = first ? first : second;
		const std::tuple< int, const ufbx_texture*, const ufbx_texture* > of( how, first, second );
		there = false;
		if( !t )
			return {};
		if( known.find( of ) == known.end() )
		{
			const std::vector< char > bytes = make();
			const std::string comma = textureCount ? "," : "";
			images += comma + ( bytes.empty() ? std::string( "{\"uri\":\"missing\"}" ) : "{\"mimeType\":\"image/png\",\"bufferView\":" + std::to_string( out.View( bytes.data(), bytes.size() ) ) + "}" );
			const auto edge = []( ufbx_wrap_mode w ) { return w == UFBX_WRAP_CLAMP ? 1 : 0; };
			textures += comma + "{\"source\":" + std::to_string( textureCount ) + ",\"sampler\":" + std::to_string( edge( t->wrap_u ) + 2 * edge( t->wrap_v ) ) + "}";
			known[ of ] = { textureCount++, !bytes.empty() };
		}
		there = known[ of ].second;
		return std::string( ",\"" ) + name + "\":{\"index\":" + std::to_string( known[ of ].first ) + "}";
	}
	std::string Texture( const char* name, const ufbx_material_map& map, bool& there )
	{
		const ufbx_texture* t = File( map );
		return Texture( name, 0, t, nullptr, there, [ & ] { return Bytes( t ); } );
	}
	/// Many programs keep what is see-through in a picture of its own. White is there, black is not.
	std::vector< char > CutOut( const ufbx_texture* colour, const ufbx_texture* cover )
	{
		const Image mask = Seen( cover );
		Image picture = Seen( colour );
		if( mask.pixels.empty() )
			return colour ? Bytes( colour ) : std::vector< char >();
		if( picture.pixels.empty() )
		{
			picture = mask;
			std::fill( picture.pixels.begin(), picture.pixels.end(), ( unsigned char )255 );
		}
		bool alpha = false;
		for( size_t i = 3; i < mask.pixels.size() && !alpha; i += 4 )
			alpha = mask.pixels[ i ] < 250;
		for( int y = 0; y < picture.height; ++y )
			for( int x = 0; x < picture.width; ++x )
			{
				const unsigned char* m = Pixel( mask, x, y, picture );
				picture.pixels[ ( size_t( y ) * picture.width + x ) * 4 + 3 ] = alpha ? m[ 3 ] : ( unsigned char )( ( m[ 0 ] + 2 * m[ 1 ] + m[ 2 ] ) / 4 );
			}
		return Written( picture );
	}
	/// Two grey pictures, one for metal and one for roughness (or for gloss, its opposite), become the single one of glTF.
	std::vector< char > MetalRough( const ufbx_texture* metal, const ufbx_texture* rough, bool gloss )
	{
		const Image a = Seen( metal ), b = metal == rough ? a : Seen( rough );
		if( a.pixels.empty() && b.pixels.empty() )
			return {};
		Image both;
		both.width = std::max( a.width, b.width ), both.height = std::max( a.height, b.height );
		both.pixels.assign( size_t( both.width ) * both.height * 4, 255 );
		for( int y = 0; y < both.height; ++y )
			for( int x = 0; x < both.width; ++x )
			{
				unsigned char* to = &both.pixels[ ( size_t( y ) * both.width + x ) * 4 ];
				if( !a.pixels.empty() )
					to[ 2 ] = Pixel( a, x, y, both )[ metal == rough ? 2 : 0 ];
				if( !b.pixels.empty() )
					to[ 1 ] = Pixel( b, x, y, both )[ metal == rough ? 1 : 0 ];
				if( gloss && !b.pixels.empty() )
					to[ 1 ] = ( unsigned char )( 255 - to[ 1 ] );
			}
		return Written( both );
	}
	int Material( const ufbx_material* m )
	{
		if( !m )
			return -1;
		const auto old = painted.find( m );
		if( old != painted.end() )
			return old->second;
		const ufbx_material_pbr_maps& p = m->pbr;
		const auto value = []( const ufbx_material_map& map, double without ) { return map.has_value ? std::clamp( double( map.value_real ), 0.0, 1.0 ) : without; };
		bool there = false, metalThere = false, glows = false, bumps = false;
		const ufbx_texture *paint = File( p.base_color ), *cover = File( p.opacity );
		const bool cut = cover && cover != paint && !Bytes( cover ).empty();
		const std::string picture = Texture( "baseColorTexture", cut, paint, cut ? cover : nullptr, there, [ & ] { return cut ? CutOut( paint, cover ) : Bytes( paint ); } );
		double colour[ 4 ] = { 1, 1, 1, 1 };
		if( ( !there || !paint || Bytes( paint ).empty() || m->shader_type == UFBX_SHADER_GLTF_MATERIAL ) && p.base_color.has_value )//Elsewhere a picture takes the place of the colour.
			for( int i = 0; i < 3; ++i )
				colour[ i ] = std::clamp( double( p.base_color.value_vec3.v[ i ] ) * ( p.base_factor.has_value ? double( p.base_factor.value_real ) : 1.0 ), 0.0, 1.0 );
		const double opaque = value( p.opacity, 1.0 );
		if( opaque > 0.02 )//Many programs write 0 and mean 1.
			colour[ 3 ] = opaque;
		const ufbx_texture *metal = File( p.metalness ), *rough = File( p.roughness );
		const bool gloss = !rough && File( p.glossiness );
		if( gloss )
			rough = File( p.glossiness );
		std::string shiny;
		if( metal || rough )
			shiny = Texture( "metallicRoughnessTexture", gloss ? 3 : 2, metal, rough, metalThere, [ & ] { return MetalRough( metal, rough, gloss ); } );
		double metallic = metalThere && metal && !Bytes( metal ).empty() ? 1.0 : value( p.metalness, 0.0 ), roughness = metalThere && rough && !Bytes( rough ).empty() ? 1.0 : value( p.roughness, 0.5 );
		//Chrome from before metal had a name of its own: black, with a white shine.
		if( !paint && !metal && metallic == 0.0 && ( m->shader_type == UFBX_SHADER_WAVEFRONT_MTL || m->shader_type == UFBX_SHADER_FBX_PHONG ) && std::max( { colour[ 0 ], colour[ 1 ], colour[ 2 ] } ) < 0.05 )
			for( const auto& [ shine, factor ] : { std::pair( &m->fbx.specular_color, &m->fbx.specular_factor ), std::pair( &m->fbx.reflection_color, &m->fbx.reflection_factor ) } )
			{
				const double much = factor->has_value ? double( factor->value_real ) : 1.0;
				const ufbx_vec3 c = shine->value_vec3;
				if( metallic > 0.0 || !shine->has_value || std::max( { double( c.x ), double( c.y ), double( c.z ) } ) * much < 0.6 )
					continue;
				metallic = 1.0;
				roughness = std::min( roughness, 0.3 );
				for( int i = 0; i < 3; ++i )
					colour[ i ] = std::clamp( double( c.v[ i ] ) * much, 0.0, 1.0 );
			}
		materials += std::string( materialCount ? "," : "" ) + "{\"name\":" + Quoted( m->name.data, m->name.length ) + ",\"pbrMetallicRoughness\":{\"baseColorFactor\":" + Numbers( colour, 4 );
		materials += ",\"metallicFactor\":" + Number( metallic ) + ",\"roughnessFactor\":" + Number( roughness ) + picture + shiny + "}";
		materials += Texture( "normalTexture", p.normal_map, bumps );
		const double strength = p.emission_factor.has_value ? double( p.emission_factor.value_real ) : 1.0;
		const std::string shine = strength > 0.0 ? Texture( "emissiveTexture", p.emission_color, glows ) : "";
		double glow[ 3 ] = {};
		for( int i = 0; i < 3; ++i )
			glow[ i ] = glows ? 1.0 : p.emission_color.has_value ? std::clamp( double( p.emission_color.value_vec3.v[ i ] ) * strength, 0.0, 1.0 ) : 0.0;
		if( glow[ 0 ] + glow[ 1 ] + glow[ 2 ] > 0.0 || !shine.empty() )
			materials += ",\"emissiveFactor\":" + Numbers( glow, 3 ) + shine;
		if( there && cover && !Bytes( cover ).empty() )
			materials += ",\"alphaMode\":\"MASK\"";
		else if( colour[ 3 ] < 0.99 )
			materials += ",\"alphaMode\":\"BLEND\"";
		materials += "}";
		return painted[ m ] = materialCount++;
	}

	/// "" when it holds no triangles, else what its node says about it.
	std::string Mesh( const ufbx_node& node )
	{
		const ufbx_mesh& mesh = *node.mesh;
		const ufbx_skin_deformer* skin = mesh.skin_deformers.count && mesh.skin_deformers.data[ 0 ]->clusters.count && mesh.skin_deformers.data[ 0 ]->clusters.count < 65536 ? mesh.skin_deformers.data[ 0 ] : nullptr;
		std::string parts;
		std::vector< uint32_t > three( mesh.max_face_triangles * 3 );
		for( const ufbx_mesh_part& part : mesh.material_parts )
		{
			if( part.num_triangles == 0 )
				continue;
			//A file with a part left out is refused: what remains could be a button or a hat.
			if( tooLarge || part.num_triangles > ( kMostCorners - corners ) / 3 )
			{
				tooLarge = true;
				continue;
			}
			corners += part.num_triangles * 3;
			const ufbx_material* paint = part.index < node.materials.count ? node.materials.data[ part.index ] : part.index < mesh.materials.count ? mesh.materials.data[ part.index ] : nullptr;
			const ufbx_texture* picture = paint ? File( paint->pbr.base_color ) : nullptr;
			const ufbx_vertex_vec2* places = &mesh.vertex_uv;//A mesh can hold several ways of laying a picture on it: the picture names its own.
			for( const ufbx_uv_set& set : mesh.uv_sets )
				if( picture && picture->uv_set.length && set.vertex_uv.exists && Text( set.name ) == Text( picture->uv_set ) )
				{
					places = &set.vertex_uv;
					break;
				}
			//Beside a picture, colours at the corners are mostly notes for a game (wind, dirt) and no paint.
			const bool coloured = mesh.vertex_color.exists && !( picture && !Bytes( picture ).empty() );
			std::vector< Point > all;
			all.reserve( part.num_triangles * 3 );
			for( const uint32_t f : part.face_indices )
			{
				const size_t count = size_t( ufbx_triangulate_face( three.data(), three.size(), &mesh, mesh.faces.data[ f ] ) ) * 3;
				for( size_t i = 0; i < count; ++i )
				{
					const uint32_t k = three[ i ];
					Point p;
					std::memset( &p, 0, sizeof( p ) );//They are compared byte by byte.
					const ufbx_vec3 at = ufbx_get_vertex_vec3( &mesh.vertex_position, k ), n = mesh.vertex_normal.exists ? ufbx_get_vertex_vec3( &mesh.vertex_normal, k ) : ufbx_vec3{};
					for( int c = 0; c < 3; ++c )
						p.at[ c ] = float( at.v[ c ] ), p.normal[ c ] = float( n.v[ c ] );
					if( places->exists )
					{
						const ufbx_vec2 uv = ufbx_get_vertex_vec2( places, k );
						ufbx_vec3 place = { uv.x, uv.y, 0 };
						if( picture && picture->has_uv_transform )
							place = ufbx_transform_position( &picture->uv_to_texture, place );
						p.uv[ 0 ] = float( place.x ), p.uv[ 1 ] = 1.0f - float( place.y );
					}
					if( coloured )//Written as for a screen, wanted as light.
					{
						const ufbx_vec4 c = ufbx_get_vertex_vec4( &mesh.vertex_color, k );
						for( int j = 0; j < 4; ++j )
							p.colour[ j ] = j == 3 ? float( c.v[ j ] ) : Light( float( c.v[ j ] ) );
					}
					if( skin )
					{
						const uint32_t v = mesh.vertex_indices.data[ k ];
						const ufbx_skin_vertex held = v < skin->vertices.count ? skin->vertices.data[ v ] : ufbx_skin_vertex{};
						for( uint32_t j = 0; j < 4 && j < held.num_weights; ++j )//The heaviest come first.
						{
							p.joint[ j ] = uint16_t( skin->weights.data[ held.weight_begin + j ].cluster_index );
							p.weight[ j ] = float( skin->weights.data[ held.weight_begin + j ].weight );
						}
					}
					all.push_back( p );
				}
			}
			const std::string text = Primitive( out, all, places->exists, coloured, skin != nullptr, Material( paint ) );
			if( !text.empty() )
				parts += ( parts.empty() ? "" : "," ) + text;
		}
		if( parts.empty() )
			return {};
		meshes += std::string( meshCount ? "," : "" ) + "{\"primitives\":[" + parts + "]}";
		std::string text = ",\"mesh\":" + std::to_string( meshCount++ );
		if( skin )
		{
			std::string joints;
			std::vector< float > inverse;
			for( const ufbx_skin_cluster* c : skin->clusters )
			{
				joints += ( joints.empty() ? "" : "," ) + std::to_string( c->bone_node ? c->bone_node->typed_id : 0 );
				for( int column = 0; column < 4; ++column )
					for( int row = 0; row < 4; ++row )
						inverse.push_back( row < 3 ? float( c->geometry_to_bone.cols[ column ].v[ row ] ) : column == 3 ? 1.0f : 0.0f );
			}
			skins += std::string( skinCount ? "," : "" ) + "{\"joints\":[" + joints + "],\"inverseBindMatrices\":" + std::to_string( out.Floats( inverse, 16 ) ) + "}";
			text += ",\"skin\":" + std::to_string( skinCount++ );
		}
		return text;
	}

	void Dances()
	{
		size_t many = 0;
		for( const ufbx_anim_stack* stack : scene.anim_stacks )
		{
			if( many >= 8 )
				break;
			ufbx_bake_opts how = {};
			how.trim_start_time = true;
			how.key_reduction_enabled = true;
			ufbx_baked_anim* anim = ufbx_bake_anim( &scene, stack->anim, &how, nullptr );
			if( !anim )
				continue;
			const std::unique_ptr< ufbx_baked_anim, void ( * )( ufbx_baked_anim* ) > hold( anim, ufbx_free_baked_anim );
			if( !( anim->playback_duration > 0.0 || anim->key_time_max > anim->key_time_min ) )//Some programs leave the length out.
				continue;
			std::string channels, samplers;
			int count = 0;
			const auto track = [ & ]( uint32_t node, const char* what, const auto& keys, int wide ) {
				if( keys.count == 0 )
					return;
				std::vector< float > times, values;
				for( const auto& key : keys )
				{
					times.push_back( float( key.time ) );
					for( int i = 0; i < wide; ++i )
						values.push_back( float( key.value.v[ i ] ) );
				}
				if( const float end = float( anim->playback_duration ); end > times.back() )//It holds still until the end.
				{
					times.push_back( end );
					for( int i = 0; i < wide; ++i )
						values.push_back( values[ values.size() - wide ] );
				}
				const std::string comma = count ? "," : "";
				const int in = out.Floats( times, 1 );
				samplers += comma + "{\"input\":" + std::to_string( in ) + ",\"output\":" + std::to_string( out.Floats( values, wide ) ) + "}";
				channels += comma + "{\"sampler\":" + std::to_string( count++ ) + ",\"target\":{\"node\":" + std::to_string( node ) + ",\"path\":\"" + what + "\"}}";
			};
			for( const ufbx_baked_node& n : anim->nodes )
			{
				track( n.typed_id, "translation", n.translation_keys, 3 );
				track( n.typed_id, "rotation", n.rotation_keys, 4 );
				track( n.typed_id, "scale", n.scale_keys, 3 );
			}
			if( count )
				dances += ( many++ ? ",{\"name\":" : "{\"name\":" ) + Quoted( stack->name.data, stack->name.length ) + ",\"channels\":[" + channels + "],\"samplers\":[" + samplers + "]}";
		}
	}

	std::vector< char > All()
	{
		std::string nodes;
		for( const ufbx_node* n : scene.nodes )
		{
			const ufbx_transform& t = n->local_transform;
			nodes += std::string( nodes.empty() ? "" : "," ) + "{\"translation\":" + Numbers( t.translation.v, 3 ) + ",\"rotation\":" + Numbers( t.rotation.v, 4 ) + ",\"scale\":" + Numbers( t.scale.v, 3 );
			if( n->mesh && n->visible )
				nodes += Mesh( *n );
			std::string children;
			for( const ufbx_node* c : n->children )
				children += ( children.empty() ? "" : "," ) + std::to_string( c->typed_id );
			nodes += ( children.empty() ? "" : ",\"children\":[" + children + "]" ) + "}";
		}
		Dances();
		const auto list = []( const char* name, const std::string& items ) { return items.empty() ? "" : std::string( ",\"" ) + name + "\":[" + items + "]"; };
		std::string rest = ",\"scene\":0,\"scenes\":[{\"nodes\":[0]}]" + list( "nodes", nodes ) + list( "meshes", meshes ) + list( "skins", skins ) + list( "materials", materials ) + list( "textures", textures ) + list( "images", images ) + list( "animations", dances );
		if( textureCount )//Edges, across and up: on from the other side, or stop.
			rest += ",\"samplers\":[{\"wrapS\":10497,\"wrapT\":10497},{\"wrapS\":33071,\"wrapT\":10497},{\"wrapS\":10497,\"wrapT\":33071},{\"wrapS\":33071,\"wrapT\":33071}]";
		return out.Finish( rest );
	}
};

std::vector< char > FromFbxOrObj( const std::string& path, const std::vector< char >& bytes, bool obj, std::string& error )
{
	ufbx_load_opts how = {};
	how.filename = { path.c_str(), path.size() };
	how.target_axes = ufbx_axes_right_handed_y_up;
	how.geometry_transform_handling = UFBX_GEOMETRY_TRANSFORM_HANDLING_HELPER_NODES;
	how.inherit_mode_handling = UFBX_INHERIT_MODE_HANDLING_HELPER_NODES;
	how.generate_missing_normals = true;
	how.normalize_normals = true;
	how.clean_skin_weights = true;
	how.use_blender_pbr_material = true;
	how.index_error_handling = UFBX_INDEX_ERROR_HANDLING_CLAMP;
	how.file_format = obj ? UFBX_FILE_FORMAT_OBJ : UFBX_FILE_FORMAT_FBX;
	how.temp_allocator.memory_limit = how.result_allocator.memory_limit = size_t( 6 ) << 30;
	std::vector< char > paints;
	if( obj )//The colours of an .obj are in a file beside it.
	{
		const std::string_view all( bytes.data(), bytes.size() );
		std::set< std::string > read;
		const auto take = [ & ]( std::string name ) {
			name.erase( 0, std::min( name.find_first_not_of( " \t\"" ), name.size() ) );
			name.erase( name.find_last_not_of( " \t\"" ) + 1 );
			if( name.empty() || read.size() >= 32 || !read.insert( name ).second )
				return false;
			const std::vector< char > one = Beside( path, name );
			paints.insert( paints.end(), one.begin(), one.end() );
			if( !one.empty() )
				paints.push_back( '\n' );
			return !one.empty();
		};
		for( size_t at = all.find( "mtllib" ); at != std::string_view::npos && read.size() < 32; at = all.find( "mtllib", at + 6 ) )
		{
			size_t start = at;
			while( start > 0 && ( all[ start - 1 ] == ' ' || all[ start - 1 ] == '\t' ) )
				--start;
			if( start > 0 && all[ start - 1 ] != '\n' && all[ start - 1 ] != '\r' && !( start == 3 && std::memcmp( all.data(), "\xef\xbb\xbf", 3 ) == 0 ) )
				continue;
			const std::string line( all.substr( at + 6, std::min( all.find_first_of( "\r\n", at ), at + 500 ) - at - 6 ) );
			if( take( line ) )//A name may hold spaces, or there are several names, or a remark behind them.
				continue;
			const std::string names = line.substr( 0, line.find( '#' ) );
			if( take( names ) )
				continue;
			for( size_t from = names.find_first_not_of( " \t" ), to; from != std::string::npos; from = names.find_first_not_of( " \t", to ) )
			{
				to = std::min( names.find_first_of( " \t", from ), names.size() );
				take( names.substr( from, to - from ) );
			}
		}
		if( paints.empty() )//Renamed, perhaps.
			paints = Beside( path, PathOf( path ).stem().u8string() + ".mtl" );
		how.obj_mtl_data = { paints.data(), paints.size() };
	}
	ufbx_error why;
	const std::unique_ptr< ufbx_scene, void ( * )( ufbx_scene* ) > scene( ufbx_load_memory( bytes.data(), bytes.size(), &how, &why ), ufbx_free_scene );
	if( !scene )
	{
		error = why.type == UFBX_ERROR_UNSUPPORTED_VERSION ? "is an FBX file from before 2006, which it cannot read" : why.type == UFBX_ERROR_UNRECOGNIZED_FILE_FORMAT ? "is not what its name says" : "is damaged";
		return {};
	}
	FromUfbx from{ *scene, path };
	std::vector< char > all = from.All();
	if( from.tooLarge )
	{
		error = "has more than 20 million triangles";
		return {};
	}
	if( from.meshCount == 0 && scene->nurbs_surfaces.count + scene->nurbs_curves.count + scene->line_curves.count )
	{
		error = "holds only curves: turn them into a mesh in your 3D program first";
		return {};
	}
	return all;
}

/// Triangles and nothing else, as printers in 3D like them. Edges sharper than 40 degrees stay sharp, the rest is rounded off.
std::vector< char > FromStl( const std::vector< char >& bytes, std::string& error )
{
	std::vector< float > at;
	uint32_t many = 0;
	if( bytes.size() >= 84 )
		std::memcpy( &many, bytes.data() + 80, 4 );
	const bool said = bytes.size() >= 84 && std::memcmp( bytes.data(), "solid", 5 ) == 0;//Some write that before numbers, too.
	const bool text = said && uint64_t( many ) * 50 + 84 != bytes.size() && Lower( std::string( bytes.data(), std::min< size_t >( bytes.size(), 4096 ) ) ).find( "facet" ) != std::string::npos;
	if( bytes.size() >= 84 && many > 0 && uint64_t( many ) * 50 + 84 <= bytes.size() && !text )
	{
		if( many > kMostCorners / 3 )
		{
			error = "has more than 20 million triangles";
			return {};
		}
		at.resize( size_t( many ) * 9 );
		for( size_t i = 0; i < many; ++i )
			std::memcpy( &at[ 9 * i ], bytes.data() + 84 + 50 * i + 12, 36 );
	}
	else
	{
		//Word by word, from the second line on: the first one is a name, and may be anything.
		const char *end = bytes.data() + bytes.size(), *p = std::find( bytes.data(), end, '\n' );
		std::vector< float > loop;
		const auto space = []( char c ) { return c == ' ' || c == '\t' || c == '\r' || c == '\n'; };
		while( p < end && at.size() < kMostCorners * 3 )
		{
			p = std::find_if_not( p, end, space );
			const char* last = std::find_if( p, end, space );
			const std::string word = last - p < 16 ? Lower( std::string( p, last ) ) : "";
			p = last;
			if( word == "vertex" )
				for( int i = 0; i < 3; ++i )
				{
					p = std::find_if_not( p, end, []( char c ) { return c == ' ' || c == '\t' || c == '+'; } );
					float v = std::numeric_limits< float >::quiet_NaN();
#ifdef _WIN32
					p = std::from_chars( p, end, v ).ptr;
#else
					p = mac::FromText( p, end, v );
#endif
					loop.push_back( v );
				}
			else if( word == "endloop" || word == "endfacet" )
			{
				if( loop.size() == 9 && std::isfinite( std::accumulate( loop.begin(), loop.end(), 0.0f ) ) )
					at.insert( at.end(), loop.begin(), loop.end() );
				loop.clear();
			}
		}
	}
	const size_t count = at.size() / 9;
	if( count == 0 )
	{
		error = "holds no triangles";
		return {};
	}
	std::vector< Point > corners( count * 3 );
	for( size_t i = 0; i < corners.size(); ++i )
	{
		Point& p = corners[ i ];
		std::memset( &p, 0, sizeof( p ) );
		const float* v = &at[ 3 * i ];
		const bool good = std::isfinite( v[ 0 ] + v[ 1 ] + v[ 2 ] );
		p.at[ 0 ] = good ? v[ 0 ] + 0.0f : 0.0f, p.at[ 1 ] = good ? v[ 2 ] + 0.0f : 0.0f, p.at[ 2 ] = good ? 0.0f - v[ 1 ] : 0.0f;//Printers have the height in z.
		std::memcpy( &at[ 3 * i ], p.at, 12 );
	}
	//Which triangles meet in a place. At first `at` still holds every corner, then every place once.
	std::vector< uint32_t > place( corners.size() );
	const ufbx_vertex_stream stream = { at.data(), corners.size(), 12 };
	ufbx_error why;
	const size_t places = ufbx_generate_indices( &stream, 1, place.data(), place.size(), nullptr, &why );
	if( places == 0 )
		throw std::bad_alloc();
	std::vector< size_t > starts( places + 1 );
	for( const uint32_t k : place )
		++starts[ k + 1 ];
	std::partial_sum( starts.begin(), starts.end(), starts.begin() );
	std::vector< uint32_t > meet( corners.size() );
	{
		std::vector< size_t > next( starts.begin(), starts.end() - 1 );
		for( size_t i = 0; i < place.size(); ++i )
			meet[ next[ place[ i ] ]++ ] = uint32_t( i / 3 );
	}
	using D3 = std::array< double, 3 >;//Millimetres far from the middle leave the range of a float when they are multiplied.
	std::vector< D3 > faces( count );
	for( size_t t = 0; t < count; ++t )
	{
		const Point* p = &corners[ 3 * t ];
		double a[ 3 ], b[ 3 ];
		for( int c = 0; c < 3; ++c )
			a[ c ] = double( p[ 1 ].at[ c ] ) - p[ 0 ].at[ c ], b[ c ] = double( p[ 2 ].at[ c ] ) - p[ 0 ].at[ c ];
		faces[ t ] = { a[ 1 ] * b[ 2 ] - a[ 2 ] * b[ 1 ], a[ 2 ] * b[ 0 ] - a[ 0 ] * b[ 2 ], a[ 0 ] * b[ 1 ] - a[ 1 ] * b[ 0 ] };
	}
	const auto dot = []( const D3& a, const D3& b ) { return a[ 0 ] * b[ 0 ] + a[ 1 ] * b[ 1 ] + a[ 2 ] * b[ 2 ]; };
	for( size_t i = 0; i < corners.size(); ++i )
	{
		Point& p = corners[ i ];
		const D3& own = faces[ i / 3 ];
		D3 sum = own;
		const size_t from = starts[ place[ i ] ], to = std::min( starts[ place[ i ] + 1 ], from + 64 );
		for( size_t k = from; k < to; ++k )
			if( const uint32_t t = meet[ k ]; t != i / 3 )
				if( const double d = dot( own, faces[ t ] ); d > 0.0 && d * d > 0.587 * dot( own, own ) * dot( faces[ t ], faces[ t ] ) )
					for( int c = 0; c < 3; ++c )
						sum[ c ] += faces[ t ][ c ];
		const double length = std::sqrt( dot( sum, sum ) );
		for( int c = 0; c < 3; ++c )
			p.normal[ c ] = length > 0.0 ? float( sum[ c ] / length ) : c == 1 ? 1.0f : 0.0f;
	}
	Glb out;
	const std::string part = Primitive( out, corners, false, false, false, 0 );
	return out.Finish( ",\"scene\":0,\"scenes\":[{\"nodes\":[0]}],\"nodes\":[{\"mesh\":0}],\"meshes\":[{\"primitives\":[" + part + "]}],\"materials\":[{\"pbrMetallicRoughness\":{\"baseColorFactor\":[0.8,0.8,0.8,1],\"metallicFactor\":0,\"roughnessFactor\":0.4}}]" );
}

std::vector< char > FromDrawing( const Drawing& drawing, float* core, std::string& error )
{
	float straight = 0.0f;
	std::vector< Solid > solids = error.empty() ? Thick( drawing, straight, error ) : std::vector< Solid >();
	if( !error.empty() )
		return {};
	if( core )
		*core = straight;
	Glb out;
	std::string nodes, meshes, materials, list;
	std::map< std::string, int > known;
	int count = 0;
	for( Solid& solid : solids )
	{
		const Flat& f = *solid.from;
		const auto number = [ & ]( const std::string& name, const float* colour ) {
			const std::string material = "{\"name\":" + Quoted( name.data(), name.size() ) + ",\"pbrMetallicRoughness\":{\"baseColorFactor\":[" + Number( Light( colour[ 0 ] ) ) + "," + Number( Light( colour[ 1 ] ) ) + "," + Number( Light( colour[ 2 ] ) ) + ",1],\"metallicFactor\":0,\"roughnessFactor\":0.35}}";
			const auto place = known.emplace( material, int( known.size() ) );
			if( place.second )
				materials += ( materials.empty() ? "" : "," ) + material;
			return place.first->second;
		};
		std::vector< Point > corners( solid.corners.size() );
		for( size_t i = 0; i < corners.size(); ++i )
		{
			std::memset( &corners[ i ], 0, sizeof( Point ) );
			for( int c = 0; c < 3; ++c )
				corners[ i ].at[ c ] = solid.corners[ i ].at[ c ] + 0.0f, corners[ i ].normal[ c ] = solid.corners[ i ].normal[ c ] + 0.0f;
			corners[ i ].uv[ 0 ] = solid.corners[ i ].uv[ 0 ], corners[ i ].uv[ 1 ] = solid.corners[ i ].uv[ 1 ];
		}
		const std::string comma = count ? "," : "";
		//Words have to be read in front of anything: a bright face, dark sides and a dark edge.
		std::string pieces;
		if( drawing.letter > 0.0 )
		{
			std::vector< Point > face, side;
			for( size_t i = 0; i + 2 < corners.size(); i += 3 )
			{
				const auto flat = [ & ]( size_t k ) { return std::fabs( corners[ k ].normal[ 2 ] ) > 0.9999f; };
				auto& to = flat( i ) && flat( i + 1 ) && flat( i + 2 ) ? face : side;
				to.insert( to.end(), corners.begin() + i, corners.begin() + i + 3 );
			}
			static const float dark[ 3 ] = { 0.16f, 0.16f, 0.17f };
			pieces = Primitive( out, side, true, false, false, number( "edge", dark ) );
			if( !face.empty() )
				pieces = Primitive( out, face, true, false, false, number( f.name, f.colour ) ) + "," + pieces;
		}
		else
			pieces = Primitive( out, corners, true, false, false, number( f.name, f.colour ) );
		meshes += comma + "{\"primitives\":[" + pieces + "]}";
		nodes += comma + "{\"mesh\":" + std::to_string( count ) + "}";
		list += comma + std::to_string( count++ );
	}
	return out.Finish( ",\"scene\":0,\"scenes\":[{\"nodes\":[" + list + "]}],\"nodes\":[" + nodes + "],\"meshes\":[" + meshes + "],\"materials\":[" + materials + "]" );
}

/// A cgltf structure that lives as long as `held` does.
template< class T >
T* Keep( std::deque< std::vector< char > >& held )
{
	held.emplace_back( sizeof( T ) );
	return reinterpret_cast< T* >( held.back().data() );
}

bool UnpackDraco( cgltf_primitive& p, Unpacked& held, size_t& corners )
{
	const cgltf_draco_mesh_compression& packed = p.draco_mesh_compression;
	const uint8_t* bytes = packed.buffer_view ? cgltf_buffer_view_data( packed.buffer_view ) : nullptr;
	if( !bytes )
		return false;
	draco::DecoderBuffer in;
	in.Init( reinterpret_cast< const char* >( bytes ), packed.buffer_view->size );
	draco::Decoder decoder;
	auto got = decoder.DecodeMeshFromBuffer( &in );
	if( !got.ok() )
		return false;
	const std::unique_ptr< draco::Mesh > mesh = std::move( got ).value();
	const size_t points = mesh->num_points(), faces = mesh->num_faces();
	if( points == 0 || faces == 0 )
		return false;
	corners += std::max( points, faces * 3 );
	if( corners > kMostCorners )
		return false;
	const auto give = [ & ]( std::vector< char > values, size_t count, size_t stride, cgltf_component_type component, cgltf_type type ) {
		held.bytes.push_back( std::move( values ) );
		cgltf_buffer_view* view = Keep< cgltf_buffer_view >( held.views );
		view->data = held.bytes.back().data();
		view->size = held.bytes.back().size();
		cgltf_accessor* a = Keep< cgltf_accessor >( held.accessors );
		a->component_type = component;
		a->type = type;
		a->count = count;
		a->stride = stride;
		a->buffer_view = view;
		return a;
	};
	for( size_t i = 0; i < p.attributes_count; ++i )
	{
		cgltf_attribute& a = p.attributes[ i ];
		const draco::PointAttribute* from = nullptr;
		bool named = false;
		for( size_t k = 0; k < packed.attributes_count && !from; ++k )
			if( a.name && packed.attributes[ k ].name && std::strcmp( a.name, packed.attributes[ k ].name ) == 0 )//The number in there is the id plus one: see cgltf.h.
				from = mesh->GetAttributeByUniqueId( uint32_t( reinterpret_cast< size_t >( packed.attributes[ k ].data ) - 1 ) ), named = true;
		if( !from && named )
			return false;
		if( !from )//It lies beside the packed ones.
		{
			if( a.data->count < points )
				return false;
			continue;
		}
		const int wide = int( cgltf_num_components( a.data->type ) );
		if( wide < 1 || wide > 4 )
			continue;
		const bool whole = a.type == cgltf_attribute_type_joints;
		std::vector< char > values( points * wide * 4 );
		const double least = !a.data->normalized || from->normalized() ? 1.0 : from->data_type() == draco::DT_UINT8 ? 1.0 / 255.0 : from->data_type() == draco::DT_UINT16 ? 1.0 / 65535.0 : from->data_type() == draco::DT_INT8 ? 1.0 / 127.0 : from->data_type() == draco::DT_INT16 ? 1.0 / 32767.0 : 1.0;
		for( size_t k = 0; k < points; ++k )
		{
			const draco::AttributeValueIndex at = from->mapped_index( draco::PointIndex( uint32_t( k ) ) );
			if( at.value() >= from->size() )
				return false;
			char* to = &values[ k * wide * 4 ];
			if( whole )
			{
				uint32_t v[ 4 ] = {};
				if( !from->ConvertValue< uint32_t >( at, int8_t( wide ), v ) )
					return false;
				std::memcpy( to, v, size_t( wide ) * 4 );
				continue;
			}
			float v[ 4 ] = {};
			if( !from->ConvertValue< float >( at, int8_t( wide ), v ) )
				return false;
			for( int c = 0; c < wide; ++c )
				v[ c ] = float( v[ c ] * least );
			if( a.type == cgltf_attribute_type_color && wide == 4 && from->num_components() < 4 )
				v[ 3 ] = 1.0f;//Nothing said about it: it is there.
			std::memcpy( to, v, size_t( wide ) * 4 );
		}
		a.data = give( std::move( values ), points, size_t( wide ) * 4, whole ? cgltf_component_type_r_32u : cgltf_component_type_r_32f, a.data->type );
	}
	std::vector< char > indices( faces * 12 );
	for( size_t f = 0; f < faces; ++f )
	{
		const draco::Mesh::Face& face = mesh->face( draco::FaceIndex( uint32_t( f ) ) );
		const uint32_t three[ 3 ] = { face[ 0 ].value(), face[ 1 ].value(), face[ 2 ].value() };
		std::memcpy( &indices[ 12 * f ], three, 12 );
	}
	p.indices = give( std::move( indices ), faces * 3, 4, cgltf_component_type_r_32u, cgltf_type_scalar );
	p.type = cgltf_primitive_type_triangles;
	return true;
}

bool UnpackMeshopt( cgltf_data* data, cgltf_buffer_view& view )
{
	const cgltf_meshopt_compression& m = view.meshopt_compression;
	if( !m.buffer || !m.buffer->data || m.stride == 0 || m.count > ( size_t( 2 ) << 30 ) / m.stride || m.offset > m.buffer->size || m.size > m.buffer->size - m.offset )
		return false;
	const unsigned char* from = static_cast< const unsigned char* >( m.buffer->data ) + m.offset;
	void* to = std::malloc( std::max< size_t >( 1, m.count * m.stride ) );//cgltf_free() lets go of it.
	if( !to )
		return false;
	view.data = to;
	const int bad = m.mode == cgltf_meshopt_compression_mode_attributes ? meshopt_decodeVertexBuffer( to, m.count, m.stride, from, m.size )
		: m.mode == cgltf_meshopt_compression_mode_triangles ? meshopt_decodeIndexBuffer( to, m.count, m.stride, from, m.size )
		: m.mode == cgltf_meshopt_compression_mode_indices ? meshopt_decodeIndexSequence( to, m.count, m.stride, from, m.size ) : 1;
	if( bad )
		return false;
	switch( m.filter )
	{
	case cgltf_meshopt_compression_filter_octahedral: meshopt_decodeFilterOct( to, m.count, m.stride ); break;
	case cgltf_meshopt_compression_filter_quaternion: meshopt_decodeFilterQuat( to, m.count, m.stride ); break;
	case cgltf_meshopt_compression_filter_exponential: meshopt_decodeFilterExp( to, m.count, m.stride ); break;
	case cgltf_meshopt_compression_filter_color: meshopt_decodeFilterColor( to, m.count, m.stride ); break;
	default: break;
	}
	view.has_meshopt_compression = false;
	return true;
}
}// namespace

std::vector< fs::path > Homes( const fs::path& model )
{
	const fs::path folder = model.parent_path();
	std::vector< fs::path > all = { folder, folder / ( Wide( model.stem() ) + L".fbm" ) };
	for( const wchar_t* name : { L"textures", L"tex", L"maps", L"images" } )
		all.push_back( folder / name ), all.push_back( folder.parent_path() / name );
	return all;
}

std::vector< char > AsGlb( const std::string& path, std::vector< char > bytes, std::string& error, float* core )
{
	if( IsMade( path ) )
		return FromDrawing( Made( path, error ), core, error );
	if( bytes.size() < 4 || std::memcmp( bytes.data(), "glTF", 4 ) == 0 || IsInside( path ) )
		return bytes;
	const std::string kind = Lower( PathOf( path ).extension().u8string() );
	try
	{
		if( kind == ".fbx" || kind == ".obj" )
			return FromFbxOrObj( path, bytes, kind == ".obj", error );
		if( kind == ".stl" )
			return FromStl( bytes, error );
		if( kind == ".svg" )
			return FromDrawing( ReadSvg( std::string( bytes.begin(), bytes.end() ), error ), core, error );
	}
	catch( const std::exception& )//No room for it.
	{
		error = "is too large";
		return {};
	}
	return bytes;
}

bool Unpack( cgltf_data* data, Unpacked& held )
{
	for( size_t i = 0; i < data->buffer_views_count; ++i )
		if( data->buffer_views[ i ].has_meshopt_compression && !UnpackMeshopt( data, data->buffer_views[ i ] ) )
			return false;
	size_t corners = 0;
	for( size_t i = 0; i < data->meshes_count; ++i )
		for( size_t k = 0; k < data->meshes[ i ].primitives_count; ++k )
			if( data->meshes[ i ].primitives[ k ].has_draco_mesh_compression && !UnpackDraco( data->meshes[ i ].primitives[ k ], held, corners ) )
				return false;
	return true;
}

void ReadBeside( cgltf_options& options, const std::string& model )
{
	options.file.user_data = const_cast< std::string* >( &model );
	options.file.read = []( const cgltf_memory_options*, const cgltf_file_options* file, const char* path, cgltf_size* size, void** data ) {
		//cgltf has put the folder of the model in front. What follows may only lead further down.
		const std::string& home = *static_cast< const std::string* >( file->user_data );
		const size_t folder = std::min( home.find_last_of( "/\\" ) + 1, std::strlen( path ) );
		for( const fs::path& part : PathOf( path + folder ) )
			if( part == L".." || part.has_root_path() )
				return cgltf_result_file_not_found;
		if( FileSize( path ) == 0 || FileSize( path ) > ( size_t( 4 ) << 30 ) )
			return cgltf_result_file_not_found;
		const std::vector< char > bytes = ReadFileBytes( path );
		if( bytes.empty() )
			return cgltf_result_file_not_found;
		if( bytes.size() < *size )
			return cgltf_result_data_too_short;
		*data = std::malloc( bytes.size() );
		if( !*data )
			return cgltf_result_out_of_memory;
		std::memcpy( *data, bytes.data(), bytes.size() );
		*size = bytes.size();
		return cgltf_result_success;
	};
}

std::vector< char > PictureOf( const std::string& model, const std::string& name )
{
	if( name.compare( 0, 5, "data:" ) != 0 )
	{
		std::string plain = name;
		plain.resize( cgltf_decode_uri( &plain[ 0 ] ) );
		return Beside( model, plain );
	}
	const size_t comma = name.find( ";base64," );
	if( comma == std::string::npos )
		return {};
	const size_t from = comma + 8, end = name.find_last_not_of( '=' ) + 1;
	if( end <= from )
		return {};
	const size_t size = ( end - from ) * 3 / 4;
	void* bytes = nullptr;
	const cgltf_options plain = {};
	if( cgltf_load_buffer_base64( &plain, size, name.c_str() + from, &bytes ) != cgltf_result_success )
		return {};
	const std::unique_ptr< void, void ( * )( void* ) > held( bytes, std::free );
	return std::vector< char >( static_cast< char* >( bytes ), static_cast< char* >( bytes ) + size );
}
