#include "App.h"
#include "Tools.h"
#include <cstdio>
#include <filesystem>
#include <shellapi.h>

static std::string Narrow( const std::wstring& w )
{
	std::string s( WideCharToMultiByte( CP_UTF8, 0, w.c_str(), int( w.size() ), nullptr, 0, nullptr, nullptr ), 0 );
	WideCharToMultiByte( CP_UTF8, 0, w.c_str(), int( w.size() ), s.data(), int( s.size() ), nullptr, nullptr );
	return s;
}

int WINAPI wWinMain( HINSTANCE, HINSTANCE, PWSTR, int )
{
	int count = 0;
	wchar_t** words = CommandLineToArgvW( GetCommandLineW(), &count );
	std::wstring job, look, out = L"shot.png", plugins, looks, swap, press, moves, song;
	int frames = 240, width = 1920, height = 1080;
	float drive = 0.0f, from = 0.0f;
	for( int i = 1; i < count; ++i )
	{
		const std::wstring word = words[ i ], next = i + 1 < count ? words[ i + 1 ] : L"";
		if( word == L"--describe" || word == L"--test" || word == L"--compare" )
			job = word;
		else if( word == L"--shot" || word == L"--pace" || word == L"--flash" || word == L"--again" || word == L"--film" )
			job = word, look = next, ++i;
		else if( word == L"--out" )
			out = next, ++i;
		else if( word == L"--swap" )
			swap = next, ++i;
		else if( word == L"--song" )
			song = next, ++i;
		else if( word == L"--press" )
			press = next, ++i;
		else if( word == L"--move" )
			moves = next, ++i;
		else if( word == L"--plugins" )
			plugins = next, ++i;
		else if( word == L"--looks" )
			looks = next, ++i;
		else if( word == L"--frames" )
			frames = std::max( 2, _wtoi( next.c_str() ) ), ++i;
		else if( word == L"--drive" )
			drive = float( _wtof( next.c_str() ) ), ++i;
		else if( word == L"--from" )
			from = float( _wtof( next.c_str() ) ), ++i;
		else if( word == L"--size" )
			swscanf_s( next.c_str(), L"%dx%d", &width, &height ), ++i;
	}
	LocalFree( words );
	width = std::min( std::max( width, 16 ), 7680 );
	height = std::min( std::max( height, 16 ), 4320 );

	wchar_t exe[ MAX_PATH ];
	GetModuleFileNameW( nullptr, exe, MAX_PATH );
	const std::filesystem::path home = std::filesystem::path( exe ).parent_path();
	CoInitializeEx( nullptr, COINIT_APARTMENTTHREADED );
	Library library;
	library.LoadFolder( plugins.empty() ? home.wstring() : plugins );

	if( looks.empty() )
		looks = ( home / L"looks.txt" ).wstring();
	if( job.empty() )
		return App( library, looks, width, height ).Run();

	//A windowed program has no console of its own. Borrow the caller's, unless output is already going somewhere.
	if( !GetStdHandle( STD_OUTPUT_HANDLE ) && AttachConsole( ATTACH_PARENT_PROCESS ) )
	{
		FILE* ignored;
		freopen_s( &ignored, "CONOUT$", "w", stdout );
		freopen_s( &ignored, "CONOUT$", "w", stderr );
	}
	for( const std::string& error : library.errors )
		std::fprintf( stderr, "%s\n", error.c_str() );
	Window window;
	if( job != L"--describe" && !window.Open( L"Path Player", 64, 64, false, DefWindowProcW ) )
	{
		std::fprintf( stderr, "no OpenGL 4.1 context\n" );
		return 1;
	}
	if( !song.empty() && !PlaySong( Narrow( song ) ) )
	{
		std::fprintf( stderr, "--song takes a 16-bit .wav file\n" );
		return 1;
	}
	if( job != L"--describe" )
		std::fprintf( stderr, "%s, OpenGL %s\n", glGetString( GL_RENDERER ), glGetString( GL_VERSION ) );
	if( job != L"--describe" && job != L"--pace" && job != L"--again" && !_wgetenv( L"PATH_THREADS" ) )
		Window::CompileAtOnce();
	return job == L"--describe"  ? Describe( library )
		   : job == L"--test"    ? Test( library )
		   : job == L"--flash"   ? Flash( library, Narrow( look ), Narrow( press ) )
		   : job == L"--compare" ? Compare( library, looks )
		   : job == L"--pace"    ? Pace( library, Narrow( look ), Narrow( swap ), frames, width, height, Narrow( press ) )
		   : job == L"--film"    ? Film( library, Narrow( look ), frames, width, height, drive, from, Narrow( press ), Narrow( moves ) )
		   : job == L"--again"   ? Again( library, Narrow( look ), frames, width, height )
								 : Shot( library, Narrow( look ), out, frames, width, height, drive, Narrow( press ) );
}
