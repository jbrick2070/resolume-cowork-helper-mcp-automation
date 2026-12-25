#pragma once
#include <Windows.h>
#include <mmsystem.h>
#include <cstdint>
#include <map>
#include <mutex>
#include <string>
#include <vector>

/// An APC40 mkII. Messages queue up on the driver's thread and are read once a frame.
class Midi
{
public:
	struct Message
	{
		int status, channel, number, value;//status 0x90 = pressed, 0x80 = released, 0xB0 = moved
	};
	Midi();
	~Midi();
	std::vector< Message > Read();
	void Light( int channel, int note, int colour );//Sent only when it changes.
	std::string status;

private:
	static void CALLBACK Receive( HMIDIIN, UINT message, DWORD_PTR self, DWORD_PTR data, DWORD_PTR );
	HMIDIIN in = nullptr;
	HMIDIOUT out = nullptr;
	std::mutex lock;
	std::vector< Message > queue;
	std::map< int, int > lit;
};
