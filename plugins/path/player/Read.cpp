// PathRead FILE...: reads 3D files the way 3Dster does, without a picture, and says what came of them.
#include "../src/Model.h"

#ifdef _WIN32
#include <windows.h>
#include <psapi.h>
#pragma comment( lib, "psapi.lib" )
#else
#include <sys/resource.h>
#endif
#include <chrono>
#include <cstdio>
#include <exception>

#ifdef _WIN32
int wmain( int count, wchar_t** names )
{
	SetConsoleOutputCP( CP_UTF8 );
#else
int main( int count, char** names )
{
#endif
	for( int i = 1; i < count; ++i )
	{
#ifdef _WIN32
		char name[ 2048 ] = "";
		WideCharToMultiByte( CP_UTF8, 0, names[ i ], -1, name, sizeof( name ), nullptr, nullptr );
#else
		const char* const name = names[ i ];
#endif
		const auto start = std::chrono::steady_clock::now();
		std::shared_ptr< Model > model;
		try
		{
			model = LoadModel( name, false );
		}
		catch( const std::exception& )//In the plugin its thread catches it.
		{
			model = std::make_shared< Model >();
			model->error = "could not be loaded";
		}
		const double took = std::chrono::duration< double >( std::chrono::steady_clock::now() - start ).count();
#ifdef _WIN32
		PROCESS_MEMORY_COUNTERS memory = {};
		GetProcessMemoryInfo( GetCurrentProcess(), &memory, sizeof( memory ) );
		const double most = double( memory.PeakWorkingSetSize );
#else
		rusage used = {};
		getrusage( RUSAGE_SELF, &used );
		const double most = double( used.ru_maxrss );//Bytes, on the Mac.
#endif
		const std::string file( name );
		std::printf( "%s | %zu triangles | %zu parts | %zu pictures | %zu dances | %.2f s | %.0f MB at most | %s\n", file.substr( file.find_last_of( "/\\" ) + 1 ).c_str(), model->indices.size() / 3, model->batches.size(), model->textures.size(), model->dances.size(), took, most / 1048576.0, !model->error.empty() ? ( "ERROR: " + model->error ).c_str() : model->warning.empty() ? "good" : model->warning.c_str() );
		std::fflush( stdout );
	}
}
