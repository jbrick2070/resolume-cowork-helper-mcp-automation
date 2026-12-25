// Cellular noise on a tiled domain: only the nine neighbouring cells can hold the nearest point.
// Jitter 0 is a square grid, Jitter 1 is a full Voronoi diagram.
uniform float Scale, Jitter, Edge, Rings, Fill, Depth;
uniform vec2 Drift;
out vec4 fragColor;

vec2 site( vec2 cell )
{
	vec2 h = hash2( cell );
	return 0.5 + 0.48 * Jitter * sin( T * ( 0.4 + h.yx ) + TAU * h );
}

// x = distance to the nearest site, y = distance to the nearest border, zw = the cell
vec4 cells( vec2 p )
{
	vec2 base = floor( p ), f = p - base;
	vec2 near = vec2( 0 ), to_near = vec2( 0 );
	float d1 = 1e9;
	for( int y = -1; y <= 1; ++y )
		for( int x = -1; x <= 1; ++x )
		{
			vec2 o = vec2( x, y ), r = o + site( base + o ) - f;
			float d = dot( r, r );
			if( d < d1 )
			{
				d1 = d;
				near = o;
				to_near = r;
			}
		}
	float border = 1e9;
	for( int y = -2; y <= 2; ++y )
		for( int x = -2; x <= 2; ++x )
		{
			vec2 o = near + vec2( x, y ), r = o + site( base + o ) - f;
			if( dot( r - to_near, r - to_near ) > 1e-5 )
				border = min( border, dot( 0.5 * ( to_near + r ), normalize( r - to_near ) ) );
		}
	return vec4( sqrt( d1 ), border, base + near );
}

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 ) * Scale + Drift;
	float px = Scale / Size.y;
	vec4 c = cells( p );
	vec2 h = hash2( c.zw + 91.0 );

	float lit = smoothstep( h.y - 0.08, h.y + 0.08, Drive * 1.1 );
	float tone = Fill * ( 0.12 + 0.5 * h.x ) + 0.5 * lit * ( 1.0 - 0.7 * c.x );

	float period = Rings * 14.0;
	float wave = abs( fract( c.y * period ) - 0.5 ) / max( period * px, 1e-4 );
	tone += step( 0.02, Rings ) * 0.4 * ( 1.0 - smoothstep( 0.6, 1.8, wave ) ) * smoothstep( 0.0, 0.1, c.y );

	float width = Edge * 0.12;
	tone = mix( tone, 0.92, step( 0.001, Edge ) * ( 1.0 - smoothstep( width - px, width + px, c.y ) ) );

	if( Depth > 0.0 )
	{
		vec4 inner = cells( p * 3.7 + 40.0 );
		float vein = 1.0 - smoothstep( 0.03, 0.03 + 5.0 * px, inner.y );
		tone += 0.45 * Depth * vein * smoothstep( width, width + 0.15, c.y );
	}
	fragColor = opaque( ink( tone ) );
}
