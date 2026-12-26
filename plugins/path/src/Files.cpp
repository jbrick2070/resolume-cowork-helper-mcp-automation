#include "Files.h"
#include <algorithm>
#include <atomic>
#include <filesystem>
#include <fstream>
#include <thread>
#include <wincodec.h>
#include <wrl/client.h>
#define STB_IMAGE_IMPLEMENTATION
#define STB_IMAGE_STATIC
#define STBI_ONLY_PNG
#define STBI_ONLY_JPEG
#define STBI_ONLY_TGA
#define STBI_ONLY_PSD
#define STBI_NO_STDIO
#include "../third_party/stb_image.h"
namespace fs = std::filesystem;
#pragma comment( lib, "windowscodecs.lib" )
#pragma comment( lib, "ole32.lib" )

namespace
{
/// What Windows itself can read: WebP, TIFF, BMP and so on.
bool AskWindows( const unsigned char* data, size_t size, int most, Image& out )
{
	using Microsoft::WRL::ComPtr;
	const HRESULT started = CoInitializeEx( nullptr, COINIT_MULTITHREADED );
	bool good = false;
	{
		ComPtr< IWICImagingFactory > factory;
		ComPtr< IWICStream > stream;
		ComPtr< IWICBitmapDecoder > decoder;
		ComPtr< IWICBitmapFrameDecode > frame;
		ComPtr< IWICFormatConverter > plain;
		UINT w = 0, h = 0;
		if( SUCCEEDED( CoCreateInstance( CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS( &factory ) ) ) && SUCCEEDED( factory->CreateStream( &stream ) )
			&& SUCCEEDED( stream->InitializeFromMemory( const_cast< BYTE* >( data ), DWORD( size ) ) ) && SUCCEEDED( factory->CreateDecoderFromStream( stream.Get(), nullptr, WICDecodeMetadataCacheOnDemand, &decoder ) )
			&& SUCCEEDED( decoder->GetFrame( 0, &frame ) ) && SUCCEEDED( frame->GetSize( &w, &h ) ) && w > 0 && h > 0 && w <= UINT( 4 * most ) && h <= UINT( 4 * most ) && uint64_t( w ) * h * 4 < 0x7fffffff
			&& SUCCEEDED( factory->CreateFormatConverter( &plain ) ) && SUCCEEDED( plain->Initialize( frame.Get(), GUID_WICPixelFormat32bppRGBA, WICBitmapDitherTypeNone, nullptr, 0.0, WICBitmapPaletteTypeCustom ) ) )
		{
			out.pixels.resize( size_t( w ) * h * 4 );
			good = SUCCEEDED( plain->CopyPixels( nullptr, w * 4, UINT( out.pixels.size() ), out.pixels.data() ) );
			out.width = int( w ), out.height = int( h );
		}
	}
	if( SUCCEEDED( started ) )
		CoUninitialize();
	return good;
}
}// namespace

Image ReadImage( const unsigned char* data, size_t size, int most )
{
	Image out;
	int channels = 0;
	if( size < 0x7fffffff && stbi_info_from_memory( data, int( size ), &out.width, &out.height, &channels ) && out.width <= 4 * most && out.height <= 4 * most )
	{
		stbi_uc* pixels = stbi_load_from_memory( data, int( size ), &out.width, &out.height, &channels, 4 );
		if( !pixels )
		{
			out.error = "is damaged";
			return out;
		}
		out.pixels.assign( pixels, pixels + size_t( out.width ) * out.height * 4 );
		stbi_image_free( pixels );
	}
	else if( size >= 0x7fffffff || size == 0 || !AskWindows( data, size, most, out ) )
	{
		out = Image();
		out.error = "is in a format it cannot read (use PNG or JPEG), or is too large";
		return out;
	}
	while( out.width > most || out.height > most )
	{
		const int w = std::max( 1, out.width / 2 ), h = std::max( 1, out.height / 2 );
		const size_t row = size_t( out.width ) * 4;
		std::vector< unsigned char > half( size_t( w ) * h * 4 );
		for( int y = 0; y < h; ++y )
			for( int x = 0; x < w; ++x )
				for( int k = 0; k < 4; ++k )
				{
					const size_t at = 2 * y * row + size_t( 8 ) * x + k, right = out.width > 1 ? 4 : 0, below = out.height > 1 ? row : 0;
					half[ ( size_t( y ) * w + x ) * 4 + k ] = ( unsigned char )( ( out.pixels[ at ] + out.pixels[ at + right ] + out.pixels[ at + below ] + out.pixels[ at + below + right ] + 2 ) / 4 );
				}
		out.pixels.swap( half );
		out.width = w;
		out.height = h;
	}
	return out;
}

