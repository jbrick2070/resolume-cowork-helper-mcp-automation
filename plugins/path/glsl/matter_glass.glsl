// LEADED GLASS. A window with a landscape: every pane takes one colour from it, and the sun behind the window goes on its way.
// A pane is lit from behind. When its pitch sounds, the light behind it opens. The lead is lit from the room.
float hillAt( float x, float k ) { return 0.13 * sin( x * ( 1.7 + 0.6 * k ) + 2.1 * k ) + 0.05 * sin( x * 4.3 + 5.0 * k ); }
vec3 landscape( vec2 p, vec2 h, vec2 sun )
{
	float d = length( p - sun );
	vec3 sky = mix( vec3( 1.0, 0.33, 0.05 ), vec3( 0.03, 0.17, 0.62 ), smoothstep( 0.15, 0.95, d + 0.25 * ( h.x - 0.5 ) ) );
	sky = mix( sky, vec3( 0.75, 0.05, 0.22 ), 0.75 * smoothstep( 0.30, 0.50, d ) * ( 1.0 - smoothstep( 0.55, 0.85, d ) ) * step( 0.35, h.y ) );
	if( d < 0.21 ) sky = vec3( 1.0, 0.62, 0.09 );
	if( p.y < -0.02 + hillAt( p.x, 0.0 ) ) sky = mix( vec3( 0.10, 0.07, 0.42 ), vec3( 0.35, 0.07, 0.40 ), h.x );
	if( p.y < -0.15 + hillAt( p.x, 1.0 ) ) sky = mix( vec3( 0.02, 0.30, 0.22 ), vec3( 0.10, 0.45, 0.10 ), h.x );
	float river = abs( p.x - 0.22 * sin( 5.0 * p.y + 0.8 ) + 0.1 ) - 0.10 + 0.32 * ( p.y + 0.25 );
	if( p.y < -0.17 && river < 0.0 ) sky = mix( vec3( 0.05, 0.50, 0.75 ), vec3( 0.75, 0.88, 0.95 ), h.y * h.y );
	return sky;
}
void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float px = 1.0 / Size.y, scale = 7.4;
	vec2 sun = vec2( 0.34, 0.20 );
	vec4 c = cellsAt( p * scale + 40.0, 0.85, 0.0 );
	vec2 cell = c.zw, h = hash2( cell + 7.0 ), at = ( cell + siteOf( cell, 0.85, 0.0 ) - 40.0 ) / scale;
	float edge = c.y / scale;
	//The sun is cut out of the panes behind it: a round pane, held by lead of its own, with eight around it.
	float ring = length( p - sun ) - 0.15, outer = length( p - sun ) - 0.235;
	float turn = atan( p.y - sun.y, p.x - sun.x ) / TAU * 10.0 + 0.5, ray = floor( turn );
	bool inSun = ring < 0.0, inRays = !inSun && outer < 0.0;
	if( inSun ) edge = -ring, cell = vec2( 900.0 ), at = sun, h = vec2( 0.9 );
	else if( inRays ) edge = min( min( ring, -outer ), min( fract( turn ), 1.0 - fract( turn ) ) / 10.0 * TAU * length( p - sun ) ), cell = vec2( 800.0 + ray, 3.0 ), h = hash2( cell );
	else edge = min( edge, outer );
	vec3 stain = inSun ? vec3( 1.0, 0.80, 0.30 ) : inRays ? mix( vec3( 1.0, 0.45, 0.03 ), vec3( 1.0, 0.22, 0.04 ), mod( ray, 2.0 ) ) : landscape( at, h, sun );

	//Hand-made glass: streaks one way, a few bubbles, thicker here than there.
	vec2 q = rot( TAU * h.y ) * p;
	float streak = rough( q * vec2( 9.0, 55.0 ) + 20.0 * h, 4 ), thick = 0.65 + 0.9 * rough( p * 13.0 + 31.0 * h, 3 );
	vec2 b = p * 46.0, bc = floor( b ), bh = hash2( bc + 3.0 );
	float bubble = step( 0.90, bh.x ) * ( 1.0 - smoothstep( 0.6, 1.0, length( b - bc - 0.3 - 0.4 * bh.yx ) / ( 0.07 + 0.12 * bh.y ) ) );
	float row = inSun ? 2.0 : inRays ? 4.0 + ray + 5.0 : floor( 32.0 * fract( h.x * 7.13 + 0.31 * at.x ) );
	float open = inSun ? max( Bass, 0.4 * warmth( 2.0, 0.4 ) ) : warmth( row, 0.16 );
	//Clouds pass in front of the sun outside.
	float day = 0.50 + 0.42 * rough( at * 1.6 + vec2( 0.13 * Time, 0.03 * Time ), 3 ) + 0.55 * exp( -3.0 * length( at - sun - 0.05 * vec2( cos( 0.21 * Time ), sin( 0.17 * Time ) ) ) );
	vec3 through = pow( stain, vec3( 0.95 + 0.85 * thick ) ) * ( 0.45 + 1.0 * streak ) * day * ( 0.36 + 1.8 * open );
	through += stain * bubble * 0.5 * day;
	through *= 0.55 + 0.45 * smoothstep( 0.0, 0.035, edge - 0.006 );//Dirt gathers along the lead.

	//The lead: a rounded bar, and a drop of solder where bars meet.
	float wide = inSun || abs( ring ) < 0.012 || abs( outer ) < 0.010 ? 0.0105 : 0.0066;
	float up = clamp( edge / wide, 0.0, 1.0 ), e2 = 2.0 * px;
	vec2 slope = vec2( dFdx( edge ), dFdy( edge ) ) / px;
	vec3 n = normalize( vec3( slope * up * 1.3 + 0.35 * ( vec2( bumps( p * 210.0 ), bumps( p * 210.0 + 9.0 ) ) - 0.5 ), 1.0 - 0.6 * up ) );
	vec3 lamp = normalize( vec3( -0.5 + 0.3 * sin( 0.2 * Time ), 0.7, 0.6 ) );
	vec3 lead = vec3( 0.014, 0.015, 0.019 ) * ( 0.35 + max( dot( n, lamp ), 0.0 ) ) + vec3( 0.55, 0.6, 0.7 ) * shine( n, lamp, vec3( 0, 0, 1 ), 0.55 ) * 0.5;
	lead += 0.05 * stain * day * ( 0.4 + open ) * up;//Some colour creeps round the bars.
	vec3 col = mix( lead, through, smoothstep( wide - 0.7 * px, wide + 0.7 * px, edge ) );
	//Iron bars across, behind the glass, only their shadow.
	col *= 1.0 - 0.45 * ( 1.0 - smoothstep( 0.004, 0.010, abs( mod( p.y + 0.165, 0.33 ) - 0.165 ) ) );
	col *= 1.0 - 0.35 * dot( p, p );
	fragColor = film( col * ( inSun ? 0.8 : 1.0 ) );
}
