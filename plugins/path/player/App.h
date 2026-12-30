#pragma once
#include "Audio.h"
#include "Host.h"
#include "Midi.h"
#include "Ui.h"
#include "Window.h"
#include <functional>
#include <random>

class App
{
public:
	App( Library& library, std::wstring looksFile, int width, int height );
	int Run();

private:
	//Looks
	void ReadLooks();
	void Launch( int index );
	void Swap( std::unique_ptr< Look > next, bool cut );
	void Save();
	void Snapshot();
	void Mutate( Slot& slot );
	void Reset( Slot& slot );
	void Replace( size_t at, int step );//Trades a slot's plugin for the next one of its kind.
	void AddEffect();
	void Remove( size_t at );
	void Let();//Ends a drag and forgets the zones: a slot is going.
	Slot* SlotAt( size_t i ) { return look && i < look->slots.size() ? look->slots[ i ].get() : nullptr; }

	//Input
	static LRESULT CALLBACK Receive( HWND, UINT, WPARAM, LPARAM );
	void Key( WPARAM key );
	void Mouse( UINT message, float x, float y, int wheel );
	void Controller( const Midi::Message& m );
	void Button( const Midi::Message& m );
	void Knob( const Midi::Message& m );
	void Lights();
	void Say( const std::string& text );

	//Drawing
	void Frame();
	void Panel();
	void Slider( float x, float y, float w, Slot& slot, size_t i );

	struct Zone
	{
		float x, y, w, h;
		std::function< void( float ) > press;//Given 0-1 across the zone. Called again while dragging.
		std::function< void() > alternate;   //Right button
		std::function< void( int ) > wheel;
		bool drags;
	};
	std::vector< Zone > zones;
	Zone held{};
	bool holding = false;

	Library& library;
	std::wstring looksFile;
	const int width, height;
	std::vector< std::string > lines;
	std::unique_ptr< Look > look, previous;
	int current = -1;
	size_t selected = 0;

	Window window;
	Ui ui;
	Audio audio;
	Midi midi;
	std::mt19937 rng{ std::random_device{}() };
	Bands bands;
	GLuint picture = 0, older = 0;//The last pictures of the look and of the one it fades from.
	double time = 0.0, fade = 1.0, fadeSeconds = 2.0, sayUntil = 0.0, clock = 0.0;
	float gain = 1.0f, master = 1.0f, scale = 1.0f, frameMs = 0.0f;
	bool blackout = false, footswitch = false, paused = false, panel = true, shift = false, quit = false;
	std::string message;
};
