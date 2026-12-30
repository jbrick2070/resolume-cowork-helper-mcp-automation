#pragma once
#ifdef _WIN32
#include <Windows.h>
#else
#include "Mac.h"
#endif
#include <algorithm>
#include <deque>
#include <filesystem>
#include <functional>
#include <future>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <vector>

/// A picture as rows of RGBA, the top row first.
struct Image
{
	int width = 0, height = 0;
	std::vector< unsigned char > pixels;
	std::string error;///< Empty when it loaded.
	size_t Bytes() const { return pixels.size(); }
};

/// Reads a PNG, a JPEG or anything else Windows knows that is already in memory. A side longer than `most` pixels is halved until it fits.
Image ReadImage( const unsigned char* data, size_t size, int most = 4096 );
std::shared_ptr< Image > LoadImageFile( const std::string& path );
std::vector< char > ReadFileBytes( const std::string& path );

/// The file of this name. Names come in UTF-8; one that is not, from an old exporter, is read as this computer writes them.
std::filesystem::path PathOf( const std::string& name );
/// The other way round, for looking at a name. It never throws.
std::wstring Wide( const std::filesystem::path& path );

/// Whether there is such a file. A drive on the network that does not answer counts as empty after a second, until it does.
bool IsThere( const std::filesystem::path& file );

/// The file as given or, when it is not there, the file of that name in `folder` beside this plugin: compositions name
/// their files without a path and so open on every computer. An empty name gives the first file of the folder.
std::string FindFile( const std::string& path, const wchar_t* folder, const wchar_t* extension );

/// Files can lie inside the plugin itself: "inside:mic". An effect looks for them in 3Dster.dll beside it as well.
bool IsInside( const std::string& path );
size_t FileSize( const std::string& path );

/// The name of the lighter version of a model file, for many copies at once, and the file a name stands for.
std::string ForCrowd( const std::string& path );
bool IsForCrowd( const std::string& name );
std::string FileOf( const std::string& name );

#ifndef _WIN32
/// The path of a file in Contents/Resources of this bundle.
std::string InBundle( const std::string& name );
#endif

/// Tells two versions of the same file apart.
std::string Stamp( const std::string& path );

/// What lies in a folder. Empty when it cannot be read: unlike the standard loop this never throws.
std::vector< std::filesystem::directory_entry > Entries( const std::filesystem::path& folder );

/// Runs work( from, to ) for all of 0...count, on several threads when somebody is waiting for the result.
extern thread_local bool inNoHurry;
void Share( size_t count, const std::function< void( size_t, size_t ) >& work );

/// Reads on a thread of its own, so that a clip can start without holding up the picture. Clips that show the same file
/// share one copy, and one reading of it.
template< class T >
class Reader
{
public:
	using Result = std::shared_ptr< T >;
	using Job = std::shared_future< Result >;
	using Load = Result ( * )( const std::string& );

	static Job Read( const std::string& path, Load load )
	{
		State& s = Shared();
		const std::string key = path + Stamp( path );
		std::lock_guard< std::mutex > hold( s.lock );
		if( const Result known = s.known[ key ].lock() )
			return Ready( known );
		const auto old = s.reading.find( key );
		if( old != s.reading.end() )
		{
			if( s.later )//It may be read out of everybody's way: now somebody waits.
				SetThreadPriority( s.later, THREAD_PRIORITY_BELOW_NORMAL );
			return old->second;
		}
		//Not std::async: the last holder of an async future waits for it, and that could be the thread itself. The thread
		//holds the DLL while it reads, so that Resolume can drop the plugin at any moment, and lets go as its last act.
		auto work = std::make_unique< Work >();
		for( auto waiting = s.queue.begin(); waiting != s.queue.end(); ++waiting )
			if( ( *waiting )->key == key )//Its turn is now.
			{
				work = std::move( *waiting );
				s.queue.erase( waiting );
				break;
			}
		if( !work->job.valid() )
			work->job = work->done.get_future().share();
		work->path = path;
		work->key = key;
		work->load = load;
		const Job job = work->job;
		//Only while it can hold the plugin in memory: the show may be closed before it is done.
		const HANDLE thread = GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast< LPCWSTR >( &Now ), &work->self )
			? CreateThread( nullptr, 0, &Now, work.get(), 0, nullptr ) : nullptr;
		if( !thread )
		{
			if( work->self )
				FreeLibrary( work->self );
			return Ready( Failed() );
		}
		CloseHandle( thread );
		work.release();
		s.reading[ key ] = job;
		return job;
	}

	/// Reads a file that will probably be needed: after those asked for earlier, one at a time, out of everybody's way.
	/// Hold on to the job to keep the result, and to `wish` as long as it is wanted. The result can be empty: then ask with Read().
	static Job Ahead( const std::string& path, Load load, const std::shared_ptr< int >& wish )
	{
		State& s = Shared();
		const std::string key = path + Stamp( path );
		std::lock_guard< std::mutex > hold( s.lock );
		if( const Result known = s.known[ key ].lock() )
			return Ready( known );
		const auto old = s.reading.find( key );
		if( old != s.reading.end() )
			return old->second;
		for( const auto& waiting : s.queue )
			if( waiting->key == key )
			{
				waiting->wishes.push_back( wish );
				return waiting->job;
			}
		auto work = std::make_unique< Work >();
		work->job = work->done.get_future().share();
		work->path = path;
		work->key = key;
		work->load = load;
		work->wishes.push_back( wish );
		const Job job = work->job;
		if( !s.busy )
		{
			HMODULE self = nullptr;
			const HANDLE thread = GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast< LPCWSTR >( &Later ), &self )
				? CreateThread( nullptr, 0, &Later, self, 0, nullptr ) : nullptr;
			if( !thread )
			{
				if( self )
					FreeLibrary( self );
				return {};
			}
			s.later = thread;
			s.busy = true;
		}
		s.queue.push_back( std::move( work ) );
		return job;
	}

	/// Its contents are about to go: whoever asks for this file from now on gets a new reading.
	static void Forget( const Result& result )
	{
		State& s = Shared();
		std::lock_guard< std::mutex > hold( s.lock );
		for( auto i = s.known.begin(); i != s.known.end(); )
		{
			const Result known = i->second.lock();
			i = !known || known == result ? s.known.erase( i ) : std::next( i );
		}
	}

