// COURTYARD. A tiled court at night: stars of eight points and the crosses between them, a basin of water in the middle, and over
// it a lantern of pierced brass that turns. What it throws on the floor are stars again. Every star of the floor has its pitch.
float box2( vec2 p, float a ) { p = abs( p ); return max( p.x, p.y ) - a; }
float star8( vec2 p, float a ) { return min( box2( p, a ), box2( vec2( p.x + p.y, p.x - p.y ) * 0.70710678, a ) ); }
float eight( vec2 p, float a ) { return max( box2( p, a ), box2( vec2( p.x + p.y, p.x - p.y ) * 0.70710678, a ) ); }
//The light of the lantern: holes in a ball, seen from the floor. xyz = what comes through.
vec3 lantern( vec3 way )
{
	float turn = 0.10 * Time, a = atan( way.y, way.x ) / TAU + turn, h = acos( clamp( -way.z, -1.0, 1.0 ) );//0 straight down
	float belt = floor( h * 7.0 ), many = floor( 5.0 + 9.0 * sin( ( belt + 0.5 ) / 7.0 ) * 1.6 );
	vec2 g = vec2( fract( a * many + 0.5 * mod( belt, 2.0 ) ) - 0.5, fract( h * 7.0 ) - 0.5 );
	float who = floor( a * many + 0.5 * mod( belt, 2.0 ) ), d = star8( g, 0.17 + 0.02 * sin( who ) ), blur = 0.035 + 0.05 * h;
	float open = smoothstep( blur, -blur, d );
	float loud = warmth( 2.0 + mod( 3.0 * mod( who, many ) + 7.0 * belt, 28.0 ), 0.16 );
	return mix( vec3( 1.0, 0.52, 0.16 ), vec3( 1.0, 0.33, 0.06 ), mod( who, 2.0 ) ) * open * ( 0.55 + 1.9 * loud ) * exp( -0.9 * h );
}
vec3 tileAt( vec2 p, float px, out vec3 n, out float wet )
{
	vec2 c = floor( p + 0.5 ), q = p - c, h = hash2( c + 40.0 );
	const float A = 0.35355;
	float d = star8( q, A );
	bool inStar = d < 0.0;
	//Each piece was set by hand and lies a little askew.
	vec2 id = inStar ? c : floor( p ) + 200.0, tilt = ( hash2( id + 3.0 ) - 0.5 ) * 0.05;
	vec3 col;
	float line = abs( d );
	if( inStar )
	{
		float inner = star8( rot( TAU / 16.0 ) * q, 0.165 ), core = eight( q, 0.085 );
		int kind = int( mod( c.x + 2.0 * c.y, 5.0 ) );
		vec3 main1 = kind == 0 ? vec3( 0.004, 0.035, 0.26 ) : kind == 1 ? vec3( 0.0, 0.17, 0.20 ) : kind == 2 ? vec3( 0.25, 0.018, 0.012 ) : kind == 3 ? vec3( 0.004, 0.035, 0.26 ) : vec3( 0.012, 0.13, 0.05 );
		vec3 ring = kind == 2 ? vec3( 0.60, 0.33, 0.045 ) : vec3( 0.62, 0.58, 0.47 );
		col = inner < 0.0 ? ( core < 0.0 ? vec3( 0.62, 0.30, 0.02 ) : ring ) : main1;
		line = min( line, min( abs( inner ) + 0.004, abs( core ) + 0.006 ) );
		tilt += ( hash2( id + ( inner < 0.0 ? 11.0 : 17.0 ) + floor( atan( q.y, q.x ) / TAU * 8.0 ) ) - 0.5 ) * 0.05;
		float loud = warmth( 1.0 + mod( 7.0 * c.x + 11.0 * c.y, 30.0 ), 0.14 );
		col *= 1.0 + 1.6 * loud;
		col += vec3( 0.02, 0.10, 0.16 ) * loud * ( inner < 0.0 ? 1.5 : 0.6 );
	}
	else
	{
		vec2 e = fract( p ) - 0.5;
		float bud = eight( e, 0.07 );
		col = bud < 0.0 ? vec3( 0.004, 0.035, 0.26 ) : vec3( 0.55, 0.52, 0.44 );
		line = min( line, abs( bud ) + 0.005 );
	}
	float glaze = rough( p * 7.0 + 9.0 * hash2( id ), 3 );
	col *= 0.62 + 0.75 * glaze;
	float joint = smoothstep( 0.013 + px, 0.013 - px * 0.3, line );
	col = mix( col, vec3( 0.045, 0.036, 0.028 ), joint );
	wet = 1.0 - joint;
	n = normalize( vec3( tilt + 0.05 * ( vec2( bumps( p * 9.0 ), bumps( p * 9.0 + 5.0 ) ) - 0.5 ), 1.0 ) );
	return col;
}
void main()
{
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	//The eye goes slowly round the basin.
	float a = 0.045 * Time;
	vec3 at = vec3( 0.0, -4.3, 3.9 ), way = normalize( vec3( s.x, 1.05 + 0.62 * s.y, -1.0 + 0.72 * s.y ) );
	at.xy = rot( a ) * at.xy;
	way.xy = rot( a ) * way.xy;
	float t = at.z / max( -way.z, 0.05 );
	vec2 p = at.xy + way.xy * t;
	float px = 0.75 * t / Size.y * 1.6;
	const float HIGH = 2.3;
	vec3 lamp = vec3( 0.12 * sin( 0.7 * Time ), 0.10 * sin( 0.9 * Time + 1.0 ), HIGH );
	float pool = eight( rot( TAU / 16.0 ) * p, 1.42 ), kerb = abs( pool + 0.0 ) - 0.13;
	vec3 col, n;
	float wet;
	if( pool < -0.10 )
	{
		//Water. Rings come from the middle, one for each beat, and what one sees in it is the lantern and the night.
		float r = length( p ), u = 0.0;
		vec2 out2 = p / max( r, 1e-3 );
		float ripple = 0.045 * heard( 2.0, 0.55 * r ) * cos( 26.0 * r - 9.0 * Time ) + 0.02 * heard( 8.0, 0.5 * r ) * cos( 47.0 * r - 14.0 * Time );
		n = normalize( vec3( out2 * ripple * 5.0 + 0.020 * vec2( flow( p * 4.0, Time ), flow( p * 4.0 + 8.0, Time ) ), 1.0 ) );
		vec3 back = reflect( way, n );
		vec3 dn;
		float dw;
		col = tileAt( ( p + n.xy * 0.8 ) * 2.6 + 0.5, px * 2.6, dn, dw ) * vec3( 0.10, 0.34, 0.40 ) * 0.7;//The floor of the basin, small tiles.
		vec3 sink = normalize( vec3( p + n.xy * 1.6, -0.3 ) - lamp );
		col += col * lantern( sink ) * 5.0 + lantern( sink ) * vec3( 0.02, 0.05, 0.06 );
		//The lantern in the water.
		vec3 o = vec3( p, 0.0 ) - lamp;
		float b = dot( o, back ), near = sqrt( max( dot( o, o ) - b * b, 0.0 ) );
		vec3 hit = normalize( o - back * b );
		float ball = smoothstep( 0.42, 0.40, near ) * step( b, 0.0 );
		float holes = star8( vec2( fract( ( atan( hit.y, hit.x ) / TAU + 0.10 * Time ) * 12.0 ) - 0.5, fract( hit.z * 3.0 ) - 0.5 ), 0.2 );
		vec3 seen = vec3( 0.010, 0.014, 0.034 ) + vec3( 1.0, 0.55, 0.2 ) * ( 0.10 + 0.5 * Bass ) * exp( -4.5 * max( near - 0.4, 0.0 ) );
		seen = mix( seen, vec3( 0.16, 0.08, 0.025 ) + vec3( 1.0, 0.62, 0.25 ) * ( 2.2 + 2.5 * Bass ) * smoothstep( 0.05, -0.05, holes ), ball );
		col = mix( col, seen, 0.30 + 0.70 * pow( 1.0 - clamp( dot( -way, n ), 0.0, 1.0 ), 3.0 ) );
	}
	else
	{
		vec3 toLamp = lamp - vec3( p, 0.0 );
		float far2 = dot( toLamp, toLamp );
		toLamp /= sqrt( far2 );
		if( kerb < 0.0 )
		{
			//A kerb of pale marble.
			float vein = abs( flow( p * 2.4 + 0.5 * rough( p * 5.0, 3 ), 0.0 ) );
			col = mix( vec3( 0.16, 0.15, 0.15 ), vec3( 0.55, 0.52, 0.48 ), smoothstep( 0.0, 0.12, vein ) );
			n = normalize( vec3( 0.0, 0.0, 1.0 ) + 0.9 * vec3( normalize( p ), 0.0 ) * smoothstep( -0.05, 0.0, kerb ) * sign( pool ) );
			wet = 0.6;
			col *= smoothstep( 0.0, -0.02, kerb ) * 0.6 + 0.4;
		}
		else
			col = tileAt( p * 0.95, px, n, wet );
		vec3 thrown = lantern( -toLamp );
		float moon = max( dot( n, normalize( vec3( -0.5, 0.4, 0.7 ) ) ), 0.0 );
		vec3 light = vec3( 0.022, 0.036, 0.095 ) * moon + ( thrown * 7.0 + vec3( 1.0, 0.5, 0.18 ) * ( 0.22 + 0.35 * Bass ) ) * max( dot( n, toLamp ), 0.0 ) * 4.2 / ( 2.0 + far2 );
		vec3 base = col;
		col = base * light;
		col += ( thrown * 1.6 + vec3( 0.5, 0.25, 0.1 ) * 0.4 ) * shine( n, toLamp, -way, 0.28 ) * wet * 1.2;
		col += vec3( 0.25, 0.35, 0.65 ) * shine( n, normalize( vec3( rot( a ) * vec2( -0.4, 1.4 ), 0.9 ) ), -way, 0.33 ) * wet * 0.25;
		col += base * 0.35 * warmth( 1.0 + mod( 7.0 * floor( p.x * 0.95 + 0.5 ) + 11.0 * floor( p.y * 0.95 + 0.5 ), 30.0 ), 0.14 ) * step( star8( fract( p * 0.95 + 0.5 ) - 0.5, 0.35355 ), 0.0 ) * step( 0.0, kerb );
	}
	col *= exp( -0.05 * max( t - 4.0, 0.0 ) );
	fragColor = film( col * 0.95 );
}
