#include "Desktop.h"
#ifndef _WIN32

bool desktop::Hear( std::vector< float >& )
{
	return false;
}

#else
#include "Ears.h"
#include <Windows.h>
#include <atomic>
#include <audioclient.h>
#include <chrono>
#include <complex>
#include <mmdeviceapi.h>
#include <mutex>
#include <string>
#include <wrl/client.h>
using Microsoft::WRL::ComPtr;

namespace
{
const int64_t kPatience = 3000;///< Milliseconds without a question: then it stops listening.

struct State
{
	std::mutex lock;///< Held only to copy.
	std::vector< float > notes = std::vector< float >( Ears::kBins );
	std::atomic< bool > busy{ false };
	std::atomic< int64_t > asked{ 0 };///< When a clip last wanted to know.
};
State& Mine()
{
	static State& state = *new State;//Never taken apart: when Resolume ends, the thread may still be listening.
	return state;
}

int64_t Now() { return std::chrono::duration_cast< std::chrono::milliseconds >( std::chrono::steady_clock::now().time_since_epoch() ).count(); }
bool Wanted() { return Now() - Mine().asked < kPatience; }

void Fft( std::vector< std::complex< float > >& a )
{
	const size_t n = a.size();
	for( size_t i = 1, j = 0; i < n; ++i )
	{
		size_t bit = n >> 1;
		for( ; j & bit; bit >>= 1 )
			j ^= bit;
		j ^= bit;
		if( i < j )
			std::swap( a[ i ], a[ j ] );
	}
	for( size_t len = 2; len <= n; len <<= 1 )
	{
		const std::complex< float > turn = std::polar( 1.0f, -6.2831853f / float( len ) );
		for( size_t i = 0; i < n; i += len )
		{
			std::complex< float > w = 1.0f;
			for( size_t k = i; k < i + len / 2; ++k, w *= turn )
			{
				const auto odd = a[ k + len / 2 ] * w;
				a[ k + len / 2 ] = a[ k ] - odd;
				a[ k ] += odd;
			}
		}
	}
}

/// The last moments of the sound, about a twentieth of a second at any sample rate.
class Ring
{
public:
	explicit Ring( double sampleRate ) :
		rate( sampleRate )
	{
		size_t size = 2048;
		while( rate / double( size ) > 30.0 )
			size *= 2;
		ring.resize( size );
		work.resize( size );
	}
	void Add( float v )
	{
		ring[ head ] = v;
		head = ( head + 1 ) % ring.size();
	}
	/// As Resolume hands it over: evenly spread from 0 to 22 kHz.
	void Split( std::vector< float >& notes )
	{
		const size_t size = ring.size();
		for( size_t i = 0; i < size; ++i )
			work[ i ] = ring[ ( head + i ) % size ] * ( 0.5f - 0.5f * std::cos( 6.2831853f * float( i ) / float( size ) ) );
		Fft( work );
		const double step = 22050.0 / double( notes.size() ) * double( size ) / rate;//So many of ours are one of theirs.
		for( size_t b = 0; b < notes.size(); ++b )
		{
			const size_t from = std::max< size_t >( 1, size_t( double( b ) * step ) ), to = std::min( size / 2, std::max( from + 1, size_t( double( b + 1 ) * step ) ) );
			float sum = 0.0f;
			for( size_t i = from; i < to; ++i )
				sum += std::abs( work[ i ] );
			notes[ b ] = from < to ? sum * 4.0f / float( size ) / float( to - from ) : 0.0f;
		}
	}

private:
	double rate;
	std::vector< float > ring;
	std::vector< std::complex< float > > work;
	size_t head = 0;
};

void Tell( std::vector< float >& notes )
{
	State& s = Mine();
	std::lock_guard< std::mutex > hold( s.lock );
	s.notes = notes;
}

std::wstring NameOf( IMMDevice* device )
{
	LPWSTR id = nullptr;
	std::wstring name;
	if( device && SUCCEEDED( device->GetId( &id ) ) && id )
		name = id;
	CoTaskMemFree( id );
	return name;
}

/// Listens to the loudspeakers that Windows plays to, until they go away, others are chosen or nobody wants to know any more.
void Listen()
{
	ComPtr< IMMDeviceEnumerator > devices;
	ComPtr< IMMDevice > device;
	ComPtr< IAudioClient > client;
	ComPtr< IAudioCaptureClient > capture;
	if( FAILED( CoCreateInstance( __uuidof( MMDeviceEnumerator ), nullptr, CLSCTX_ALL, IID_PPV_ARGS( &devices ) ) )
		|| FAILED( devices->GetDefaultAudioEndpoint( eRender, eConsole, &device ) )
		|| FAILED( device->Activate( __uuidof( IAudioClient ), CLSCTX_ALL, nullptr, &client ) ) )
		return;
	WAVEFORMATEX* format = nullptr;
	if( FAILED( client->GetMixFormat( &format ) ) || !format )
		return;
	const int channels = format->nChannels, rate = int( format->nSamplesPerSec ), bits = format->wBitsPerSample;
	const HRESULT open = client->Initialize( AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK, 1000000, 0, format, nullptr );
	CoTaskMemFree( format );
	//The Windows mixer always runs in 32-bit float.
	if( FAILED( open ) || channels < 1 || rate < 8000 || bits != 32 || FAILED( client->GetService( IID_PPV_ARGS( &capture ) ) ) || FAILED( client->Start() ) )
		return;

	const std::wstring here = NameOf( device.Get() );
	Ring ring( rate );
	std::vector< float > notes( Ears::kBins );
	bool silent = false;
	int64_t heard = Now(), looked = heard;
	while( Wanted() )
	{
		Sleep( 12 );
		bool fresh = false;
		for( UINT32 frames = 0;; )
		{
			if( FAILED( capture->GetNextPacketSize( &frames ) ) )
				return;
			if( frames == 0 )
				break;
			BYTE* data = nullptr;
			DWORD flags = 0;
			if( FAILED( capture->GetBuffer( &data, &frames, &flags, nullptr, nullptr ) ) )
				return;
			const float* sample = flags & AUDCLNT_BUFFERFLAGS_SILENT ? nullptr : reinterpret_cast< const float* >( data );
			for( UINT32 i = 0; i < frames; ++i )
			{
				float sum = 0.0f;
				for( int c = 0; c < channels && sample; ++c )
					sum += *sample++;
				ring.Add( sum / float( channels ) );
			}
			capture->ReleaseBuffer( frames );
			fresh = true;
		}
		const int64_t now = Now();
		if( fresh )
		{
			heard = now;
			silent = false;
			ring.Split( notes );
			Tell( notes );
		}
		else if( !silent && now - heard > 100 )//While nothing plays, nothing comes at all.
		{
			silent = true;
			std::fill( notes.begin(), notes.end(), 0.0f );
			Tell( notes );
		}
		if( now - looked > 2000 )//Somebody has plugged in headphones: the old loudspeakers stay there and are silent for ever.
		{
			looked = now;
			ComPtr< IMMDevice > chosen;
			if( FAILED( devices->GetDefaultAudioEndpoint( eRender, eConsole, &chosen ) ) || NameOf( chosen.Get() ) != here )
				return;
		}
	}
}

void Work()
{
	const bool com = SUCCEEDED( CoInitializeEx( nullptr, COINIT_MULTITHREADED ) );
	while( Wanted() )
	{
		Listen();
		std::vector< float > nothing( Ears::kBins );
		Tell( nothing );
		for( int i = 0; i < 20 && Wanted(); ++i )//Without loudspeakers it looks again once a second.
			Sleep( 50 );
	}
	if( com )
		CoUninitialize();
}

/// The thread holds the plugin in memory while it runs, so that Resolume can drop it at any moment.
DWORD WINAPI Run( void* self )
{
	State& s = Mine();
	do
	{
		try
		{
			Work();
		}
		catch( ... )
		{
			Sleep( 50 );
		}
		s.busy = false;
	} while( Wanted() && !s.busy.exchange( true ) );//Somebody asked while it was on its way out.
	if( self )
		FreeLibraryAndExitThread( static_cast< HMODULE >( self ), 0 );
	return 0;
}
}// namespace

bool desktop::Hear( std::vector< float >& notes )
{
	State& s = Mine();
	s.asked = Now();
	if( !s.busy.exchange( true ) )
	{
		HMODULE self = nullptr;
		const HANDLE thread = GetModuleHandleExW( GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast< LPCWSTR >( &Run ), &self ) ? CreateThread( nullptr, 0, &Run, self, 0, nullptr ) : nullptr;
		if( thread )
			CloseHandle( thread );
		else
		{
			s.busy = false;
			if( self )
				FreeLibrary( self );
		}
	}
	std::lock_guard< std::mutex > hold( s.lock );
	notes = s.notes;
	return true;
}
#endif
