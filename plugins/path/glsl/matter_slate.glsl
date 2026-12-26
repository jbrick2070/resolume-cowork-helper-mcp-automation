// SLATE. Split stone, two hundred million years old, and in it the shells that sank into the mud. One lamp goes round low over it, so
// every edge throws a shadow. Pyrite has grown in the chambers of the shells: each chamber has a pitch and gleams when it sounds.
const int N = 5;
vec3 shellAt( int i, float wide )// place and size
{
	float k = float( i );
	return i == 0 ? vec3( -0.28 * wide, -0.02, 0.36 ) : i == 1 ? vec3( 0.52 * wide, 0.17, 0.225 ) : i == 2 ? vec3( 0.36 * wide, -0.30, 0.135 ) : i == 3 ? vec3( -0.84 * wide, 0.30, 0.15 ) : vec3( 0.90 * wide, -0.26, 0.17 );
}
//A shell: a spiral that grows by the same share with every turn. x = height, y = which chamber, z = where in the whorl, w = whether here at all
vec4 shell( vec2 q, float size, float spin, float hand )
{
	q.x *= hand;
	const float GROW = 0.155;//how fast it opens
	float r = length( q ) / size;
	if( r > 1.04 )
		return vec4( 0 );
	float a = atan( q.y, q.x ) - spin, u = log( max( r, 1e-3 ) ) / ( GROW * TAU ) - a / TAU;
	float whorl = floor( u ), across = u - whorl, turn = a / TAU + whorl;//all the way round from the middle
	//The mouth: the last whorl ends where it was broken off.
	float end = 1.0 - smoothstep( -0.006, 0.0, r - exp( GROW * TAU * ( across + a / TAU + floor( -a / TAU + 0.0 ) + 0.0 ) ) );
	float round2 = pow( max( sin( 3.1416 * clamp( across, 0.0, 1.0 ) ), 0.0 ), 0.65 ), thick = r * 0.42;
	float bow = across - 0.5, ribs = 0.5 + 0.5 * cos( TAU * ( 26.0 * turn + 1.1 * bow * bow * 4.0 - 0.5 * bow ) );
	float worn = smoothstep( 0.02, 0.10, r );
	float h = thick * round2 * ( 0.72 + 0.28 * pow( max( ribs, 0.0 ), 0.7 ) ) * worn;
	return vec4( h * size, floor( 13.0 * turn + 0.9 * bow * bow * 4.0 ), across, smoothstep( 1.02, 0.985, r ) );
}
void main()
{
	float wide = 0.5 * Size.x / Size.y, px = 1.0 / Size.y;
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	//The stone splits along its layers, and each layer has a broken edge.
	float land = 3.4 * rough( rot( 0.35 ) * p * vec2( 1.25, 2.1 ) + 3.0, 5 ) + 0.25 * rough( p * 17.0, 3 ), layer = floor( land * 2.6 ), f = land * 2.6 - layer;
	float h = 0.016 * ( layer + smoothstep( 0.0, 0.10, f ) ) + 0.0045 * rough( rot( 0.35 ) * p * vec2( 14.0, 40.0 ) + 7.0 * layer, 5 );
	float hash = hash1( vec2( layer, 2.0 ) );
	vec3 stone = mix( vec3( 0.050, 0.060, 0.075 ), vec3( 0.105, 0.105, 0.115 ), hash ) * ( 0.65 + 0.7 * rough( p * vec2( 11.0, 28.0 ) + layer, 4 ) );
	stone = mix( stone, vec3( 0.16, 0.070, 0.025 ), 0.55 * smoothstep( 0.55, 0.70, rough( p * 2.6 + 20.0, 5 ) ) );//Rust.
	float vein = abs( rough( rot( 1.1 ) * p * vec2( 1.2, 3.0 ) + 9.0, 4 ) - 0.47 );
	stone = mix( stone, vec3( 0.40, 0.39, 0.37 ), 0.7 * smoothstep( 0.007, 0.002, vein ) );//Quartz.
	float gold = 0.0, sound2 = 0.0;
	for( int i = 0; i < N; ++i )
	{
		vec3 at = shellAt( i, wide );
		vec4 s = shell( p - at.xy, at.z, 1.7 * float( i ) + 0.6, i % 2 == 0 ? 1.0 : -1.0 );
		if( s.w <= 0.0 )
			continue;
		h = mix( h, 0.045 + s.x * 0.55, s.w );
		float pitch = mod( s.y + 5.0 * float( i ), 32.0 );
		sound2 = mix( sound2, warmth( pitch, 0.15 ), s.w );
		//Pyrite here, plain stone there.
		float grown = step( 0.56, hash1( vec2( s.y, 7.0 + float( i ) ) ) ) * smoothstep( 0.30, 0.46, rough( ( p - at.xy ) * 30.0, 3 ) + 0.06 );//A chamber either filled or it did not.
		gold = mix( gold, grown * ( 0.35 + 0.65 * smoothstep( 0.05, 0.3, s.z ) * smoothstep( 1.0, 0.8, s.z ) ), s.w );
		stone = mix( stone, mix( vec3( 0.13, 0.115, 0.10 ), vec3( 0.21, 0.17, 0.13 ), hash1( vec2( s.y, float( i ) ) ) ) * ( 0.6 + 0.6 * rough( p * 60.0, 3 ) ), 0.85 * s.w );
	}
	vec2 slope = clamp( slopeBefore() * Size.y / 4.0, -2.2, 2.2 );
	vec3 n = normalize( vec3( -slope, 1.0 ) ), eye = vec3( 0, 0, 1 );
	float a = 0.16 * Time + 2.2;
	vec3 lamp = normalize( vec3( cos( a ), sin( a ), 0.42 + 0.12 * Bass ) );
	//The shadow of what stands between here and the lamp, from the picture before.
	float shade = 1.0;
	for( int k = 1; k <= 14; ++k )
	{
		float t = 0.0045 * float( k ) * ( 1.0 + 0.10 * float( k ) );
		float top = textureLod( Past, uv + lamp.xy * t / vec2( Size.x / Size.y, 1.0 ), 0.0 ).a / 4.0;
		shade = min( shade, 1.0 - smoothstep( 0.0, 0.006, top - h - t * lamp.z ) );
	}
	vec3 warm = vec3( 1.0, 0.80, 0.56 ) * 3.1, cold = vec3( 0.10, 0.15, 0.27 );
	float l = max( dot( n, lamp ), 0.0 ) * mix( 0.12, 1.0, shade );
	vec3 col = stone * ( warm * l + cold * ( 0.55 + 0.45 * n.y ) ) + vec3( 0.75, 0.8, 0.9 ) * 0.10 * shine( n, lamp, eye, 0.55 ) * shade;
	vec3 shining = vec3( 0.55, 0.31, 0.065 ) * ( 0.05 + 1.5 * pow( l, 1.5 ) ) + vec3( 1.0, 0.80, 0.42 ) * 1.1 * shine( n, lamp, eye, 0.36 ) * shade;
	shining += vec3( 1.0, 0.56, 0.12 ) * 2.2 * sound2;
	col = mix( col, shining, gold );
	col += vec3( 1.0, 0.5, 0.1 ) * 0.10 * sound2;
	vec2 g = p * 330.0;
	col += vec3( 1.0, 0.95, 0.85 ) * step( 0.992, hash1( floor( g ) ) ) * pow( max( dot( normalize( vec3( hash2( floor( g ) + 4.0 ) - 0.5, 0.8 ) ), normalize( lamp + eye ) ), 0.0 ), 60.0 ) * ( 0.5 + 1.5 * Highs );//Mica.
	col *= 1.12 - 0.42 * dot( p, p );
	fragColor = film( col * 0.58, h * 4.0 );
}
