// LEAF VEIN. A leaf against the sun, wet from the rain. The veins feed ever smaller fields: ribs, bridges between them, nets, and nets
// in the nets. Every rib has a pitch, and what sounds goes up it as sap, from the middle to the rim.
vec4 leafAt( vec2 p, float px, out float bright )
{
	//The middle rib is a little bent. x runs along it, y away from it.
	p.y += 0.055 * sin( 1.7 * p.x + 0.5 );
	float side = p.y < 0.0 ? 1.0 : 0.0, v = abs( p.y ), x = p.x - 0.52 * v - 0.42 * v * v + 0.040 * side;
	const float GAP = 0.170;
	float k = floor( x / GAP + 0.5 ), jitter = 0.020 * ( hash1( vec2( k, side ) ) - 0.5 );
	float rib = abs( x - k * GAP - jitter - 0.008 * sin( 14.0 * v + k ) ) / sqrt( 1.0 + dot( 0.52 + 0.84 * v, 0.52 + 0.84 * v ) );
	float mid = v - 0.0135 + 0.0035 * ( p.x + 0.9 );
	float ribWide = 0.0055 * ( 1.0 - 0.75 * smoothstep( 0.0, 0.75, v ) ) + 0.0008;
	//Bridges from rib to rib, then the nets.
	vec2 q = vec2( x * 1.0, v );
	vec4 big = cellsAt( vec2( q.x * 7.0, q.y * 13.0 ) + 0.25 * vec2( flow( p * 9.0, 0.0 ), flow( p * 9.0 + 5.0, 0.0 ) ), 0.85, 0.0 );
	vec4 small = cellsAt( p * 31.0, 0.95, 0.0 );
	vec4 tiny = cellsAt( p * 82.0, 1.0, 0.0 );
	float net1 = smoothstep( 0.030 + 9.0 * px, 0.010, big.y ), net2 = smoothstep( 0.055 + 31.0 * px, 0.015, small.y ), net3 = smoothstep( 0.10 + 82.0 * px, 0.02, tiny.y );
	float strong = smoothstep( ribWide + px, ribWide - px, rib ), stem = smoothstep( px, -px, mid );
	//The flesh between: every field a little different.
	float thick = 0.62 + 0.22 * hash1( big.zw + 3.0 ) + 0.16 * hash1( small.zw ) + 0.12 * hash1( tiny.zw ) + 0.25 * rough( p * 4.0, 3 );
	thick += 0.35 * exp( -rib * 60.0 ) + 0.35 * exp( -max( mid, 0.0 ) * 40.0 );
	vec3 green = exp( -thick * vec3( 1.75, 0.60, 4.3 ) );
	green = mix( green, green * vec3( 1.9, 1.05, 0.7 ), smoothstep( 0.55, 0.8, rough( p * 2.2 + 7.0, 4 ) ) * 0.75 );//Autumn begins.
	vec3 pale = vec3( 0.55, 0.72, 0.16 );
	green = mix( green, pale * 0.55, 0.30 * net3 );
	green = mix( green, pale * 0.70, 0.45 * net2 );
	green = mix( green, pale * 0.85, 0.60 * net1 );
	green = mix( green, pale * vec3( 0.95, 0.95, 0.7 ), 0.85 * strong );
	green = mix( green, vec3( 0.62, 0.66, 0.20 ) * ( 0.55 + 0.45 * smoothstep( 0.0, 0.012, -mid ) ), 0.95 * stem );
	//The sap.
	float row = mod( 2.0 * ( k + 12.0 ) + side, 32.0 ), rise = heard( row, 0.05 + 1.25 * v ) * smoothstep( 0.78, 0.35, v );
	bright = rise * ( 1.7 * strong + 0.55 * net1 * exp( -rib * 14.0 ) + 0.50 * net2 * exp( -rib * 20.0 ) + 0.30 * exp( -rib * 42.0 ) );
	bright += stem * 0.55 * heard( 1.0, clamp( 0.45 * ( p.x + 0.9 ), 0.0, 0.95 ) );
	float height = 0.9 * strong * ( 1.0 - rib / ribWide * 0.6 ) + 1.4 * stem + 0.35 * net1 + 0.12 * net2;
	return vec4( green, height );
}
void main()
{
	float px = 0.75 / Size.y;
	vec2 s = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 ), p = rot( 0.30 + 0.02 * sin( 0.13 * Time ) ) * s * 0.92 + vec2( 0.05 + 0.015 * sin( 0.1 * Time ), 0.02 );
	//Drops of rain. Each is a lens: behind it the leaf stands on its head.
	vec2 g = p * 6.2, c = floor( g ), rel = vec2( 9 );
	float R = 0.0, drop = 0.0;
	for( int i = 0; i < 9; ++i )
	{
		vec2 o = c + vec2( i % 3 - 1, i / 3 - 1 ), h = hash2( o + 14.0 );
		if( h.x < 0.60 )
			continue;
		float r = 0.10 + 0.30 * fract( 9.0 * h.x ) * fract( 5.0 * h.y );
		vec2 d = g - o - 0.25 - 0.5 * h;
		d *= 1.0 + 0.10 * vec2( sin( 9.0 * h.y ), cos( 7.0 * h.x ) );
		if( length( d ) < r * 1.35 && ( R == 0.0 || length( d ) / r < length( rel ) / R ) )
			rel = d, R = r;
	}
	float in2 = R > 0.0 ? length( rel ) / R : 9.0;
	vec2 look = p;
	if( in2 < 1.0 )
	{
		drop = smoothstep( 1.0, 0.96, in2 );
		look = p - rel / 6.2 * ( 1.0 + 1.5 * ( 1.0 - 0.6 * in2 * in2 ) );
	}
	float bright;
	vec4 leaf = leafAt( look, px * ( in2 < 1.0 ? 1.8 : 1.0 ), bright );
	//The sun behind it, broken by other leaves that move.
	vec2 at = vec2( 0.28 * cos( 0.11 * Time ), 0.10 + 0.12 * sin( 0.13 * Time ) );
	float sun = exp( -2.3 * dot( s - at, s - at ) ), others = smoothstep( 0.30, 0.62, rough( s * 1.5 + vec2( 0.06 * Time, 0.03 * sin( 0.3 * Time ) ), 3 ) );
	vec3 light = vec3( 1.0, 0.93, 0.74 ) * ( 0.22 + 1.9 * sun * ( 0.35 + 0.65 * others ) ) * ( 0.92 + 0.22 * Bass );
	vec3 col = leaf.rgb * light * 1.35 + ( vec3( 1.0, 0.86, 0.28 ) * 1.5 + leaf.rgb ) * bright;
	//Its upper side has a skin: a little sky lies on it.
	vec2 slope = slopeBefore() * 5.0;
	vec3 n = normalize( vec3( -slope, 1.0 ) );
	col += vec3( 0.20, 0.30, 0.42 ) * 0.10 * pow( max( dot( n, normalize( vec3( -0.5, 0.7, 0.6 ) ) ), 0.0 ), 6.0 );
	if( R > 0.0 )
	{
		//The drop's shade on one side, the light it gathers on the other, a window at its top.
		float ring = smoothstep( 1.35, 1.0, in2 ) * ( 1.0 - drop );
		col *= 1.0 - 0.35 * ring * smoothstep( -0.5, 0.8, dot( rel / R, normalize( vec2( -0.4, 0.9 ) ) ) );
		col += leaf.rgb * light * 1.3 * ring * smoothstep( 0.2, 1.1, dot( rel / R, normalize( vec2( 0.4, -0.9 ) ) ) );
		vec2 d = rel / R;
		col *= 1.0 - drop * 0.55 * smoothstep( 0.72, 1.0, in2 );
		col += drop * vec3( 0.9, 0.97, 1.0 ) * ( 1.5 * smoothstep( 0.20, 0.12, length( d - vec2( -0.38, 0.42 ) ) ) + 0.30 * smoothstep( 0.80, 0.95, in2 ) * smoothstep( 0.2, 0.9, dot( d, vec2( 0.4, -0.9 ) ) ) );
	}
	col *= 1.08 - 0.45 * dot( s, s );
	fragColor = film( col * 0.52, leaf.a );
}
