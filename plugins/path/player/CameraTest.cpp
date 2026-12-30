#include "../src/Camera.h"
#include <cstdio>
#include <random>

namespace
{
using View = Camera::View;
constexpr double degree = 3.141592653589793 / 180.0;
int failures = 0;

template< class... Numbers >
void Check( bool passed, const char* what, Numbers... numbers )
{
	std::printf( "%s ", passed ? "ok" : "FAIL" );
	std::printf( what, numbers... );
	std::printf( "\n" );
	failures += !passed;
}

bool Near( double a, double b )
{
	return std::fabs( a - b ) < 1e-7;
}

bool Zero( const View& v )
{
	return v.turn == 0 && v.tilt == 0 && v.roll == 0 && v.closer == 0 && v.x == 0 && v.y == 0;
}

bool Reads( const View& a, const View& b )
{
	return std::fabs( a.turn - b.turn ) >= 25 * degree - 1e-9 || std::fabs( a.tilt - b.tilt ) >= 18 * degree - 1e-9
		|| std::fabs( a.closer - b.closer ) >= std::log( 1.3 ) - 1e-9;
}

View Difference( const View& a, const View& b, double dt )
{
	return { ( a.turn - b.turn ) / dt, ( a.tilt - b.tilt ) / dt, ( a.roll - b.roll ) / dt,
		( a.closer - b.closer ) / dt, ( a.x - b.x ) / dt, ( a.y - b.y ) / dt };
}

double Angle( const View& v )
{
	return std::sqrt( v.turn * v.turn + v.tilt * v.tilt + v.roll * v.roll ) / degree;
}

double Travel( const View& v )
{
	return std::sqrt( v.closer * v.closer + v.x * v.x + v.y * v.y );
}

//A velocity belongs halfway between its two pictures. A cut has no such velocity.
struct Watch
{
	View before, velocity;
	double interval = 0, speed = 0, acceleration = 0, travel = 0, change = 0, turn = 0;
	bool bounded = true, turning = true;

