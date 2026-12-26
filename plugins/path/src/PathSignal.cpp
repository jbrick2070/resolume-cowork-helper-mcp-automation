#include "PathPlugin.h"
#include "World.h"
#include "Ears.h"
#include "heads.h"
#include "icons.h"
#include "land.h"
#include "NewYear.h"
#include "shaders.h"
#include <algorithm>
#include <cmath>
#include <cstring>
using namespace ffglex;

/// Machines that turn sound and light into signals, and living things that do the same. Each picture does what the real
/// one does: the first ones are in glsl/signal.glsl, the others in one file each.
/// It listens to the music itself, or shares the ears of the plugin it draws in.
class PathSignal : public PathPlugin
{
public:
	PathSignal() :
		PathPlugin( 0, { { "Drive", 0.0f }, { "Music", 0.6f }, { "Picture", 0.0f, Titles() }, { "Speed", 0.5f }, { "Zoom", 0.5f }, { "Wear", 0.5f }, { "Palette", 0.0f } } ),
		spectrum( unsigned( Params().size() ) )
	{
		SetBufferParamInfo( spectrum, "FFT", Ears::kBins, FF_USAGE_FFT );
		ShowKnobs( false );
	}

	static const std::vector< std::string >& Titles()
	{
		static const std::vector< std::string > all = { "Magnet", "Video Wall", "Record Cutter", "Feedback", "Composite", "Afterglow", "Patch Bay", "Schematic", "Video Tape", "Core Memory", "Satellites", "Talking Head", "Lens", "Genlock", "Channels",
			"Needle", "Head Drum", "Electron Eye", "Eight Windows", "Wipe", "Summing Amp", "Oscillator", "Ladder Filter",
			"Nerve", "Walking Motor", "Leaf Pores", "First Tide", "Water Sense", "Squid Skin", "Spiral Aloe", "Comb Jelly",
			"Breathing Tree", "Wing Scales", "Hawk Moth", "Night Flower",
			"Counterfield", "Paper Birds", "Eye To Eye", "String Garden", "Two Eyes",
			"Transistor Ladder", "Colorizer", "Color Under", "Wavefolder",
			"Cell Sorting", "Blood Hunt", "Heart", "Living Crystal", "Family Tree",
			"Signal Loom", "Thousand Windows", "Switchboard", "Satellite Relay", "Optical Sound", "Koi Tanks",
			"Side B", "Piano Teeth", "Wax Cylinder", "Ripe Microphone", "Electron Gun", "Theatre",
			"Puppet", "Dance Steps", "Moving Walkway", "Behind The Curtain", "Brush Stroke", "Marbled Ink",
			"Letterpress", "Rollers", "Cut Landscape", "Night Side", "Solar Eclipse", "Tower Bay",
			"Aqueduct", "Umbrella", "Weather Map", "Shoals", "Flip Sign", "Loose Tape",
			"Robot Hand", "Robot Arms", "Reed Wheel", "Manta Rays", "Incense",
			"Torn Cloth", "Borrowed Gravity",
			"Borrowed Sky", "Gilded Loss", "Cantilever", "Aftercurrent", "Long Shadow",
			"Water Clock", "Stone Calendar", "Under The Tree", "A Year Of Sun", "Song Sand",
			"Scratched Film", "Missing Frames", "Radar Echo", "Dreamed Hands", "Countdown Clock",
			"Strobe Platter", "Timecode",
			"Water Screen", "House Party", "Four Formats", "The Night Watch", "Three Departures", "Spin", "Low Water", "Silver Bath", "Antiquity on Air", "Iron Interlace", "Hold the Echo",
			"Sinogram",
			"Seven Roots", "Nine Eyes", "Five Ears", "Hot Junction", "Keeler Cut", "Burnt Sienna", "Featherweight", "Switchback", "Three Scars", "Narrow Gate", "Tiger Stripes", "The Far Shore", "Regolith", "Electron Brush", "Third Yoke", "Event Score", "Night Room", "X-Ray Hand", "Shadow Walker", "Seven Inputs", "Degauss", "Thirty-Two Lines",
			"Leaded Glass", "Magma", "Quicksilver", "Honeycomb", "Ripple Yard",
			"Seahorse", "Coral Lace", "Deep Zoom", "Dendrite",
			"Courtyard", "Filament", "Slate", "Marbled Paper", "Current", "Wavefront", "Coral Head", "Hedge Maze", "Spore Heads", "Wet Leaf",
			"Long Fuse", "Midnight Tubes", "Mirror Ball", "Last Glass", "Sixty Stones", "Sky Lanterns" };
		return all;
	}

