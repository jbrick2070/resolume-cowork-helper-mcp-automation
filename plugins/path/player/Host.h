#pragma once
#ifdef _WIN32
#include <Windows.h>//Before the SDK, which switches most of it off.
#include <GL/glew.h>
#else
#include "Mac.h"
#endif
#include <ffgl/FFGL.h>
#include <map>
#include <memory>
#include <string>
#include <vector>

/// A loaded FFGL 2 plugin DLL.
struct Plugin
{
	struct Param
	{
		std::string name;
		float initial, max;
		bool isFile = false;///< Holds a file name: written as File=name in a look, not driven by a number.
		bool isButton = false;
		std::vector< std::string > menu;///< The lines of a menu.
		bool isSound = false;///< Takes the spectrum of the music, not a number.
	};
	std::string name, id;
	bool isSource = false;
	bool combined = false;///< Path One: every other plugin in one, picked from a menu.
	std::vector< Param > params;
	FFUInt32 sound = 0, bins = 0;///< The parameter that takes the spectrum of the music, and its size. None: 0 bins.

	static std::unique_ptr< Plugin > Load( const std::wstring& file, std::string& error );
	FFMixed Call( FFUInt32 function, FFMixed value, FFInstanceID instance = nullptr ) const { return entry( function, value, instance ); }

private:
	decltype( &plugMain ) entry = nullptr;
};

struct Bands
{
	float bass = 0, mid = 0, high = 0, level = 0;
	const std::vector< float >* notes = nullptr;///< The spectrum of real music, evenly spread up to half its sample rate.
	float operator[]( int i ) const { return i == 0 ? bass : i == 1 ? mid : i == 2 ? high : i == 3 ? level : 0.0f; }
};
extern const char* const kBandNames[ 4 ];

/// A parameter value, plus how much of one audio band is added to it.
struct Value
{
	float base = 0.0f, amount = 0.0f;
	int band = 0;
	float At( const Bands& bands, float max = 1.0f ) const;
};

/// One plugin instance with its values.
class Slot
{
public:
	Slot( const Plugin& plugin, int width, int height );
	~Slot();
	Slot( const Slot& ) = delete;
	bool Render( GLuint input, GLuint fbo, int width, int height, double time, const Bands& bands );

	const Plugin& plugin;
	std::vector< Value > values;
	std::map< size_t, std::string > files;
	bool bypass = false, failed = false;
	void SetFile( const std::string& name );//Gives every File parameter another name, as a performer would.
	FFInstanceID Instance() const { return instance; }

private:
	void Play( const Bands& bands );///< Hands over the music, as Resolume does.
	std::vector< float > sent;///< What the plugin was last told.
	FFInstanceID instance = nullptr;
	int width, height;
};

/// A source and its effects. Written as one line of text:
///   Name: Path Field Scale=0.4 Drive=0~bass:1 | Path Echo Memory=0.8
/// "0.3~mid:0.5" means 0.3 plus half of the mid band.
class Look
{
public:
	Look( int width, int height );
	~Look();
	Look( const Look& ) = delete;

	std::string name;
	std::vector< std::unique_ptr< Slot > > slots;
	GLuint Render( double time, const Bands& bands );//Returns the texture that holds the result.
	std::string Text() const;

	const int width, height;

private:
	GLuint tex[ 2 ], fbo[ 2 ];
};

class Library
{
public:
	void LoadFolder( const std::wstring& folder );
	const Plugin* Find( const std::string& name ) const;
	const Plugin* Next( const Plugin& from, int step ) const;//The next plugin of the same kind.
	std::unique_ptr< Look > Parse( const std::string& line, int width, int height, std::string& error ) const;

	std::vector< std::unique_ptr< Plugin > > plugins;
	std::vector< std::unique_ptr< Plugin > > combined;//Found by name only: the player has no use for them.
	std::vector< std::string > errors;
};
