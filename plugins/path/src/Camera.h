#pragma once
#include "Steps.h"
#include <random>

class Camera
{
public:
	enum Entry { kOff, kOrbit, kPushIn, kFlyPast, kCuts, kDirector, kEntries };
	/// What is added to the owner's knobs. All of it zero: nothing.
	struct View
	{
		double turn = 0.0, tilt = 0.0, roll = 0.0;///< Radians. A positive turn moves the front of the scene to the right, a positive tilt looks from above.
		double closer = 0.0;                      ///< The natural logarithm of how much closer the eye is.
		double x = 0.0, y = 0.0;                  ///< A shift, in halves of the picture.
	};
	/// How much of its moves the stage has room for: shares from 0 to 1, and the fastest it may turn, in turns a second.
	struct Reach { double turn = 1.0, tilt = 1.0, roll = 1.0, closer = 1.0, shift = 1.0, fastest = 0.12; };
	/// The music in this frame. rate: seconds of At() for each second, from Steps::Rate(). hit: a beat of Drive begins in this very frame.
	/// drop: the first strong hit after a calm, in this frame or at most a twentieth of a second ago.
	struct Music { double clock = 0.0, rate = 1.0; bool hit = false, drop = false; };

	const View& Step( int wanted, double dt, const Music& music, const Reach& reach )
	{
		const bool first = entry < 0;
		cut = false;
		if( !first && dt <= 0 )
		{
			velocity = {};
			return now;
		}
		speed += ( music.rate - speed ) * ( 1 - std::exp( -dt / 0.2 ) );
		at += dt * speed;
		const double follow = first ? 1 : 1 - std::exp( -dt / 0.4 );
		room.turn += ( reach.turn - room.turn ) * follow;
		room.tilt += ( reach.tilt - room.tilt ) * follow;
		room.roll += ( reach.roll - room.roll ) * follow;
		room.closer += ( reach.closer - room.closer ) * follow;
		room.shift += ( reach.shift - room.shift ) * follow;
		room.fastest += ( reach.fastest - room.fastest ) * follow;

		if( wanted < kOff || wanted >= kEntries )
			wanted = kOff;
		if( pending != wanted )
			pending = wanted, steady = 0;
		steady += dt;
		age += dt;
		const bool change = first || ( wanted != entry && steady >= 0.1 - 1e-9 && age >= 1.5 - 1e-9 );
		if( change )
		{
			entry = wanted;
			age = first ? 1.5 : 0;//Opening a show need not delay the first change.
			busy = 0;
		}

		const bool drop = entry == kDirector && music.drop && ( first || ( !change && shot.kind != kDrop ) );
		const bool due = music.hit && Beats( start ) >= shot.length - 1e-9 && Beats( lastCut ) >= 8 - 1e-9;
		const bool begin = change || ( entry >= kCuts && glide == 0 && music.clock - lastClock >= 2 - 1e-9 && ( drop || due ) );
		if( begin )
		{
			start = std::round( at / Steps::kBeat ) * Steps::kBeat;
			shot = drop ? Shot{ kDrop, now.turn > 0 ? -1 : 1 } : Choose( change );
			if( entry == kDirector )
			{
				busy = shot.kind == kRest ? 0 : busy + 1;
				if( shot.kind == kFlyPast )
					lastFly = at;
			}
		}
		View picture = Aim( shot, Beats( start ) );
		if( begin && !first )
		{
			//A drop must land immediately even if the previous shot was already close.
			cut = !change && ( drop || Reads( picture ) );
			if( cut )
				lastCut = at, lastClock = music.clock;
			else
			{
				from = now;
				leaving = velocity;
				lag = 0;
				//The steepest part of the blend goes 1.875 times as fast as its average.
				duration = std::max( 1.2, 1.875 * Angle( Mix( picture, 1, now, -1 ) ) / ( 40 * kDegree ) );
				glide = duration;
			}
		}

		if( first || cut )
		{
			velocity = {};
			lag = 0;
		}
		else
			Follow( picture, dt, std::min( reach.fastest, room.fastest ) );
		now = picture;
		return now;
	}

