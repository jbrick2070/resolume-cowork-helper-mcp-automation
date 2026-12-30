#include "Update.h"
#include "Files.h"
#include <algorithm>
#include <array>
#include <atomic>
#include <cctype>
#include <chrono>
#include <cstdlib>
#include <ctime>
#include <fstream>
#include <vector>
#ifdef _WIN32
#include <shellapi.h>
#include <winhttp.h>
#else
#include <CoreServices/CoreServices.h>
#include <curl/curl.h>
#include <fcntl.h>
#include <sys/file.h>
#include <unistd.h>
#endif

#define PATH_WIDER( text ) L##text
#define PATH_WIDE( text ) PATH_WIDER( text )
namespace fs = std::filesystem;

namespace
{
//Each of them one piece of text: PATH_WIDE() takes no more.
#define DSTER_HOST "api.github.com"
#define DSTER_ASK "/repos/jbrick2070/resolume-cowork-helper-mcp-automation/releases?per_page=100"
#define DSTER_PAGE "https://jbrick2070.github.io/resolume-cowork-helper-mcp-automation/3dster/"
const char kTag[] = "3dster-";
//How the file for this system ends. A release counts only once that is there: the two are not always uploaded together.
#ifdef _WIN32
const char kEnding[] = "-setup.exe";
#else
const char kEnding[] = "-mac.dmg";
#endif
const int64_t kDay = 24 * 60 * 60, kHour = 60 * 60;
const size_t kMostAnswer = size_t( 4 ) << 20;
const int kPatience = 5;///< Seconds, for all of it.

struct Known
{
	int64_t asked = 0;
	std::string latest;
};

struct State
{
	std::mutex lock;///< Held only to copy.
	std::string latest;
	std::string heard;///< An answer that could not be written: kept for this run.
	bool on = true;
	bool unsaved = false;///< The hand has switched, and the disk does not know yet.
	fs::file_time_type when;///< When it did.
	bool alone = false;  ///< The disk did not take it: then it counts until Resolume ends.
	std::atomic< unsigned int > changes{ 0 };
	std::atomic< bool > busy{ false }, press{ false }, again{ false };
	std::atomic< int64_t > looked{ -1000000 };///< Seconds of the clock that never jumps.
};
State& Mine()
{
	static State& state = *new State;//Never taken apart: when Resolume ends, the thread may still be waiting for an answer.
	return state;
}

int64_t Steady() { return std::chrono::duration_cast< std::chrono::seconds >( std::chrono::steady_clock::now().time_since_epoch() ).count(); }

/// For tests, and for whoever wants it silent on many computers at once: nothing is read, written or asked.
bool Silent()
{
	static const bool silent = [] {
#ifdef _WIN32
		return GetEnvironmentVariableW( L"DSTER_OFFLINE", nullptr, 0 ) > 0;
#else
		return std::getenv( "DSTER_OFFLINE" ) != nullptr;
#endif
	}();
	return silent;
}

/// Not in the cache: a Mac may empty that, and then would forget that it was switched off.
fs::path Place()
{
#ifdef _WIN32
	wchar_t place[ MAX_PATH ] = L"";
	const DWORD n = GetEnvironmentVariableW( L"LOCALAPPDATA", place, MAX_PATH );
	return n == 0 || n >= MAX_PATH ? fs::path() : fs::path( place ) / L"3Dster" / L"updates.txt";
#else
	const char* const home = std::getenv( "HOME" );
	return home && home[ 0 ] == '/' ? fs::path( home ) / "Library" / "Application Support" / "3Dster" / "updates.txt" : fs::path();
#endif
}

bool Numbers( const std::string& text, std::array< int, 3 >& out )
{
	size_t at = 0;
	for( int i = 0; i < 3; ++i )
	{
		int digits = 0, value = 0;
		for( ; at < text.size() && text[ at ] >= '0' && text[ at ] <= '9'; ++at, ++digits )
			if( digits < 5 )
				value = value * 10 + ( text[ at ] - '0' );
		if( digits < 1 || digits > 4 )
			return false;
		out[ size_t( i ) ] = value;
		if( i < 2 && ( at >= text.size() || text[ at++ ] != '.' ) )
			return false;
	}
	return at == text.size();
}

/// Switched off is a file of its own beside it, which is there or not. So no other clip, plugin or program that writes what it
/// has heard can ever switch it on again.
fs::path OffPlace( const fs::path& file ) { return file.parent_path() / "updates-off.txt"; }

Known Read( const fs::path& file )
{
	Known k;
	std::ifstream in( file );
	std::string word;
	std::array< int, 3 > numbers;
	for( int i = 0; i < 16 && in >> word; ++i )
		if( word == "asked" )
			in >> k.asked;
		else if( word == "latest" && in >> word && Numbers( word, numbers ) )
			k.latest = word;
	return k;
}

/// Beside it first and then in its place, so that nobody ever reads half of it.
bool Write( const fs::path& file, const Known& k )
{
	std::error_code problem;
	fs::create_directories( file.parent_path(), problem );
	fs::path part = file;
	part += "." + std::to_string( GetCurrentProcessId() ) + "-" + std::to_string( GetCurrentThreadId() );
	{
		std::ofstream out( part, std::ios::trunc );
		out << "asked " << k.asked << "\n";
		if( !k.latest.empty() )
			out << "latest " << k.latest << "\n";
		out.close();
		if( !out )
		{
			fs::remove( part, problem );
			return false;
		}
	}
	fs::rename( part, file, problem );
	if( !problem )
		return true;
	std::error_code ignored;
	fs::remove( part, ignored );
	return false;
}

/// What GitHub says. status stays 0 when nobody answered.
std::string Ask( int& status )
{
	status = 0;
	std::string answer;
#ifdef _WIN32
	struct Handle
	{
		HINTERNET h;
		~Handle() { if( h ) WinHttpCloseHandle( h ); }
	};
	const auto began = std::chrono::steady_clock::now();
	const Handle session{ WinHttpOpen( PATH_WIDE( "3Dster/" ) PATH_WIDE( PATH_VERSION ), WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0 ) };
	if( !session.h )
		return answer;
	const int ms = kPatience * 1000;
	WinHttpSetTimeouts( session.h, ms, ms, ms, ms );
	const Handle line{ WinHttpConnect( session.h, PATH_WIDE( DSTER_HOST ), INTERNET_DEFAULT_HTTPS_PORT, 0 ) };
	const Handle question{ line.h ? WinHttpOpenRequest( line.h, L"GET", PATH_WIDE( DSTER_ASK ), nullptr, WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES, WINHTTP_FLAG_SECURE ) : nullptr };
	if( !question.h )
		return answer;
	DWORD without = WINHTTP_DISABLE_REDIRECTS | WINHTTP_DISABLE_COOKIES | WINHTTP_DISABLE_AUTHENTICATION;
	WinHttpSetOption( question.h, WINHTTP_OPTION_DISABLE_FEATURE, &without, sizeof( without ) );
	if( !WinHttpSendRequest( question.h, L"Accept: application/vnd.github+json", DWORD( -1 ), WINHTTP_NO_REQUEST_DATA, 0, 0, 0 ) || !WinHttpReceiveResponse( question.h, nullptr ) )
		return answer;
	DWORD code = 0, size = sizeof( code );
	if( WinHttpQueryHeaders( question.h, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX, &code, &size, WINHTTP_NO_HEADER_INDEX ) )
		status = int( code );
	char some[ 16384 ];
	for( DWORD n = 0;; )
	{
		if( !WinHttpReadData( question.h, some, sizeof( some ), &n ) || answer.size() + n > kMostAnswer || std::chrono::steady_clock::now() - began > std::chrono::seconds( 3 * kPatience ) )
			return std::string();
		if( n == 0 )
			return answer;
		answer.append( some, n );
	}
#else
	CURL* const line = curl_easy_init();
	if( !line )
		return answer;
	curl_slist* const headers = curl_slist_append( nullptr, "Accept: application/vnd.github+json" );
	curl_easy_setopt( line, CURLOPT_URL, "https://" DSTER_HOST DSTER_ASK );
	curl_easy_setopt( line, CURLOPT_USERAGENT, "3Dster/" PATH_VERSION );
	curl_easy_setopt( line, CURLOPT_HTTPHEADER, headers );
	curl_easy_setopt( line, CURLOPT_PROTOCOLS, long( CURLPROTO_HTTPS ) );
	curl_easy_setopt( line, CURLOPT_FOLLOWLOCATION, 0L );
	curl_easy_setopt( line, CURLOPT_NOSIGNAL, 1L );//Signals belong to Resolume.
	curl_easy_setopt( line, CURLOPT_TIMEOUT, long( kPatience ) );
	curl_easy_setopt( line, CURLOPT_WRITEDATA, &answer );
	curl_easy_setopt( line, CURLOPT_WRITEFUNCTION, +[]( char* data, size_t one, size_t n, void* to ) -> size_t {
		std::string& all = *static_cast< std::string* >( to );
		if( all.size() + one * n > kMostAnswer )
			return 0;
		all.append( data, one * n );
		return one * n;
	} );
	const CURLcode how = curl_easy_perform( line );
	long code = 0;
	curl_easy_getinfo( line, CURLINFO_RESPONSE_CODE, &code );
	status = int( code );
	curl_slist_free_all( headers );
	curl_easy_cleanup( line );
	return how == CURLE_OK ? answer : std::string();
#endif
}

/// One at a time at the files: 3Dster and 3Dster FX each have their own copy of all this, and there may be more programs.
struct Turn
{
#ifdef _WIN32
	HANDLE mine = CreateMutexW( nullptr, FALSE, L"Local\\3DsterUpdates" );
	bool held = false;
	explicit Turn( const fs::path& )
	{
		const DWORD how = mine ? WaitForSingleObject( mine, 5000 ) : WAIT_FAILED;
		held = how == WAIT_OBJECT_0 || how == WAIT_ABANDONED;
	}
	void End()
	{
		if( held )
			ReleaseMutex( mine );
		if( mine )
			CloseHandle( mine );
		mine = nullptr, held = false;
	}
#else
	int mine = -1;
	bool held = false;
	explicit Turn( const fs::path& file )
	{
		std::error_code problem;
		fs::create_directories( file.parent_path(), problem );
		mine = open( ( file.parent_path() / "updates.lock" ).c_str(), O_CREAT | O_RDWR | O_CLOEXEC, 0644 );
		for( int i = 0; mine >= 0 && !( held = flock( mine, LOCK_EX | LOCK_NB ) == 0 ) && i < 100; ++i )
			usleep( 50000 );
	}
	void End()
	{
		if( mine >= 0 )
			close( mine );
		mine = -1, held = false;
	}
#endif
	~Turn() { End(); }
	Turn( const Turn& ) = delete;
	Turn& operator=( const Turn& ) = delete;
};

void Show( bool on, std::string latest )
{
	State& s = Mine();
	std::lock_guard< std::mutex > hold( s.lock );
	if( update::IsNewer( s.heard, latest.empty() ? "0.0.0" : latest ) )
		latest = s.heard;
	if( s.unsaved || s.alone )//The hand was faster than the disk.
		on = s.on;
	if( s.on != on || s.latest != latest )
	{
		s.on = on;
		s.latest = latest;
		++s.changes;
	}
}

bool IsOff( const fs::path& file )
{
	std::error_code problem;
	return fs::exists( OffPlace( file ), problem ) || problem;//Not sure is off.
}

void Save( const fs::path& file )
{
	State& s = Mine();
	bool on;
	fs::file_time_type when;
	{
		std::lock_guard< std::mutex > hold( s.lock );
		if( !s.unsaved )
			return;
		s.unsaved = false;
		on = s.on;
		when = s.when;
	}
	std::error_code problem;
	if( const auto other = on ? fs::last_write_time( OffPlace( file ), problem ) : when; on && !problem && other > when )
	{
		//The other plugin was switched off after this one was switched on: the last hand counts.
		std::lock_guard< std::mutex > hold( s.lock );
		s.alone = false;
		if( !s.unsaved )
			s.on = false, ++s.changes;
		return;
	}
	problem.clear();
	if( on )
		fs::remove( OffPlace( file ), problem );
	else
	{
		fs::create_directories( file.parent_path(), problem );
		std::error_code none, ignored;
		const auto before = fs::last_write_time( OffPlace( file ), none );
		std::ofstream( OffPlace( file ) ) << "3Dster does not ask for updates while this file is here.\n";
		//It bears the time of the hand, not of the writing: a hand that switched on while this was written is the later one.
		fs::last_write_time( OffPlace( file ), !none && before > when ? before : when, ignored );
	}
	const bool there = fs::exists( OffPlace( file ), problem ), taken = !problem && there == !on;
	std::lock_guard< std::mutex > hold( s.lock );
	s.alone = !taken;
}

/// Whether it may ask, by the disk and by the hand.
bool May( const fs::path& file )
{
	State& s = Mine();
	const bool off = IsOff( file );
	std::lock_guard< std::mutex > hold( s.lock );
	return !off && s.on;
}

void Work()
{
	const fs::path file = Place();
	if( file.empty() )
		return;
	Turn turn( file );
	if( !turn.held )//Without the lock nothing: the next look, in a minute, tries again.
		return;
	Save( file );
	Known now = Read( file );
	Show( !IsOff( file ), now.latest );
	const int64_t time = int64_t( std::time( nullptr ) );
	if( !May( file ) || ( time >= now.asked && time - now.asked < kDay ) )
		return;
	//First it says that it has asked: another program, or the other plugin, then does not ask as well. If that cannot be
	//written, it does not ask at all, or it would ask every minute. It says so for an hour only: the day is for an answer that
	//could be read, also when Resolume ends before one comes.
	now.asked = time - kDay + kHour;
	if( !Write( file, now ) || !May( file ) )
		return;
#ifndef _WIN32
	static const CURLcode ready = curl_global_init( CURL_GLOBAL_DEFAULT );//Old ones cannot do this twice at once.
	if( ready != CURLE_OK )
		return;
#endif
	turn.End();
	int status = 0;
	const std::string answer = Ask( status );
	const std::optional< std::string > found = update::Newest( answer, kEnding );
	const bool good = status == 200 && found;//No answer, half of one and a refusal are all asked again.
	if( good )
	{
		now.asked = time;
		if( !found->empty() )
			now.latest = *found;
	}
	Turn again( file );
	if( !again.held )
	{
		if( good && !found->empty() )
		{
			State& s = Mine();
			std::lock_guard< std::mutex > hold( s.lock );
			s.heard = s.latest = *found;
			++s.changes;
		}
		return;
	}
	if( good && Write( file, now ) )
	{
		State& s = Mine();
		std::lock_guard< std::mutex > hold( s.lock );
		s.heard.clear();
	}
	else if( good && !found->empty() )//It could not be written: kept for this run, as without the lock.
	{
		State& s = Mine();
		std::lock_guard< std::mutex > hold( s.lock );
		s.heard = s.latest = *found;
		++s.changes;
	}
	Save( file );
	Show( !IsOff( file ), now.latest );
}

DWORD WINAPI Run( void* self )
{
	SetThreadPriority( GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL );
	State& s = Mine();
	do
	{
		s.again = false;
		try
		{
			if( s.press.exchange( false ) )
			{
#ifdef _WIN32
				const HRESULT com = CoInitializeEx( nullptr, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE );
				ShellExecuteW( nullptr, L"open", PATH_WIDE( DSTER_PAGE ), nullptr, nullptr, SW_SHOWNORMAL );
				if( SUCCEEDED( com ) )
					CoUninitialize();
#else
				if( const CFURLRef page = CFURLCreateWithString( nullptr, CFSTR( DSTER_PAGE ), nullptr ) )
				{
					LSOpenCFURLRef( page, nullptr );
					CFRelease( page );
				}
#endif
			}
			Work();
		}
		catch( ... )
		{
		}
		s.busy = false;
	} while( s.again && !s.busy.exchange( true ) );//Somebody pressed while it was at work, and may never draw another frame.
	if( self )
		FreeLibraryAndExitThread( static_cast< HMODULE >( self ), 0 );
	return 0;
}

/// Only puts the choice on the disk: the other thread may be waiting for the network just now.
DWORD WINAPI Keep( void* self )
{
	try
	{
		const fs::path file = Place();
		if( !file.empty() )
		{
			Turn turn( file );
			if( turn.held )
				Save( file );
		}
	}
	catch( ... )
	{
	}
	if( self )
		FreeLibraryAndExitThread( static_cast< HMODULE >( self ), 0 );
	return 0;
}

/// A thread that holds the plugin in memory while it runs. False: there is none.
bool Start( DWORD( WINAPI* work )( void* ) )
{
	HMODULE self = nullptr;
	if( !GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast< LPCWSTR >( work ), &self ) )
		return false;//Nothing would keep the plugin in memory under the thread.
	const HANDLE thread = CreateThread( nullptr, 0, work, self, 0, nullptr );
	if( thread )
		return CloseHandle( thread ), true;
	if( self )
		FreeLibrary( self );
	return false;
}