	void See( const Camera& camera, double dt, double fastest )
	{
		const View& v = camera.Now();
		bounded &= Angle( v ) < 60 && v.closer > -0.3 && v.closer < 0.7 && std::fabs( v.x ) < 0.5 && std::fabs( v.y ) < 0.5
			&& std::isfinite( camera.At() ) && ( !camera.Off() || Zero( v ) );
		if( interval == 0 || camera.Cut() )
		{
			interval = -1;
			turning &= camera.Turning() == 0;
		}
		else
		{
			const View rate = Difference( v, before, dt );
			speed = std::max( speed, Angle( rate ) );
			travel = std::max( travel, Travel( rate ) );
			turn = std::max( turn, std::fabs( rate.turn ) / ( 360 * degree ) );
			turning &= Near( camera.Turning(), Angle( rate ) / 360 ) && std::fabs( rate.turn ) <= fastest * 360 * degree + 1e-9;
			if( interval > 0 )
			{
				const View a = Difference( rate, velocity, ( dt + interval ) / 2 );
				acceleration = std::max( acceleration, Angle( a ) );
				change = std::max( change, Travel( a ) );
			}
			velocity = rate;
			interval = dt;
		}
		before = v;
	}
};

void Paths()
{
	const auto at = []( int entry, int beat ) {
		Camera camera;
		for( int i = 0; i <= beat * 30; ++i )
			camera.Step( entry, i ? 1.0 / 60 : 0, {}, {} );
		return camera.Now();
	};
	const View end = at( Camera::kOrbit, 8 ), front = at( Camera::kOrbit, 16 );
	Check( Near( end.turn / degree, 38 ) && Near( end.tilt / degree, 8 ) && Near( std::exp( end.closer ), 1.12 )
		&& Angle( front ) < 1e-7 && Near( front.closer, 0 ), "Orbit at beat 8, %.2f degrees, tilt %.2f, %.2fx", end.turn / degree, end.tilt / degree, std::exp( end.closer ) );
	const View start = at( Camera::kPushIn, 0 ), close = at( Camera::kPushIn, 8 ), back = at( Camera::kPushIn, 32 );
	Check( Near( start.turn / degree, -6 ) && Near( close.turn / degree, 5 ) && Near( back.turn / degree, 6 )
		&& Near( std::exp( start.closer ), 0.88 ) && Near( std::exp( close.closer ), 1.55 ) && Near( back.closer, start.closer ),
		"Push In from %.2fx to %.2fx and back", std::exp( start.closer ), std::exp( close.closer ) );
	const View left = at( Camera::kFlyPast, 0 ), middle = at( Camera::kFlyPast, 8 ), right = at( Camera::kFlyPast, 16 ), again = at( Camera::kFlyPast, 24 );
	Check( Near( left.turn / degree, -40 ) && Near( right.turn / degree, 40 ) && Near( left.x, -0.3 ) && Near( right.x, 0.3 )
		&& Near( std::exp( middle.closer ), 1.6 ) && Near( std::exp( right.closer ), 0.88 ) && Near( middle.roll / degree, 5 ) && Near( again.roll, -middle.roll ),
		"Fly Past from %.2f to %.2f degrees, banks %.2f and %.2f", left.turn / degree, right.turn / degree, middle.roll / degree, again.roll / degree );

	Camera still;
	Steps feet;
	const View first = still.Step( Camera::kCuts, 0, {}, {} );
	const View sixteen = at( Camera::kCuts, 16 );
	int cuts = 0;
	for( int i = 1; i <= 3600 * 25; ++i )
	{
		const double clock = i / 25.0;
		still.Step( Camera::kCuts, 0.04, { clock, feet.Rate( clock, still.At(), 1.0, 0.2 ) }, {} );
		cuts += still.Cut();
	}
	const double drift = std::fabs( still.Now().turn - first.turn ) / degree;
	Check( Near( std::fabs( sixteen.turn - first.turn ) / degree, 5 ) && Near( std::exp( sixteen.closer - first.closer ), 1.04 )
		&& drift > 5 && drift < 11 && still.Now().closer - first.closer < std::log( 1.09 ) && !cuts && std::fabs( still.At() - 720 ) < 0.2,
		"one silent hour, %.2f degrees of drift, %d cuts, clock %.2f s", drift, cuts, still.At() );
}

void Arrivals()
{
	for( int bpm : { 100, 120, 128, 140 } )
	{
		double worst = 0;
		int peaks = 0;
		for( int fps : { 25, 30, 50, 60, 120 } )
		{
			Steps feet;
			Camera camera;
			const double beat = 60.0 / bpm;
			double next = 0.13;
			for( int i = 0; i < 180 * fps; ++i )
			{
				const double clock = double( i ) / fps;
				const bool hit = clock >= next;
				if( hit )
					feet.Hit( clock ), next += beat;
				const bool near = Near( std::exp( camera.Now().closer ), 1.55 );
				camera.Step( Camera::kPushIn, 1.0 / fps, { clock, feet.Rate( clock, camera.At(), 1.0, 1.0 ), hit }, {} );
				//Only the first picture counts. It stays this close for four beats.
				if( !near && Near( std::exp( camera.Now().closer ), 1.55 ) && feet.Sure() >= 0.65 )
				{
					worst = std::max( worst, std::fabs( std::remainder( clock - next, beat ) ) );
					++peaks;
				}
			}
		}
		Check( peaks >= 40 && worst <= 0.060, "%d bpm, %d arrivals, worst %.1f ms", bpm, peaks, worst * 1000 );
	}
}

struct Edits
{
	double clock = -100, at = -100, beats[ 3 ] = { -100, -100, -100 };
	int cuts = 0, early = 0, faint = 0, crowded = 0;

