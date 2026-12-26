// PathRead FILE...: reads 3D files the way 3Dster does, without a picture, and says what came of them.
#include "../src/Model.h"

#include <windows.h>
#include <psapi.h>
#include <chrono>
#include <cstdio>
#include <exception>
#pragma comment( lib, "psapi.lib" )

int wmain( int count, wchar_t** names )
{
	SetConsoleOutputCP( CP_UTF8 );
	for( int i = 1; i < count; ++i )
	{
		char name[ 2048 ] = "";
		WideCharToMultiByte( CP_UTF8, 0, names[ i ], -1, name, sizeof( name ), nullptr, nullptr );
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
		PROCESS_MEMORY_COUNTERS memory = {};
		GetProcessMemoryInfo( GetCurrentProcess(), &memory, sizeof( memory ) );
		const std::string file( name );
		std::printf( "%s | %zu triangles | %zu parts | %zu pictures | %zu dances | %.2f s | %.0f MB at most | %s\n", file.substr( file.find_last_of( "/\\" ) + 1 ).c_str(), model->indices.size() / 3, model->batches.size(), model->textures.size(), model->dances.size(), took, memory.PeakWorkingSetSize / 1048576.0, !model->error.empty() ? ( "ERROR: " + model->error ).c_str() : model->warning.empty() ? "good" : model->warning.c_str() );
		std::fflush( stdout );
	}
}