fs::path PathOf( const std::string& name )
{
	fs::path path;
	try
	{
		path = fs::u8path( name );
	}
	catch( const std::exception& )
	{
		std::wstring wide( name.size(), L'\0' );
		wide.resize( size_t( std::max( 0, MultiByteToWideChar( CP_ACP, 0, name.data(), int( name.size() ), wide.data(), int( wide.size() ) ) ) ) );
		path = wide;
	}
	if( path.native().size() > 240 && path.is_absolute() && path.native()[ 1 ] == L':' )//Windows wants to be asked like this for a very long one.
		path = L"\\\\?\\" + path.lexically_normal().make_preferred().native();
	return path;
}

namespace
{
struct Question
{
	fs::path file;
	std::wstring drive;
	HMODULE self = nullptr;
	std::atomic< bool > yes = false;
};
std::mutex silentLock;
std::map< std::wstring, bool > silent;///< Drives that did not answer in time. True while somebody asks them.

DWORD WINAPI Ask( void* p )
{
	HMODULE self = nullptr;
	{
		const std::unique_ptr< std::shared_ptr< Question > > held( static_cast< std::shared_ptr< Question >* >( p ) );
		Question& q = **held;
		self = q.self;
		std::error_code failed;
		q.yes = fs::is_regular_file( q.file, failed );
		std::lock_guard< std::mutex > hold( silentLock );
		if( q.yes )
			silent.erase( q.drive );
		else if( const auto known = silent.find( q.drive ); known != silent.end() )
			known->second = false;
	}
	if( self )
		FreeLibraryAndExitThread( self, 0 );
	return 0;
}
}// namespace

bool IsThere( const fs::path& file )
{
	std::error_code failed;
	const std::wstring drive = file.root_name().wstring();
	const bool remote = drive.size() > 2 && drive != L"\\\\?" ? true : drive.size() == 2 && GetDriveTypeW( ( drive + L"\\" ).c_str() ) == DRIVE_REMOTE;
	if( !remote )
		return fs::is_regular_file( file, failed );
	bool wait = true;
	{
		std::lock_guard< std::mutex > hold( silentLock );
		const auto known = silent.find( drive );
		if( known != silent.end() && known->second )
			return false;
		if( known != silent.end() )
			wait = false, known->second = true;
	}
	const auto question = std::make_shared< Question >();
	question->file = file, question->drive = drive;
	GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast< LPCWSTR >( &Ask ), &question->self );
	auto* const held = new std::shared_ptr< Question >( question );
	const HANDLE thread = CreateThread( nullptr, 0, &Ask, held, 0, nullptr );
	if( !thread )
	{
		delete held;
		if( question->self )
			FreeLibrary( question->self );
		return false;
	}
	const bool answered = WaitForSingleObject( thread, wait ? 1000 : 0 ) == WAIT_OBJECT_0;
	CloseHandle( thread );
	if( !answered && wait )
	{
		std::lock_guard< std::mutex > hold( silentLock );
		silent[ drive ] = true;
	}
	return answered && question->yes;
}

namespace
{
const char kInside[] = "inside:";

HMODULE Self()
{
	HMODULE self = nullptr;
	GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, reinterpret_cast< LPCWSTR >( &FindFile ), &self );
	return self;
}
fs::path SelfPath()
{
	wchar_t file[ 1024 ] = L"";
	GetModuleFileNameW( Self(), file, 1024 );
	return file;
}

/// The bytes of a file inside, where the system has mapped them. Nothing is read before somebody looks at them.
std::pair< const char*, size_t > Inside( const std::string& path )
{
	const std::wstring name = PathOf( path.substr( sizeof( kInside ) - 1 ) ).wstring();
	static const HMODULE homes[] = { Self(), LoadLibraryExW( ( SelfPath().parent_path() / L"3Dster.dll" ).c_str(), nullptr, LOAD_LIBRARY_AS_DATAFILE | LOAD_LIBRARY_AS_IMAGE_RESOURCE ) };
	for( const HMODULE home : homes )
		if( home )
			if( const HRSRC found = FindResourceW( home, name.c_str(), L"GLB" ) )
				if( const HGLOBAL held = LoadResource( home, found ) )
					return { static_cast< const char* >( LockResource( held ) ), SizeofResource( home, found ) };
	return { nullptr, 0 };
}
}// namespace

