#pragma once
#include "Host.h"
#include <atomic>
#include <mutex>
#include <thread>

/// Listens to whatever Windows is playing and splits it into bands.
class Audio
{
public:
	Audio();
	~Audio();
	Bands Read( double dt, float gain );//Smoothed: quick to rise, slow to fall.

private:
	void Listen();
	Bands Analyse();
	std::vector< float > notes;
	std::vector< float > ring;
	size_t head = 0;
	double heard = 0.0, sampleRate = 48000.0;
	std::mutex lock;
	std::atomic< bool > running{ true };
	std::thread thread;
	Bands smooth, peak;
};

/// Plays a .wav file (16-bit) to the tests without a sound: they hear at each moment what an audience would.
class Song
{
public:
	bool Open( const std::string& file );
	Bands At( double time, float gain );//Call it with rising times.
	bool Empty() const { return sound.empty(); }

private:
	std::vector< float > sound, notes;
	double sampleRate = 44100.0, last = -1.0;
	Bands smooth, peak;
};
