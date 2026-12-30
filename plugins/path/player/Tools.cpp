#include "Tools.h"
#include "Audio.h"
#include "Ui.h"
#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <fcntl.h>
#include <filesystem>
#include <fstream>
#include <functional>
#include <iomanip>
#ifdef _WIN32
#include <io.h>
#include <psapi.h>
#endif
#include <random>
#include <sstream>
#include <thread>

static Song song;
bool PlaySong( const std::string& file )
{
	return song.Open( file );
}

Bands Pulse( double time, float strength )
{
	if( !song.Empty() )
		return song.At( time, strength );
	const float beat = std::exp( -6.0f * float( std::fmod( time, 0.5 ) ) ) * strength;
	const float off = std::exp( -9.0f * float( std::fmod( time + 0.25, 0.5 ) ) ) * strength;
	return { beat, 0.6f * off, 0.8f * off, 0.7f * beat };
}

std::vector< unsigned char > ReadBack( GLuint texture, int width, int height )
{
	std::vector< unsigned char > pixels( size_t( width ) * height * 4 );
	glBindTexture( GL_TEXTURE_2D, texture );
	glGetTexImage( GL_TEXTURE_2D, 0, GL_RGBA, GL_UNSIGNED_BYTE, pixels.data() );
	glBindTexture( GL_TEXTURE_2D, 0 );
	return pixels;
}

/// Auto of 3Dster goes on when the music comes back in, or on a beat after half a minute, and else keeps still.
template< class Library, class Check >
void CheckAuto( Library& library, const std::string& name, const Plugin& plugin, size_t knob, Check& check )
{
	const auto index = [ & ]( const char* title ) {
		for( size_t i = 0; i < plugin.params.size(); ++i )
			if( plugin.params[ i ].name == title )
				return i;
		return size_t( 0 );
	};
	const size_t shader = index( "Shader" ), model = index( "Model" ), scene = index( "Scene" );
	const auto pack = [ & ]( float v ) { const std::string& line = plugin.params[ shader ].menu[ size_t( v + 0.5f ) ]; return line.substr( 0, line.find( ':' ) ); };
	//Music for so many seconds, with a break in it. Gives back when the knob turned.
	const auto play = [ & ]( int what, float first, size_t watch, double rest, double back, double end, float* last = nullptr ) {
		std::string error;
		std::vector< double > turns;
		auto look = library.Parse( name, 160, 90, error );
		std::vector< Value >& values = look->slots.back()->values;
		values[ shader ].base = first;
		values[ knob ].base = float( what );
		float before = values[ watch ].base;
		for( int i = 0; i < int( end * 60 ); ++i )
		{
			const double t = i / 60.0;
			look->Render( 5.0 + t, Pulse( t, t >= rest && t < back ? 0.0f : 1.0f ) );
			if( values[ watch ].base != before )
				turns.push_back( t );
			before = values[ watch ].base;
		}
		if( last )
			*last = before;
		return turns;
	};
	const auto one = []( const std::vector< double >& turns, double from, double to ) { return turns.size() == 1 && turns[ 0 ] >= from && turns[ 0 ] <= to; };
	check( play( 0, 1, shader, 20, 24, 40 ).empty(), "\"Auto\" does something while it is off" );
	check( play( 2, 1, shader, 0, 40, 40 ).empty(), "\"Auto\" goes on in silence" );
	check( one( play( 2, 1, shader, 99, 99, 45 ), 29.9, 31.1 ), "\"Auto\" does not go on after half a minute" );
	check( one( play( 2, 1, shader, 20, 24, 30 ), 23.9, 24.6 ), "\"Auto\" misses the moment the music comes back" );
	check( play( 2, 1, shader, 8, 12, 15 ).empty(), "\"Auto\" goes on too soon" );
	check( one( play( 3, 0, model, 20, 24, 30 ), 23.9, 24.6 ), "\"Auto\" does not change the model" );
	check( one( play( 4, 0, scene, 20, 24, 30 ), 23.9, 24.6 ), "\"Auto\" does not change the scene" );
	size_t final = 1;//The last shader of the first pack.
	while( pack( float( final + 1 ) ) == pack( 1 ) )
		++final;
	float now = 0;
	check( one( play( 1, float( final ), shader, 20, 24, 30, &now ), 23.9, 24.6 ) && now == 1, "\"Auto\" leaves the pack" );
}

namespace
{
/// "Scene=3": a hand on the first plugin while it runs.
void Press( Look& look, const std::string& press )
{
	const size_t is = press.find( '=' );
	Slot& slot = *look.slots[ 0 ];
	for( size_t k = 0; k < slot.values.size() && is != std::string::npos; ++k )
		if( slot.plugin.params[ k ].name == press.substr( 0, is ) )
			slot.values[ k ].base = float( std::atof( press.c_str() + is + 1 ) );
}
}// namespace

