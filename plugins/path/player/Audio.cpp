#include "Audio.h"
#include <Windows.h>
#include <audioclient.h>
#include <mmdeviceapi.h>
#include <algorithm>
#include <cmath>
#include <complex>
#include <wrl/client.h>
using Microsoft::WRL::ComPtr;

namespace
{
const int WINDOW = 2048;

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

double Now()
{
	LARGE_INTEGER t, f;
	QueryPerformanceCounter( &t );
	QueryPerformanceFrequency( &f );
	return double( t.QuadPart ) / double( f.QuadPart );
}
}// namespace

Audio::Audio() :
	ring( WINDOW, 0.0f ), thread( &Audio::Listen, this )
{
}

Audio::~Audio()
{
	running = false;
	thread.join();
}

void Audio::Listen()
{
	CoInitializeEx( nullptr, COINIT_MULTITHREADED );
	while( running )
	{
		ComPtr< IMMDeviceEnumerator > devices;
		ComPtr< IMMDevice > device;
		ComPtr< IAudioClient > client;
		ComPtr< IAudioCaptureClient > capture;
		WAVEFORMATEX* format = nullptr;
		HRESULT ok = CoCreateInstance( __uuidof( MMDeviceEnumerator ), nullptr, CLSCTX_ALL, IID_PPV_ARGS( &devices ) );
		if( SUCCEEDED( ok ) )
			ok = devices->GetDefaultAudioEndpoint( eRender, eConsole, &device );
		if( SUCCEEDED( ok ) )
			ok = device->Activate( __uuidof( IAudioClient ), CLSCTX_ALL, nullptr, &client );
		if( SUCCEEDED( ok ) )
			ok = client->GetMixFormat( &format );
		if( SUCCEEDED( ok ) )
			ok = client->Initialize( AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK, 1000000, 0, format, nullptr );
		if( SUCCEEDED( ok ) )
			ok = client->GetService( IID_PPV_ARGS( &capture ) );
		if( SUCCEEDED( ok ) )
			ok = client->Start();

		//The Windows mixer always runs in 32-bit float. The loop ends when the device goes away, and we start over.
		const int channels = format ? format->nChannels : 0;
		if( format )
			sampleRate = format->nSamplesPerSec;
		while( running && SUCCEEDED( ok ) )
		{
			Sleep( 5 );
			UINT32 frames = 0;
			while( SUCCEEDED( ok = capture->GetNextPacketSize( &frames ) ) && frames > 0 )
			{
				BYTE* data;
				DWORD flags;
				if( FAILED( ok = capture->GetBuffer( &data, &frames, &flags, nullptr, nullptr ) ) )
					break;
				{
					std::lock_guard< std::mutex > hold( lock );
					for( UINT32 i = 0; i < frames; ++i, head = ( head + 1 ) % WINDOW )
					{
						float sum = 0.0f;
						for( int c = 0; c < channels && !( flags & AUDCLNT_BUFFERFLAGS_SILENT ); ++c )
							sum += reinterpret_cast< const float* >( data )[ i * channels + c ];
						ring[ head ] = sum / float( std::max( channels, 1 ) );
					}
					heard = Now();
				}
				capture->ReleaseBuffer( frames );
			}
		}
		CoTaskMemFree( format );
		for( int i = 0; i < 20 && running; ++i )
			Sleep( 50 );
	}
	CoUninitialize();
}

Bands Audio::Analyse()
{
	std::vector< std::complex< float > > a( WINDOW );
	{
		std::lock_guard< std::mutex > hold( lock );
		if( Now() - heard > 0.1 )//Loopback sends nothing at all while nothing plays.
			return {};
		for( int i = 0; i < WINDOW; ++i )
			a[ i ] = ring[ ( head + i ) % WINDOW ] * ( 0.5f - 0.5f * std::cos( 6.2831853f * float( i ) / WINDOW ) );
	}
	Fft( a );
	auto band = [ & ]( float from, float to ) {
		const int lo = std::max( 1, int( from * WINDOW / sampleRate ) ), hi = std::min( WINDOW / 2, int( to * WINDOW / sampleRate ) + 1 );
		float energy = 0.0f;
		for( int i = lo; i < hi; ++i )
			energy += std::norm( a[ i ] );
		return std::sqrt( energy ) / WINDOW;
	};
	return { band( 30, 140 ), band( 250, 2000 ), band( 4000, 14000 ), band( 30, 14000 ) };
}

Bands Audio::Read( double dt, float gain )
{
	const Bands now = Analyse();
	auto follow = [ & ]( float value, float& top, float& out ) {
		//Measured against the loudest of the last ten seconds or so, so quiet and loud tracks move the picture alike.
		top = std::max( { value, top * float( std::exp( -dt / 10.0 ) ), 0.002f } );
		const float target = std::min( std::pow( value / top, 1.6f ) * gain, 1.0f );
		out = target > out ? target : out + ( target - out ) * float( 1.0 - std::exp( -dt / 0.16 ) );
	};
	follow( now.bass, peak.bass, smooth.bass );
	follow( now.mid, peak.mid, smooth.mid );
	follow( now.high, peak.high, smooth.high );
	follow( now.level, peak.level, smooth.level );
	return smooth;
}