	const View& Now() const { return now; }
	double At() const { return at; }///< Where its time stands, for Steps::Rate().
	bool Off() const { return entry <= kOff && glide == 0 && now.turn == 0; }///< Nothing is added and nothing glides any more.
	double Turning() const { return Angle( velocity ) / ( 2 * kPi ); }///< All three axes together, in turns a second. Zero in the frame of a cut.
	bool Cut() const { return cut; }

private:
	static constexpr double kPi = 3.141592653589793, kDegree = kPi / 180;
	enum { kRest = kEntries, kDrop };
	struct Shot { int kind, side = 1, length = 16, setup = 0; };
	struct Setup { double turn, tilt, closer, roll, x; };
	static constexpr Setup setups[] = {
		{ 0, 3, 0.92, 0, 0 }, { -36, 4, 1.15, 0, -0.08 }, { 36, 4, 1.15, 0, 0.08 }, { 6, 0, 1.6, 0, 0 },
		{ -28, 2, 1.5, 0, 0 }, { 28, 2, 1.5, 0, 0 }, { -14, 20, 1, 0, 0 }, { 14, 20, 1, 0, 0 },
		{ -12, -8, 1.3, 0, 0 }, { 12, -8, 1.3, 0, 0 },
		{ -24, 3, 1.25, -7, 0 }, { 24, 3, 1.25, 7, 0 }
	};

	static View Mix( const View& a, double u, const View& b, double v )
	{
		return { a.turn * u + b.turn * v, a.tilt * u + b.tilt * v, a.roll * u + b.roll * v,
			a.closer * u + b.closer * v, a.x * u + b.x * v, a.y * u + b.y * v };
	}
	static double Angle( const View& v ) { return std::sqrt( v.turn * v.turn + v.tilt * v.tilt + v.roll * v.roll ); }
	double Beats( double since ) const { return std::max( 0.0, ( at - since ) / Steps::kBeat ); }
	static double Ease( double u ) { return 0.5 - 0.5 * std::cos( kPi * u ); }
	//It may be hours before the next hit.
	static double Drift( double b ) { return b <= 0 ? 0 : 2 * b * b / ( 256 + b * b ); }

	void Follow( View& picture, double dt, double fastest )
	{
		if( glide > 0 )
		{
			glide = std::max( 0.0, glide - dt );
			const double t = duration - glide, u = t / duration;
			//Run out the old speed. At both ends the blend itself has neither speed nor acceleration.
			const double a = u * u * u * ( 10 + u * ( 6 * u - 15 ) );
			picture = Mix( Mix( from, 1, leaving, 0.3 * std::tanh( t / 0.3 ) ), 1 - a, picture, a );
		}
		//A slow stage may be a long way behind. Close the gap gently so it need not stop short on catching up.
		const double step = picture.turn - now.turn, brake = 120 * kDegree * dt, limit = fastest * 2 * kPi * dt;
		double move = step;
		if( std::fabs( lag ) > 1e-7 )
			move -= lag * std::exp( -dt / 0.1 );
		if( glide > 0 )
		{
			//Tilt and bank take their share of the forty degrees a second.
			const double tilt = picture.tilt - now.tilt, roll = picture.roll - now.roll, all = 40 * kDegree * dt;
			const double spare = std::sqrt( std::max( 0.0, all * all - tilt * tilt - roll * roll ) );
			move = std::clamp( move, -spare, spare );
		}
		move = std::clamp( move, ( velocity.turn - brake ) * dt, ( velocity.turn + brake ) * dt );
		move = std::clamp( move, -limit, limit );
		lag = step - move;
		if( lag != 0 )
			picture.turn = now.turn + move;
		velocity = Mix( picture, 1 / dt, now, -1 / dt );
	}