/// The Director of 3Dster's Camera goes close in the moment the music comes back in.
template< class Library, class Check >
void CheckCamera( Library& library, const std::string& name, Check& check )
{
	//How much of the picture the model fills, a tenth of a second after a break of four seconds. The effect gets no clip here.
	const auto filled = [ & ]( const char* camera ) {
		std::string error;
		auto look = library.Parse( name + " Model=2 Size=0.35 Spin=0.5 Camera=" + camera, 160, 90, error );
		GLuint picture = 0;
		for( int i = 0; i <= 18 * 60 + 6; ++i )
		{
			//The first sixtieth of a second is not loud yet, as in real music. An ordinary cut must not take that moment.
			picture = look->Render( 5.0 + i / 60.0, Pulse( i / 60.0, i >= 14 * 60 && i < 18 * 60 ? 0.0f : i == 18 * 60 ? 0.3f : 1.0f ) );
			if( i < 40 )
				std::this_thread::sleep_for( std::chrono::milliseconds( 50 ) );//The model is read on a thread of its own.
		}
		const std::vector< unsigned char > pixels = ReadBack( picture, 160, 90 );
		int lit = 0;
		for( size_t p = 0; p < pixels.size(); p += 4 )
			lit += pixels[ p ] + pixels[ p + 1 ] + pixels[ p + 2 ] > 30;
		return lit;
	};
	const int off = filled( "0" ), director = filled( "5" );
	check( off > 100 && director > 2 * off, "\"Camera\", Director, misses the moment the music comes back" );

	//Copies that come and go while the camera turns, and no spin at all: for large thin things nothing is left to share out then.
	std::string error;
	auto look = library.Parse( name + " Model=2 Look=4 Size=1 Spin=0.5 Array=3 Camera=0", 160, 90, error );
	int seen = 0;
	for( int i = 0; i < 40 * 60; ++i )
	{
		if( i % 24 == 0 )
			Press( *look, i / 24 % 2 && i < 39 * 60 ? "Copies=0.34" : "Copies=0" );
		if( i % 120 == 0 )
			Press( *look, "Camera=" + std::to_string( i / 120 % 6 ) );
		const GLuint picture = look->Render( 5.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
		if( i < 40 )
			std::this_thread::sleep_for( std::chrono::milliseconds( 50 ) );
		if( i >= 40 * 60 - 20 )
			for( const unsigned char c : ReadBack( picture, 160, 90 ) )
				seen += c > 30 && c < 255;
	}
	check( seen > 100, "\"Copies\" while \"Camera\" turns: the model is gone" );
}

/// Random of 3Dster turns a lot at once, but never what is kept, and Random Back puts everything back.
template< class Library, class Check >
void CheckRandom( Library& library, const std::string& name, const Plugin& plugin, Check& check )
{
	const auto index = [ & ]( const char* title ) {
		for( size_t i = 0; i < plugin.params.size(); ++i )
			if( plugin.params[ i ].name == title )
				return i;
		return size_t( 0 );
	};
	const size_t random = index( "Random" ), back = index( "Random Back" ), model = index( "Model" ), shader = index( "Shader" ), look = index( "Look" ), scene = index( "Scene" ), nextScene = index( "Next Scene" );
	std::string error;
	double now = 5.0;
	const auto open = [ & ]( const std::string& with ) {
		auto one = library.Parse( name + with, 64, 36, error );
		one->Render( now, Bands() );
		return one;
	};
	//A press as a hand does it, so many seconds after the last. Gives back every knob as it is then.
	const auto press = [ & ]( auto& one, size_t knob, double after = 0.5 ) {
		std::vector< Value >& values = one->slots.back()->values;
		for( ; after > 0.06; after -= 0.05 )//A step of more than a quarter of a second would count as thousandths.
			one->Render( now += 0.05, Bands() );
		values[ knob ].base = 1.0f;
		one->Render( now += after, Bands() );
		values[ knob ].base = 0.0f;
		one->Render( now += 0.01, Bands() );
		std::vector< float > all;
		for( const Value& v : values )
			all.push_back( v.base );
		return all;
	};
	const auto knobs = [ & ]( auto& one ) {
		std::vector< float > all;
		for( const Value& v : one->slots.back()->values )
			all.push_back( v.base );
		return all;
	};
	{
		auto one = open( " Scene=5 Music=0.4 MoveX=0.3" );
		std::vector< std::vector< float > > seen = { knobs( one ) };
		bool others = true, hands = true, waits = true;
		for( int i = 0; i < 4; ++i )
		{
			seen.push_back( press( one, random ) );
			const std::vector< float >&a = seen[ seen.size() - 2 ], &b = seen.back();
			others = others && a[ model ] != b[ model ] && a[ look ] != b[ look ] && ( !plugin.isSource || a[ shader ] != b[ shader ] || b[ shader ] == 0 ) && b[ scene ] == 0;
			hands = hands && b[ index( "Music" ) ] == 0.4f && b[ index( "Move X" ) ] == 0.3f && b[ index( "Drive" ) ] == a[ index( "Drive" ) ];
			waits = waits && plugin.params[ shader ].menu[ size_t( b[ shader ] + 0.5f ) ].rfind( "Countdown", 0 ) != 0;
			check( plugin.isSource || b[ shader ] == 0, "\"Random\" hides the clip" );
		}
		check( others, "\"Random\" shows the same again" );
		check( hands, "\"Random\" turns what belongs to the hand" );
		check( waits || std::getenv( "PATH_LEFT" ), "\"Random\" counts down to midnight" );
		check( press( one, random, 0.1 ) == seen.back(), "\"Random\" flashes when it is pressed too fast" );
		bool same = true;
		for( size_t i = seen.size() - 1; i-- > 0; )
			same = same && press( one, back ) == seen[ i ];
		check( same, "\"Random Back\" does not bring back what was there" );
		check( press( one, back ) == seen[ 0 ], "\"Random Back\" goes back further than it can" );
		press( one, random );
		check( press( one, nextScene )[ scene ] == 6, "\"Next Scene\" loses its place after \"Random\"" );
	}
	//Each switch by itself, with two of the knobs it keeps and one that it does not.
	const struct { const char *keep, *a, *b, *other; } keeps[] = { { "Keep Model", "Model", "Model", "Look" }, { "Keep Shader", "Shader", "Level", "Look" }, { "Keep Look", "Look", "Skin", "Hue" }, { "Keep Colors", "Hue", "Glow", "Spin" }, { "Keep Shape", "Size", "Spin", "Hue" } };
	for( const auto& k : keeps )
	{
		auto one = open( " Model=6 Shader=9 Level=0.71 Look=5 Skin=3 Hue=0.21 Glow=0.22 Size=0.43 Spin=0.61" );
		one->slots.back()->values[ index( k.keep ) ].base = 1.0f;
		one->Render( now += 0.01, Bands() );//First the switch, then the button.
		const std::vector< float > before = knobs( one ), after = press( one, random ), again = press( one, back );
		check( before[ index( k.a ) ] == after[ index( k.a ) ] && before[ index( k.b ) ] == after[ index( k.b ) ], ( std::string( "\"" ) + k.keep + "\" does not keep it" ).c_str() );
		check( before[ index( k.other ) ] != after[ index( k.other ) ] && again == before, ( std::string( "\"" ) + k.keep + "\" keeps too much" ).c_str() );
	}
	{
		auto one = open( " KeepModel=1 KeepShader=1 KeepLook=1 KeepColors=1 KeepShape=1 Scene=5" );
		check( press( one, random ) == knobs( one ) && knobs( one )[ scene ] == 5, "\"Random\" does something with everything kept" );
	}
	//What the user has brought or typed stays, and without a model there is always a shader.
	const std::vector< std::string >& models = plugin.params[ model ].menu;
	const auto line = [ & ]( const char* title ) { return size_t( std::find( models.begin(), models.end(), title ) - models.begin() ); };
	for( const std::string& with : { std::string( " File=mine.glb" ), " Model=" + std::to_string( line( "Text: Your Words" ) ), " Model=" + std::to_string( line( "No Model" ) ) } )
	{
		auto one = open( with + ( plugin.isSource ? " Shader=4" : "" ) );
		const float before = knobs( one )[ model ];
		bool stays = true, dark = false;
		for( int i = 0; i < 4; ++i )
		{
			const std::vector< float > after = press( one, random );
			stays = stays && after[ model ] == before;
			dark = dark || ( plugin.isSource && before == float( line( "No Model" ) ) && after[ shader ] == 0 );
		}
		check( stays, ( "\"Random\" takes away" + with ).c_str() );
		check( !dark, "\"Random\" leaves an empty stage" );
	}
}

int Describe( const Library& library )
{
	std::printf( "[" );
	for( size_t i = 0; i < library.plugins.size(); ++i )
	{
		const Plugin& p = *library.plugins[ i ];
		std::printf( "%s\n  {\"name\": \"%s\", \"id\": \"%s\", \"kind\": \"%s\", \"params\": {", i ? "," : "", p.name.c_str(), p.id.c_str(), p.isSource ? "source" : "effect" );
		const char* gap = "";
		for( const Plugin::Param& knob : p.params )
		{
			if( knob.isButton || knob.isSound )
				continue;//A composition has nothing to store in it.
			std::printf( "%s\"%s\": ", gap, knob.name.c_str() );
			gap = ", ";
			if( knob.isFile )
				std::printf( "\"\"" );
			else if( knob.menu.empty() )
				std::printf( "%.4g", knob.initial );
			for( size_t e = 0; e < knob.menu.size(); ++e )
				std::printf( "%s\"%s\"%s", e ? ", " : "[", knob.menu[ e ].c_str(), e + 1 == knob.menu.size() ? "]" : "" );
		}
		std::printf( "}}" );
	}
	std::printf( "\n]\n" );
	return 0;
}

namespace
{
/// Hands on the knobs of a film: "Object Turn=0:0.5,90:0.7;Text=0:HELLO|WORLD,60:BYE". The number before the colon is the picture it
/// arrives at; between two of them the knob glides, and words and buttons change at once. "Scene=30:23" presses, as --press does.
struct Hand
{
	size_t slot, knob;
	bool words;
	std::vector< std::pair< int, std::string > > keys;
};
std::vector< Hand > Hands( const Look& look, const std::string& moves )
{
	std::vector< Hand > hands;
	std::istringstream list( moves );
	for( std::string one; std::getline( list, one, ';' ); )
	{
		const size_t is = one.find( '=' );
		for( size_t s = 0; s < look.slots.size() && is != std::string::npos; ++s )
			for( size_t k = 0; k < look.slots[ s ]->plugin.params.size(); ++k )
				if( look.slots[ s ]->plugin.params[ k ].name == one.substr( 0, is ) )
				{
					Hand hand{ s, k, look.slots[ s ]->plugin.params[ k ].isFile, {} };
					std::istringstream keys( one.substr( is + 1 ) );
					for( std::string key; std::getline( keys, key, ',' ); )
						if( const size_t at = key.find( ':' ); at != std::string::npos )
							hand.keys.emplace_back( std::atoi( key.c_str() ), key.substr( at + 1 ) );
					if( !hand.keys.empty() )
						hands.push_back( hand );
				}
	}
	return hands;
}
void Move( Look& look, const std::vector< Hand >& hands, int picture )
{
	for( const Hand& hand : hands )
	{
		Slot& slot = *look.slots[ hand.slot ];
		size_t next = 0;
		while( next < hand.keys.size() && hand.keys[ next ].first <= picture )
			++next;
		const auto& before = hand.keys[ next > 0 ? next - 1 : 0 ];
		if( hand.words )
		{
			if( slot.files[ hand.knob ] != before.second )
			{
				slot.files[ hand.knob ] = before.second;
				SetParameterStruct set{};
				set.ParameterNumber = FFUInt32( hand.knob );
				set.NewParameterValue.PointerValue = const_cast< char* >( slot.files[ hand.knob ].c_str() );
				FFMixed all{};
				all.PointerValue = &set;
				slot.plugin.Call( FF_SET_PARAMETER, all, slot.Instance() );
			}
			continue;
		}
		const bool glides = slot.plugin.params[ hand.knob ].menu.empty() && next > 0 && next < hand.keys.size();
		const float a = float( std::atof( before.second.c_str() ) );
		float t = glides ? float( picture - before.first ) / ( hand.keys[ next ].first - before.first ) : 0.0f;
		t = t * t * ( 3.0f - 2.0f * t );
		slot.values[ hand.knob ].base = glides ? a + ( float( std::atof( hand.keys[ next ].second.c_str() ) ) - a ) * t : a;
	}
}

/// False, and a line that says so, when one of the plugins refused to render.
bool Drew( const Look& look )
{
	bool all = true;
	for( const auto& slot : look.slots )
		if( slot->failed )
			std::printf( "FAILED: %s\n", slot->plugin.name.c_str() ), all = false;
	return all;
}
}// namespace

int Flash( const Library& library, const std::string& text, const std::string& press )
{
	std::string error;
	const int w = 1280, h = 720, columns = 80, rows = 45;//Mip level 4 has one dot for sixteen by sixteen. In a smaller picture lines would be too thick.
	const auto look = library.Parse( text, w, h, error );
	if( !look )
	{
		std::fprintf( stderr, "%s\n", error.c_str() );
		return 1;
	}
	//Give the camera time to finish a move. At 60 frames a second the film still fits in 2048 layers.
	int seconds = 6;
	for( const auto& slot : look->slots )
		for( size_t i = 0; i < slot->values.size(); ++i )
			if( slot->plugin.params[ i ].name == "Camera" && !slot->plugin.params[ i ].menu.empty() )
			{
				const Value& v = slot->values[ i ];
				const bool pressed = slot == look->slots.front() && press.rfind( "Camera=", 0 ) == 0 && std::atof( press.c_str() + 7 ) != 0.0;
				if( v.base != 0.0f || v.amount != 0.0f || pressed )
					seconds = 32;
			}
	float linear[ 256 ];
	for( int i = 0; i < 256; ++i )
		linear[ i ] = i <= 10 ? i / 255.0f / 12.92f : std::pow( ( i / 255.0f + 0.055f ) / 1.055f, 2.4f );
	double now = 100.0, worst = 0.0;
	int brightest = 0;
	//Reading back every frame would wait for the card every time: keep them there, small, and read them together.
	GLuint film = 0, fbo[ 2 ] = {};
	glGenTextures( 1, &film );
	glBindTexture( GL_TEXTURE_2D_ARRAY, film );
	glTexImage3D( GL_TEXTURE_2D_ARRAY, 0, GL_RGBA8, columns, rows, seconds * 60, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr );
	glTexParameteri( GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MAX_LEVEL, 0 );
	glBindTexture( GL_TEXTURE_2D_ARRAY, 0 );
	glGenFramebuffers( 2, fbo );
	std::vector< unsigned char > frames( size_t( columns ) * rows * 4 * seconds * 60 );
	for( int i = 0; i < 80; ++i, now += 1 / 60.0 )
	{
		if( i == 3 )
			Press( *look, press );
		look->Render( now, Bands() );
		std::this_thread::sleep_for( std::chrono::milliseconds( i < 40 ? 50 : 0 ) );
	}
	//On a busy computer the first picture can take longer.
	for( int i = 0; i < 300; ++i, now += 1 / 60.0 )
	{
		std::vector< unsigned char > dots( size_t( columns ) * rows * 4 );
		glBindTexture( GL_TEXTURE_2D, look->Render( now, { 1.0f, 1.0f, 1.0f, 1.0f } ) );
		glGenerateMipmap( GL_TEXTURE_2D );
		glGetTexImage( GL_TEXTURE_2D, 4, GL_RGBA, GL_UNSIGNED_BYTE, dots.data() );
		glBindTexture( GL_TEXTURE_2D, 0 );
		bool seen = false;
		for( size_t d = 0; d < dots.size(); ++d )
			seen |= d % 4 < 3 && dots[ d ] > 4;
		if( seen )
			break;
		std::this_thread::sleep_for( std::chrono::milliseconds( 50 ) );
	}
	//Full strength and nothing, in turn: at three speeds, with the highs between the beats of the bass, faster and faster from
	//1.5 to 30 times a second, at any strength for any time, and rising slowly: that turns a knob once from end to end.
	enum Kind { kTogether, kApart, kFaster, kWild, kRise };
	const struct { double beats; Kind kind; const char* name; } runs[] = { { 2.0, kTogether, "2 beats" }, { 4.0, kTogether, "4 beats" }, { 7.0, kTogether, "7 beats" },
		{ 2.0, kApart, "2 beats, highs between" }, { 1.5, kFaster, "faster and faster" }, { 0.0, kWild, "any strength" }, { 0.0, kRise, "slow rise" } };
	for( const auto& run : runs )
	{
		const double beats = run.beats;
		std::minstd_rand dice( 7 );
		double turn = 0.0;
		float loud = 0.0f;
		int until = 0;
		struct Cell { float low, high; int way; };
		std::vector< Cell > cells( size_t( columns ) * rows, { 1e9f, -1e9f, 0 } );
		std::vector< int > ups( seconds * 60 ), downs( seconds * 60 );//So many places grow brighter in this frame, and so many darker.
		std::vector< std::vector< int > > swings( cells.size(), std::vector< int >( seconds * 60 ) );
		for( int f = 0; f < seconds * 60; ++f, now += 1 / 60.0 )
		{
			if( run.kind == kFaster )
				turn += beats * std::pow( 20.0, f / 60.0 / seconds ) / 60.0;
			else
				turn = f / 60.0 * beats;
			if( run.kind == kWild && f >= until )
			{
				loud = std::uniform_real_distribution< float >( 0.0f, 1.0f )( dice );
				until = f + 2 + int( dice() % 24 );
			}
			const float on = run.kind == kRise ? f / 60.0f / seconds : run.kind == kWild ? loud : std::fmod( turn, 1.0 ) < 0.5 ? 1.0f : 0.0f;
			const GLuint picture = look->Render( now, { on, on, run.kind == kApart ? 1.0f - on : on, on } );
			glBindTexture( GL_TEXTURE_2D, picture );
			glGenerateMipmap( GL_TEXTURE_2D );
			glBindTexture( GL_TEXTURE_2D, 0 );
			glBindFramebuffer( GL_READ_FRAMEBUFFER, fbo[ 0 ] );
			glFramebufferTexture2D( GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, picture, 4 );
			glBindFramebuffer( GL_DRAW_FRAMEBUFFER, fbo[ 1 ] );
			glFramebufferTextureLayer( GL_DRAW_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, film, 0, f );
			glBlitFramebuffer( 0, 0, columns, rows, 0, 0, columns, rows, GL_COLOR_BUFFER_BIT, GL_NEAREST );
			glBindFramebuffer( GL_FRAMEBUFFER, 0 );
		}
		glBindTexture( GL_TEXTURE_2D_ARRAY, film );
		glGetTexImage( GL_TEXTURE_2D_ARRAY, 0, GL_RGBA, GL_UNSIGNED_BYTE, frames.data() );
		for( size_t i = 0; i < frames.size(); ++i )
			brightest = i % 4 < 3 ? std::max( brightest, int( frames[ i ] ) ) : brightest;
		glBindTexture( GL_TEXTURE_2D_ARRAY, 0 );
		//The same count for forty parts of the picture, each as a whole: detail that runs past inside one of them is no flash.
		const int across = 8, down = 5;
		std::vector< Cell > parts( size_t( across ) * down, { 1e9f, -1e9f, 0 } );
		std::vector< std::vector< int > > turns( parts.size(), std::vector< int >( seconds * 60 ) );
		const auto swing = []( Cell& k, float light ) {
			const bool up = light - k.low >= 0.1f && k.low < 0.8f && k.way <= 0, down = k.high - light >= 0.1f && light < 0.8f && k.way >= 0;
			if( up || down )
				k = { light, light, up ? 1 : -1 };
			k.low = std::min( k.low, light );
			k.high = std::max( k.high, light );
			return up ? 1 : down ? -1 : 0;
		};
		for( int f = 0; f < seconds * 60; ++f )
		{
			const unsigned char* p = &frames[ cells.size() * 4 * f ];
			std::vector< float > whole( parts.size() );
			for( size_t c = 0; c < cells.size(); ++c )
			{
				const float light = 0.2126f * linear[ p[ c * 4 ] ] + 0.7152f * linear[ p[ c * 4 + 1 ] ] + 0.0722f * linear[ p[ c * 4 + 2 ] ];
				whole[ c % columns * across / columns + across * ( c / columns * down / rows ) ] += light / ( cells.size() / parts.size() );
				if( const int way = swing( cells[ c ], light ) )
					swings[ c ][ f ] = 1, ups[ f ] += way > 0, downs[ f ] += way < 0;
			}
			for( size_t c = 0; c < parts.size(); ++c )
				turns[ c ][ f ] = swing( parts[ c ], whole[ c ] ) != 0;
		}
		//How often a quarter of all places went up and down again within one second.
		const auto busiest = [ & ]( const std::vector< std::vector< int > >& swings ) {
			double most = 0.0;
			std::vector< int > sum( swings.size() );
			for( int f = 0; f < seconds * 60; ++f )
			{
				for( size_t c = 0; c < sum.size(); ++c )
					sum[ c ] += swings[ c ][ f ] - ( f >= 60 ? swings[ c ][ f - 60 ] : 0 );
				std::vector< int > order = sum;
				std::nth_element( order.begin(), order.begin() + order.size() * 3 / 4, order.end() );
				most = std::max( most, std::floor( order[ order.size() * 3 / 4 ] / 2.0 ) );
			}
			return most;
		};
		const double most = busiest( swings ), large = busiest( turns );
		//A flash is a quarter of the picture growing brighter together, within a tenth of a second. It must have calmed down
		//before the next one counts, and the same places must have gone up and down that often. Glitter is no flash: there as
		//many places grow darker as brighter, so an eighth of the picture more must have grown brighter. Some pictures never calm down,
		//and flashes can take turns in different places. So two more things count: the forty parts, and every time a quarter
		//more of the picture than just before grows brighter.
		std::vector< int > begins;
		std::vector< int > bursts;
		int together = 0, more = 0, restless = 0, longest = 0, quiet = 0, peak = 0;
		bool lit = false, burst = false;
		for( int f = 0; f < seconds * 60; ++f )
		{
			together += ups[ f ] - ( f >= 6 ? ups[ f - 6 ] : 0 );
			more += ups[ f ] - downs[ f ] - ( f >= 6 ? ups[ f - 6 ] - downs[ f - 6 ] : 0 );
			if( !lit && together * 4 >= int( cells.size() ) && more * 8 >= int( cells.size() ) )
				begins.push_back( f ), lit = true;
			else if( lit && together * 8 < int( cells.size() ) )
				lit = false;
			//On top of detail that always moves: up by a quarter of the picture, and down by an eighth before the next.
			quiet = burst ? together : std::min( quiet, together );
			peak = burst ? std::max( peak, together ) : together;
			if( !burst && ( together - quiet ) * 4 >= int( cells.size() ) && more * 8 >= int( cells.size() ) )
				bursts.push_back( f ), burst = true, peak = together;
			else if( burst && ( peak - together ) * 8 >= int( cells.size() ) )
				burst = false, quiet = together;
			restless = lit ? restless + 1 : 0;
			longest = std::max( longest, restless );
		}
		const auto perSecond = []( const std::vector< int >& times ) {
			double best = 0.0;
			for( const int from : times )
				best = std::max( best, double( std::count_if( times.begin(), times.end(), [ from ]( int b ) { return b >= from && b < from + 60; } ) ) );
			return best;
		};
		const double flashes = std::min( most, std::max( { large, perSecond( bursts ), perSecond( begins ) } ) );
		std::printf( "%s: %.0f (each place %.0f, part %.0f, bursts %.0f%s)  ", run.name, flashes, most, large, perSecond( bursts ), longest > 30 ? ", restless" : "" );
		worst = std::max( worst, flashes );
	}
	glDeleteFramebuffers( 2, fbo );
	glDeleteTextures( 1, &film );
	//A picture that was never drawn does not flash either.
	const bool drawn = brightest > 4 && Drew( *look );
	std::printf( "%s\n", !drawn ? "NOTHING TO SEE" : worst > 3.0 ? "TOO FAST" : "ok" );
	return !drawn || worst > 3.0;
}

int Shot( const Library& library, const std::string& text, const std::wstring& file, int frames, int width, int height, float drive, const std::string& press )
{
	std::string error;
	const auto look = library.Parse( text, width, height, error );
	if( !look )
	{
		std::fprintf( stderr, "%s\n", error.c_str() );
		return 1;
	}
	GLuint result = 0;
	auto start = std::chrono::steady_clock::now();
	for( int i = 0; i < frames; ++i )
	{
		if( i == 3 )
			Press( *look, press );
		if( i == frames / 2 )//The first half warms up and is not timed.
		{
			glFinish();
			start = std::chrono::steady_clock::now();
		}
		result = look->Render( 100.0 + i / 60.0, Pulse( i / 60.0, drive ) );
		if( i < std::min( frames / 2, 60 ) )
			for( const auto& slot : look->slots )
				if( !slot->files.empty() || std::any_of( slot->plugin.params.begin(), slot->plugin.params.end(), []( const auto& p ) { return p.isFile; } ) )
					std::this_thread::sleep_for( std::chrono::milliseconds( 50 ) );//A plugin reads its file on a thread of its own.
		if( i < std::min( frames / 2, 60 ) )
			std::this_thread::sleep_for( std::chrono::milliseconds( 6 ) );//Where the driver compiles nothing by itself, a plugin does a little of it in every picture.
	}
	const std::vector< unsigned char > pixels = ReadBack( result, width, height );
	const double ms = std::chrono::duration< double, std::milli >( std::chrono::steady_clock::now() - start ).count() / ( frames - frames / 2 );
	const bool drew = Drew( *look );
	double sum = 0;
	for( size_t i = 0; i < pixels.size(); ++i )
		sum += i % 4 < 3 ? pixels[ i ] : 0;
	std::printf( "%s: %.2f ms a frame, mean level %.3f\n", look->name.c_str(), ms, sum / ( pixels.size() * 0.75 * 255 ) );
	return SavePng( file, width, height, pixels ) && drew ? 0 : 1;
}

int Film( const Library& library, const std::string& text, int frames, int width, int height, float drive, float from, const std::string& press, const std::string& moves )
{
	std::string error;
	const auto look = library.Parse( text, width, height, error );
	if( !look )
	{
		std::fprintf( stderr, "%s\n", error.c_str() );
		return 1;
	}
	const std::vector< Hand > hands = Hands( *look, moves );
	_setmode( _fileno( stdout ), _O_BINARY );
	const int warm = 300;//The model loads, and what remembers its own picture fills up. It ends where the film begins.
	for( int i = 0; i < warm + frames; ++i )
	{
		if( i == 3 )
			Press( *look, press );
		if( i > 3 )
			Move( *look, hands, i - warm );
		const GLuint picture = look->Render( 100.0 + i / 60.0, Pulse( from + ( i - warm ) / 60.0, drive ) );
		if( i < 60 )
			std::this_thread::sleep_for( std::chrono::milliseconds( 50 ) );
		if( i < warm )
			continue;
		const std::vector< unsigned char > pixels = ReadBack( picture, width, height );
		if( std::fwrite( pixels.data(), 1, pixels.size(), stdout ) != pixels.size() )
			return 1;
	}
	std::fflush( stdout );
	return Drew( *look ) ? 0 : 1;
}

int Pace( const Library& library, const std::string& text, const std::string& swap, int frames, int width, int height, const std::string& press )
{
	//Several looks, separated by " & ", play together like clips on several layers. Sixty frames a second, each one timed twice:
	//how long the calls kept the program waiting, and how long until the card had finished.
	using Clock = std::chrono::steady_clock;
	const auto since = []( Clock::time_point t ) { return std::chrono::duration< double, std::milli >( Clock::now() - t ).count(); };
	std::vector< std::unique_ptr< Look > > looks;
	std::string error, rest = text;
	const auto born = Clock::now();
	for( size_t cut = 0; cut != std::string::npos; rest = cut == std::string::npos ? "" : rest.substr( cut + 3 ) )
	{
		cut = rest.find( " & " );
		looks.push_back( library.Parse( rest.substr( 0, cut ), width, height, error ) );
		if( !looks.back() )
		{
			std::fprintf( stderr, "%s\n", error.c_str() );
			return 1;
		}
	}
	glFinish();
	std::printf( "making %d: %.1f ms\n", int( looks.size() ), since( born ) );
	std::vector< double > waited, total;
	auto next = Clock::now();
	const int settled = 60, middle = settled + frames / 2;
	std::vector< std::string > hands;
	std::istringstream list( press );
	for( std::string hand; std::getline( list >> std::ws, hand, ',' ); )
		hands.push_back( hand );
	for( int i = 0; i < settled + frames; ++i )
	{
		if( i == middle && !swap.empty() )
			for( auto& look : looks )
				for( auto& slot : look->slots )
					slot->SetFile( swap );
		//--press "Shader=13, Shader=2": one knob after the other, a second apart, each to be as smooth as the rest.
		if( i >= middle && ( i - middle ) % 60 == 0 && !hands.empty() )
		{
			for( auto& look : looks )
				Press( *look, hands.front() );
			hands.erase( hands.begin() );
		}
		const auto start = Clock::now();
		for( auto& look : looks )
			look->Render( 100.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
		glFlush();
		waited.push_back( since( start ) );
		glFinish();
		total.push_back( since( start ) );
		next += std::chrono::microseconds( 16667 );
		std::this_thread::sleep_until( next );
		next = std::max( next, Clock::now() - std::chrono::milliseconds( 16 ) );
	}
	const auto line = [ & ]( const char* what, int from, int to ) {
		for( const auto* list : { &waited, &total } )
		{
			std::vector< double > v( list->begin() + from, list->begin() + to );
			const int worst = from + int( std::max_element( v.begin(), v.end() ) - v.begin() );
			std::sort( v.begin(), v.end() );
			const auto at = [ & ]( double p ) { return v[ std::min( v.size() - 1, size_t( p * v.size() ) ) ]; };
			std::printf( "%-9s %-8s median %6.2f  95%% %6.2f  99%% %6.2f  worst %6.2f ms (frame %d)  over 8 ms: %d\n", what, list == &waited ? "calls" : "finished", at( 0.5 ), at( 0.95 ), at( 0.99 ), v.back(), worst, int( v.end() - std::upper_bound( v.begin(), v.end(), 8.0 ) ) );
		}
	};
	line( "first 60", 0, settled );
	line( "playing", settled, middle );
	line( !swap.empty() ? "swapping" : press.empty() ? "playing 2" : "pressing", middle, settled + frames );
	for( int i = middle, told = 0; i < settled + frames && told < 20; ++i )
		if( total[ i ] > 8.0 )
			++told, std::printf( "slow: press %d, frame %d after it: calls %.1f, finished %.1f ms\n", ( i - middle ) / 60 + 1, ( i - middle ) % 60, waited[ i ], total[ i ] );
	bool drew = true;
	for( const auto& look : looks )
		drew = Drew( *look ) && drew;
	return drew ? 0 : 1;
}

namespace
{
const char* const kInPathOne[] = { "Field", "Cells", "Escape", "Reaction", "Swarm" };

/// Writes a look for Path One: the generator on its menu, the effects on its switches.
std::string ForPathOne( const Look& look, const std::string& prefix, bool source )
{
	std::ostringstream out;
	out << prefix << ( source ? "Path One Source" : "Path One" ) << " Drive=1 Sort=0 Relief=0 Echo=0";
	for( const auto& slot : look.slots )
	{
		std::string title = slot->plugin.name.substr( 5 );
		if( slot->plugin.isSource )
			for( int g = 0; g < 5; ++g )
			{
				if( title == kInPathOne[ g ] )
					out << " Picture=" << g + !source;
			}
		else
			out << " " << title << "=1";
		if( title == "Reaction" )
			title = "React";
		for( size_t i = 0; i < slot->values.size(); ++i )
		{
			const Value& v = slot->values[ i ];
			const bool shared = slot->plugin.isSource && slot->plugin.params[ i ].name == "Palette";
			out << " " << ( shared ? "" : title + "_" ) << slot->plugin.params[ i ].name << "=" << std::setprecision( 9 ) << v.base;
			if( v.amount != 0.0f )
				out << "~" << kBandNames[ v.band ] << ":" << v.amount;
		}
	}
	return out.str();
}
}// namespace

int Again( const Library& library, const std::string& text, int times, int width, int height )
{
	//The first few start the threads and fill the stores. After that every start has to leave as much memory as it found.
	const auto held = [] {
		glFinish();
		PROCESS_MEMORY_COUNTERS_EX memory = { sizeof( memory ) };
		K32GetProcessMemoryInfo( GetCurrentProcess(), reinterpret_cast< PROCESS_MEMORY_COUNTERS* >( &memory ), sizeof( memory ) );
		return double( memory.PrivateUsage ) / 1048576.0;
	};
	const int warm = std::max( 10, times / 10 );
	double first = 0.0, last = 0.0, now = 100.0;
	for( int i = 0; i <= warm + times; ++i )
	{
#ifdef __APPLE__
		const Pool pool;
#endif
		if( i == warm )
			first = held();
		last = i % std::max( 1, times / 5 ) == 0 || i == warm + times ? held() : last;
		if( i % std::max( 1, times / 5 ) == 0 )
			std::printf( "%d: %.0f MB\n", i, last );
		std::string error;
		const auto look = library.Parse( text, width, height, error );
		if( !look )
		{
			std::fprintf( stderr, "%s\n", error.c_str() );
			return 1;
		}
		for( int f = 0; f < 30; ++f, now += 1 / 60.0 )
		{
			look->Render( now, Pulse( now, 1.0f ) );
			glFlush();
			std::this_thread::sleep_for( std::chrono::milliseconds( 4 ) );
		}
		if( !Drew( *look ) )
			return 1;
	}
	const double each = ( last - first ) * 1024.0 / times;
	std::printf( "%d starts: %.0f MB, then %.0f MB, %.0f KB for each start: %s\n", times, first, last, each, each > 200.0 ? "IT GROWS" : "ok" );
	return each > 200.0;
}

int Compare( const Library& library, const std::wstring& looksFile )
{
	//Path One has to draw exactly what the separate plugins draw: every look, then random settings of every control.
	std::vector< std::string > lines;
	std::ifstream file{ std::filesystem::path( looksFile ) };
	for( std::string line; std::getline( file, line ); )
		if( !line.empty() && line[ 0 ] != '#' && line[ 0 ] != '\r' )
			lines.push_back( line );
	std::mt19937 rng( 11 );
	std::uniform_real_distribution< float > any( 0.0f, 1.0f );
	std::string error;
	int failures = 0, compared = 0;
	auto compare = [ & ]( const std::string& name, const std::string& separate, const std::string& together ) {
		const int w = 320, h = 180;
		const auto a = library.Parse( separate, w, h, error );
		const auto b = a ? library.Parse( together, w, h, error ) : nullptr;
		if( !b )
		{
			std::printf( "FAIL %s: %s\n", name.c_str(), error.c_str() );
			++failures;
			return;
		}
		GLuint x = 0, y = 0;
		for( int i = 0; i < 45; ++i )
		{
			x = a->Render( 5.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
			y = b->Render( 5.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
		}
		const auto p = ReadBack( x, w, h ), q = ReadBack( y, w, h );
		int worst = 0;
		for( size_t k = 0; k < p.size(); ++k )
			worst = std::max( worst, std::abs( int( p[ k ] ) - int( q[ k ] ) ) );
		if( worst > 0 || glGetError() )
		{
			std::printf( "FAIL %s: differs by up to %d of 255\n", name.c_str(), worst );
			++failures;
		}
		++compared;
	};
	for( const std::string& line : lines )
		if( const auto look = library.Parse( line, 16, 16, error ) )
			for( bool source : { true, false } )
				compare( look->name + ( source ? " (source)" : " (effect)" ), look->Text(), ForPathOne( *look, source ? "" : "Path Cells | ", source ) );
		else
			std::printf( "FAIL %s\n", error.c_str() ), ++failures;

	std::vector< std::string > generators, effects = { "Path Sort", "Path Relief", "Path Echo" };
	for( const char* name : kInPathOne )
		generators.push_back( std::string( "Path " ) + name );
	for( int round = 0; round < 24; ++round )
	{
		std::string text = generators[ round % generators.size() ];
		for( int e = 0; e < 3; ++e )
			if( round % 8 & ( 1 << e ) )
				text += " | " + effects[ e ];
		const auto look = library.Parse( text, 16, 16, error );
		if( !look )
			continue;
		for( auto& slot : look->slots )
			for( Value& v : slot->values )
				v.base = std::round( any( rng ) * 1000.0f ) / 1000.0f;
		compare( "random " + std::to_string( round ), look->Text(), ForPathOne( *look, "", true ) );
		if( look->slots.size() > 1 )
		{
			const std::string whole = look->Text();
			look->slots.erase( look->slots.begin() );//The same effects on somebody else's picture.
			compare( "random " + std::to_string( round ) + " on input", whole, whole.substr( 0, whole.find( " | " ) ) + ForPathOne( *look, " | ", false ) + " Picture=0" );
		}
	}
	if( !compared )
		std::printf( "FAIL: nothing was compared: --compare needs Path One and the separate Path plugins\n" );
	else if( failures )
		std::printf( "%d of %d differ\n", failures, compared );
	else
		std::printf( "Path One draws what the separate plugins draw, pixel for pixel, in all %d comparisons\n", compared );
	return failures || !compared ? 1 : 0;
}

namespace
{
/// The smallest model there is: one triangle, red or blue.
void SaveTriangle( const std::filesystem::path& place, bool red )
{
	const float corners[ 9 ] = { -1, -1, 0, 1, -1, 0, 0, 1, 0 };
	std::string text = R"({"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0}],"meshes":[{"primitives":[{"attributes":{"POSITION":0},"material":0}]}],)"
					   R"("materials":[{"doubleSided":true,"pbrMetallicRoughness":{"metallicFactor":0,"baseColorFactor":)";
	text += red ? "[1,0,0,1]" : "[0,0,1,1]";
	text += R"(}}],"accessors":[{"bufferView":0,"componentType":5126,"count":3,"type":"VEC3","min":[-1,-1,0],"max":[1,1,0]}],"bufferViews":[{"buffer":0,"byteLength":36}],"buffers":[{"byteLength":36}]})";
	text.resize( ( text.size() + 3 ) / 4 * 4, ' ' );
	const uint32_t words[] = { 0x46546C67, 2, uint32_t( 28 + text.size() + sizeof( corners ) ), uint32_t( text.size() ), 0x4E4F534A }, more[] = { sizeof( corners ), 0x004E4942 };
	std::ofstream out( place, std::ios::binary );
	out.write( reinterpret_cast< const char* >( words ), sizeof( words ) );
	out << text;
	out.write( reinterpret_cast< const char* >( more ), sizeof( more ) );
	out.write( reinterpret_cast< const char* >( corners ), sizeof( corners ) );
}

/// Two triangles of one size, side by side: the red one first in the file, the blue one second.
void SaveTwoParts( const std::filesystem::path& place )
{
	const float corners[ 18 ] = { -2, -1, 0, -0.2f, -1, 0, -1.1f, 1, 0, 0.2f, -1, 0, 2, -1, 0, 1.1f, 1, 0 };
	std::string text = R"({"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0}],"meshes":[{"primitives":[{"attributes":{"POSITION":0},"material":0},{"attributes":{"POSITION":1},"material":1}]}],)"
					   R"("materials":[{"pbrMetallicRoughness":{"metallicFactor":0,"baseColorFactor":[1,0,0,1]}},{"pbrMetallicRoughness":{"metallicFactor":0,"baseColorFactor":[0,0,1,1]}}],)"
					   R"("accessors":[{"bufferView":0,"componentType":5126,"count":3,"type":"VEC3","min":[-2,-1,0],"max":[-0.2,1,0]},{"bufferView":1,"componentType":5126,"count":3,"type":"VEC3","min":[0.2,-1,0],"max":[2,1,0]}],)"
					   R"("bufferViews":[{"buffer":0,"byteLength":36},{"buffer":0,"byteOffset":36,"byteLength":36}],"buffers":[{"byteLength":72}]})";
	text.resize( ( text.size() + 3 ) / 4 * 4, ' ' );
	const uint32_t words[] = { 0x46546C67, 2, uint32_t( 28 + text.size() + sizeof( corners ) ), uint32_t( text.size() ), 0x4E4F534A }, more[] = { sizeof( corners ), 0x004E4942 };
	std::ofstream out( place, std::ios::binary );
	out.write( reinterpret_cast< const char* >( words ), sizeof( words ) );
	out << text;
	out.write( reinterpret_cast< const char* >( more ), sizeof( more ) );
	out.write( reinterpret_cast< const char* >( corners ), sizeof( corners ) );
}