void Soon()
{
	State& s = Mine();
	s.again = true;
	if( s.busy.exchange( true ) )
		return;
	s.looked = Steady();
	if( !Start( &Run ) )
		s.busy = false;
}
}// namespace

void update::Moment()
{
	if( !Silent() && Steady() - Mine().looked >= 60 )
		Soon();
}

bool update::On()
{
	State& s = Mine();
	std::lock_guard< std::mutex > hold( s.lock );
	return s.on;
}

void update::Switch( bool on )
{
	State& s = Mine();
	{
		std::lock_guard< std::mutex > hold( s.lock );
		s.on = on;
		s.unsaved = true;
		s.when = fs::file_time_type::clock::now();
		++s.changes;
	}
	if( !Silent() )
	{
		Start( &Keep );//At once, however long the network takes.
		Soon();
	}
}

std::string update::Newer()
{
	State& s = Mine();
	std::lock_guard< std::mutex > hold( s.lock );
	return s.on && IsNewer( s.latest, PATH_VERSION ) ? s.latest : std::string();
}

unsigned int update::Changes() { return Mine().changes; }

void update::OpenPage()
{
	Mine().press = true;
	if( !Silent() )
		Soon();
}

bool update::IsNewer( const std::string& version, const std::string& than )
{
	std::array< int, 3 > a, b;
	return Numbers( version, a ) && Numbers( than, b ) && a > b;
}