	View Aim( const Shot& s, double b ) const
	{
		const bool once = entry == kDirector;
		const int side = s.side;
		const double arc = kPi * ( once ? std::min( b, 16.0 ) : b ) / 16;
		const double tail = once ? Drift( b - 16 ) : 0;
		View v;
		if( s.kind == kOrbit )
		{
			const double a = once ? -side * std::cos( arc ) : std::sin( arc );
			v = { ( 38 * a + 2 * side * tail ) * kDegree, 8 * a * a * kDegree, 0, std::log( 1.12 ) * a * a };
		}
		else if( s.kind == kPushIn )
		{
			const double t = once ? std::min( b, 12.0 ) : std::fmod( b, 32.0 );
			const int way = !once && std::fmod( b, 64.0 ) >= 32 ? -side : side;
			const double in = Ease( std::pow( std::min( t / 8, 1.0 ), 1.35 ) );
			const double hold = Ease( std::clamp( ( t - 8 ) / 4, 0.0, 1.0 ) );
			const double back = Ease( std::clamp( ( t - 12 ) / 16, 0.0, 1.0 ) );
			v.turn = way * ( -6 + 11 * in + hold + ( once ? 3 * Drift( b - 12 ) : 0 ) ) * kDegree;
			v.closer = std::log( 0.88 ) + std::log( 1.55 / 0.88 ) * ( in - back );
		}
		else if( s.kind == kFlyPast )
		{
			const double a = -side * std::cos( arc ), bank = side * std::sin( arc );
			const double turn = std::atan( a * std::tan( 40 * kDegree ) );
			const double power = std::log( 0.88 / 1.6 ) / std::log( std::cos( 40 * kDegree ) );
			v = { turn, tail * 2 * kDegree, 5 * kDegree * bank * std::fabs( bank ),
				std::log( 1.6 ) + power * std::log( std::cos( turn ) ), 0.30 * a };
		}
		else if( s.kind == kDrop )
		{
			//Even if the hit came half a beat late, show the whole close-up first.
			const double out = Ease( std::clamp( ( b - 0.5 ) / 15.5, 0.0, 1.0 ) );
			v = { side * ( 10 + tail ) * kDegree, 2 * kDegree, 0, std::log( 1.65 ) + out * std::log( 1.3 / 1.65 ) };
		}
		else if( s.kind == kCuts || s.kind == kRest )
		{
			const Setup& p = setups[ s.setup ];
			const double drift = Drift( b ) * ( s.kind == kRest ? 0.15 : 1.0 );
			v = { ( p.turn + side * 5 * drift ) * kDegree, p.tilt * kDegree, p.roll * kDegree,
				std::log( p.closer ) + std::log( 1.04 ) * drift, p.x };
		}
		return { v.turn * room.turn, v.tilt * room.tilt, v.roll * room.roll, v.closer > 0 ? v.closer * room.closer : v.closer,
			v.x * room.shift, v.y * room.shift };
	}

	bool Reads( const View& v ) const
	{
		return std::fabs( v.turn - now.turn ) >= 25 * kDegree || std::fabs( v.closer - now.closer ) >= std::log( 1.3 )
			|| std::fabs( v.tilt - now.tilt ) >= 18 * kDegree;
	}

	Shot Choose( bool opening )
	{
		if( entry < kCuts )
			return { entry };
		const bool director = entry == kDirector;
		if( director && busy >= 2 )
			return { kRest, 1, 8 };
		//Try the rest of the bag, then a fresh one. A narrow stage may have to glide to the next shot.
		Shot next{ kCuts };
		for( int pick = 0; pick < ( director ? 8 : 1 ); ++pick )
		{
			if( director )
			{
				if( !left )
					left = 4;
				std::swap( bag[ dice() % left ], bag[ left - 1 ] );
				const int kind = bag[ --left ];
				if( ( !opening && kind == shot.kind ) || ( kind == kFlyPast && Beats( lastFly ) < 64 ) )
					continue;
				next = { kind, 1, kind == kPushIn ? 12 : 16 };
			}
			next.side = dice() % 2 ? 1 : -1;
			if( next.kind == kCuts )
			{
				const int length = dice() % 5;
				next.length = length < 3 ? 8 : director || length == 3 ? 12 : 16;
			}
			const int choices = next.kind == kCuts ? int( sizeof setups / sizeof *setups ) : 2;
			const int first = dice() % choices;
			for( int i = 0; i < choices; ++i )
			{
				if( next.kind == kCuts )
				{
					next.setup = ( first + i ) % choices;
					//Save the wide front for a rest. A high view just before it would be only 17 degrees away.
					if( director && ( next.setup == 0 || ( busy && setups[ next.setup ].tilt == 20 ) ) )
						continue;
				}
				else if( i )
					next.side = -next.side;
				if( opening || Reads( Aim( next, Beats( start ) ) ) )
					return next;
			}
		}
		return next;
	}

	std::minstd_rand dice{ 4 };
	int bag[ 4 ] = { kOrbit, kPushIn, kFlyPast, kCuts }, left = 4, busy = 0;
	int entry = -1, pending = -1;
	bool cut = false;
	double at = 0, speed = 1, start = 0, lastCut = -100, lastClock = -100, lastFly = -100;
	double age = 0, steady = 0, glide = 0, duration = 0, lag = 0;
	Reach room;
	Shot shot{ kOff };
	View now, velocity, from, leaving;
};