/// Things of 3Dster that went wrong once.
template< class Check >
void CheckMended( const Library& library, const Plugin& plugin, Check& check )
{
	std::string error;
	const auto line = [ & ]( const char* title, const char* word ) {
		for( const Plugin::Param& p : plugin.params )
			if( p.name == title )
				for( size_t i = 0; i < p.menu.size(); ++i )
					if( p.menu[ i ].find( word ) != std::string::npos )
						return std::to_string( i );
		return std::string( "0" );
	};
	double now = 5.0;
	//So many frames of silence, slowly at first: a model is read on a thread of its own.
	const auto show = [ & ]( Look& look, int frames ) {
		GLuint out = 0;
		for( int i = 0; i < frames; ++i )
		{
			out = look.Render( now += 1.0 / 60.0, Bands() );
			if( i < 40 )
				std::this_thread::sleep_for( std::chrono::milliseconds( 30 ) );
		}
		return ReadBack( out, look.width, look.height );
	};
	//How many points of the picture are lit, mostly red and mostly blue.
	const auto count = []( const std::vector< unsigned char >& pixels ) {
		std::array< int, 3 > all = {};
		for( size_t p = 0; p < pixels.size(); p += 4 )
		{
			const int r = pixels[ p ], g = pixels[ p + 1 ], b = pixels[ p + 2 ];
			all[ 0 ] += r + g + b > 30;
			all[ 1 ] += r > 40 && r > 2 * b;
			all[ 2 ] += b > 40 && b > 2 * r;
		}
		return all;
	};
	const std::string front = plugin.name, model = " Model=" + line( "Model", "No Model" );

	//Without a model a scene that has no shader of its own keeps the one that is there.
	if( plugin.isSource )
	{
		auto look = library.Parse( front + model + " Shader=5", 160, 90, error );
		show( *look, 60 );
		Press( *look, "Scene=" + line( "Scene", "Airwaves" ) );
		check( count( show( *look, 60 ) )[ 0 ] > 500, "a scene leaves nothing to see without a model" );
	}

	//Twenty turns are whole turns for every copy. One turn is not: the ring and the swarm must not jump then.
	for( const char* array : { "Ring", "Swarm" } )
	{
		auto look = library.Parse( front + " Model=2 Shader=0 Copies=0.25 Spin=1 Array=" + line( "Array", array ), 160, 90, error );
		std::vector< unsigned char > last = show( *look, 200 );
		std::vector< double > steps;
		for( int i = 0; i < 600; ++i )//Ten seconds: a turn takes three or four.
		{
			const std::vector< unsigned char > next = show( *look, 1 );
			double step = 0;
			for( size_t k = 0; k < next.size(); ++k )
				step += std::abs( int( next[ k ] ) - int( last[ k ] ) );
			steps.push_back( step );
			last = next;
			std::this_thread::sleep_for( std::chrono::milliseconds( 0 ) );
		}
		std::sort( steps.begin(), steps.end() );
		check( steps.back() < 1.6 * steps[ steps.size() * 95 / 100 ], ( std::string( array ) + " jumps after a turn" ).c_str() );
	}

	const std::filesystem::path home = std::filesystem::temp_directory_path();
	const std::string mark = "path_mend_" + std::to_string( GetCurrentProcessId() ) + "_" + plugin.id;
	const auto write = [ & ]( const char* end, const std::string& text ) {
		std::ofstream( home / ( mark + end ), std::ios::binary ) << text;
		return ( home / ( mark + end ) ).generic_u8string();
	};
	//With more than twelve copies a quarter of the points is drawn: it has to be a quarter of every part.
	{
		SaveTwoParts( home / ( mark + ".glb" ) );
		auto look = library.Parse( front + " Model=0 Shader=0 Spin=0.5 Look=" + line( "Look", "Points" ) + " Copies=0.5 Array=2 File=\"" + ( home / ( mark + ".glb" ) ).generic_u8string() + "\"", 640, 360, error );
		if( !look )
			return check( false, error.c_str() );
		const std::array< int, 3 > seen = count( show( *look, 200 ) );
		check( seen[ 1 ] > 100 && seen[ 2 ] > 100, "with many copies a part of the model has no points" );
	}
	//What is not to be seen in a drawing is not made into anything.
	{
		const std::string svg = write( ".svg", "<svg><rect width='30' height='30' fill='#f00' opacity='0'/>"
											   "<g style='opacity:0.0'><rect x='70' width='30' height='30' fill='#f00' opacity='1'/></g>"
											   "<rect y='70' width='30' height='30' fill='#f00' style='fill-opacity:0%'/>"
											   "<rect x='75' y='75' width='20' height='20' fill='none' stroke='#f00' stroke-width='8' stroke-opacity='0'/>"
											   "<g fill-opacity='0'><circle cx='50' cy='50' r='20' fill='#00f' fill-opacity='1'/></g></svg>" );
		auto look = library.Parse( front + " Model=0 Shader=0 Spin=0.5 File=\"" + svg + "\"", 320, 180, error );
		if( !look )
			return check( false, error.c_str() );
		const std::array< int, 3 > seen = count( show( *look, 200 ) );
		check( seen[ 1 ] < 20 && seen[ 2 ] > 200, "an invisible shape of a drawing is shown" );
	}
	//A model whose .bin is not there, and then it is: picking the same file again reads it again.
	{
		const std::string gltf = write( ".gltf", R"({"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0}],"meshes":[{"primitives":[{"attributes":{"POSITION":0}}]}],)"
												 R"("accessors":[{"bufferView":0,"componentType":5126,"count":3,"type":"VEC3","min":[-1,-1,0],"max":[1,1,0]}],"bufferViews":[{"buffer":0,"byteLength":36}],"buffers":[{"byteLength":36,"uri":")" + mark + R"(.bin"}]})" );
		auto look = library.Parse( front + " Model=0 Shader=0 Spin=0.5 File=\"" + gltf + "\"", 160, 90, error );
		if( !look )
			return check( false, error.c_str() );
		const int before = count( show( *look, 100 ) )[ 0 ];
		const float corners[ 9 ] = { -1, -1, 0, 1, -1, 0, 0, 1, 0 };
		write( ".bin", std::string( reinterpret_cast< const char* >( corners ), sizeof( corners ) ) );
		const auto again = [ & ]( int pause ) {
			std::this_thread::sleep_for( std::chrono::milliseconds( pause ) );
			for( auto& file : look->slots.back()->files )
				file.second = "";
			look->slots.back()->SetFile( gltf );
			return count( show( *look, 200 ) )[ 0 ];
		};
		const int repeated = again( 700 );//show() takes more than a second: the name comes every two or so.
		check( before < 100 && repeated < 100, "a host that repeats the name has a broken model read every time" );
		check( again( 3100 ) > 500, "a model that could not be loaded is not read when it is picked again" );
	}
	std::error_code ignored;
	for( const char* end : { ".glb", ".svg", ".gltf", ".bin" } )
		std::filesystem::remove( home / ( mark + end ), ignored );
}
}// namespace

