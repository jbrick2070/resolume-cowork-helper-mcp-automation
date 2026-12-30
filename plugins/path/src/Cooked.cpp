#include "Cooked.h"
#include "Blocks.h"
#include "Foreign.h"
#include <cstdlib>
#include <cstring>
#include <cwctype>
#include <filesystem>
#include <fstream>
#include <type_traits>
namespace fs = std::filesystem;

namespace
{
const char kKind[ 8 ] = { 'P', 'a', 't', 'h', 'M', 'd', 'l', 'D' };///< Count it up when Model or its making changes.
const uintmax_t kMostKept = uintmax_t( 3 ) << 30;                   ///< Bytes in the folder. The oldest go first.

/// One list of fields for both directions, so that writing and reading cannot drift apart.
struct Writer
{
	std::ofstream file;
	void Raw( const void* p, size_t n ) { file.write( static_cast< const char* >( p ), std::streamsize( n ) ); }
	bool Good() const { return bool( file ); }
	size_t Count( size_t n )
	{
		const uint64_t all = n;
		Raw( &all, 8 );
		return n;
	}
};
struct Taker
{
	const char* at;
	size_t left;
	bool good = true;
	void Raw( void* p, size_t n )
	{
		if( !good || n > left )
		{
			good = false;
			return;
		}
		std::memcpy( p, at, n );
		at += n;
		left -= n;
	}
	bool Good() const { return good; }
	size_t Count( size_t )
	{
		uint64_t n = 0;
		Raw( &n, 8 );
		if( n > left )//Every item has at least one byte: a damaged file cannot ask for more memory than it is long.
			good = false;
		return good ? size_t( n ) : 0;
	}
};

template< class A, class T > void Go( A& a, T& v );
template< class A, class T > void Go( A& a, std::vector< T >& v )
{
	const size_t n = a.Count( v.size() );
	if constexpr( std::is_same_v< A, Taker > )
	{
		//Things with lists of their own are few and large: a damaged number must not ask for gigabytes of them.
		if( n > ( std::is_trivially_copyable_v< T > ? a.left / sizeof( T ) : std::min( a.left / 8, size_t( 1 ) << 16 ) ) )
			a.good = false;
		if( !a.good )
			return;
		v.resize( n );
	}
	if constexpr( std::is_trivially_copyable_v< T > )
	{
		if( n )
			a.Raw( v.data(), n * sizeof( T ) );
	}
	else
		for( T& one : v )
			Go( a, one );
}
template< class A > void Go( A& a, std::string& v )
{
	std::vector< char > text( v.begin(), v.end() );
	Go( a, text );
	v.assign( text.begin(), text.end() );
}
template< class A > void Go( A& a, Model::Texture& t )
{
	Go( a, t.width );
	Go( a, t.height );
	Go( a, t.colour );
	Go( a, t.edge );
	Go( a, t.packing );
	Go( a, t.levels );
}
template< class A > void Go( A& a, Model::Track& t )
{
	Go( a, t.node );
	Go( a, t.what );
	Go( a, t.form );
	Go( a, t.times );
	Go( a, t.values );
}
template< class A > void Go( A& a, Model::Dance& d )
{
	Go( a, d.name );
	Go( a, d.seconds );
	Go( a, d.tracks );
}
template< class A > void Go( A& a, Model& m )
{
	Go( a, m.vertices );
	Go( a, m.skins );
	Go( a, m.strings );
	Go( a, m.indices );
	Go( a, m.batches );
	Go( a, m.textures );
	Go( a, m.nodes );
	Go( a, m.dances );
	Go( a, m.joints );
	Go( a, m.fit );
	Go( a, m.axis );
	Go( a, m.dots );
	Go( a, m.dotCount );
	Go( a, m.closed );
	Go( a, m.core );
	Go( a, m.warning );
}
template< class A, class T > void Go( A& a, T& v )
{
	static_assert( std::is_trivially_copyable_v< T >, "write a list of its fields" );
	a.Raw( &v, sizeof( v ) );
}

fs::path Folder()
{
#ifdef _WIN32
	wchar_t place[ MAX_PATH ] = L"";
	const DWORD n = GetEnvironmentVariableW( L"LOCALAPPDATA", place, MAX_PATH );
	return n == 0 || n >= MAX_PATH ? fs::path() : fs::path( place ) / L"3Dster" / L"ready";
#else
	const char* const home = std::getenv( "HOME" );
	return home && home[ 0 ] == '/' ? fs::path( home ) / "Library" / "Caches" / "3Dster" / "ready" : fs::path();
#endif
}

/// Makes room for new ones. Only our own files are touched.
void Sweep( const fs::path& folder )
{
	std::error_code ignored;
	std::vector< std::pair< fs::file_time_type, fs::path > > all;
	uintmax_t bytes = 0;
	for( const auto& entry : Entries( folder ) )
		if( entry.path().extension() == L".ready" )
		{
			all.push_back( { entry.last_write_time( ignored ), entry.path() } );
			bytes += entry.file_size( ignored );
		}
		//Half a file, from a program that ended while it was writing. Nobody writes for an hour.
		else if( entry.path().extension() == L".part" && entry.last_write_time( ignored ) < fs::file_time_type::clock::now() - std::chrono::hours( 1 ) && !ignored )
			fs::remove( entry.path(), ignored );
	std::sort( all.begin(), all.end() );
	for( const auto& old : all )
	{
		if( bytes <= kMostKept )
			break;
		bytes -= std::min( bytes, fs::file_size( old.second, ignored ) );
		fs::remove( old.second, ignored );
	}
}

/// The graphics card can only show what the pictures say they are.
bool Sound( const Model& m )
{
	const int corners = int( m.vertices.size() ), pictures = int( m.textures.size() );
	for( const Model::Batch& b : m.batches )
	{
		if( b.first < 0 || b.count < 0 || b.first > corners || b.count > corners - b.first )
			return false;
		for( const int i : { b.colourImage, b.metalImage, b.bumpImage, b.glowImage } )
			if( i < -1 || i >= pictures )
				return false;
	}
	for( const Model::Texture& t : m.textures )
	{
		if( t.width < 1 || t.height < 1 || t.width > 16384 || t.height > 16384 || t.packing < Packing::None || t.packing > Packing::Pair || t.levels.empty() || t.levels.size() > 15 )
			return false;
		for( size_t l = 0; l < t.levels.size(); ++l )
			if( t.levels[ l ].size() != PackedSize( std::max( 1, t.width >> l ), std::max( 1, t.height >> l ), t.packing ) )
				return false;
	}
	for( const uint32_t s : m.strings )
		if( s >= uint32_t( corners ) )
			return false;
	const size_t triCorners = m.batches.empty() ? 0 : size_t( m.batches.back().first + m.batches.back().count );
	if( !m.indices.empty() && m.indices.size() != triCorners )
		return false;
	for( const uint32_t idx : m.indices )
		if( idx >= uint32_t( corners ) )
			return false;
	if( m.strings.size() % 2 || m.skins.size() != ( m.dances.empty() ? 0 : m.vertices.size() ) )
		return false;
	for( const Model::Skin& s : m.skins )
		for( const uint16_t j : s.joint )
			if( j >= std::max< size_t >( m.joints.size(), 1 ) )
				return false;
	const int nodes = int( m.nodes.size() );
	for( const Model::Node& n : m.nodes )
		if( n.parent < -1 || n.parent >= nodes )
			return false;
	for( const Model::Joint& j : m.joints )
		if( j.node < 0 || j.node >= nodes )
			return false;
	for( const Model::Dance& d : m.dances )
	{
		if( !( d.seconds > 0.0f ) || !std::isfinite( d.seconds ) )
			return false;
		for( const Model::Track& t : d.tracks )
			if( t.node < 0 || t.node >= nodes || t.times.empty() || t.what < 0 || t.what > 2 || t.form < 0 || t.form > 2 || t.values.size() < t.times.size() * ( t.what == 1 ? 4 : 3 ) * ( t.form == 2 ? 3 : 1 ) )
				return false;
		for( const Model::Track& t : d.tracks )//As ReadDances() judges them.
		{
			for( size_t i = 0; i < t.times.size(); ++i )
				if( !std::isfinite( t.times[ i ] ) || ( i > 0 && t.times[ i ] < t.times[ i - 1 ] ) )
					return false;
			for( const float v : t.values )
				if( !std::isfinite( v ) )
					return false;
		}
	}
	return !m.vertices.empty() && m.dots >= 0 && m.dotCount >= 0 && m.dots <= corners && m.dotCount <= corners - m.dots;
}
}// namespace

