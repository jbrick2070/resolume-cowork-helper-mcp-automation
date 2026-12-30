// Many hands on the same clips at the same moment: some threads turn knobs, type and read, one draws and closes the clips under their
// hands, one makes clips in a second GL context that the first one closes, one says goodbye all the time.
//   HandsTest FILE [SECONDS] [SEED] [calm] [quit]     FILE is the .dll, or the program inside the .bundle. Ends with 0 if everything held.
// "calm" leaves out what no host should do: to use a clip after it was closed, and to use one clip from two threads.
// "quit" ends the program in the middle of it all. Give it more than ten seconds: clips that were not drawn for ten seconds are tidied up,
// and some are closed in that very moment.
// At the end the plugin is unloaded and loaded again a few times, while threads live on that have asked it for text.
#ifdef _WIN32
#include <windows.h>
#endif
#include <ffgl/FFGL.h>
#include <algorithm>
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <mutex>
#include <random>
#include <string>
#include <thread>
#include <vector>
#ifdef __APPLE__
#include <OpenGL/OpenGL.h>
#include <dlfcn.h>
#endif

namespace
{
FF_Main_FuncPtr call = nullptr;

FFMixed Number( FFUInt32 v )
{
	FFMixed m;
	m.PointerValue = nullptr;
	m.UIntValue    = v;
	return m;
}
FFMixed Pointer( const void* p )
{
	FFMixed m;
	m.PointerValue = const_cast< void* >( p );
	return m;
}

/// A GL context of its own, without a window anybody sees.
struct Context
{
	GLuint fbo = 0, target = 0, input = 0;
	mutable std::atomic< long long > good{ 0 };///< Pictures that came out.
	mutable double slowest = 0.0;              ///< In milliseconds.
	bool peek = false;                         ///< Now and then it looks at what came out.
	mutable std::atomic< long long > draws{ 0 }, lit{ 0 };///< Pictures looked at that were not black.
#ifdef _WIN32
	HWND window = nullptr;
	HDC dc      = nullptr;
	HGLRC gl    = nullptr;
	Context()
	{
		window = CreateWindowA( "STATIC", "", WS_POPUP, 0, 0, 64, 64, nullptr, nullptr, nullptr, nullptr );
		dc     = GetDC( window );
		PIXELFORMATDESCRIPTOR format = {};
		format.nSize      = sizeof( format );
		format.nVersion   = 1;
		format.dwFlags    = PFD_DRAW_TO_WINDOW | PFD_SUPPORT_OPENGL | PFD_DOUBLEBUFFER;
		format.cColorBits = 32;
		SetPixelFormat( dc, ChoosePixelFormat( dc, &format ), &format );
		gl = wglCreateContext( dc );
	}
	bool Use()
	{
		static std::mutex once;
		std::lock_guard< std::mutex > hold( once );
		return wglMakeCurrent( dc, gl ) && glewInit() == GLEW_OK && Prepare();
	}
#else
	CGLContextObj gl = nullptr;
	Context()
	{
		const CGLPixelFormatAttribute wish[] = { kCGLPFAOpenGLProfile, CGLPixelFormatAttribute( kCGLOGLPVersion_GL4_Core ), kCGLPFAAccelerated, CGLPixelFormatAttribute( 0 ) };
		CGLPixelFormatObj format = nullptr;
		GLint many               = 0;
		CGLChoosePixelFormat( wish, &format, &many );
		if( format )
		{
			CGLCreateContext( format, nullptr, &gl );
			CGLDestroyPixelFormat( format );
		}
	}
	bool Use() { return gl && CGLSetCurrentContext( gl ) == kCGLNoError && Prepare(); }//Without a context the next call would crash.
#endif
	bool Prepare()
	{
		for( GLuint* t : { &target, &input } )
		{
			glGenTextures( 1, t );
			glBindTexture( GL_TEXTURE_2D, *t );
			//Effects get bright squares, so that they have something to show.
			std::vector< unsigned char > squares( 160 * 90 * 4, 255 );
			for( int i = 0; i < 160 * 90; ++i )
				if( ( i % 160 / 16 + i / 160 / 16 ) % 2 )
					squares[ 4 * i ] = 40, squares[ 4 * i + 1 ] = 90, squares[ 4 * i + 2 ] = 160;
			glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, 160, 90, 0, GL_RGBA, GL_UNSIGNED_BYTE, t == &input ? squares.data() : nullptr );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
		}
		glBindTexture( GL_TEXTURE_2D, 0 );
		glGenFramebuffers( 1, &fbo );
		glBindFramebuffer( GL_FRAMEBUFFER, fbo );
		glFramebufferTexture2D( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, target, 0 );
		return glCheckFramebufferStatus( GL_FRAMEBUFFER ) == GL_FRAMEBUFFER_COMPLETE;
	}
	void* Make() const
	{
		const FFGLViewportStruct view = { 0, 0, 160, 90 };
		void* clip = call( FF_INSTANTIATE_GL, Pointer( &view ), nullptr ).PointerValue;
		return clip == reinterpret_cast< void* >( size_t( FF_FAIL ) ) ? nullptr : clip;
	}
	bool Draw( void* clip, double time ) const
	{
		FFGLTextureStruct in     = { 160, 90, 160, 90, input };
		FFGLTextureStruct* ins[] = { &in };
		ProcessOpenGLStruct frame = {};
		frame.numInputTextures = 1;
		frame.inputTextures    = ins;
		frame.HostFBO          = fbo;
		glBindFramebuffer( GL_FRAMEBUFFER, fbo );
		glViewport( 0, 0, 160, 90 );
		const bool look = peek && ++draws % 50 == 0;
		if( look )//What an earlier picture left does not count.
		{
			glClearColor( 0.0f, 0.0f, 0.0f, 0.0f );
			glClear( GL_COLOR_BUFFER_BIT );
		}
		const auto begun = std::chrono::steady_clock::now();
		call( FF_SET_TIME, Pointer( &time ), clip );
		const bool drew = call( FF_PROCESS_OPENGL, Pointer( &frame ), clip ).UIntValue == FF_SUCCESS;
		slowest         = std::max( slowest, std::chrono::duration< double, std::milli >( std::chrono::steady_clock::now() - begun ).count() );
		good += drew;
		if( look && drew )
		{
			std::vector< unsigned char > dots( 160 * 90 * 4 );
			glBindFramebuffer( GL_READ_FRAMEBUFFER, fbo );
			glReadPixels( 0, 0, 160, 90, GL_RGBA, GL_UNSIGNED_BYTE, dots.data() );
			for( size_t i = 0; i < dots.size(); i += 4 )
				if( dots[ i ] || dots[ i + 1 ] || dots[ i + 2 ] )
				{
					++lit;
					break;
				}
		}
		return drew;
	}
};
#ifdef _WIN32
HMODULE file = nullptr;
#else
void* file = nullptr;
#endif
bool Load( const char* name )
{
#ifdef _WIN32
	file = LoadLibraryA( name );
	call = file ? reinterpret_cast< FF_Main_FuncPtr >( GetProcAddress( file, "plugMain" ) ) : nullptr;
#else
	file = dlopen( name, RTLD_NOW | RTLD_LOCAL );
	call = file ? reinterpret_cast< FF_Main_FuncPtr >( dlsym( file, "plugMain" ) ) : nullptr;
#endif
	return call != nullptr;
}
void Unload()
{
#ifdef _WIN32
	FreeLibrary( file );
#else
	dlclose( file );
#endif
}
}// namespace

