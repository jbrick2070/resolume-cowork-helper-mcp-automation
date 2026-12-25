#include "Midi.h"
#include <cstring>

Midi::Midi() :
	status( "no APC40" )
{
	for( UINT i = 0; i < midiInGetNumDevs(); ++i )
	{
		MIDIINCAPSA caps;
		if( midiInGetDevCapsA( i, &caps, sizeof caps ) || !std::strstr( caps.szPname, "APC40" ) )
			continue;
		if( midiInOpen( &in, i, DWORD_PTR( Receive ), DWORD_PTR( this ), CALLBACK_FUNCTION ) )
		{
			in = nullptr;
			status = "APC40 is in use by another program";
			continue;
		}
		midiInStart( in );
		status = "APC40";
		break;
	}
	for( UINT i = 0; in && i < midiOutGetNumDevs(); ++i )
	{
		MIDIOUTCAPSA caps;
		if( !midiOutGetDevCapsA( i, &caps, sizeof caps ) && std::strstr( caps.szPname, "APC40" ) && !midiOutOpen( &out, i, 0, 0, CALLBACK_NULL ) )
			break;
		out = nullptr;
	}
}

Midi::~Midi()
{
	for( const auto& light : lit )
		if( out && light.second )
			midiOutShortMsg( out, 0x90 | light.first );
	if( out )
		midiOutClose( out );
	if( in )
	{
		midiInStop( in );
		midiInClose( in );
	}
}

void CALLBACK Midi::Receive( HMIDIIN, UINT message, DWORD_PTR self, DWORD_PTR data, DWORD_PTR )
{
	if( message != MIM_DATA )
		return;
	Midi& midi = *reinterpret_cast< Midi* >( self );
	Message m = { int( data & 0xF0 ), int( data & 0x0F ) + 1, int( data >> 8 & 0x7F ), int( data >> 16 & 0x7F ) };
	if( m.status == 0x90 && m.value == 0 )
		m.status = 0x80;
	std::lock_guard< std::mutex > hold( midi.lock );
	midi.queue.push_back( m );
}

std::vector< Midi::Message > Midi::Read()
{
	std::lock_guard< std::mutex > hold( lock );
	std::vector< Message > taken;
	taken.swap( queue );
	return taken;
}

void Midi::Light( int channel, int note, int colour )
{
	const int key = ( channel - 1 ) | note << 8;
	if( !out || ( lit.count( key ) && lit[ key ] == colour ) )
		return;
	lit[ key ] = colour;
	midiOutShortMsg( out, 0x90 | key | colour << 16 );
}