	/// The host hears the music for it. loud: how much of it gets through.
	void Share( const Ears* others, float loud ) { lent = others, lentLoud = loud; }
	/// Gets the chosen picture ready without drawing. False while it would still show the one before.
	bool Comes()
	{
		Change( int( P( PICTURE ) + 0.5f ) );
		return !busy;
	}

	FFResult SetFloatParameter( unsigned int index, float value ) override
	{
		if( index == spectrum )//Its values arrive one by one, by another way.
			return FF_SUCCESS;
		const float before = index == PICTURE ? P( PICTURE ) : 0.0f;
		const FFResult result = PathPlugin::SetFloatParameter( index, value );
		if( index == PICTURE && P( PICTURE ) != before )
			ShowKnobs( true );
		return result;
	}

protected:
	enum { DRIVE, MUSIC, PICTURE, SPEED, ZOOM, WEAR, PALETTE };
	/// Only the first pictures can come closer, and only a worn tape or a bad cable has something to lose.
	void ShowKnobs( bool tellHost )
	{
		const int picture = int( P( PICTURE ) + 0.5f );
		const std::string& title = Titles()[ size_t( picture ) ];
		SetParamVisibility( ZOOM, picture < kOwn, tellHost );
		SetParamVisibility( WEAR, title == "Composite" || title == "Genlock" || title == "Channels", tellHost );
	}
	/// Some were painted for a dark gallery. On a stage they need more light.
	static float Lift( const std::string& title )
	{
		static const std::pair< const char*, float > dark[] = { { "Behind The Curtain", 0.9f }, { "Loose Tape", 0.35f }, { "Robot Hand", 0.35f }, { "Robot Arms", 0.35f },
			{ "Reed Wheel", 0.6f }, { "Borrowed Gravity", 0.7f }, { "Torn Cloth", 0.5f }, { "Shoals", 0.4f }, { "Solar Eclipse", 0.3f }, { "Dance Steps", 0.3f }, { "Koi Tanks", 0.4f } };
		for( const auto& d : dark )
			if( title == d.first )
				return d.second;
		return 0.0f;
	}
	/// A picture that is alive: its rules take steps in a small world, and the picture shows the world.
	struct Living
	{
		const char* title;
		const char* rules;
		const char* mark; ///< Set in front of the rules.
		int rounds;       ///< Steps in a sixtieth of a second.
		int fine;         ///< The world is so many times finer sideways than upwards.
		bool cells;       ///< Its cells are counted after every sixtieth.
		int young;        ///< Steps it has behind it when it is first seen.
		int high;         ///< How many points it is high. 0: as large as the picture.
		int wide = 0;     ///< How many it is wide. 0: in the shape of the picture.
		bool nearest = false;
		int gulp = 128;   ///< So many of its young steps are taken in one frame.
	};
	static const Living* Alive( int picture )
	{
		static const Living all[] = {
			{ "Cell Sorting", glsl::world_potts, "", 16, 1, true, 1600, 288 },
			{ "Blood Hunt", glsl::world_potts, "#define HUNT\n", 16, 1, true, 1600, 288 },
			{ "Heart", glsl::world_heart, "", 14, 1, false, 0, 288 },
			{ "Living Crystal", glsl::world_nematic, "", 16, 1, false, 4800, 288 },
			{ "Family Tree", glsl::world_tree, "", 1, 2, false, 600, 288 },
			{ "Signal Loom", glsl::world_agy_loom, "", 2, 1, false, 360, 36 },
			{ "Song Sand", glsl::world_sand, "", 8, 1, false, 0, 432 },
			{ "Missing Frames", glsl::world_missing, "", 2, 1, false, 0, 432 },
			{ "Radar Echo", glsl::world_echo, "", 1, 1, false, 0, 288 },
			{ "Dreamed Hands", glsl::world_dream, "", 1, 1, false, 640, 288, 0, false, 10 },
			{ "House Party", glsl::world_rooms, "", 8, 1, false, 240, 320 },
			{ "Sinogram", glsl::world_fable_sinogram, "", 1, 1, false, 0, 944, 720, false },
			{ "Seven Roots", glsl::world_space_roots, "", 1, 1, false, 0, 540, 0, false },
			{ "Nine Eyes", glsl::world_space_eyes, "", 1, 1, false, 0, 540, 0, false },
			{ "Five Ears", glsl::world_space_ears, "", 1, 1, false, 0, 540, 0, false },
			{ "Hot Junction", glsl::world_space_junction, "", 1, 1, false, 0, 540, 0, false },
			{ "Tiger Stripes", glsl::world_space_tiger, "", 1, 1, false, 0, 540, 0, false },
			{ "The Far Shore", glsl::world_space_shore, "", 1, 1, false, 0, 540, 0, false },
			{ "Regolith", glsl::world_fable_regolith, "", 1, 1, false, 0, 1536, 1536, false },
			{ "Electron Brush", glsl::world_fable_brush, "", 1, 1, false, 0, 0, 0, false },
			{ "Third Yoke", glsl::world_fable_yoke, "", 1, 1, false, 0, 672, 768, false },
			{ "Event Score", glsl::world_fable_score, "", 1, 1, false, 0, 136, 1280, true },
			{ "Night Room", glsl::world_fable_room, "", 1, 1, false, 0, 120, 256, false },
			{ "X-Ray Hand", glsl::world_fable_xray, "", 1, 1, false, 0, 360, 960, false },
			{ "Shadow Walker", glsl::world_fable_walker, "", 1, 1, false, 0, 8, 256, true },
			{ "Seven Inputs", glsl::world_fable_inputs, "", 1, 1, false, 0, 1, 16, true },
			{ "Degauss", glsl::world_fable_degauss, "", 1, 1, false, 0, 288, 512, false },
			{ "Thirty-Two Lines", glsl::world_fable_lines, "", 1, 1, false, 0, 2, 8, true },
			{ "Coral Head", glsl::world_coral, "", 3, 1, false, 5000, 270, 0, false, 128 },
			{ "Wavefront", glsl::world_tank, "", 6, 1, false, 900, 432, 0, false, 60 },
		};
		for( const Living& l : all )
			if( Titles()[ size_t( picture ) ] == l.title )
				return &l;
		return nullptr;
	}
	static std::string Rules( const Living& l )
	{
		if( std::strncmp( l.rules, "#version", 8 ) == 0 )//It stands alone.
			return l.rules;
		return std::string( glsl::common ) + glsl::world + l.mark + l.rules;
	}