int Test( const Library& library )
{
	int failures = 0;
	std::mt19937 rng( 7 );
	std::uniform_real_distribution< float > any( 0.0f, 1.0f );
	std::vector< const Plugin* > all;
	for( const auto* list : { &library.plugins, &library.combined } )
		for( const auto& plugin : *list )
			if( const char* only = std::getenv( "PATH_ONLY" ); !only || plugin->name == only )//PATH_ONLY="3Dster" tries one of them.
				all.push_back( plugin.get() );
	if( all.empty() )
	{
		std::printf( "FAIL: there is no such plugin here, so nothing was tested\n" );
		return 1;
	}
	for( const Plugin* plugin : all )
	{
		auto check = [ & ]( bool ok, const char* what ) {
			if( !ok )
				std::printf( "FAIL %s: %s\n", plugin->name.c_str(), what );
			std::fflush( stdout );
			failures += !ok;
		};
		std::string error;
		const std::string source = plugin->isSource ? "" : "Path Cells | ";

		//Runs a look and returns its last frame, checking GL errors and the state handed back every frame.
		auto run = [ & ]( Look& look, int frames, std::function< void( int ) > each ) {
			GLuint out = 0;
			for( int i = 0; i < frames; ++i )
			{
				if( each )
					each( i );
				out = look.Render( 5.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
				GLint program, unit, blend = glIsEnabled( GL_BLEND ), texture, buffer, vertices;
				glGetIntegerv( GL_CURRENT_PROGRAM, &program );
				glGetIntegerv( GL_ACTIVE_TEXTURE, &unit );
				glGetIntegerv( GL_TEXTURE_BINDING_2D, &texture );
				glGetIntegerv( GL_ARRAY_BUFFER_BINDING, &buffer );
				glGetIntegerv( GL_VERTEX_ARRAY_BINDING, &vertices );
				if( const GLenum gl = glGetError() )
				{
					check( false, ( "GL error " + std::to_string( gl ) ).c_str() );
					break;
				}
				if( program || unit != GL_TEXTURE0 || blend || texture || buffer || vertices )
				{
					check( false, "left GL state changed" );
					break;
				}
			}
			for( const auto& slot : look.slots )
				check( !slot->failed, "refused to render" );
			return ReadBack( out, look.width, look.height );
		};
		auto spread = []( const std::vector< unsigned char >& pixels ) {
			double sum = 0, squares = 0;
			const size_t n = pixels.size() / 4;
			for( size_t i = 0; i < n; ++i )
			{
				const double v = ( pixels[ i * 4 ] + pixels[ i * 4 + 1 ] + pixels[ i * 4 + 2 ] ) / 765.0;
				sum += v;
				squares += v * v;
			}
			return std::sqrt( std::max( squares / n - sum / n * sum / n, 0.0 ) );
		};

		//Models and pictures are read on another thread, and then a model takes a second to put itself together.
		const bool reads = std::any_of( plugin->params.begin(), plugin->params.end(), []( const Plugin::Param& p ) { return p.isFile; } );
		auto settle = [ & ]( Look& look, int wait ) {
			run( look, reads ? 80 : 0, [ & ]( int i ) { if( i < 20 ) std::this_thread::sleep_for( std::chrono::milliseconds( wait ) ); } );
		};
		auto look = library.Parse( source + plugin->name, 640, 360, error );
		check( look != nullptr, error.c_str() );
		if( !look )
			continue;
		Slot& slot = *look->slots.back();
		check( plugin->params.size() > 0 && plugin->name.size() <= 16 && plugin->id.size() == 4, "name, id or parameters malformed" );
		settle( *look, 200 );
		const bool empty = plugin->name == "Path Picture" && !std::filesystem::exists( "pictures" );//It has nothing of its own to show.
		check( spread( run( *look, 90, nullptr ) ) > 0.03 || empty, "default picture is flat" );

		for( float value : { 0.0f, 1.0f } )
			run( *look, 20, [ & ]( int ) { for( size_t i = 0; i < slot.values.size(); ++i ) slot.values[ i ].base = value * plugin->params[ i ].max; } );
		run( *look, 240, [ & ]( int i ) { 
			if( i % 4 == 0 && !slot.values.empty() )
			{
				const size_t k = rng() % slot.values.size();
				slot.values[ k ].base = any( rng ) * plugin->params[ k ].max;
			}
		} );
		for( size_t i = 0; i < slot.values.size(); ++i )
			slot.values[ i ].base = plugin->params[ i ].initial;
		settle( *look, 100 );
		check( spread( run( *look, 240, nullptr ) ) > 0.03 || empty, "does not recover from extreme values" );

		//Every parameter has to change the picture. Path One hides most of its own, and --compare covers them.
		int part = 0, parts = 1;//PATH_PART="2/6": the third of six runs side by side, each with its share of the knobs.
		if( const char* share = std::getenv( "PATH_PART" ) )
			sscanf_s( share, "%d/%d", &part, &parts );
		for( size_t i = 0; i < plugin->params.size() && !plugin->combined; ++i )
		{
			const std::string& name = plugin->params[ i ].name;
			if( int( i ) % std::max( 1, parts ) != part )
				continue;
			if( plugin->params[ i ].isSound )
				continue;
			if( reads && ( name == "File" || name == "Play" || name == "Dance" ) )//They need a file of their own.
				continue;
			if( name == "Update Check" || name == "Get Update" )//They belong to the panel, not to the picture.
				continue;
			if( name == "Desktop Audio" || name == "Random Back" || name.rfind( "Keep ", 0 ) == 0 )//What the computer plays is not known here. The others need Random.
				continue;
			const bool dster = plugin->id == "3DST" || plugin->id == "3DSF";//Somebody else's knob of one of these names is just a knob.
			if( name == "Random" && dster )
			{
				CheckRandom( library, source + plugin->name, *plugin, check );
				continue;
			}
			if( name == "Auto" && dster )//3Dster's turns other knobs, and only when the music gives it a reason.
			{
				CheckAuto( library, source + plugin->name, *plugin, i, check );
				continue;
			}
			if( name == "Camera" && dster )//And the menu itself has to show something, like every other.
				CheckCamera( library, plugin->name, check );
			double difference = 0;
			bool opened = true;
			for( const bool full : { false, true } )//As it comes, and if that shows nothing with everything switched on.
			{
				std::vector< unsigned char > frame[ 2 ];
				for( int side = 0; side < 2 && difference <= 0.4; ++side )
				{
					std::string with = plugin->name.rfind( "3Dster", 0 ) == 0 ? " Shader=3 Copies=0.3 Echo=0.6 Lens=0.6 Drive=0.3~bass:0.6" : name == "Wear" && std::any_of( plugin->params.begin(), plugin->params.end(), []( const Plugin::Param& p ) { return p.name == "Picture"; } ) ? " Picture=4" : "";
					if( name == "Text" || name == "Font" || name == "Depth" )//They belong to words.
						for( const Plugin::Param& p : plugin->params )
							if( p.name == "Model" )
								with += " Shader=0 Copies=0 Model=" + std::to_string( std::find( p.menu.begin(), p.menu.end(), "Text: Your Words" ) - p.menu.begin() ) + ( name == "Depth" ? "" : " " + name + ( side ? "=Georgia" : "=Impact" ) );
					if( name == "Pivot" && dster )//It shows once something is tipped.
						with += " ObjectTilt=0.7";
					auto one = library.Parse( source + plugin->name + with, 320, 180, error );
					if( !one )
					{
						check( false, ( "\"" + name + "\": " + error ).c_str() );
						opened = false;
						break;
					}
					std::vector< Value >& values = one->slots.back()->values;
					for( size_t k = 0; k < values.size() && ( full || !reads ); ++k )
						if( plugin->params[ k ].max <= 1.0f && !plugin->params[ k ].isButton )
							//Nothing may be switched off by another parameter; a menu of two shows its second look.
							values[ k ].base = plugin->params[ k ].menu.empty() ? std::min( std::max( values[ k ].base, 0.3f ), 0.7f ) : 1.0f;
					if( name == "Music" || name == "Listen To" )//They push Drive, unless a hand holds it higher.
						values[ 0 ] = {};
					const float most = plugin->params[ i ].max, to = plugin->params[ i ].isButton ? float( side ) : most > 1.0f ? side * most : side ? 0.8f : 0.1f;
					if( !reads )
						values[ i ].base = to;
					settle( *one, 5 );//From here on it is like a hand on the plugin while it plays.
					values[ i ].base = to;
					const bool other = name == "Model" || name == "Next Model" || name == "Shader" || name == "Next Shader";
					frame[ side ] = run( *one, reads ? 90 : 40, [ & ]( int k ) { if( other && k < 20 ) std::this_thread::sleep_for( std::chrono::milliseconds( 40 ) ); } );
				}
				if( frame[ 1 ].empty() )
					break;
				for( size_t k = 0; k < frame[ 0 ].size(); ++k )
					difference += std::abs( int( frame[ 0 ][ k ] ) - int( frame[ 1 ][ k ] ) ) / double( frame[ 0 ].size() );
				if( !reads )
					break;
			}
			check( !opened || difference > ( name == "Speed" ? 0.1 : 0.4 ), ( "\"" + name + "\" does nothing" ).c_str() );
		}

		if( plugin->name.rfind( "3Dster", 0 ) == 0 && part == 0 )//Once, not in every run side by side.
			CheckMended( library, *plugin, check );

		//Resizing, odd sizes, two at once, and giving everything back.
		auto clip = library.Parse( source + plugin->name, 640, 360, error );//One clip that stays while its size changes.
		run( *clip, 3, nullptr );
		for( auto [ w, h ] : { std::pair< int, int >{ 1, 1 }, { 97, 333 }, { 1920, 1080 } } )
		{
			auto resized = library.Parse( source + plugin->name, w, h, error );
			resized->slots.swap( clip->slots );//The same instances in pictures of another size: each is told FF_RESIZE.
			clip = std::move( resized );
			run( *clip, 3, nullptr );
			auto a = library.Parse( source + plugin->name, w, h, error ), b = library.Parse( source + plugin->name, w, h, error );
			run( *a, 3, nullptr );
			run( *b, 3, nullptr );
			run( *a, 3, nullptr );
		}
		clip.reset();
		look.reset();
		GLint alive = 0;
		const auto programs = [] {
			GLint n = 0;
			for( GLuint name = 1; name < 4096; ++name )
				n += glIsProgram( name );
			return n;
		};
		for( GLuint name = 1; name < 4096; ++name )
			alive += glIsTexture( name ) + glIsFramebuffer( name ) + glIsBuffer( name ) + glIsVertexArray( name );
#ifdef __APPLE__
		//There the plugin keeps every program on purpose. But the next clip has to take the same ones.
		const GLint kept = programs();
		for( int i = 0; i < 2; ++i )
		{
			const auto again = library.Parse( source + plugin->name, 97, 333, error );
			run( *again, 3, nullptr );
		}
		alive += programs() - kept;
#else
		alive += programs();
#endif
		check( alive == 0, ( std::to_string( alive ) + " GL objects leaked" ).c_str() );
		std::printf( "%s: tested\n", plugin->name.c_str() );
		std::fflush( stdout );
	}

	//A clip that stopped playing gives its targets back when another one draws, and still works afterwards.
	auto textures = [] {
		int n = 0;
		for( GLuint name = 1; name < 8192; ++name )
			n += glIsTexture( name );
		return n;
	};
	std::string error;
	std::vector< std::unique_ptr< Look > > first, second;
	auto drawAll = [ & ]( std::vector< std::unique_ptr< Look > >& looks ) {
		for( const Plugin* plugin : all )
			looks.push_back( library.Parse( ( plugin->isSource ? "" : "Path Cells | " ) + plugin->name, 320, 180, error ) );
		for( auto& look : looks )
			look->Render( 5.0, Bands() );
	};
	if( !library.Find( "Path Cells" ) )
	{
		std::printf( "--test needs PathCells.dll in the same folder: it is the picture the effects are tried on\n" );
		return 1;
	}
	const int before = textures();
	drawAll( first );
	//A picture or a model stays for the next time the clip is started, so it has to be there before anything is counted.
	std::this_thread::sleep_for( std::chrono::seconds( 1 ) );
	for( auto& look : first )
		look->Render( 5.5, Bands() );
	const int one = textures() - before;
	std::this_thread::sleep_for( std::chrono::seconds( 11 ) );
	drawAll( second );
	const int own = 2 * int( first.size() );//Each Look has two textures of its own.
	if( textures() - before > one + own )
	{
		std::printf( "FAIL: idle clips kept %d textures\n", textures() - before - one - own );
		++failures;
	}
	for( auto& look : first )
	{
		look->Render( 6.0, Bands() );
		for( const auto& slot : look->slots )
			if( slot->failed || glGetError() )
			{
				std::printf( "FAIL %s: does not come back after being idle\n", slot->plugin.name.c_str() );
				++failures;
			}
	}

	//Avenue makes a preview instance in one GL context and destroys it in another. That must not touch the other one's objects.
	const HDC dc = wglGetCurrentDC();
	const HGLRC main = wglGetCurrentContext(), side = wglCreateContext( dc );
	wglShareLists( main, side );
	std::vector< GLuint > arrays( 256 ), targets( 256 );
	glGenVertexArrays( 256, arrays.data() );
	glGenFramebuffers( 256, targets.data() );
	for( int i = 0; i < 256; ++i )
	{
		glBindVertexArray( arrays[ i ] );//An object exists once it has been bound.
		glBindFramebuffer( GL_FRAMEBUFFER, targets[ i ] );
	}
	glBindVertexArray( 0 );
	glBindFramebuffer( GL_FRAMEBUFFER, 0 );
	auto count = [] {
		int n = 0;
		for( GLuint name = 1; name < 1024; ++name )
			n += glIsVertexArray( name ) + glIsFramebuffer( name );
		return n;
	};
	for( const Plugin* plugin : all )
	{
		const int expected = count();
		wglMakeCurrent( dc, side );
		GLuint texture[ 2 ], fbo;
		glGenTextures( 2, texture );
		for( GLuint t : texture )
		{
			glBindTexture( GL_TEXTURE_2D, t );
			glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, 320, 240, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr );
		}
		glBindTexture( GL_TEXTURE_2D, 0 );
		glGenFramebuffers( 1, &fbo );
		glBindFramebuffer( GL_FRAMEBUFFER, fbo );
		glFramebufferTexture2D( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture[ 0 ], 0 );
		auto slot = std::make_unique< Slot >( *plugin, 320, 240 );
		for( size_t k = 0; k < slot->values.size(); ++k )//3Dster keeps more targets with something behind the model, and with a skin that hears.
			if( plugin->params[ k ].name == "Shader" || plugin->params[ k ].name == "Skin" )
				slot->values[ k ].base = plugin->params[ k ].name == "Skin" ? 9.0f : 3.0f;
		const bool reads = std::any_of( plugin->params.begin(), plugin->params.end(), []( const Plugin::Param& p ) { return p.isFile; } );
		for( int f = 0; f < ( reads ? 40 : 1 ); ++f )
		{
			slot->Render( texture[ 1 ], fbo, 320, 240, 5.0 + f / 60.0, Bands() );
			std::this_thread::sleep_for( std::chrono::milliseconds( reads ? 20 : 0 ) );
		}
		glDeleteFramebuffers( 1, &fbo );
		glDeleteTextures( 2, texture );
		wglMakeCurrent( dc, main );
		slot.reset();
		const int lost = expected - count();//Negative where the driver shows one context's framebuffers in the other.
		if( lost > 0 )
		{
			std::printf( "FAIL %s: destroyed %d objects of another GL context\n", plugin->name.c_str(), lost );
			++failures;
		}
	}
	wglDeleteContext( side );

	//A file that is saved again and picked again under the same name is read again.
	for( const Plugin* plugin : all )
		for( const Plugin::Param& p : plugin->params )
			if( p.isFile )
			{
				const bool model = plugin->name.rfind( "3Dster", 0 ) == 0;
				const std::filesystem::path place = std::filesystem::temp_directory_path() / ( "path_test_" + std::to_string( GetCurrentProcessId() ) + "_" + plugin->id + ( model ? ".glb" : ".png" ) );
				//In quotes: the temp folder of a user with a space in the name has one too.
				auto look = library.Parse( std::string( plugin->isSource ? "" : "Path Cells | " ) + plugin->name + " File=\"" + place.generic_u8string() + "\"", 320, 180, error );
				if( !look )
				{
					std::printf( "FAIL %s: %s\n", plugin->name.c_str(), error.c_str() );
					++failures;
					continue;
				}
				const auto redness = [ & ]( bool red ) {
					if( model )
						SaveTriangle( place, red );
					else
						SavePng( place.wstring(), 16, 16, [ & ] {
							std::vector< unsigned char > dots;
							for( int i = 0; i < 256; ++i )
								dots.insert( dots.end(), { (unsigned char)( red ? 255 : 0 ), 0, (unsigned char)( red ? 0 : 255 ), 255 } );
							return dots;
						}() );
					std::this_thread::sleep_for( std::chrono::milliseconds( 700 ) );
					look->slots.back()->files[ size_t( &p - plugin->params.data() ) ] = "";
					look->slots.back()->SetFile( place.generic_u8string() );
					GLuint out = 0;
					for( int f = 0; f < 140; ++f, std::this_thread::sleep_for( std::chrono::milliseconds( f < 40 ? 20 : 0 ) ) )
						out = look->Render( 5.0 + f / 60.0, Bands() );
					const std::vector< unsigned char > pixels = ReadBack( out, 320, 180 );
					double sum = 0;
					for( size_t i = 0; i < pixels.size(); i += 4 )
						sum += int( pixels[ i ] ) - int( pixels[ i + 2 ] );
					return sum / ( pixels.size() / 4 );
				};
				const double first = redness( true ), second = redness( false );
				if( first - second < 2.0 )
				{
					std::printf( "FAIL %s: a file that was saved again stays the old one (%.2f, %.2f)\n", plugin->name.c_str(), first, second );
					++failures;
				}
				look.reset();
				std::error_code ignored;
				std::filesystem::remove( place, ignored );
			}
	glDeleteVertexArrays( 256, arrays.data() );
	glDeleteFramebuffers( 256, targets.data() );

	std::printf( failures ? "%d failure(s)\n" : "All plugins pass\n", failures );
	return failures ? 1 : 0;
}
