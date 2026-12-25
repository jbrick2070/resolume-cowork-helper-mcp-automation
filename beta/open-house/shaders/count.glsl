// name: Count
// params: Scale=0.5 Weight=0.5 Ring=0.7 Glow=0.5 Tone=0.0 "Hand Over"=0.0 Cue=0.0
// memory: off
// The clock, drawn. Before the last hour H:MM:SS, then MM:SS, from 60 seconds two digits, from 10 one digit that fills the
// frame. Every second pushes the last number outward as a ring. At zero the number opens; two seconds later the new year
// stands there, read from the PC's clock. With Hand Over it leaves at 61 seconds and stays away until noon, for a picture that
// counts by itself. Alpha is real: put it on an Alpha layer and it stays readable over anything.
uniform float Scale, Weight, Ring, Glow, Tone, HandOver;
out vec4 fragColor;

float colon( vec2 p )
{
	return min( length( p - vec2( 0, 0.2 ) ), length( p + vec2( 0, 0.2 ) ) );
}

const float PAIR = 2.0 * 0.78 + 0.44;             // from one pair of digits to the next, with the colon between them

// H:MM:SS or MM:SS
float clock( vec2 p, int s )
{
	int h = s / 3600, m = s / 60 % 60;
	int wide = h > 999 ? 4 : h > 99 ? 3 : h > 9 ? 2 : 1;
	float narrower = 0.39 * float( 2 - wide );
	p.x -= h > 0 ? PAIR - narrower : 0.5 * PAIR;      // the seconds end up on the right
	float d = min( number( p, s % 60, 2 ), min( colon( p + vec2( 0.5 * PAIR, 0 ) ), number( p + vec2( PAIR, 0 ), m, 2 ) ) );
	if( h > 0 )
		d = min( d, min( colon( p + vec2( 1.5 * PAIR, 0 ) ), number( p + vec2( 2.0 * PAIR - narrower, 0 ), h, wide ) ) );
	return d;
}

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	int n = Seconds;                              // at exactly 10 seconds the picture says 10
	float f = float( n ) - Left;                  // seconds since this number arrived
	bool last = n <= 10 && n > 0;
	float high = ( n > 60 ? ( n >= 3600000 ? 0.18 : n >= 360000 ? 0.2 : n >= 3600 ? 0.24 : 0.34 ) : last ? 0.74 : 0.5 ) * mix( 0.6, 1.4, Scale );
	float w = mix( 0.045, 0.125, Weight );
	vec3 warm = mix( vec3( 1.0, 0.72, 0.22 ), vec3( 0.25, 0.85, 1.0 ), Tone );       // Tone 0 = gold, 1 = ice
	vec3 face = mix( vec3( 1.0, 0.97, 0.9 ), vec3( 0.93, 0.99, 1.0 ), Tone );

	float d = 1e3, body = 1.0, echo = 0.0;
	if( n > 60 )
		d = clock( p / high, n ) - w;
	else if( n > 0 )
	{
		// It lands a little too large and settles, so the eye catches every second without a flash.
		float land = 1.0 + 0.10 * exp( -f * 9.0 );
		int digits = n > 9 ? 2 : 1;
		if( n == 10 )
			high *= 0.86;
		d = number( p / ( high * land ), n, digits ) - w;
		if( n < 60 )
		{
			float grow = 1.0 + 1.5 * f, was = n == 10 ? 0.5 / 0.74 : 1.0;             // the number before, on its way out
			float e = number( p / ( high * was * grow ), n + 1, n + 1 > 9 ? 2 : 1 ) - w;
			echo = smoothstep( 0.05, 0.0, abs( e ) - 0.012 ) * pow( 1.0 - f, 2.0 ) * ( last ? 0.75 : 0.35 );
		}
	}
	else
	{
		float since = -Left;
		float open = 1.0 + 2.2 * since;                                           // the zero opens and is gone in 0.9 s
		d = abs( glyph( p / ( high * open ), 48 ) ) - w * ( 1.0 - 0.4 * since );
		body = 1.0 - smoothstep( 0.2, 0.9, since );
		if( since > 0.9 )
		{
			float rise = smoothstep( 1.6, 3.2, since );
			d = number( p / ( 0.42 * mix( 0.6, 1.4, Scale ) * mix( 0.9, 1.0, rise ) ), Year, 4 ) - w;
			body = rise;
			high = 0.42;
		}
	}
	if( HandOver > 0.5 )
	{
		float mine = Left > 0.0 ? smoothstep( 61.0, 63.0, Left ) : 0.0;
		body *= mine;
		echo *= mine;                                                              // or old numbers would lie over the building's
	}
	float px = 1.5 / ( Size.y * high );
	float ink = smoothstep( px, -px, d ) * body;
	float rim = smoothstep( 0.03, 0.0, abs( d + 0.012 ) - 0.006 ) * body;
	float halo = exp( -max( d, 0.0 ) * mix( 14.0, 4.0, Glow ) ) * body * ( 0.35 + 0.4 * Drive );
	float shadow = exp( -max( d, 0.0 ) * 5.0 ) * body * 0.85;                      // a dark edge on whatever lies behind

	// The ring: sixty ticks, one goes out per second. From ten on it is ten wide arcs.
	float ring = 0.0;
	if( Left < 60.0 && Left > -0.9 && HandOver < 0.5 )
	{
		float r = length( p ), turn = mod( 0.25 - atan( p.y, p.x ) / TAU, 1.0 );   // clockwise from the top
		float parts = last || n <= 0 ? 10.0 : 60.0, k = floor( turn * parts ), at = fract( turn * parts );
		float lit = Left > 0.0 ? clamp( ceil( Left ) - k, 0.0, 1.0 ) : 0.0;
		float going = k == ceil( Left ) ? exp( -f * 5.0 ) : 0.0;                    // the tick that has just gone out
		float width = 0.012 + 0.014 * Drive, radius = 0.465 + 0.02 * max( 0.0, -Left );
		ring = smoothstep( width, width * 0.6, abs( r - radius ) ) * smoothstep( 0.0, 0.12, at ) * smoothstep( 1.0, 0.88, at );
		ring *= ( lit + going ) * Ring;
	}
	vec3 c = face * ink + warm * ( rim * 0.8 * ink + ( halo + echo + ring ) * ( 1.0 - ink ) );
	float a = clamp( max( max( ink, ring ), max( shadow, echo ) ), 0.0, 1.0 );
	fragColor = vec4( min( dither( c ), vec3( a > 0.0 ? 1.0 : 0.0 ) ), max( a, max( c.r, max( c.g, c.b ) ) ) );
}