	static constexpr int kOwn = 15;///< So many pictures are in signal.glsl. Those after them know neither Zoom nor Wear.

	/// Every picture is a program of its own: the driver has less to do, and the card too.
	static std::string Program( int picture )
	{
		static const char* const others[] = { glsl::signal_needle, glsl::signal_drum, glsl::signal_eye, glsl::signal_windows, glsl::signal_wipe, glsl::signal_sum, glsl::signal_oscillator, glsl::signal_ladder,
			glsl::alive_nerve, glsl::alive_motor, glsl::alive_pores, glsl::alive_tide, glsl::alive_water, glsl::alive_skin, glsl::alive_aloe, glsl::alive_comb,
			glsl::alive_tree, glsl::alive_scales, glsl::alive_moth, glsl::alive_flower,
			glsl::signal_fold, glsl::signal_birds, glsl::signal_gaze, glsl::signal_strings, glsl::signal_gaze,
			glsl::signal_gem_ladder, glsl::signal_gem_colorizer, glsl::signal_gem_colorunder, glsl::signal_gem_wavefolder,
			glsl::show_sorting, glsl::show_hunt, glsl::show_heart, glsl::show_crystal, glsl::show_tree,
			glsl::signal_agy_loom, glsl::signal_agy_windows, glsl::signal_agy_switchboard, glsl::signal_agy_handoff, glsl::signal_agy_optical, glsl::signal_agy_koi,
			glsl::signal_gpt_sideb, glsl::signal_gpt_teeth, glsl::signal_gpt_cylinder, glsl::signal_gpt_lunch, glsl::signal_gpt_gun, glsl::signal_gpt_theatre,
			glsl::signal_gpt_puppet, glsl::signal_gpt_steps, glsl::signal_gpt_walkway, glsl::signal_codex_curtain, glsl::signal_gpt_brush, glsl::signal_gpt_marbling,
			glsl::signal_codex_press, glsl::signal_codex_rollers, glsl::signal_codex_landscape, glsl::signal_gpt_night, glsl::signal_gpt_eclipse, glsl::signal_gpt_bay,
			glsl::signal_gpt_aqueduct, glsl::signal_gpt_umbrella, glsl::signal_gpt_weather, glsl::signal_codex_shoals, glsl::signal_gpt_flip, glsl::signal_codex_tape,
			glsl::signal_codex_hand, glsl::signal_codex_arms, glsl::signal_codex_wheel, glsl::signal_gpt_manta, glsl::signal_gpt_incense,
			glsl::signal_codex_cloth, glsl::signal_codex_gravity,
			glsl::signal_second_sky, glsl::signal_second_koi, glsl::signal_second_cantilever, glsl::signal_second_aftercurrent, glsl::time_stones,
			glsl::time_water, glsl::time_wheels, glsl::time_suns, glsl::time_year, glsl::time_sand,
			glsl::time_scratch, glsl::time_missing, glsl::time_echo, glsl::time_dream, glsl::time_clock,
			glsl::signal_strobe, glsl::signal_timecode,
			glsl::signal_rain, glsl::signal_rooms, glsl::signal_formats, glsl::signal_codex_watch, glsl::signal_codex_train, glsl::signal_codex_spin, glsl::signal_codex_weed, glsl::signal_codex_bath, glsl::signal_codex_slats, glsl::signal_codex_forge, glsl::signal_codex_echo,
			glsl::signal_fable_sinogram,
			glsl::signal_space_roots, glsl::signal_space_eyes, glsl::signal_space_ears, glsl::signal_space_junction, glsl::signal_space_keeler, glsl::signal_space_sienna, glsl::signal_space_feather, glsl::signal_space_switchback, glsl::signal_space_scars, glsl::signal_space_gate, glsl::signal_space_tiger, glsl::signal_space_shore, glsl::signal_fable_regolith, glsl::signal_fable_brush, glsl::signal_fable_yoke, glsl::signal_fable_score, glsl::signal_fable_room, glsl::signal_fable_xray, glsl::signal_fable_walker, glsl::signal_fable_inputs, glsl::signal_fable_degauss, glsl::signal_fable_lines,
			glsl::matter_glass, glsl::matter_magma, glsl::matter_mercury, glsl::matter_honey, glsl::matter_gravel,
			glsl::matter_julia, glsl::matter_julia, glsl::matter_julia, glsl::matter_julia,
			glsl::matter_court, glsl::matter_bulbs, glsl::matter_slate, glsl::matter_marbled, glsl::matter_current, glsl::matter_tank,
			glsl::matter_coral, glsl::matter_maze, glsl::matter_spores, glsl::matter_leaf,
			glsl::count_fuse, glsl::count_tubes, glsl::count_ball, glsl::count_glass, glsl::count_dominoes, glsl::count_lanterns };
		if( picture < kOwn )
			return std::string( glsl::common ) + "const int Picture = " + std::to_string( picture ) + ";\n" + glsl::signal;
		const char* const other = others[ std::min< size_t >( size_t( picture - kOwn ), std::size( others ) - 1 ) ];
		if( Titles()[ size_t( picture ) ] == "Two Eyes" )//The same eye twice, with room for something in the middle.
			return std::string( "#version 410 core\n#define PAIRED 1\n" ) + std::strchr( other, '\n' );
		static const std::pair< const char*, const char* > marks[] = { { "Coral Lace", "#define LACE\n" }, { "Deep Zoom", "#define DEEP\n" }, { "Dendrite", "#define FROST\n" } };
		std::string mark;
		for( const auto& m : marks )
			if( Titles()[ size_t( picture ) ] == m.first )
				mark = m.second;//One shader, several pictures.
		const bool counts = std::strstr( other, "readClock()" ) != nullptr;//It waits for the new year.
		const std::string letters = std::string( counts || std::strstr( other, "glyphSDF" ) ? glsl::letters : "" ) + ( std::strstr( other, "film(" ) ? glsl::matter : "" ) + ( counts ? glsl::countdown : "" );
		if( Alive( picture ) && std::strncmp( other, "#version", 8 ) != 0 && !std::strstr( other, "film(" ) )
			return std::string( glsl::common ) + glsl::world + letters + other;
		return std::strncmp( other, "#version", 8 ) == 0 ? std::string( other ) : std::string( glsl::common ) + letters + mark + other;
	}