int main( int count, char** words )
{
	if( count < 2 )
		return 2;
#ifdef _WIN32
	SetErrorMode( SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX );
	_putenv_s( "DSTER_OFFLINE", "1" );
#else
	setenv( "DSTER_OFFLINE", "1", 1 );
#endif
	if( !Load( words[ 1 ] ) )
		return std::printf( "FAIL cannot open %s\n", words[ 1 ] ), 2;
	const double seconds    = count > 2 ? std::atof( words[ 2 ] ) : 10.0;
	const unsigned int seed = count > 3 ? unsigned( std::atoi( words[ 3 ] ) ) : 1;
	bool calm = false, quit = false;
	for( int i = 4; i < count; ++i )
		calm = calm || !std::strcmp( words[ i ], "calm" ), quit = quit || !std::strcmp( words[ i ], "quit" );

	//No thread has asked for anything yet: they all come at once, and somebody has to be the first.
	std::atomic< int > waiting( 0 );
	std::atomic< bool > go( false ), over( false );
	std::atomic< long long > drawn( 0 ), touched( 0 ), opened( 0 ), closed( 0 ), goodbyes( 0 ), refused( 0 ), wrong( 0 );
	const int kClips = 6;
	std::atomic< void* > clips[ kClips ], foreign( nullptr );
	std::mutex polite[ kClips ];//Only for "calm".
	//Drawn once and left alone: the plugin tidies them up after ten seconds.
	struct Idle
	{
		void* clip;
		std::chrono::steady_clock::time_point drawn;
	};
	std::mutex idleLock;
	std::deque< Idle > idle;
	std::atomic< long long > tidied( 0 ), blank( 0 ), taken( 0 );
	for( auto& c : clips )
		c = nullptr;
	const auto start = [ & ] {
		++waiting;
		while( !go )
			std::this_thread::yield();
	};
	const auto fail = [ & ]( const char* what ) {
		if( ++wrong < 6 )
			std::printf( "FAIL %s\n", what ), std::fflush( stdout );
	};

	Context first, second;
	first.peek = true;
	std::vector< std::thread > threads;
	threads.emplace_back( [ & ] {
		std::mt19937 any( seed );
		const bool fine = first.Use();
		start();
		if( !fine )
			return fail( "no OpenGL" );
		auto next = std::chrono::steady_clock::now();
		for( long long i = 0; !over; ++i )
		{
			if( std::chrono::steady_clock::now() > next )
			{
				void* clip = first.Make();
				if( !clip )
					++refused;
				else
				{
					++opened;
					blank += !first.Draw( clip, 0.0 );
					blank += !first.Draw( clip, 0.1 );
					std::lock_guard< std::mutex > hold( idleLock );
					idle.push_back( { clip, std::chrono::steady_clock::now() } );
				}
				next = std::chrono::steady_clock::now() + std::chrono::milliseconds( 40 );
			}
			const int k = int( any() % kClips );
			std::unique_lock< std::mutex > hold( polite[ k ], std::defer_lock );
			if( calm )
				hold.lock();
			void* clip = clips[ k ];
			if( !clip )
			{
				clip = first.Make();
				clip ? ++opened : ++refused;
				clips[ k ] = clip;
			}
			else if( any() % 60 == 0 )
			{
				clips[ k ] = nullptr;
				if( call( FF_DEINSTANTIATE_GL, Number( 0 ), clip ).UIntValue != FF_SUCCESS )
					fail( "a clip could not be closed" );
				else
					++closed;
			}
			else
				blank += !first.Draw( clip, double( i ) / 60.0 ), ++drawn;
			if( void* left = foreign.exchange( nullptr ) )
			{
				if( call( FF_DEINSTANTIATE_GL, Number( 0 ), left ).UIntValue != FF_SUCCESS )
					fail( "a clip of the other context could not be closed" );
				else
					++closed;
			}
		}
	} );
	threads.emplace_back( [ & ] {
		const bool fine = second.Use();
		start();
		if( !fine )
			return fail( "no second OpenGL" );
		while( !over )
		{
			void* clip = second.Make();
			if( !clip )
			{
				++refused;
				continue;
			}
			++opened;
			for( int i = 0; i < 3; ++i )
				blank += !second.Draw( clip, i / 60.0 ), ++drawn;
			void* none = nullptr;
			if( !foreign.compare_exchange_strong( none, clip ) )
			{
				if( call( FF_DEINSTANTIATE_GL, Number( 0 ), clip ).UIntValue != FF_SUCCESS )
					fail( "a clip could not be closed at once" );
				else
					++closed;
			}
		}
	} );
	threads.emplace_back( [ & ] {
		std::mt19937 any( seed + 7 );
		start();
		while( !over )
		{
			Idle old = {};
			{
				std::lock_guard< std::mutex > hold( idleLock );
				if( !idle.empty() && std::chrono::steady_clock::now() - idle.front().drawn > std::chrono::milliseconds( 9990 ) )
					old = idle.front(), idle.pop_front();
			}
			if( !old.clip )
			{
				std::this_thread::sleep_for( std::chrono::milliseconds( 1 ) );
				continue;
			}
			const auto when = old.drawn + std::chrono::microseconds( 9999000 + any() % 2500 );
			while( std::chrono::steady_clock::now() < when )
				std::this_thread::yield();
			if( call( FF_DEINSTANTIATE_GL, Number( 0 ), old.clip ).UIntValue != FF_SUCCESS )
				fail( "an idle clip could not be closed" );
			else
				++closed, ++tidied;
		}
	} );
	threads.emplace_back( [ & ] {
		start();
		while( !over )
		{
			if( call( FF_DEINITIALISE, Number( 0 ), nullptr ).UIntValue != FF_SUCCESS || call( FF_INITIALISE_V2, Number( 0 ), nullptr ).UIntValue != FF_SUCCESS )
				fail( "goodbye or hello was refused" );
			++goodbyes;
			std::this_thread::yield();
		}
	} );
	for( int t = 0; t < 3; ++t )
		threads.emplace_back( [ &, t ] {
			std::mt19937 any( seed * 100 + t );
			start();
			const FFUInt32 knobs = call( FF_GET_NUM_PARAMETERS, Number( 0 ), nullptr ).UIntValue;
			if( knobs == 0 || knobs > 1000 )
				return fail( "no knobs" );
			std::vector< FFUInt32 > kinds, sizes;
			for( FFUInt32 i = 0; i < knobs; ++i )
			{
				kinds.push_back( call( FF_GET_PARAMETER_TYPE, Number( i ), nullptr ).UIntValue );
				sizes.push_back( call( FF_GET_NUM_PARAMETER_ELEMENTS, Number( i ), nullptr ).UIntValue );
			}
			while( !over )
			{
				const int k = int( any() % kClips );
				std::unique_lock< std::mutex > hold( polite[ k ], std::defer_lock );
				if( calm )
					hold.lock();
				void* const clip = clips[ k ];
				if( !clip )
				{
					std::this_thread::yield();
					continue;
				}
				const FFUInt32 knob = any() % knobs, kind = kinds[ knob ];
				const bool text     = kind == FF_TYPE_TEXT || kind == FF_TYPE_FILE;
				++touched;
				switch( any() % 8 )
				{
				case 0:
				case 1:
				case 2: {
					SetParameterStruct set = { knob, Number( 0 ) };
					//One letter, many times: whoever reads a mixture has read while it was written.
					const std::string words( 1 + any() % 90, char( 'a' + any() % 26 ) );
					float value = float( any() % 1001 ) / 1000.0f;
					if( kind == FF_TYPE_OPTION && sizes[ knob ] )
						value = float( any() % sizes[ knob ] );
					if( text )
						set.NewParameterValue = Pointer( words.c_str() );
					else
						std::memcpy( &set.NewParameterValue.UIntValue, &value, 4 );
					taken += call( FF_SET_PARAMETER, Pointer( &set ), clip ).UIntValue == FF_SUCCESS;
					break;
				}
				case 3:
				case 4: {
					const FFUInt32 what = text && any() % 2 ? FF_GET_PARAMETER : FF_GET_PARAMETER_DISPLAY;
					const FFMixed got   = call( what, Number( knob ), clip );
					if( got.UIntValue == FF_FAIL || !got.PointerValue || ( !text && what == FF_GET_PARAMETER ) )
						break;//The clip is gone.
					const std::string words = static_cast< const char* >( got.PointerValue );
					if( text && kind == FF_TYPE_TEXT && words.size() > 24 && words.find_first_not_of( words[ 0 ] ) != std::string::npos )
						fail( ( "mixed words: " + words ).c_str() );
					if( !text && ( words.size() > 16 || words.find_first_not_of( "0123456789.-" ) != std::string::npos ) )
						fail( ( "mixed number: " + words ).c_str() );
					break;
				}
				case 5: {
					char words[ 65 ]        = {};
					GetStringStructTag name = {};
					name.parameterNumber         = knob;
					name.stringBuffer.address    = words;
					name.stringBuffer.maxToWrite = 64;
					call( FF_GET_PARAM_DISPLAY_NAME, Pointer( &name ), clip );
					break;
				}
				case 6: {
					ParamEventStruct events[ 16 ];
					GetParamEventsStruct ask = {};
					ask.numEvents            = 16;
					ask.events               = events;
					call( FF_GET_PARAMETER_EVENTS, Pointer( &ask ), clip );
					call( FF_GET_PRAMETER_VISIBILITY, Number( knob ), clip );
					break;
				}
				default:
					if( kind == FF_TYPE_BUFFER && sizes[ knob ] )
					{
						SetParameterElementValueStruct set = { knob, any() % sizes[ knob ], Number( 0 ) };
						const float loud                   = float( any() % 1001 ) / 1000.0f;
						std::memcpy( &set.NewParameterValue.UIntValue, &loud, 4 );
						call( FF_SET_PARAMETER_ELEMENT_VALUE, Pointer( &set ), clip );
					}
					else
					{
						const GetParameterElementNameStruct ask = { knob, 0 };
						call( FF_GET_PARAMETER_ELEMENT_NAME, Pointer( &ask ), clip );
					}
				}
			}
		} );

	while( waiting < int( threads.size() ) )
		std::this_thread::yield();
	const auto begun = std::chrono::steady_clock::now();
	const auto since = [ & ] { return std::chrono::duration< double >( std::chrono::steady_clock::now() - begun ).count(); };
	go               = true;
	long long before[ 2 ] = { -1, -1 };
	std::atomic< double > moved[ 2 ] = {};//The watchdog's, but the main thread sets them too.
	std::atomic< bool > done( false );
	//Whoever waits for a door that never opens would wait for ever, and this test with it.
	std::thread watch( [ & ] {
		while( !done )
		{
			std::this_thread::sleep_for( std::chrono::milliseconds( 100 ) );
			for( int c = 0; c < 2; ++c )
			{
				const long long now = ( c ? second : first ).good;
				if( now != before[ c ] )
					before[ c ] = now, moved[ c ] = since();
				if( since() - moved[ c ] > 30.0 )
				{
					std::printf( "FAIL stuck: context %d drew nothing for 30 seconds\n", c + 1 );
					std::fflush( stdout );
					std::_Exit( 3 );
				}
			}
		}
	} );
	while( since() < seconds )
		std::this_thread::sleep_for( std::chrono::milliseconds( 20 ) );
	//Ten seconds without a picture, and it is tidied: a run this long has to have closed such a clip.
	const auto idled = [ & ] {
		if( seconds > 12.0 && tidied == 0 )
			fail( "no idle clip was closed" );
	};
	if( quit )
	{
		idled();
		if( refused )
			fail( "clips were refused" );
		if( blank )
			fail( "pictures were not drawn" );
		std::printf( "%s quit after %lld drawn, %lld touched, %lld opened, %lld closed, %lld of them idle\n", wrong ? "FAIL" : "ok", drawn.load(), touched.load(), opened.load(), closed.load(), tidied.load() );
		std::fflush( stdout );
#ifdef _WIN32
		ExitProcess( wrong ? 1 : 0 );
#else
		std::exit( wrong ? 1 : 0 );
#endif
	}
	over = true;
	for( std::thread& t : threads )
		t.join();
	//What is left. Every clip that was opened has to be closed by now.
	std::vector< void* > rest = { foreign };
	for( auto& c : clips )
		rest.push_back( c );
	for( const Idle& i : idle )
		rest.push_back( i.clip );
	for( void* clip : rest )
		if( clip )
		{
			if( call( FF_DEINSTANTIATE_GL, Number( 0 ), clip ).UIntValue != FF_SUCCESS )
				fail( "a clip that was left could not be closed" );
			else
				++closed;
		}
	idled();
	if( opened != closed )
		fail( "not every clip was closed" );
	if( refused )
		fail( "clips were refused" );
	if( blank )
		fail( "pictures were not drawn" );

	//Threads of Resolume that have asked for text outlive the plugin.
	std::atomic< int > asked( 0 );
	std::vector< std::thread > longer;
	std::atomic< bool > home( false );
	const bool still = first.Use();
	if( !still )
		fail( "no OpenGL at the end" );
	for( int r = 0; still && r < 8; ++r )
	{
		void* clip = first.Make();
		if( !clip || !first.Draw( clip, 0.0 ) || !first.Draw( clip, 0.1 ) )
			fail( "no picture after it was loaded again" );
		longer.emplace_back( [ &, clip ] {
			const FFUInt32 knobs = call( FF_GET_NUM_PARAMETERS, Number( 0 ), nullptr ).UIntValue;
			for( FFUInt32 i = 0; i < knobs; ++i )
				call( FF_GET_PARAMETER_DISPLAY, Number( i ), clip );
			++asked;
			while( !home )
				std::this_thread::sleep_for( std::chrono::milliseconds( 2 ) );
		} );
		while( asked <= r )
			std::this_thread::yield();
		if( clip && call( FF_DEINSTANTIATE_GL, Number( 0 ), clip ).UIntValue != FF_SUCCESS )
			fail( "a clip could not be closed before unloading" );
		call( FF_DEINITIALISE, Number( 0 ), nullptr );
		Unload();
		if( r == 3 )
		{
			home = true;
			for( std::thread& t : longer )
				t.join();
			longer.clear();
			home = false;
		}
		if( !Load( words[ 1 ] ) )
			return std::printf( "FAIL cannot be loaded again\n" ), std::fflush( stdout ), 1;
		moved[ 0 ] = moved[ 1 ] = since();
	}
	home = true;
	for( std::thread& t : longer )
		t.join();
	done = true;
	watch.join();
	if( first.good < 100 || second.good < 5 || taken < 100 || touched < 1000 || opened < 10 || closed < 5 || goodbyes < 100 )
		fail( "too little happened to prove anything" );
	//Path Picture alone is rightly black here: it shows a file of the user's, and nobody gives it one.
	const auto about = static_cast< const PluginInfoStruct* >( call( FF_GET_INFO, Number( 0 ), nullptr ).PointerValue );
	if( !first.lit && ( !about || std::memcmp( about->PluginUniqueID, "PPIC", 4 ) ) )
		fail( "every picture that was looked at was black" );
	std::printf( "slowest picture %.0f and %.0f ms, %lld of those looked at had something in them\n", first.slowest, second.slowest, first.lit.load() );
	std::printf( "%s %lld drawn, %lld touched, %lld opened, %lld closed, %lld of them idle, %lld refused, %lld blank, %lld goodbyes, %lld wrong\n", wrong ? "FAIL" : "ok", drawn.load(), touched.load(), opened.load(),
				 closed.load(), tidied.load(), refused.load(), blank.load(), goodbyes.load(), wrong.load() );
	std::fflush( stdout );
	return wrong ? 1 : 0;
}