	void See( const Camera& camera, const View& before, const Camera::Music& music, double beat )
	{
		if( !camera.Cut() )
			return;
		early += music.clock - clock < 2 - 1e-8 || ( !music.drop && ( !music.hit || camera.At() - at < 8 * Steps::kBeat - 1e-8 ) );
		faint += !Reads( before, camera.Now() );
		crowded += beat - beats[ cuts % 3 ] < 8 - 1e-8;
		beats[ cuts++ % 3 ] = beat;
		clock = music.clock;
		at = camera.At();
	}
};

void Hours()
{
	const int tempos[] = { 80, 128, 175, 100, 140, 120, 162 };
	std::minstd_rand dice( 17 );
	int frames = 0, errors = 0, cuts = 0;
	double speed = 0, acceleration = 0, travel = 0, change = 0;
	for( int fps : { 25, 30, 50, 60, 120 } )
	{
		//Only Hit does the search for a tempo. All six see the very same music.
		Steps feet;
		Camera camera[ Camera::kEntries ];
		Watch watch[ Camera::kEntries ];
		Edits edits[ Camera::kEntries ];
		double clock = 0, beat = 0, next = 0;
		while( clock < 3 * 3600 )
		{
			const double dt = ( 0.8 + ( dice() % 401 ) / 1000.0 ) / fps;
			clock += dt;
			beat += dt * tempos[ int( clock / 30 ) % 7 ] / 60;
			const int second = int( clock ) % 60;
			const bool quiet = ( second >= 31 && second < 40 ) || second == 53;
			const bool hit = beat >= next && !quiet && dice() % 11 != 0;
			if( beat >= next )
				++next;
			if( hit )
				feet.Hit( clock );
			for( int i = 0; i < Camera::kEntries; ++i )
			{
				Camera& c = camera[ i ];
				const Camera::Music music{ clock, feet.Rate( clock, c.At(), 1.0, quiet ? 0.2 : 1.0 ), hit };
				c.Step( i, dt, music, {} );
				edits[ i ].See( c, watch[ i ].before, music, beat );
				watch[ i ].See( c, dt, 0.12 );
				errors += c.At() != camera[ 0 ].At() || c.Off() != ( i == Camera::kOff );
				++frames;
			}
		}
		for( int i = 0; i < Camera::kEntries; ++i )
		{
			const Watch& w = watch[ i ];
			const Edits& e = edits[ i ];
			speed = std::max( speed, w.speed );
			acceleration = std::max( acceleration, w.acceleration );
			travel = std::max( travel, w.travel );
			change = std::max( change, w.change );
			errors += !w.bounded || !w.turning;
			cuts += e.cuts;
			errors += e.early + e.faint + e.crowded + ( i < Camera::kCuts ? e.cuts != 0 : e.cuts < 500 );
		}
	}
	Check( errors == 0, "90 camera hours, %d frames, %d cuts, %d errors", frames, cuts, errors );
	//Allow for bank on top of 43.2 degrees/s and braking in about a third of a second.
	Check( speed < 46 && acceleration < 150, "rotation %.2f deg/s, %.2f deg/s^2", speed, acceleration );
	//Even a fast pass should take over half a second to cover the range of the lens, and a quarter to brake.
	Check( travel < 1 && change < 4, "log zoom and shift %.3f/s, %.3f/s^2", travel, change );
}

void Director()
{
	Camera camera, rehearsal;
	Steps feet;
	int last = -1, busy = 0, errors = 0, count[ 5 ] = {};
	double fly = -100, start = 0;
	for( int i = 0; i < 1200 * 64; ++i )
	{
		const double clock = i / 64.0;
		const bool hit = i % 32 == 0;
		if( hit )
			feet.Hit( clock );
		const Camera::Music music{ clock, feet.Rate( clock, camera.At(), 1.0, 1.0 ), hit };
		const View& v = camera.Step( Camera::kDirector, i ? 1.0 / 64 : 0, music, {} );
		const View& copy = rehearsal.Step( Camera::kDirector, i ? 1.0 / 64 : 0, music, {} );
		errors += !Zero( Difference( v, copy, 1 ) ) || camera.Cut() != rehearsal.Cut();
		if( i && !camera.Cut() )
			continue;
		//Recognise the first picture from the outside, including a repeat across two bags.
		const int kind = std::fabs( v.x ) > 0.29 ? 2 : std::fabs( v.turn ) > 37 * degree ? 0 :
			std::exp( v.closer ) < 0.90 ? 1 : std::exp( v.closer ) < 0.94 ? 4 : 3;
		const double beat = camera.At() / Steps::kBeat;
		errors += kind == last || ( kind == 4 ) != ( busy == 2 );
		errors += i && ( beat - start < 7.99 || beat - start > 17.1 );
		if( kind == 2 )
		{
			errors += beat - fly < 64 - 1e-8;
			fly = beat;
		}
		++count[ kind ];
		busy = kind == 4 ? 0 : busy + 1;
		last = kind;
		start = beat;
	}
	Check( *std::min_element( count, count + 5 ) > 5 && !errors, "Director %d orbits, %d pushes, %d passes, %d set-ups, %d rests, %d errors",
		count[ 0 ], count[ 1 ], count[ 2 ], count[ 3 ], count[ 4 ], errors );

	Camera quiet;
	bool cut = false;
	for( int i = 0; i <= 140; ++i )
	{
		quiet.Step( i ? Camera::kDirector : Camera::kOff, 0.01, { i * 0.01, 0.2 }, {} );
		cut |= quiet.Cut();
	}
	Check( Angle( quiet.Now() ) > 5 && !cut, "Director after 1.4 s of silence, %.2f degrees", Angle( quiet.Now() ) );

	//A rest gives a drop room to cut. Try a frame too early and again exactly two seconds later, between hits.
	Camera show;
	int rest = 0;
	bool close = false, held = true;
	for( int i = 0; i < 60 * 64; ++i )
	{
		const int since = i - rest;
		const View before = show.Now();
		const View& v = show.Step( Camera::kDirector, i ? 1.0 / 64 : 0,
			{ i / 64.0, 1, !rest && i % 32 == 0, rest && ( since == 127 || since == 128 ) }, {} );
		if( !rest && show.Cut() && std::exp( v.closer ) < 0.94 && std::fabs( v.turn ) < degree )
			rest = i;
		else if( rest && since == 128 )
		{
			close = show.Cut() && Reads( before, v ) && Near( std::exp( v.closer ), 1.65 ) && Near( std::fabs( v.turn ) / degree, 10 ) && Near( v.tilt / degree, 2 );
			show.Step( Camera::kDirector, 0, { i / 64.0 }, {} );
			held &= !show.Cut() && show.Turning() == 0;
		}
		else if( rest )
			held &= !show.Cut();
	}
	Check( close && held && Near( std::exp( show.Now().closer ), 1.3 ), "drop at %.2f s, close %d, held %d, back to %.2fx",
		rest / 64.0 + 2, close, held, std::exp( show.Now().closer ) );
}

void Menu()
{
	Camera linked, steady;
	int accepted = 0, cuts = 0;
	bool same = true;
	for( int i = 0; i < 500; ++i )
	{
		//The short request for Orbit expires before the menu is free again.
		const int wanted = i == 0 ? Camera::kOff : i < 60 ? Camera::kDirector : i < 130 ? Camera::kOrbit : Camera::kOff;
		linked.Step( wanted, 0.01, { i / 100.0, 1, false, i == 100 }, {} );
		steady.Step( i > 0 && i < 151 ? Camera::kDirector : Camera::kOff, 0.01, { i / 100.0 }, {} );
		same &= Zero( Difference( linked.Now(), steady.Now(), 1 ) );
		if( !linked.Off() && !accepted )
			accepted = i;
		cuts += linked.Cut();
	}
	Check( accepted == 10 && !cuts && same && linked.Off() && Zero( linked.Now() ), "menu accepted at %.2f s, %d cuts in the glide, Off %d",
		accepted / 100.0, cuts, linked.Off() );

	Camera camera;
	Steps feet;
	Watch watch;
	Edits edits;
	int errors = 0;
	const int entries[] = { Camera::kFlyPast, Camera::kCuts, Camera::kDirector, Camera::kOrbit, Camera::kPushIn, -8, 32 };
	for( int i = 0; i < 360 * 60; ++i )
	{
		const double clock = i / 60.0;
		const bool hit = i % 25 == 0;
		if( hit )
			feet.Hit( clock );
		const Camera::Music music{ clock, feet.Rate( clock, camera.At(), 1.0, 1.0 ), hit };
		//Chatter every frame, interrupt a few glides, then let the shots run.
		const int second = i / 60 % 60;
		const int entry = second < 10 ? entries[ ( i + 6 ) % 7 ] : second < 26 ? entries[ i / 95 % 7 ] :
			second < 40 ? Camera::kCuts : second < 54 ? Camera::kDirector : Camera::kOff;
		camera.Step( entry, 1.0 / 60, music, {} );
		edits.See( camera, watch.before, music, i / 25.0 );
		watch.See( camera, 1.0 / 60, 0.12 );
		errors += second < 10 && !camera.Off();
	}
	Check( watch.bounded && watch.turning && !errors && camera.Off() && Zero( camera.Now() ) && watch.speed < 46 && watch.acceleration < 160
		&& watch.travel < 1.2 && watch.change < 5, "linked menu, %.2f deg/s, %.2f deg/s^2, %.3f/s, %.3f/s^2, %d false starts",
		watch.speed, watch.acceleration, watch.travel, watch.change, errors );
	Check( edits.cuts && !edits.early && !edits.faint && !edits.crowded, "across entries, %d cuts, %d early, %d faint, %d crowded",
		edits.cuts, edits.early, edits.faint, edits.crowded );
}

void Limits()
{
	Camera tunnel;
	int cuts = 0;
	double low = 1, high = 0;
	for( int i = 0; i < 120 * 60; ++i )
	{
		const View& v = tunnel.Step( Camera::kCuts, 1.0 / 60, { i / 60.0, 1, i % 30 == 0 }, { 0.1, 0.1, 0.1, 0.1, 0.1 } );
		cuts += tunnel.Cut();
		low = std::min( low, v.turn );
		high = std::max( high, v.turn );
	}
	Check( !cuts && high - low > degree, "narrow stage, %d cuts, %.2f degrees of travel", cuts, ( high - low ) / degree );

	Camera small, full;
	const View wide = small.Step( Camera::kFlyPast, 0, {}, { 0, 0, 0, 0, 0 } );
	for( int i = 0; i < 40; ++i )
	{
		small.Step( Camera::kFlyPast, 0.01, {}, {} );
		full.Step( Camera::kFlyPast, 0.01, {}, {} );
	}
	const double share = small.Now().x / full.Now().x;
	Check( Near( std::exp( wide.closer ), 0.88 ) && wide.x == 0 && Near( share, 1 - std::exp( -1.0 ) ), "reach after 0.4 s, %.3f", share );

	double peak = 0;
	int errors = 0;
	for( int entry = Camera::kOrbit; entry < Camera::kEntries; ++entry )
	{
		Camera camera;
		Camera::Reach room;
		Watch watch;
		for( int i = 0; i < 140 * 120; ++i )
		{
			room.fastest = 0.02;
			room.turn = i / 773 % 2 ? 0.3 : 1.0;
			camera.Step( i < 120 * 120 ? entry : Camera::kOff, 1.0 / 120, { i / 120.0, 1, i % 60 == 0 }, room );
			watch.See( camera, 1.0 / 120, room.fastest );
		}
		peak = std::max( peak, watch.turn );
		errors += !watch.turning || !watch.bounded || !camera.Off() || !Zero( camera.Now() );
	}
	Check( !errors && Near( peak, 0.02 ), "turn limit %.5f turns/s, %d errors", peak, errors );

	//Reverse a pass while the turn is well behind, then check that Off stays put once it arrives.
	Camera late;
	int stopped = 0;
	bool stays = true;
	for( int i = 0; i < 15 * 60; ++i )
	{
		late.Step( i < 300 ? Camera::kFlyPast : Camera::kOff, 1.0 / 60, {}, { 1, 1, 1, 1, 1, 0.02 } );
		if( late.Off() && !stopped )
			stopped = i;
		if( stopped )
			stays &= late.Off() && Zero( late.Now() );
	}
	Check( stopped >= 300 + 72 && stays, "slow turn back to Off in %.2f s", ( stopped - 300 ) / 60.0 );
}
}

int main()
{
	Paths();
	Arrivals();
	Hours();
	Director();
	Menu();
	Limits();
	return failures ? 1 : 0;
}
