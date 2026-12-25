// Convolution on one mip level of the input: Sobel for slope, Laplacian for sharpening.
uniform sampler2D Copy;
uniform float Radius, Edge, Relief, Angle, Sharpen, Tint, Mix;
out vec4 fragColor;

// Four bilinear taps that add up to a cubic B-spline, so a coarse mip level shows no texels.
vec3 smooth_tap( vec2 at, float lod )
{
	vec2 grid = max( Size / exp2( floor( lod ) ), 1.0 );
	vec2 p = at * grid - 0.5, i = floor( p ), f = p - i;
	vec2 w0 = ( 1.0 - f ) * ( 1.0 - f ) * ( 1.0 - f ) / 6.0, w3 = f * f * f / 6.0;
	vec2 w1 = ( 4.0 + f * f * ( 3.0 * f - 6.0 ) ) / 6.0, w2 = 1.0 - w0 - w1 - w3;
	vec2 g0 = w0 + w1, g1 = w2 + w3;
	vec2 a = ( i - 0.5 + w1 / g0 ) / grid, b = ( i + 1.5 + w3 / g1 ) / grid;
	return g0.y * ( g0.x * textureLod( Copy, a, lod ).rgb + g1.x * textureLod( Copy, vec2( b.x, a.y ), lod ).rgb )
		   + g1.y * ( g0.x * textureLod( Copy, vec2( a.x, b.y ), lod ).rgb + g1.x * textureLod( Copy, b, lod ).rgb );
}

void main()
{
	float lod = Radius * 6.0;
	vec2 px = exp2( lod ) / Size;
	vec3 tap[ 9 ];
	for( int i = 0; i < 9; ++i )
		tap[ i ] = smooth_tap( uv + ( vec2( i % 3, i / 3 ) - 1.0 ) * px, lod );
	float l[ 9 ];
	for( int i = 0; i < 9; ++i )
		l[ i ] = luma( tap[ i ] );
	vec2 slope = vec2( l[ 2 ] + 2.0 * l[ 5 ] + l[ 8 ] - l[ 0 ] - 2.0 * l[ 3 ] - l[ 6 ],
					   l[ 6 ] + 2.0 * l[ 7 ] + l[ 8 ] - l[ 0 ] - 2.0 * l[ 1 ] - l[ 2 ] );

	vec4 src = textureLod( Copy, uv, 0.0 );
	vec3 c = src.rgb + Sharpen * 2.0 * ( src.rgb - 0.25 * ( tap[ 1 ] + tap[ 3 ] + tap[ 5 ] + tap[ 7 ] ) );
	c = mix( c, ink( luma( c ) ), Tint );
	float line = smoothstep( 0.08, 0.6, length( slope ) );
	c = mix( c, ink( 0.05 + 0.95 * line ), Edge );
	c *= shade( slope, Relief * ( 1.0 + 1.5 * Drive ), Angle );
	c = clamp( mix( src.rgb, c, Mix ), 0.0, 1.0 );
	fragColor = vec4( min( c, src.a ), src.a );
}
