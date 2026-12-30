#include "Audio.h"
#ifdef _WIN32
#include <Windows.h>
#include <audioclient.h>
#include <mmdeviceapi.h>
#endif
#include <algorithm>
#include <cmath>
#include <complex>
#include <cstring>
#include <filesystem>
#include <fstream>
#ifdef _WIN32
#include <wrl/client.h>
using Microsoft::WRL::ComPtr;
#endif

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

/// The bands of a moment, and all its notes. An empty window is silence.
Bands Split( const std::vector< float >& window, double sampleRate, std::vector< float >& notes )
{
	notes.assign( WINDOW / 2, 0.0f );
	if( window.empty() )
		return { 0, 0, 0, 0, &notes };
	std::vector< std::complex< float > > a( WINDOW );
	for( int i = 0; i < WINDOW; ++i )
		a[ i ] = window[ i ] * ( 0.5f - 0.5f * std::cos( 6.2831853f * float( i ) / WINDOW ) );
	Fft( a );
	for( size_t i = 0; i < notes.size(); ++i )
		notes[ i ] = std::abs( a[ i ] ) * 4.0f / WINDOW;
	auto band = [ & ]( float from, float to ) {
		const int lo = std::max( 1, int( from * WINDOW / sampleRate ) ), hi = std::min( WINDOW / 2, int( to * WINDOW / sampleRate ) + 1 );
		float energy = 0.0f;
		for( int i = lo; i < hi; ++i )
			energy += std::norm( a[ i ] );
		return std::sqrt( energy ) / WINDOW;
	};
	return { band( 30, 140 ), band( 250, 2000 ), band( 4000, 14000 ), band( 30, 14000 ), &notes };
}

/// Quick to rise, slow to fall.
Bands Follow( const Bands& now, double dt, float gain, Bands& peak, Bands& smooth )
{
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
	smooth.notes = now.notes;
	return smooth;
}

#ifdef _WIN32
double Now()
{
	LARGE_INTEGER t, f;
	QueryPerformanceCounter( &t );
	QueryPerformanceFrequency( &f );
	return double( t.QuadPart ) / double( f.QuadPart );
}

/// The mixer's sound as it is read here: 32-bit float, at 8 kHz or more.
bool FloatFormat( const WAVEFORMATEX& f )
{
	const bool real = f.wFormatTag == WAVE_FORMAT_IEEE_FLOAT ||
					  ( f.wFormatTag == WAVE_FORMAT_EXTENSIBLE && f.cbSize >= 22 && reinterpret_cast< const WAVEFORMATEXTENSIBLE& >( f ).SubFormat.Data1 == WAVE_FORMAT_IEEE_FLOAT );
	return real && f.wBitsPerSample == 32 && f.nChannels > 0 && f.nSamplesPerSec >= 8000;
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
#endif
}// namespace

#ifdef _WIN32//The tests on the Mac hear a file, never the computer.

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
		if( SUCCEEDED( ok ) && !FloatFormat( *format ) )
			ok = AUDCLNT_E_UNSUPPORTED_FORMAT;
		if( SUCCEEDED( ok ) )
			ok = client->Initialize( AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK, 1000000, 0, format, nullptr );
		if( SUCCEEDED( ok ) )
			ok = client->GetService( IID_PPV_ARGS( &capture ) );
		if( SUCCEEDED( ok ) )
			ok = client->Start();

		//The loop ends when the device goes away or another one is chosen, and we start over.
		const int channels = format ? format->nChannels : 0;
		if( SUCCEEDED( ok ) )
		{
			std::lock_guard< std::mutex > hold( lock );
			sampleRate = format->nSamplesPerSec;
		}
		const std::wstring here = NameOf( device.Get() );
		double looked = Now();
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
						ring[ head ] = std::isfinite( sum ) ? sum / float( channels ) : 0.0f;
					}
					heard = Now();
				}
				capture->ReleaseBuffer( frames );
			}
			if( Now() - looked > 1.0 )//Headphones plugged in: the old loudspeakers stay there and are silent for ever.
			{
				looked = Now();
				ComPtr< IMMDevice > chosen;
				if( FAILED( devices->GetDefaultAudioEndpoint( eRender, eConsole, &chosen ) ) || NameOf( chosen.Get() ) != here )
					break;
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
	std::vector< float > window( WINDOW );
	double rate;
	{
		std::lock_guard< std::mutex > hold( lock );
		rate = sampleRate;
		if( Now() - heard > 0.1 )//Loopback sends nothing at all while nothing plays.
			window.clear();
		for( size_t i = 0; i < window.size(); ++i )
			window[ i ] = ring[ ( head + i ) % WINDOW ];
	}
	return Split( window, rate, notes );
}

Bands Audio::Read( double dt, float gain )
{
	return Follow( Analyse(), dt, gain, peak, smooth );
}
#endif

bool Song::Open( const std::string& file )
{
	std::ifstream in( std::filesystem::u8path( file ), std::ios::binary );
	const std::vector< char > all( ( std::istreambuf_iterator< char >( in ) ), {} );
	const auto number = [ & ]( size_t at, int bytes ) {
		unsigned v = 0;
		std::memcpy( &v, all.data() + at, size_t( bytes ) );
		return v;
	};
	if( all.size() < 44 || std::memcmp( all.data(), "RIFF", 4 ) )
		return false;
	unsigned channels = 0, bits = 0;
	for( size_t at = 12; at + 8 <= all.size(); )
	{
		const size_t size = std::min< size_t >( number( at + 4, 4 ), all.size() - at - 8 );
		if( !std::memcmp( all.data() + at, "fmt ", 4 ) && size >= 16 )
		{
			channels = number( at + 10, 2 );
			sampleRate = number( at + 12, 4 );
			bits = number( at + 22, 2 );
		}
		if( !std::memcmp( all.data() + at, "data", 4 ) && channels > 0 && bits == 16 )
			for( size_t i = at + 8; i + 2 * channels <= at + 8 + size; i += 2 * channels )
			{
				float sum = 0.0f;
				for( unsigned c = 0; c < channels; ++c )
					sum += short( number( i + 2 * c, 2 ) ) / 32768.0f;
				sound.push_back( sum / float( channels ) );
			}
		at += 8 + size + ( size & 1 );
	}
	return !sound.empty();
}

Bands Song::At( double time, float gain )
{
	if( last < 0.0 || time < last )
		smooth = peak = Bands();
	const double dt = last < 0.0 || time < last ? 1.0 / 60.0 : time - last;
	last = time;
	std::vector< float > window( WINDOW );
	const size_t from = size_t( std::max( time, 0.0 ) * sampleRate );
	for( size_t i = 0; i < window.size(); ++i )
		window[ i ] = sound[ ( from + i ) % sound.size() ];
	return Follow( Split( window, sampleRate, notes ), dt, gain, peak, smooth );
}
