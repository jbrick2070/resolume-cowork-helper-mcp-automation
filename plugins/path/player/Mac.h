#pragma once
/// What the tests use of Windows beyond what the plugins do, on the Mac. See src/Mac.h.
#ifdef __APPLE__
#include "../src/Mac.h"
#include <cstdio>
#include <filesystem>
#include <mach/mach.h>
#include <string>

#define __stdcall
inline HMODULE LoadLibraryW( const wchar_t* bundle )
{
	const std::filesystem::path place( bundle );
	return dlopen( ( place / "Contents" / "MacOS" / place.stem() ).c_str(), RTLD_NOW | RTLD_LOCAL );
}
inline void* GetProcAddress( HMODULE module, const char* name ) { return dlsym( module, name ); }
inline int GetLastError()
{
	const char* const why = dlerror();
	std::fprintf( stderr, "%s\n", why ? why : "" );
	return 0;
}

/// A second OpenGL context that shares its pictures with the current one.
using HDC = int;
inline HDC wglGetCurrentDC() { return 0; }
inline HGLRC wglCreateContext( HDC )
{
	CGLContextObj made = nullptr;
	const CGLContextObj now = CGLGetCurrentContext();
	CGLCreateContext( CGLGetPixelFormat( now ), now, &made );
	return made;
}
inline void wglShareLists( HGLRC, HGLRC ) {}
inline void wglMakeCurrent( HDC, HGLRC context ) { CGLSetCurrentContext( context ); }
inline void wglDeleteContext( HGLRC context ) { CGLDestroyContext( context ); }

//Apple's graphics put things aside until such a pool ends. A program with a window has one for every turn of its loop.
extern "C" void* objc_autoreleasePoolPush();
extern "C" void objc_autoreleasePoolPop( void* );
struct Pool
{
	Pool() : mark( objc_autoreleasePoolPush() ) {}
	~Pool() { objc_autoreleasePoolPop( mark ); }
	Pool( const Pool& ) = delete;
	void* const mark;
};
struct PROCESS_MEMORY_COUNTERS
{
	size_t size, PrivateUsage;
};
using PROCESS_MEMORY_COUNTERS_EX = PROCESS_MEMORY_COUNTERS;
inline int GetCurrentProcess() { return 0; }
inline void K32GetProcessMemoryInfo( int, PROCESS_MEMORY_COUNTERS* out, size_t )
{
	task_vm_info_data_t info = {};
	mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
	task_info( mach_task_self(), TASK_VM_INFO, reinterpret_cast< task_info_t >( &info ), &count );
	out->PrivateUsage = size_t( info.phys_footprint );
}
enum { _O_BINARY = 0 };
inline int _fileno( std::FILE* file ) { return fileno( file ); }
inline void _setmode( int, int ) {}//Files are never changed on the way here.
#endif