	bool Compile() override
	{
		sharedShaders = { &machine, &rules, &sums };
		shown = asked = int( P( PICTURE ) + 0.5f );
		const Living* l = Alive( shown );
		return Start( machine, Program( shown ) ) && ( !l || Start( rules, Rules( *l ) ) ) && sums.Compile( glsl::world_sums_vertex, glsl::world_sums ) && Build( glass, glsl::signal_out );
	}
	/// One picture this card cannot draw must not take the others with it.
	bool Again() override { return int( P( PICTURE ) + 0.5f ) != shown && Compile(); }
	bool Allocate( int w, int h ) override
	{
		world.Release();//It is made again in the new shape when it is needed.
		return past.Create( w, h, GL_RGBA16F, GL_LINEAR, GL_CLAMP_TO_EDGE );
	}
	void Free() override
	{
		past.Release();
		world.Release();
		coming.Release();
		comingRules.Release();
		busy = false;
		asked = shown;//Whatever was on its way is asked for again.
		glDeleteTextures( 1, &soundTex );
		glDeleteTextures( 3, tables );
		soundTex = tables[ 0 ] = tables[ 1 ] = tables[ 2 ] = 0;
	}

	void Draw() override
	{
		const int steps = StepsAt60();
		if( !lent )
		{
			const auto& bins = FindParamInfo( spectrum )->elements;
			notes.resize( bins.size() );
			for( size_t i = 0; i < bins.size(); ++i )
				notes[ i ] = bins[ i ].value;
			own.Hear( notes, dt, steps );
		}
		const Ears& ears = lent ? *lent : own;
		const float loud = lent ? lentLoud : P( MUSIC );
		Listen( ears, loud );

		Change( int( P( PICTURE ) + 0.5f ) );
		const int picture = shown;
		const float t = Since( 0, 0.25 + 1.5 * P( SPEED ) ), travel = Since( 1, 0.3 + 1.2 * drive );
		const NewYear clock( dt );
		if( const Living* l = Alive( picture ) )
			Live( *l, ears, t, steps );
		//A camera that films its own screen adds up picture after picture: it takes as many as a sixtieth of a second each.
		for( int i = picture == 3 ? steps : 1; i > 0; --i )
		{
			Into( past );
			Use( machine, past.width, past.height, t );
			ShowSound( ears, machine );
			ShowTables();
			if( Alive( picture ) )
				ShowWorld( machine );
			Texture( machine, "Past", 0, past.Read() );
			machine.Set( "Drive", drive );
			machine.Set( "Time", t );
			machine.Set( "Zoom", 0.5f * std::pow( 4.0f, P( ZOOM ) ) );
			machine.Set( "Wear", P( WEAR ) );
			machine.Set( "Bass", band[ 0 ].now );
			machine.Set( "Mids", band[ 1 ].now );
			machine.Set( "Highs", band[ 2 ].now );
			machine.Set( "SinceHit", float( std::min( sinceHit, 100.0 ) ) );
			machine.Set( "Travel", travel );
			machine.Set( "Now", float( clock.now ) );
			machine.Set( "Left", float( clock.left ) );
			machine.Set( "Year", clock.year );
			machine.Set( "Keep", float( std::exp( -9.0 * dt ) ) );
			machine.Set( "KeepLong", float( std::exp( -dt / 1.6 ) ) );
			Quad();
			past.Swap();
		}
		//Smaller and smaller copies: from them comes the light around bright things.
		glActiveTexture( GL_TEXTURE0 );
		glBindTexture( GL_TEXTURE_2D, past.Read() );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR );
		glGenerateMipmap( GL_TEXTURE_2D );
		ToHost();
		Use( glass, width, height, t );
		Texture( glass, "Past", 0, past.Read() );
		glass.Set( "Picture", picture );
		glass.Set( "Hue", picture < kOwn ? 0.0f : P( PALETTE ) );
		glass.Set( "Night", Titles()[ picture ] == "Ladder Filter" ? 1.0f : 0.0f );//Drawn on light paper.
		glass.Set( "Shine", 1.0f + 0.4f * band[ 0 ].now );
		glass.Set( "Lift", Lift( Titles()[ picture ] ) );
		Quad();
		glActiveTexture( GL_TEXTURE0 );
		glBindTexture( GL_TEXTURE_2D, past.Read() );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
	}