std::wstring Lowered( std::wstring text )
{
	for( wchar_t& c : text )
		c = wchar_t( towlower( c ) );
	return text;
}

/// What lies beside a model that keeps its colours, its pictures or its shape in files of their own: another one, another mark.
std::string Company( const fs::path& model )
{
	const std::wstring kind = Wide( model.extension() );
	if( _wcsicmp( kind.c_str(), L".obj" ) != 0 && _wcsicmp( kind.c_str(), L".fbx" ) != 0 && _wcsicmp( kind.c_str(), L".gltf" ) != 0 )
		return {};
	uint64_t all = 0;
	std::error_code failed;
	for( const fs::path& place : Homes( model ) )
	{
		int seen = 0;
		for( fs::directory_iterator i( place, failed ), end; !failed && i != end && ++seen < 2000; i.increment( failed ) )
		{
			std::error_code none;//The order they come in does not count, and what no model can use does not either.
			const std::wstring kind = Lowered( Wide( i->path().extension() ) ) + L".";
			if( kind.size() > 1 && std::wcsstr( L".mtl.bin.png.jpg.jpeg.tga.bmp.tif.tiff.webp.psd.gif.dds.ktx2.", kind.c_str() ) && i->is_regular_file( none ) )
				all += std::hash< std::wstring >()( Wide( i->path().filename() ) + L"|" + std::to_wstring( i->file_size( none ) ) + L"|" + std::to_wstring( static_cast< long long >( i->last_write_time( none ).time_since_epoch().count() ) ) );
		}
	}
	return "|" + std::to_string( all );
}

