#pragma once
/// What the plugins and the tests use of Windows, said in the Mac's own words, so that both systems run the same source.
/// Only what is needed: names that mean something else here say so.
#ifdef __APPLE__
#include <OpenGL/OpenGL.h>
#include <OpenGL/gl3.h>
#define GL3_PROTOTYPES
#include <OpenGL/gl3ext.h>
#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <ctime>
#include <cwchar>
#include <dlfcn.h>
#include <mutex>
#include <pthread.h>
#include <unistd.h>
#include <xlocale.h>

#define WINAPI
using DWORD = uint32_t;
using HMODULE = void*;
using LPCWSTR = const wchar_t*;

//---- OpenGL. Apple has 4.1 and a few extensions.
using HGLRC = CGLContextObj;
inline HGLRC wglGetCurrentContext() { return CGLGetCurrentContext(); }
inline void* wglGetProcAddress( const char* ) { return nullptr; }
inline bool HasExtension( const char* name )
{
	GLint n = 0;
	glGetIntegerv( GL_NUM_EXTENSIONS, &n );
	for( GLint i = 0; i < n; ++i )
		if( const auto* one = reinterpret_cast< const char* >( glGetStringi( GL_EXTENSIONS, GLuint( i ) ) ); one && !std::strcmp( one, name ) )
			return true;
	return false;
}
#define GLEW_ARB_texture_storage ( [] { static const bool has = HasExtension( "GL_ARB_texture_storage" ); return has; }() )
#define GLEW_EXT_texture_filter_anisotropic ( [] { static const bool has = HasExtension( "GL_EXT_texture_filter_anisotropic" ); return has; }() )
inline void ( *const glInvalidateFramebuffer )( GLenum, GLsizei, const GLenum* ) = nullptr;

//---- The plugin stays in memory under a running thread. Here it stays for good once a thread has run: a thread cannot
//take away the code it is running in, and what is left behind is only read again from the file.
enum : DWORD { GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS = 4 };
inline int GetModuleHandleExW( DWORD, LPCWSTR address, HMODULE* module )
{
	Dl_info info = {};
	*module = dladdr( reinterpret_cast< const void* >( address ), &info ) ? dlopen( info.dli_fname, RTLD_LAZY | RTLD_NOLOAD | RTLD_NODELETE ) : nullptr;
	return *module != nullptr;
}
inline void FreeLibrary( HMODULE module ) { dlclose( module ); }
inline void FreeLibraryAndExitThread( HMODULE module, DWORD ) { dlclose( module ); }///< The caller returns right after it.

//---- Threads.
namespace mac
{
struct Thread
{
	std::mutex lock;
	std::condition_variable ended;
	bool done = false;
	int holders = 2;///< The thread and whoever has its handle.
	DWORD ( *work )( void* ) = nullptr;
	void* with = nullptr;

	static void Drop( Thread* t )
	{
		bool last;
		{
			std::lock_guard< std::mutex > hold( t->lock );
			last = --t->holders == 0;
		}
		if( last )
			delete t;
	}
	static void* Run( void* p )
	{
		auto* const t = static_cast< Thread* >( p );
		t->work( t->with );
		{
			std::lock_guard< std::mutex > hold( t->lock );
			t->done = true;
			t->ended.notify_all();
		}
		Drop( t );
		return nullptr;
	}
};
}// namespace mac
using HANDLE = mac::Thread*;
enum : DWORD { WAIT_OBJECT_0 = 0, WAIT_TIMEOUT = 258 };
const int THREAD_PRIORITY_BELOW_NORMAL = -1;

inline HANDLE CreateThread( void*, size_t, DWORD ( *work )( void* ), void* with, DWORD, DWORD* )
{
	auto* const t = new mac::Thread;
	t->work = work;
	t->with = with;
	pthread_attr_t how;
	pthread_attr_init( &how );
	pthread_attr_setdetachstate( &how, PTHREAD_CREATE_DETACHED );
	pthread_attr_setstacksize( &how, size_t( 4 ) << 20 );//Half a megabyte is what a thread gets here otherwise.
	pthread_t id;
	const bool started = pthread_create( &id, &how, &mac::Thread::Run, t ) == 0;
	pthread_attr_destroy( &how );
	if( started )
		return t;
	delete t;
	return nullptr;
}
inline void CloseHandle( HANDLE thread ) { mac::Thread::Drop( thread ); }
inline DWORD WaitForSingleObject( HANDLE thread, DWORD ms )
{
	std::unique_lock< std::mutex > hold( thread->lock );
	return thread->ended.wait_for( hold, std::chrono::milliseconds( ms ), [ thread ] { return thread->done; } ) ? WAIT_OBJECT_0 : WAIT_TIMEOUT;
}
inline HANDLE GetCurrentThread() { return nullptr; }
/// A thread can only step back by itself here. For another one nothing happens: ours have all done it already.
inline void SetThreadPriority( HANDLE thread, int )
{
	if( !thread )
		pthread_set_qos_class_self_np( QOS_CLASS_DEFAULT, -8 );
}
inline DWORD GetCurrentProcessId() { return DWORD( getpid() ); }
inline DWORD GetCurrentThreadId()
{
	uint64_t id = 0;
	pthread_threadid_np( nullptr, &id );
	return DWORD( id );
}

//---- Text and time.
namespace mac
{
/// std::to_chars and std::from_chars, which macOS has for numbers with a point only since 13.3 and 26. Never a comma, wherever the computer is.
inline char* ToText( char* from, char* end, float v ) { return from + std::min< long >( std::max( 0, snprintf_l( from, size_t( end - from ), LC_C_LOCALE, "%.9g", double( v ) ) ), end - from - 1 ); }
inline const char* FromText( const char* from, const char* end, float& v )
{
	char word[ 64 ] = "";
	size_t n = 0;
	while( from + n < end && n + 1 < sizeof( word ) && static_cast< unsigned char >( from[ n ] ) > ' ' )
		word[ n ] = from[ n ], ++n;
	char* last = word;
	const float read = strtof_l( word, &last, LC_C_LOCALE );
	if( last != word )
		v = read;
	return from + ( last - word );
}
}// namespace mac
inline int _wcsicmp( const wchar_t* a, const wchar_t* b ) { return wcscasecmp( a, b ); }
template< size_t N, class... Args > int swprintf_s( wchar_t ( &out )[ N ], const wchar_t* text, Args... args ) { return swprintf( out, N, text, args... ); }
template< class... Args > int sscanf_s( const char* from, const char* text, Args... args ) { return sscanf( from, text, args... ); }
inline void localtime_s( std::tm* out, const std::time_t* time ) { localtime_r( time, out ); }
#endif
