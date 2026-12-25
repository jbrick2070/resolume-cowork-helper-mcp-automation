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
	std::vector< float > ring;
	size_t head = 0;
	double heard = 0.0, sampleRate = 48000.0;
	std::mutex lock;
	std::atomic< bool > running{ true };
	std::thread thread;
	Bands smooth, peak;
};