private:
	struct Work
	{
		std::string path, key;
		Load load = nullptr;
		std::promise< Result > done;
		Job job;
		std::vector< std::weak_ptr< int > > wishes;
		HMODULE self = nullptr;
	};
	struct State
	{
		std::mutex lock;
		std::map< std::string, std::weak_ptr< T > > known;
		std::map< std::string, Job > reading;
		std::deque< std::unique_ptr< Work > > queue;
		bool busy = false;///< Somebody works through the queue.
		HANDLE later = nullptr;///< This thread.
	};
	static State& Shared()
	{
		static State& state = *new State;//Never taken apart: when Resolume ends, a thread may still be reading.
		return state;
	}
	static Job Ready( const Result& result )
	{
		std::promise< Result > ready;
		ready.set_value( result );
		return ready.get_future().share();
	}
	static Result Failed()
	{
		const Result failed = std::make_shared< T >();
		failed->error = "could not be loaded";
		return failed;
	}
	static void Do( Work& work )
	{
		Result result;
		try
		{
			result = work.load( work.path );
		}
		catch( ... )
		{
			result = Failed();
		}
		State& s = Shared();
		{
			std::lock_guard< std::mutex > hold( s.lock );
			for( auto i = s.known.begin(); i != s.known.end(); )//Or every file there ever was would stay in the list.
				i = i->second.expired() ? s.known.erase( i ) : std::next( i );
			if( result && result->error.empty() )//A failed one is read again when asked again: what was missing may be there.
				s.known[ work.key ] = result;
			s.reading.erase( work.key );
		}
		work.done.set_value( result );
	}
	static DWORD WINAPI Now( void* p )
	{
		SetThreadPriority( GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL );//The picture comes first, on a slow computer too.
		HMODULE self = nullptr;
		{
			const std::unique_ptr< Work > work( static_cast< Work* >( p ) );
			self = work->self;
			Do( *work );
		}
		if( self )
			FreeLibraryAndExitThread( self, 0 );
		return 0;
	}
	static DWORD WINAPI Later( void* self )
	{
		inNoHurry = true;
		for( State& s = Shared();; )
		{
			std::unique_ptr< Work > work;
			{
				std::lock_guard< std::mutex > hold( s.lock );
				SetThreadPriority( GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL );
				if( s.queue.empty() )
				{
					s.busy = false;
					CloseHandle( s.later );
					s.later = nullptr;
					break;
				}
				work = std::move( s.queue.front() );
				s.queue.pop_front();
				size_t all = 0;
				for( const auto& k : s.known )
					if( const Result live = k.second.lock() )
						all += live->Bytes();
				const bool wanted = std::any_of( work->wishes.begin(), work->wishes.end(), []( const std::weak_ptr< int >& w ) { return !w.expired(); } );
				if( !wanted || all > kMostAhead )
				{
					work->done.set_value( nullptr );
					continue;
				}
				s.reading[ work->key ] = work->job;
			}
			Do( *work );
		}
		if( self )
			FreeLibraryAndExitThread( static_cast< HMODULE >( self ), 0 );
		return 0;
	}
	static const size_t kMostAhead = size_t( 1 ) << 30;
};