std::shared_ptr< Model > LoadCooked( const std::string& name )
{
	const std::string path = FileOf( name );
	std::error_code failed;
	const fs::path from = PathOf( path ), folder = path.empty() ? fs::path() : Folder();
	const size_t size = folder.empty() ? 0 : FileSize( path );
	fs::path ready;
	if( size > 0 && !failed )
	{
		uint64_t mark = 14695981039346656037ull;//FNV-1a over what makes this file this file.
		for( const char c : name + Stamp( name ) + Company( from ) + "|" + std::to_string( size ) + std::string( kKind, sizeof( kKind ) ) + std::to_string( sizeof( Model::Vertex ) ) )
			mark = ( mark ^ uint8_t( c ) ) * 1099511628211ull;
		wchar_t number[ 32 ];
		swprintf_s( number, L"-%016llx.ready", static_cast< unsigned long long >( mark ) );
		std::wstring stem = Wide( from.stem() ).substr( 0, 60 );
#ifdef _WIN32
		if( !stem.empty() && stem.back() >= 0xD800 && stem.back() <= 0xDBFF )//Half an emoji is no name: u8string() would throw.
			stem.pop_back();
#endif
		ready = folder / ( ( IsInside( path ) ? std::wstring( L"built in" ) : stem ) + number );
		const std::vector< char > bytes = ReadFileBytes( ready.u8string() );
		if( bytes.size() > sizeof( kKind ) && std::memcmp( bytes.data(), kKind, sizeof( kKind ) ) == 0 )
		{
			Taker in{ bytes.data() + sizeof( kKind ), bytes.size() - sizeof( kKind ) };
			auto model = std::make_shared< Model >();
			Go( in, *model );
			if( in.good && in.left == 0 && Sound( *model ) )
			{
				model->Stand();
				return model;
			}
		}
	}
	std::shared_ptr< Model > model = LoadModel( path, IsForCrowd( name ) );
	if( !model->error.empty() )
		return model;
	for( Model::Texture& t : model->textures )
	{
		if( t.packing != Packing::Pair )
			t.packing = t.colour && HasHoles( t.levels[ 0 ] ) ? Packing::Clear : Packing::Colour;
		for( size_t l = 0; l < t.levels.size(); ++l )
			t.levels[ l ] = Pack( t.levels[ l ], std::max( 1, t.width >> l ), std::max( 1, t.height >> l ), t.packing );
	}
	model->Stand();
	if( ready.empty() || !Sound( *model ) || model->warning.find( "missing" ) != std::string::npos )//Somebody may put it there.
		return model;
	//Written under another name first: whoever looks for it finds all of it or nothing.
	fs::create_directories( folder, failed );
	const fs::path half = folder / ( Wide( ready.stem() ) + L"-" + std::to_wstring( GetCurrentProcessId() ) + L"-" + std::to_wstring( GetCurrentThreadId() ) + L".part" );
	bool whole = false;
	{
		Writer out{ std::ofstream( half, std::ios::binary ) };
		out.Raw( kKind, sizeof( kKind ) );
		Go( out, *model );
		out.file.close();
		whole = out.Good();
	}
	if( whole )
		fs::rename( half, ready, failed );
	if( !whole || failed )
		fs::remove( half, failed );
	Sweep( folder );
	return model;
}