bool IsInside( const std::string& path )
{
	return path.compare( 0, sizeof( kInside ) - 1, kInside ) == 0;
}

size_t FileSize( const std::string& path )
{
	if( IsInside( path ) )
		return Inside( path ).second;
	std::error_code failed;
	const uintmax_t size = fs::file_size( PathOf( path ), failed );
	return failed ? 0 : size_t( size );
}

std::vector< char > ReadFileBytes( const std::string& path )
{
	if( IsInside( path ) )
	{
		const auto [ at, size ] = Inside( path );
		return std::vector< char >( at, at + size );
	}
	std::ifstream file( PathOf( path ), std::ios::binary | std::ios::ate );
	const std::streamoff size = file ? std::streamoff( file.tellg() ) : 0;
	std::vector< char > bytes( size > 0 ? size_t( size ) : 0 );
	file.seekg( 0 );
	if( !bytes.empty() && !file.read( bytes.data(), size ) )
		bytes.clear();
	return bytes;
}

std::shared_ptr< Image > LoadImageFile( const std::string& path )
{
	const std::vector< char > bytes = ReadFileBytes( path );
	return std::make_shared< Image >( ReadImage( reinterpret_cast< const unsigned char* >( bytes.data() ), bytes.size() ) );
}

std::string FindFile( const std::string& path, const wchar_t* folder, const wchar_t* extension )
{
	std::error_code ignored;
	const fs::path given = PathOf( path );
	if( given.has_parent_path() && IsThere( given ) )
		return path;
	const fs::path beside = SelfPath().parent_path() / folder;
	if( !path.empty() )
	{
		if( fs::is_regular_file( beside / given.filename(), ignored ) )
			return ( beside / given.filename() ).u8string();
		const std::string inside = kInside + given.stem().u8string();
		return FileSize( inside ) ? inside : "";
	}
	std::vector< fs::path > all;
	for( const auto& entry : Entries( beside ) )
		if( _wcsicmp( entry.path().extension().c_str(), extension ) == 0 )
			all.push_back( entry.path() );
	std::sort( all.begin(), all.end() );
	return all.empty() ? "" : all[ 0 ].u8string();
}

std::vector< fs::directory_entry > Entries( const fs::path& folder )
{
	std::vector< fs::directory_entry > all;
	std::error_code failed;
	for( fs::directory_iterator i( folder, failed ), end; !failed && i != end; i.increment( failed ) )
		all.push_back( *i );
	return all;
}

namespace
{
const std::string kCrowd = "crowd:";
}
std::string ForCrowd( const std::string& path )
{
	return kCrowd + path;
}
bool IsForCrowd( const std::string& name )
{
	return name.compare( 0, kCrowd.size(), kCrowd ) == 0;
}
std::string FileOf( const std::string& name )
{
	return IsForCrowd( name ) ? name.substr( kCrowd.size() ) : name;
}

std::string Stamp( const std::string& name )
{
	std::error_code ignored;
	const std::string path = FileOf( name );
	if( IsInside( path ) )//The size will do: another one comes with another plugin.
		return "|" + std::to_string( FileSize( path ) );
	const fs::path file = PathOf( path );
	return "|" + std::to_string( path.empty() || !IsThere( file ) ? 0 : fs::last_write_time( file, ignored ).time_since_epoch().count() );
}

thread_local bool inNoHurry = false;

void Share( size_t count, const std::function< void( size_t, size_t ) >& work )
{
	const size_t hands = inNoHurry || count < 2000 ? 1 : std::min< size_t >( 6, std::max( 1u, std::thread::hardware_concurrency() / 2 ) );
	std::vector< std::thread > others;
	size_t from = 0;
	for( size_t i = 1; i < hands; ++i, from += count / hands )
		try
		{
			others.emplace_back( [ & ]( size_t a, size_t b ) {
				SetThreadPriority( GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL );
				work( a, b );
			}, from, from + count / hands );
		}
		catch( const std::system_error& )//No more threads: this one does the rest.
		{
			break;
		}
	work( from, count );
	for( std::thread& other : others )
		other.join();
}