std::optional< std::string > update::Newest( const std::string& answer, const std::string& ending )
{
	//A list of releases. Only what stands directly in one of them counts, and of its files only what stands directly in one of
	//its assets, so nothing in notes or file names can pass for a version.
	std::string best, word, key, field, tag, name, state, open;///< open: the brackets we are inside.
	std::vector< std::string > files;///< Of this release, the finished ones.
	bool release = false, wanted = false, assets = false, asset = false, whole = false;
	const size_t n = answer.size();
	const auto literal = [ & ]( size_t at, const char* what ) { return answer.compare( at, std::char_traits< char >::length( what ), what ) == 0; };
	for( size_t i = 0; i < n; ++i )
	{
		const char c = answer[ i ];
		const size_t depth = open.size();
		if( depth == 0 && c != '[' && !std::isspace( static_cast< unsigned char >( c ) ) )
			return std::nullopt;
		if( c == '"' )
		{
			word.clear();
			for( ++i; i < n && answer[ i ] != '"'; ++i )
			{
				if( answer[ i ] == '\\' )
					++i, word += '\\';//No name we look for has one.
				else if( word.size() < 64 )
					word += answer[ i ];
			}
			if( i >= n )
				return std::nullopt;
			if( depth == 2 && key == "tag_name" )
				tag = word;
			else if( depth == 4 && asset && field == "name" )
				name = word;
			else if( depth == 4 && asset && field == "state" )
				state = word;
			else if( ( depth == 2 && key.empty() ) || ( depth == 4 && field.empty() ) )
			{
				size_t next = i + 1;
				while( next < n && std::isspace( static_cast< unsigned char >( answer[ next ] ) ) )
					++next;
				if( next < n && answer[ next ] == ':' )
					( depth == 2 ? key : field ) = word;
			}
		}
		else if( c == '{' || c == '[' )
		{
			if( depth >= 32 || ( depth == 0 && whole ) )
				return std::nullopt;
			open += c;
			if( depth == 1 )
				release = wanted = c == '{', key.clear(), tag.clear(), files.clear();
			else if( depth == 2 )
				assets = release && c == '[' && key == "assets";
			else if( depth == 3 )
				asset = assets && c == '{', field.clear(), name.clear(), state.clear();
		}
		else if( c == '}' || c == ']' )
		{
			if( depth == 0 || open.back() != ( c == '}' ? '{' : '[' ) )
				return std::nullopt;
			if( depth == 4 && asset && state == "uploaded" )
				files.push_back( name );
			if( depth == 2 && release && wanted && tag.compare( 0, sizeof( kTag ) - 1, kTag ) == 0 )
			{
				const std::string version = tag.substr( sizeof( kTag ) - 1 );
				if( IsNewer( version, best.empty() ? "0.0.0" : best ) && std::find( files.begin(), files.end(), "3Dster-" + version + ending ) != files.end() )
					best = version;
			}
			open.pop_back();
			whole = open.empty();
		}
		else if( c == ',' && depth == 2 )
			key.clear();
		else if( c == ',' && depth == 4 )
			field.clear();
		else if( depth == 2 && ( key == "draft" || key == "prerelease" ) && literal( i, "true" ) )
			wanted = false;
	}
	if( !whole )
		return std::nullopt;
	return best;
}
