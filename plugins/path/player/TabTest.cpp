// What happens when a tab is changed quickly: some threads say goodbye to clips while others ask for the knobs of the next ones.
//   TabTest FILE [SECONDS]     FILE is the .dll, or the program inside the .bundle. Ends with 0 if everything held.
#include <ffgl/FFGL.h>
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <thread>
#include <vector>
#ifndef _WIN32
#include <dlfcn.h>
#endif

int main( int count, char** words )
{
	if( count < 2 )
		return 2;
#ifdef _WIN32
	SetErrorMode( SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX );
	const HMODULE file = LoadLibraryA( words[ 1 ] );
	const auto call    = file ? reinterpret_cast< FF_Main_FuncPtr >( GetProcAddress( file, "plugMain" ) ) : nullptr;
#else
	void* file      = dlopen( words[ 1 ], RTLD_NOW | RTLD_LOCAL );
	const auto call = file ? reinterpret_cast< FF_Main_FuncPtr >( dlsym( file, "plugMain" ) ) : nullptr;
#endif
	if( !call )
		return std::printf( "FAIL cannot open %s\n", words[ 1 ] ), 2;

	const auto ask = [ call ]( FFUInt32 what, FFUInt32 knob = 0 ) {
		FFMixed value;
		value.PointerValue = nullptr;
		value.UIntValue    = knob;
		return call( what, value, nullptr );
	};
	ask( FF_INITIALISE_V2 );
	const FFUInt32 knobs = ask( FF_GET_NUM_PARAMETERS ).UIntValue;
	std::vector< FFUInt32 > kinds;
	std::vector< std::string > names;
	for( FFUInt32 i = 0; i < knobs; ++i )
	{
		kinds.push_back( ask( FF_GET_PARAMETER_TYPE, i ).UIntValue );
		names.push_back( static_cast< const char* >( ask( FF_GET_PARAMETER_NAME, i ).PointerValue ) );
	}
	std::printf( "%u knobs\n", knobs );
	std::fflush( stdout );

	const auto end = std::chrono::steady_clock::now() + std::chrono::milliseconds( int( 1000 * ( count > 2 ? std::atof( words[ 2 ] ) : 5.0 ) ) );
	std::atomic< long long > asked( 0 ), wrong( 0 ), goodbyes( 0 );
	std::vector< std::thread > threads;
	for( int t = 0; t < 2; ++t )
		threads.emplace_back( [ & ] {
			while( std::chrono::steady_clock::now() < end )
			{
				ask( FF_DEINITIALISE );
				ask( FF_INITIALISE_V2 );
				++goodbyes;
			}
		} );
	for( int t = 0; t < 4; ++t )
		threads.emplace_back( [ & ] {
			while( std::chrono::steady_clock::now() < end )
			{
				if( ask( FF_GET_NUM_PARAMETERS ).UIntValue != knobs )
					++wrong;
				for( FFUInt32 i = 0; i < knobs; ++i )
				{
					const char* name = static_cast< const char* >( ask( FF_GET_PARAMETER_NAME, i ).PointerValue );
					if( ask( FF_GET_PARAMETER_TYPE, i ).UIntValue != kinds[ i ] || !name || names[ i ] != name )
						++wrong;
				}
				asked += knobs;
			}
		} );
	for( std::thread& t : threads )
		t.join();
	std::printf( "%s %lld goodbyes while %lld knobs were read, %lld wrong\n", wrong ? "FAIL" : "ok", goodbyes.load(), asked.load(), wrong.load() );
	return wrong ? 1 : 0;
}