private:
	/// Another picture: the one before it stays until the driver has finished the new program.
	void Change( int picture )
	{
		bool good = true;
		if( picture != asked )
		{
			asked = picture;
			const Living* l = Alive( picture );
			comingRules.Release();
			busy = picture != shown && Start( coming, Program( picture ) ) && ( !l || Start( comingRules, Rules( *l ) ) );
			if( !busy )
				coming.Release(), comingRules.Release();
		}
		const bool ready = busy && coming.Settled( good );
		if( ready && comingRules.Settled( good ) )
		{
			busy = false;
			if( good )
			{
				machine = coming, rules = comingRules, shown = asked;
				for( int i : { 0, 1 } )//Not every time at the same moment, but early.
					start[ i ] = Drift( i, 0.0 ) - std::fmod( Drift( i, 0.0 ), 600.0 );
				world.Release();
			}
			coming.Release();
			comingRules.Release();
		}
	}

	/// The time a picture has been running, faster and slower with a knob. It starts again after hours: a float has no more places.
	float Since( int slot, double rate ) { return float( std::fmod( Drift( slot, rate ) - start[ slot ], 8192.0 ) ); }

	/// Light that follows a knob: up at once, but not more often than some three times a second, and down softly.
	struct Slow
	{
		float now = 0.0f, since = 1.0f;
		void To( float to, double dt )
		{
			since += float( dt );
			if( to > now + 0.08f && since > 0.40f )
				since = 0.0f;
			if( since < 0.07f )
				now += std::max( to - now, 0.0f ) * float( 1.0 - std::exp( -dt / 0.02 ) );
			else
				now += std::min( to - now, 0.0f ) * float( 1.0 - std::exp( -dt / 0.16 ) );
		}
	};

	void Listen( const Ears& ears, float loud )
	{
		slow.To( P( DRIVE ), dt );
		drive = slow.now;
		//Without music Drive alone plays all of it.
		const float share[] = { 1.0f, 0.75f, 0.55f };
		for( int b = 0; b < 3; ++b )
			band[ b ].To( std::max( loud * ears.level[ b ], share[ b ] * P( DRIVE ) ), dt );
		const float push = std::max( loud * ears.level[ Ears::kBass ], P( DRIVE ) );
		sinceHit += dt;
		if( push > 0.5f && armed && sinceHit > 0.5 )
			sinceHit = 0.0, armed = false;
		armed = armed || push < 0.3f;
		//The columns that are new since the last picture. A knob has no pitches: it plays a few that change with every beat.
		for( ; column != ears.head; )
		{
			column = ( column + 1 ) % Ears::kPast;
			for( int r = 0; r < Ears::kRows; ++r )
			{
				const float wave = 0.5f + 0.5f * std::sin( 2.4f * float( r ) + 1.7f * float( std::floor( clock * 2.0 ) ) ) * std::cos( 0.9f * float( r ) );
				const float played = drive * wave * wave * ( loud > 0.0f ? 1.0f - ears.playing : 1.0f );
				picture_[ r ][ column ] = static_cast< unsigned char >( 255.0f * std::min( std::max( std::min( 1.6f * loud, 1.0f ) * ears.past[ r ][ column ] / 255.0f, played * played ), 1.0f ) );
			}
		}
	}

	/// The world takes its steps. A new one is grown before anybody has time to wait for it, but not all in one frame.
	void Live( const Living& l, const Ears& ears, float t, int steps )
	{
		const int high = l.high ? l.high : height, wide = l.wide ? l.wide : l.high ? std::min( std::max( l.fine * high * width / std::max( 1, height ), 64 ) & ~1, 2048 ) : width;
		const bool alone = std::strncmp( l.rules, "#version", 8 ) == 0;
		if( ( world.width != wide || world.height != high ) && !world.Create( wide, high, alone, l.high && !l.wide && !alone, l.nearest ) )
			return;
		if( world.round == 0 )
			young = l.young;
		int todo = std::max( steps, world.round == 0 ? 1 : 0 ) * l.rounds;//A new one is never shown empty.
		if( young > 0 )
			todo += std::min( young, l.gulp ), young -= std::min( young, l.gulp );//Not all at once: that would be a dropped frame.
		ShowSound( ears, rules );
		while( todo > 0 )
		{
			const int now = std::min( todo, std::max( l.rounds, 1 ) );
			Use( rules, world.width, world.height, t );
			rules.Set( "Time", t );
			rules.Set( "Bass", band[ 0 ].now );
			rules.Set( "Mids", band[ 1 ].now );
			rules.Set( "Highs", band[ 2 ].now );
			glUniform2i( rules.FindUniform( "World" ), world.width, world.height );
			Texture( rules, "Sound", 1, soundTex );
			Texture( rules, "Cells", 7, world.Cells() );
			for( int i = 0; i < now; ++i )
			{
				world.Into();
				Texture( rules, "A", 5, world.A() );
				Texture( rules, "B", 6, world.B() );
				Texture( rules, "Last", 5, world.A() );
				rules.Set( "Round", world.round );
				Quad();
				world.Swap();
			}
			todo -= now;
			if( l.cells )
			{
				glUseProgram( sums.GetGLID() );
				glUniform2i( sums.FindUniform( "World" ), world.width, world.height );
				Texture( sums, "A", 5, world.A() );
				world.AddUp();
			}
		}
	}
	void ShowWorld( const Shader& shader )
	{
		glUniform2i( shader.FindUniform( "World" ), world.width, world.height );
		shader.Set( "Round", world.round );
		Texture( shader, "A", 5, world.A() );
		Texture( shader, "B", 6, world.B() );
		Texture( shader, "Image", 5, world.A() );
		Texture( shader, "State", 5, world.A() );
		Texture( shader, "Cells", 7, world.Cells() );
	}

	void ShowSound( const Ears& ears, const Shader& shader )
	{
		{
			const Unpack plain;
			const bool fresh = soundTex == 0;
			if( fresh )
				glGenTextures( 1, &soundTex );
			glBindTexture( GL_TEXTURE_2D, soundTex );
			if( fresh )
			{
				glTexImage2D( GL_TEXTURE_2D, 0, GL_R8, Ears::kPast, Ears::kRows, 0, GL_RED, GL_UNSIGNED_BYTE, picture_ );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
			}
			else
				glTexSubImage2D( GL_TEXTURE_2D, 0, 0, 0, Ears::kPast, Ears::kRows, GL_RED, GL_UNSIGNED_BYTE, picture_ );
		}
		glUseProgram( shader.GetGLID() );
		Texture( shader, "Sound", 1, soundTex );
		shader.Set( "SoundNow", ( ears.head + 0.5f ) / Ears::kPast );
	}

	/// What the pictures look up: the land of the earth, three faces, twelve icons.
	void ShowTables()
	{
		if( !tables[ 0 ] )
		{
			std::vector< unsigned char > land( size_t( kLandWide ) * kLandHigh ), icons( size_t( kIconCount ) * 256 );
			for( size_t i = 0; i < land.size(); ++i )
				land[ i ] = kLand[ i / 64 ] >> ( i % 64 ) & 1 ? 255 : 0;
			for( size_t i = 0; i < icons.size(); ++i )
				icons[ i ] = static_cast< unsigned char >( 85 * ( kIcons[ i / 16 ] >> ( 2 * ( i % 16 ) ) & 3 ) );
			const Unpack plain;
			glPixelStorei( GL_UNPACK_ALIGNMENT, 1 );
			glGenTextures( 3, tables );
			const auto table = [ & ]( int i, GLint format, int w, int h, GLenum type, const void* data, GLint filter ) {
				glBindTexture( GL_TEXTURE_2D, tables[ i ] );
				glTexImage2D( GL_TEXTURE_2D, 0, format, w, h, 0, GL_RED, type, data );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, i == 0 ? GL_REPEAT : GL_CLAMP_TO_EDGE );
				glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
			};
			table( 0, GL_R8, kLandWide, kLandHigh, GL_UNSIGNED_BYTE, land.data(), GL_LINEAR );
			table( 1, GL_R16, kHeadWide, kHeadHigh * kHeadCount, GL_UNSIGNED_SHORT, kHeads, GL_LINEAR );
			table( 2, GL_R8, 16, 16 * kIconCount, GL_UNSIGNED_BYTE, icons.data(), GL_NEAREST );
		}
		Texture( machine, "Land", 2, tables[ 0 ] );
		Texture( machine, "Heads", 3, tables[ 1 ] );
		Texture( machine, "Icons", 4, tables[ 2 ] );
	}

	const unsigned int spectrum;///< The number of the last parameter: the sound that Resolume hands over.
	Shader machine, coming, glass, rules, comingRules, sums;
	World world;
	int young = 0;            ///< Steps a new world still has to grow.
	double start[ 2 ] = {};  ///< When the picture on screen came.
	int shown = 0, asked = 0;///< The picture on screen, and the one that is wanted.
	bool busy = false;        ///< The driver still works on it.
	Loop past;
	GLuint soundTex = 0, tables[ 3 ] = {};
	Ears own;
	const Ears* lent = nullptr;
	float lentLoud = 0.0f, drive = 0.0f;
	std::vector< float > notes;
	unsigned char picture_[ Ears::kRows ][ Ears::kPast ] = {};
	int column = 0;
	Slow slow, band[ 3 ];
	double sinceHit = 100.0;
	bool armed = true;
};

PATH_PLUGIN( PathSignal, "PSIG", "Path Signal", FF_SOURCE, "Machines that turn sound into light: a record cutter, a radar tube, a scan processor, core memory, satellites" )
