uniform sampler2D Picture, Shape, Near, Wide, Stage;
uniform int Look, Onto; // Onto: stand in front of the clip
uniform vec2 Dye, StageMax;
uniform float Line, Glow, Level;
out vec4 fragColor;

vec3 shoulder( vec3 x ) { return clamp( x * ( 2.51 * x + 0.03 ) / ( x * ( 2.43 * x + 0.59 ) + 0.14 ), 0.0, 1.0 ); }
vec3 coded( vec3 x ) { return mix( 12.92 * x, 1.055 * pow( x, vec3( 1.0 / 2.4 ) ) - 0.055, step( 0.0031308, x ) ); }
vec3 screen( vec3 x ) { return coded( shoulder( x ) ); } // light to picture, soft in the highlights

// The same for the colours of a file. Red, green and blue bent one by one turn a bright orange into yellow: a logo keeps its orange.
vec3 own( vec3 x )
{
	float most = max( max( x.r, x.g ), max( x.b, 0.0001 ) );
	return coded( mix( shoulder( x ), x / most * shoulder( vec3( most ) ), 0.75 ) );
}

vec3 hue( float h ) { return clamp( abs( fract( h + vec3( 0.0, 2.0, 1.0 ) / 3.0 ) * 6.0 - 3.0 ) - 1.0, 0.0, 1.0 ); }

// How much the surface folds or breaks off here.
float fold( vec2 at, vec2 px )
{
	vec4 a = texture( Shape, at - px ), b = texture( Shape, at + px );
	vec4 c = texture( Shape, at + px * vec2( 1, -1 ) ), d = texture( Shape, at + px * vec2( -1, 1 ) );
	float near = max( min( min( a.w, b.w ), min( c.w, d.w ) ), 0.3 );
	return max( smoothstep( 0.22, 0.6, length( a.xyz - b.xyz ) + length( c.xyz - d.xyz ) ), smoothstep( 0.012, 0.035, ( abs( a.w - b.w ) + abs( c.w - d.w ) ) / near ) );
}

// The clip behind, a little darker close to the model: that lifts the model off it.
vec4 stand( vec4 c )
{
	if( Onto == 0 )
		return c;
	vec4 back = texture( Stage, uv * StageMax );
	float shade = Look >= 2 && Look <= 4 ? 0.0 : 0.6 * texture( Wide, uv + vec2( 0.012, 0.022 ) ).a + 0.2 * texture( Near, uv ).a;
	back.rgb *= Level * ( 1.0 - min( shade, 0.75 ) );
	return vec4( min( c.rgb + back.rgb * ( 1.0 - c.a ), 1.0 ), c.a + back.a * ( 1.0 - c.a ) );
}

void main()
{
	vec4 p = texture( Picture, uv );
	// Many layers of light keep their colour instead of turning white.
	if( Look == 3 || Look == 10 )
		p.rgb /= 1.0 + 0.38 * max( p.r, max( p.g, p.b ) );
	vec3 halo = Glow > 0.0 ? ( texture( Near, uv ).rgb * 0.7 + texture( Wide, uv ).rgb * 0.8 ) * Glow * 1.6 : vec3( 0.0 );
	if( Look != 2 )
	{
		vec3 c;
		float a = clamp( p.a, 0.0, 1.0 );
		if( Look == 3 )
		{
			c = screen( p.rgb );
			a = max( max( c.r, c.g ), c.b );
		}
		else
			c = ( p.a > 0.002 ? ( Look == 0 ? own( p.rgb / p.a ) : screen( p.rgb / p.a ) ) : vec3( 0 ) ) * a;
		// The halo shines on whatever is behind the model: light with hardly any cover.
		vec3 spill = screen( halo );
		c = c + spill * ( 1.0 - c );
		a = max( a, max( max( spill.r, spill.g ), spill.b ) );
		fragColor = stand( vec4( min( clamp( dither( c ), 0.0, 1.0 ), a ), a ) );
		return;
	}
	// A drawing: lines where the surface breaks off or folds, a faint wash where it faces away from the light.
	vec2 px = mix( 0.6, 2.2, Line ) * max( Size.y / 1080.0, 0.5 ) / Size;
	float line = fold( uv, px );
	if( line > 0.001 )
	{
		float crowd = 0.0; // where everything folds, fewer lines say more
		for( int i = 0; i < 8; ++i )
			crowd += fold( uv + px * 6.0 * vec2( cos( 0.785 * float( i ) ), sin( 0.785 * float( i ) ) ), px ) / 8.0;
		line *= 1.0 - 0.6 * smoothstep( 0.35, 0.8, crowd );
	}
	float wash = clamp( p.a, 0.0, 1.0 ) * ( 0.10 + 0.20 * ( 1.0 - luma( screen( p.rgb / max( p.a, 0.002 ) ) ) ) );
	float cover = max( line, wash );
	vec3 paint = mix( vec3( 1.0 ), hue( Dye.x ), 0.55 );
	fragColor = stand( vec4( paint * cover, cover ) );
}
