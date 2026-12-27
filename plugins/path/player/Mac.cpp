// PathTest: the tests of Path Player on the Mac, from the command line. It has no window, no sound and no MIDI.
//   PathTest --shot "3Dster Model=2 Shader=1" --out picture.png --frames 420 --size 960x540 --drive 0.7
#include "Tools.h"
#include "Ui.h"
#include <CoreGraphics/CoreGraphics.h>
#include <ImageIO/ImageIO.h>
#include <cstdlib>
#include <mach-o/dyld.h>

bool SavePng( const std::wstring& file, int width, int height, const std::vector< unsigned char >& rgba )
{
	std::vector< unsigned char > rows( size_t( width ) * height * 4 );
	for( int y = 0; y < height; ++y )
		std::copy_n( rgba.begin() + size_t( height - 1 - y ) * width * 4, size_t( width ) * 4, rows.begin() + size_t( y ) * width * 4 );
	const std::string name = std::filesystem::path( file ).string();
	const CGColorSpaceRef space = CGColorSpaceCreateWithName( kCGColorSpaceSRGB );
	const CGDataProviderRef from = CGDataProviderCreateWithData( nullptr, rows.data(), rows.size(), nullptr );
	const CGImageRef image = CGImageCreate( size_t( width ), size_t( height ), 8, 32, size_t( width ) * 4, space, CGBitmapInfo( kCGImageAlphaNoneSkipLast ), from, nullptr, false, kCGRenderingIntentDefault );
	const CFURLRef url = CFURLCreateFromFileSystemRepresentation( nullptr, reinterpret_cast< const UInt8* >( name.data() ), CFIndex( name.size() ), false );
	const CGImageDestinationRef to = url ? CGImageDestinationCreateWithURL( url, CFSTR( "public.png" ), 1, nullptr ) : nullptr;
	bool good = false;
	if( to && image )
	{
		CGImageDestinationAddImage( to, image, nullptr );
		good = CGImageDestinationFinalize( to );
	}
	if( to )
		CFRelease( to );
	if( url )
		CFRelease( url );
	CGImageRelease( image );
	CGDataProviderRelease( from );
	CGColorSpaceRelease( space );
	return good;
}

static std::wstring Wide( const std::string& text )
{
	return std::filesystem::path( text ).wstring();
}

int main( int count, char** words )
{
	std::string job, look, out = "shot.png", plugins, looks, swap, press, moves, song;
	int frames = 240, width = 1920, height = 1080;
	float drive = 0.0f, from = 0.0f;
	for( int i = 1; i < count; ++i )
	{
		const std::string word = words[ i ], next = i + 1 < count ? words[ i + 1 ] : "";
		if( word == "--describe" || word == "--test" || word == "--compare" )
			job = word;
		else if( word == "--shot" || word == "--pace" || word == "--flash" || word == "--again" || word == "--film" )
			job = word, look = next, ++i;
		else if( word == "--out" )
			out = next, ++i;
		else if( word == "--swap" )
			swap = next, ++i;
		else if( word == "--song" )
			song = next, ++i;
		else if( word == "--press" )
			press = next, ++i;
		else if( word == "--move" )
			moves = next, ++i;
		else if( word == "--plugins" )
			plugins = next, ++i;
		else if( word == "--looks" )
			looks = next, ++i;
		else if( word == "--frames" )
			frames = std::max( 2, std::atoi( next.c_str() ) ), ++i;
		else if( word == "--drive" )
			drive = float( std::atof( next.c_str() ) ), ++i;
		else if( word == "--from" )
			from = float( std::atof( next.c_str() ) ), ++i;
		else if( word == "--size" )
			std::sscanf( next.c_str(), "%dx%d", &width, &height ), ++i;
	}
	width = std::min( std::max( width, 16 ), 7680 );
	height = std::min( std::max( height, 16 ), 4320 );
	if( job.empty() )
	{
		std::fprintf( stderr, "PathTest --shot LOOK | --pace LOOK | --flash LOOK | --again LOOK | --film LOOK | --describe | --test | --compare\n" );
		return 1;
	}

	char exe[ 4096 ] = "";
	uint32_t room = sizeof( exe );
	_NSGetExecutablePath( exe, &room );
	const std::filesystem::path home = std::filesystem::path( exe ).parent_path();
	if( looks.empty() )
		looks = ( home / "looks.txt" ).string();

	//The version Resolume gives its plugins.
	const CGLPixelFormatAttribute wish[] = { kCGLPFAOpenGLProfile, CGLPixelFormatAttribute( kCGLOGLPVersion_GL4_Core ), kCGLPFAAccelerated, kCGLPFAColorSize, CGLPixelFormatAttribute( 24 ), CGLPixelFormatAttribute( 0 ) };
	CGLPixelFormatObj format = nullptr;
	GLint found = 0;
	CGLContextObj context = nullptr;
	if( CGLChoosePixelFormat( wish, &format, &found ) != kCGLNoError || !format || CGLCreateContext( format, nullptr, &context ) != kCGLNoError || CGLSetCurrentContext( context ) != kCGLNoError )
	{
		std::fprintf( stderr, "no OpenGL 4.1 context\n" );
		return 1;
	}
	//Tests need the first frame, as with Window::CompileAtOnce.
	if( job != "--describe" && job != "--pace" && job != "--again" && !std::getenv( "PATH_THREADS" ) )
		setenv( "PATH_AT_ONCE", "1", 1 );
	Library library;
	library.LoadFolder( plugins.empty() ? home.wstring() : Wide( plugins ) );
	for( const std::string& error : library.errors )
		std::fprintf( stderr, "%s\n", error.c_str() );
	if( !song.empty() && !PlaySong( song ) )
	{
		std::fprintf( stderr, "--song takes a 16-bit .wav file\n" );
		return 1;
	}
	if( job != "--describe" )
		std::fprintf( stderr, "%s, OpenGL %s\n", glGetString( GL_RENDERER ), glGetString( GL_VERSION ) );
	return job == "--describe"  ? Describe( library )
		   : job == "--test"    ? Test( library )
		   : job == "--flash"   ? Flash( library, look, press )
		   : job == "--compare" ? Compare( library, Wide( looks ) )
		   : job == "--pace"    ? Pace( library, look, swap, frames, width, height, press )
		   : job == "--film"    ? Film( library, look, frames, width, height, drive, from, press, moves )
		   : job == "--again"   ? Again( library, look, frames, width, height )
								: Shot( library, look, Wide( out ), frames, width, height, drive, press );
}
