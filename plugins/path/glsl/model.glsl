#version 410 core
in vec3 at, facing, corner, rest;
in vec2 st;
in vec4 tint;
in vec3 lip;
in float height, away, sunk;
flat in ivec3 edges;
layout( location = 0 ) out vec4 picture;
layout( location = 1 ) out vec4 shape;
uniform sampler2D ColourMap, MetalMap, BumpMap, GlowMap;
uniform vec4 Has, Colour, Lamp; // lamp: angle, brightness, line, beat
uniform vec4 Surface;           // metal, rough, cutoff, shadow
uniform vec3 Glow;
uniform float Shine[ 8 ];       // how bright its own lights are, from the middle of the model outwards
uniform vec2 Dye, Canvas;
uniform int Look, Plain, Glass, NeedLip, Onto;
uniform float Time, Lathe, Rings, Distance, Crack, Gel, Scan, Mirror, EnvBias;
uniform sampler2D Stage, Env;   // the clip the model stands in front of; half its size, with small copies
uniform vec2 StageMax;
uniform vec4 Across, Up;        // a screen: from a place on it to a place in the clip
uniform vec3 KeyDir, SideDir, CoolCol, WarmCol, StripCol, RimTint, DyeTint, Dye75, GoldCol, DirectTint;
uniform int Orbs;               // the dancing lamps
uniform float Level;            // how bright what stands behind is shown
uniform int SkinId;             // a picture of waves on the surface, 0 = its own
uniform float SkinTime, Whole;
uniform vec4 Ground;            // the floor: which way is up from it, and how high it lies that way
uniform vec2 Image;             // how bright the floor mirrors the model, and how soon that fades. 0 = this is the model itself
uniform vec3 Eye;               // for the image: the eye, mirrored as well
uniform float Studio;           // how much of the other light is left beside them
uniform vec3 OrbAt[ 3 ], OrbCol[ 3 ];
uniform sampler2DShadow Shadow; // left: what the studio lamp sees. Right: what the first dancing lamp sees.
uniform mat4 ShadowOf[ 2 ];
uniform vec2 Cast;              // how dark each of the two shadows is

const vec3 GREY = vec3( 0.2126, 0.7152, 0.0722 );

vec3 linear( vec3 c ) { return mix( c / 12.92, pow( ( c + 0.055 ) / 1.055, vec3( 2.4 ) ), step( 0.04045, c ) ); }

// The slope drawn in the picture, without tangents in the file. Its third number follows from the other two.
vec3 bumped( vec3 n )
{
	vec3 dx = dFdx( at ), dy = dFdy( at );
	vec2 ux = dFdx( st ), uy = dFdy( st );
	vec3 a = cross( dy, n ), b = cross( n, dx );
	vec3 t = a * ux.x + b * uy.x, u = a * ux.y + b * uy.y;
	float longest = max( dot( t, t ), dot( u, u ) );
	if( longest <= 0.0 )
		return n;
	vec2 m = texture( BumpMap, st ).xy * 2.0 - 1.0;
	float up = sqrt( max( 1.0 - dot( m, m ), 0.0 ) );
	m *= Has.z;
	return normalize( ( t * m.x - u * m.y ) * inversesqrt( longest ) + n * up );
}

// A lamp as a mirror shows it. A duller surface spreads the same light wider and so sees it dimmer.
float line( float d, float w, float soft ) { return 1.0 - smoothstep( 0.7 * w, w + soft, abs( d ) ); }
float tube( float d, float w, float soft ) { return line( d, w, soft ) * ( w + 0.03 ) / ( w + 0.6 * soft + 0.012 ); }

// A photographer's studio: a big soft box at the lamp, a strip on the other side, a pale ceiling and a dark floor.
vec3 studio( vec3 d, float rough )
{
	float soft = mix( 0.03, 0.9, rough ), dim = mix( 1.0, 0.45, smoothstep( 0.1, 0.8, rough ) );
	float box = smoothstep( 0.80 - soft, 0.80 + soft, dot( d, KeyDir ) );
	float strip = smoothstep( 0.86 - soft, 0.86 + soft, dot( d, SideDir ) );
	float sky = smoothstep( -0.6 - soft, 1.0 + soft, d.y );
	// In a mirror the big soft box would be a white patch: it is dimmer there and fades towards the floor.
	vec3 big = Look == 6 || Look == 7 ? vec3( 1.85, 1.78, 1.70 ) * ( 0.55 + 0.45 * smoothstep( -0.4, 0.55, d.y ) ) : vec3( 3.4, 3.2, 3.0 );
	vec3 white = dim * ( big * box + StripCol * strip ) + mix( vec3( 0.05, 0.05, 0.06 ), vec3( 0.42, 0.45, 0.50 ), sky );
	if( Look == 6 && Gel < 1.0 )
	{
		// Chrome is only as good as the room it stands in: a tall window of four panes, a sky that darkens upwards, a horizon and a dark floor.
		vec3 level = vec3( KeyDir.z, 0.0, -KeyDir.x );   // nothing when the light stands straight above
		vec3 across = dot( level, level ) > 1e-12 ? normalize( level ) : vec3( 1, 0, 0 ), upwards = cross( KeyDir, across );
		float ahead = dot( d, KeyDir ), blur = 0.02 + 0.7 * rough;
		vec2 q = vec2( dot( d, across ), dot( d, upwards ) ) / max( ahead, 0.05 );
		float window = ahead > 0.05 ? line( q.x, 0.46, blur ) * line( q.y, 0.62, blur ) : 0.0;
		window *= 1.0 - ( 1.0 - smoothstep( 0.2, 0.5, rough ) ) * 0.85 * max( line( q.x, 0.022, 0.012 + 0.5 * rough ), line( q.y - 0.08, 0.022, 0.012 + 0.5 * rough ) );
		vec3 heaven = mix( vec3( 0.80, 0.86, 0.95 ), vec3( 0.07, 0.09, 0.14 ), smoothstep( 0.0, 0.75, d.y ) );
		vec3 floor_ = mix( vec3( 0.24, 0.22, 0.21 ), vec3( 0.018, 0.018, 0.024 ), smoothstep( 0.0, 0.5, -d.y ) );
		white = mix( floor_, heaven, smoothstep( -0.015 - 0.6 * rough, 0.015 + 0.6 * rough, d.y ) ) + dim * ( vec3( 1.9, 1.85, 1.75 ) * ( 0.75 + 0.35 * clamp( q.y, -1.0, 1.0 ) ) * window + 0.9 * StripCol * strip );
	}
	if( Gel > 0.0 )
	{
		// The stage: two pairs of long tubes in two colours, left and right, and a white one above.
		float left = d.x + 0.73 - 0.16 * d.y, right = d.x - 0.78 - 0.16 * d.y, top = d.y - 0.72 + 0.10 * d.x, blur = 0.025 + 0.52 * rough * rough;
		vec3 tubes = vec3( 0.009, 0.015, 0.031 ) + vec3( 0.073, 0.10, 0.15 ) * smoothstep( -0.25, 0.55, d.y );
		tubes += CoolCol * ( 5.5 * tube( left, 0.068, blur ) + 2.5 * tube( left + 0.155, 0.012, 0.43 * blur ) ) * smoothstep( -0.8, 0.1, d.y );
		tubes += WarmCol * ( 5.5 * tube( right, 0.12, blur ) + 2.0 * tube( d.y + 0.75, 0.035, blur ) );
		tubes += vec3( 2.2, 2.4, 2.6 ) * tube( top, 0.05, blur );
		white = mix( white, tubes, Gel );
	}
	if( Mirror > 0.0 )
	{
		// The clip surrounds the model like a big screen behind the audience.
		vec2 u = 0.5 + 0.5 * d.xy / ( 1.0 + 0.6 * abs( d.z ) );
		white = mix( white, 0.35 * white + 3.0 * linear( Level * textureLod( Env, u, max( EnvBias + 7.0 * rough, 0.0 ) ).rgb ), Mirror );
	}
	return white;
}

// How much of a lamp's light arrives here.
float lit( int i, vec3 n )
{
	if( Cast[ i ] <= 0.0 )
		return 1.0;
	vec4 s = ShadowOf[ i ] * vec4( at + 0.02 * n, 1 );
	vec3 c = s.xyz / s.w * 0.5 + 0.5;
	if( s.w <= 0.0 || any( lessThan( c, vec3( 0.004 ) ) ) || any( greaterThan( c, vec3( 0.996 ) ) ) )
		return 1.0;
	c.x = 0.5 * ( c.x + float( i ) );
	const vec2 r = vec2( 0.8 / 2048.0, 1.6 / 1024.0 );
	float there = 0.25 * ( texture( Shadow, c + vec3( -0.4, -0.9, 0 ) * vec3( r, 0 ) ) + texture( Shadow, c + vec3( 0.9, -0.4, 0 ) * vec3( r, 0 ) )
						 + texture( Shadow, c + vec3( 0.4, 0.9, 0 ) * vec3( r, 0 ) ) + texture( Shadow, c + vec3( -0.9, 0.4, 0 ) * vec3( r, 0 ) ) );
	return mix( 1.0, there, Cast[ i ] );
}

#if SOLID_CRACK
vec3 chance( vec3 p )
{
	uvec3 v = uvec3( ivec3( p ) ) * 1664525u + 1013904223u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z;
	v.y += v.z * v.x;
	v.z += v.x * v.y;
	return vec3( v ) / 4294967295.0;
}

// The square of the smallest distance from f to anything in the cell beside it.
float reach( vec3 o, vec3 f )
{
	vec3 d = mix( mix( vec3( 0 ), 1.0 - f, step( 0.5, o ) ), f, step( 0.5, -o ) );
	return dot( d, d );
}

// How far it is to the nearest crack: the walls between scattered cells. Exact up to `limit`; cells that cannot matter are left out.
float crack( vec3 x, float limit )
{
	vec3 cell = floor( x ), f = x - cell, first = vec3( 0 ), second = vec3( 0 ), side = mix( vec3( -1 ), vec3( 1 ), step( 0.5, f ) );
	float d1 = 8.0, d2 = 8.0;
	for( int pass = 0; pass < 2; ++pass )//The eight cells around first: after them most others are out.
		for( int i = 0; i < ( pass == 0 ? 8 : 27 ); ++i )
		{
			vec3 o = pass == 0 ? vec3( i & 1, ( i >> 1 ) & 1, i >> 2 ) * side : vec3( i % 3, ( i / 3 ) % 3, i / 9 ) - 1.0;
			if( pass == 1 && ( all( equal( o * ( o - side ), vec3( 0 ) ) ) || reach( o, f ) >= d2 ) )
				continue;
			vec3 r = o + chance( cell + o ) - f;
			float l = dot( r, r );
			if( l < d1 )
				d2 = d1, second = first, d1 = l, first = r;
			else if( l < d2 )
				d2 = l, second = r;
		}
	float r1 = sqrt( d1 );
	if( sqrt( d2 ) - r1 >= 2.0 * limit )
		return limit;
	vec3 e = second - first;
	float d = min( limit, 0.5 * dot( first + second, e ) * inversesqrt( max( dot( e, e ), 1e-5 ) ) );
	for( int i = 0; i < 27; ++i )
	{
		vec3 o = vec3( i % 3, ( i / 3 ) % 3, i / 9 ) - 1.0;
		float far = r1 + 2.0 * d;
		if( reach( o, f ) >= far * far )
			continue;
		vec3 r = o + chance( cell + o ) - f;
		e = r - first;
		if( dot( e, e ) > 1e-5 )
			d = min( d, 0.5 * dot( first + r, e ) * inversesqrt( dot( e, e ) ) );
	}
	return d;
}
#endif

// How a surface throws a lamp back: broad on rough ones, a point on smooth ones.
float gleam( vec3 n, vec3 v, vec3 l, float nl, float nv, float rough )
{
	float nh = max( dot( n, normalize( l + v ) ), 0.0 ), r2 = rough * rough, a2 = r2 * r2, k = nh * nh * ( a2 - 1.0 ) + 1.0;
	return min( a2 / ( 3.14159 * k * k ) * 0.25 / max( mix( 2.0 * nl * nv, nl + nv, r2 ), 0.05 ) * 2.0, 30.0 );
}

void main()
{
#if !SOLID_OPAQUE
	if( Lathe > 0.0 && fract( ( height - 0.5 ) * Rings ) > 1.0 - 0.36 * Lathe )
		discard;
#endif
	vec4 base = Colour * tint;
	// Falling in, it glows and goes out. Whatever flies into the lens goes soft instead of filling the picture.
	float there = smoothstep( 0.12, 0.55, away ) * ( 1.0 - smoothstep( 0.92, 1.0, sunk ) );
	if( Image.x > 0.0 )
		there *= Image.x * exp( -Image.y * max( dot( at, Ground.xyz ) - Ground.w, 0.0 ) );
	vec3 ember = vec3( 1.0, 0.36, 0.09 ) * 1.6;
	bool full = Look == 0 || Look >= 5;
#if !SOLID_OPAQUE
	if( Look == 8 ) // a cloud of round points, each a little lamp in the colour of its place
	{
		vec2 q = 2.0 * gl_PointCoord - 1.0;
		float l = dot( q, q );
		if( l > 1.0 )
			discard;
		vec3 toCam = Eye - at;
		vec3 v = toCam * inversesqrt( max( dot( toCam, toCam ), 1e-8 ) );
		vec3 n = facing * inversesqrt( max( dot( facing, facing ), 1e-8 ) );
		vec3 c = linear( tint.rgb );
#if SOLID_SKIN
		if( SkinId > 0 )
		{
			Skin s = scienceSkin( SkinId, rest, n, SkinTime, Lamp.w, CoolCol, WarmCol );
			c = s.colour + 0.8 * s.glow;
		}
#endif
		c = mix( c, dot( c, GREY ) * 1.6 * DyeTint, Dye.y );
		float faces = dot( n, v ), edge = dot( 1.0 - abs( faces ), 1.0 - abs( faces ) );
		vec3 light = c * Studio * ( 0.85 + 0.8 * Lamp.w );
		for( int i = 0; i < Orbs; ++i )
		{
			vec3 to = OrbAt[ i ] - at;
			float d2 = dot( to, to );
			light += ( c + 0.06 ) * OrbCol[ i ] * max( dot( n, to * inversesqrt( max( d2, 1e-8 ) ) ), 0.0 ) / ( 0.25 + d2 );
		}
		c = ( light + ( 0.10 + 0.9 * edge ) * Dye75 ) * ( faces < 0.0 ? 0.25 : 1.0 ) * Lamp.y;
		c = mix( c, ember, 0.85 * sunk );
		float beam = lip.y - ( Scan * 2.38 - 1.19 );
		c += Scan > 0.0 ? ( CoolCol + 0.08 ) * ( 5.0 * line( beam, 0.02, 0.03 ) + exp( -14.0 * abs( beam ) ) ) : vec3( 0 );
		picture = vec4( c * there, there );
		shape = vec4( 0 );
		return;
	}
#endif
	if( Has.x > 0.5 && ( full || Surface.z > 0.0 ) )
		base *= texture( ColourMap, st );
#if !SOLID_OPAQUE
	if( Surface.z > 0.0 && base.a < Surface.z )
		discard;
#endif
	vec3 toCam = Eye - at;
	vec3 v = toCam * inversesqrt( max( dot( toCam, toCam ), 1e-8 ) );
	vec3 n = facing * inversesqrt( max( dot( facing, facing ), 1e-8 ) );
	bool inside = !gl_FrontFacing;
	if( dot( n, v ) < 0.0 && inside )
		n = -n;
	vec3 smoothed = n;
	float turned = 1.0 - max( dot( smoothed, v ), 0.0 );

	// The cuts glow at their lips, and a double laser line runs over the surface.
	float lips = 0.0, laser = 0.0;
	vec3 fire = vec3( 0.0 );
	if( NeedLip != 0 )
	{
		float fw = min( fwidth( lip.x ), 0.18 ), beam = lip.y - ( Scan * 2.38 - 1.19 );
		lips = ( 1.0 - smoothstep( 0.011, 0.022 + fw, min( lip.x, 1.0 - lip.x ) ) ) * smoothstep( 0.01, 0.3, lip.z );
		laser = Scan > 0.0 ? line( beam, 0.012, 0.012 + fw / 7.0 ) + 0.5 * line( beam + 0.07, 0.003, 0.005 + fw / 7.0 ) + 0.14 * exp( -21.0 * abs( beam ) ) : 0.0;
		fire = ( mix( CoolCol, WarmCol, smoothstep( -0.6, 0.6, lip.y ) ) + 0.04 ) * lips * ( 2.6 + 2.0 * Lamp.w ) + ( CoolCol + 0.08 ) * 6.0 * laser;
	}

	// The skin travels with the shape: it is drawn where the surface was before anything bent it.
#if SOLID_SKIN
	Skin skin = Skin( vec3( 0 ), 0.0, 0.6, vec3( 0 ), 0.0 );
	if( SkinId > 0 )
		skin = scienceSkin( SkinId, rest, n, SkinTime, Lamp.w, CoolCol, WarmCol );
	vec3 ink = SkinId > 0 ? 1.4 * skin.colour + skin.glow : Dye75;
#else
	vec3 ink = Dye75;
#endif

	if( Look == 3 || Look == 4 )
	{
		vec3 px = fwidth( corner ), side = smoothstep( px * mix( 0.6, 2.2, Lamp.z ), px * mix( 0.6, 2.2, Lamp.z ) + px, corner );
		side = mix( vec3( 1 ), side, vec3( edges ) );
		float drawn = 1.0 - min( min( side.x, side.y ), side.z );
		float tiny = smoothstep( 0.14, 0.7, max( max( px.x, px.y ), px.z ) );
		drawn = mix( drawn, Look == 4 ? 0.10 + 0.42 * turned * turned : 0.0, tiny ); // too small to be lines: a faint skin, brighter where it turns away
		if( Look == 3 )
		{
			float scan = 0.5 + 0.5 * sin( at.y * 95.0 - 6.0 * Time ), off = fract( 0.5 * at.y - 151.0 / 1256.6370614 * Time ) - 0.5, band = exp( -40.0 * off * off );
			float light = 0.05 + 0.36 * pow( turned, 2.2 ) + 0.10 * drawn + 0.06 * band;
			light = light * ( 0.72 + 0.28 * scan ) + 0.5 * lips + 0.5 * laser;
			picture = vec4( ( ink + 0.10 ) * 1.7 * light * Lamp.y, light ) * ( Image.x > 0.0 ? there : 1.0 );
			shape = vec4( 0 );
			return;
		}
#if !SOLID_OPAQUE
		float drawing = min( max( drawn, smoothstep( 0.72, 0.9, turned ) ) + lips + laser, 1.0 );
		if( drawing < 0.04 )
			discard;
		float cover = drawing * ( inside ? 0.25 : 1.0 ) * there;
		vec3 c = ( ink + 0.06 ) * ( 0.75 + 0.75 * smoothstep( 0.72, 0.9, turned ) ) * Lamp.y + fire;
		picture = vec4( mix( c, ember, 0.85 * sunk ) * cover, cover );
		shape = vec4( smoothed * 0.5 + 0.5, away );
		return;
#endif
	}
#if SOLID_CRACK
	if( Look == 5 && inside )
	{
		vec3 c = GoldCol * mix( vec3( 0.05, 0.02, 0.01 ), vec3( 0.55, 0.42, 0.35 ), turned * turned );
		picture = vec4( mix( c, ember, 0.85 * sunk ) * there, there );
		shape = vec4( smoothed * 0.5 + 0.5, away );
		return;
	}
#endif

	if( Has.z > 0.0 && full )
		n = bumped( n );
	float metal = Surface.x, rough = Surface.y, shadow = 1.0;
	if( Has.y > 0.5 && full )
	{
		vec3 m = texture( MetalMap, st ).rgb;
		shadow = mix( 1.0, m.r, Surface.w );
		rough *= m.g;
		metal *= m.b;
	}
	float seam = 0.0, grey = dot( base.rgb, GREY );
	vec3 own = base.rgb;
#if SOLID_CRACK
	if( Look == 5 )
	{
		// Mended with gold: dark glaze, and light in the cracks that opens with the music.
		float gap = 0.07 * smoothstep( 0.0, 1.0, Crack ), limit = gap + mix( 0.022, 0.09, Lamp.w ), e = crack( rest * 4.2 + 7.0, limit );
		if( e < gap )
			discard;
		seam = 1.0 - smoothstep( gap, limit, e );
		base.rgb = vec3( grey ) * 0.03 + 0.002;
		metal = 0.0;
		rough = 0.16;
	}
	else
#endif
	if( Look == 6 )//Chrome
	{
		base.rgb = vec3( 0.93, 0.94, 0.96 ) * ( 0.72 + 0.28 * smoothstep( 0.0, 0.5, grey ) );
		metal = 1.0;
		rough = 0.05 + 0.22 * rough;
	}
	else if( Look == 7 )//Pearl: a thin film, whose colour runs with the angle.
	{
		float film = 1.3 * max( dot( n, v ), 0.0 ) + 0.25 * dot( n, vec3( 0.3, 0.6, 0.2 ) ) + 0.6 * grey + Dye.x;
		base.rgb = 0.55 + 0.45 * cos( 6.2831853 * ( film + vec3( 0.0, 0.33, 0.67 ) ) );
		metal = 1.0;
		rough = 0.14 + 0.15 * rough;
	}
	else if( Look == 9 )//Glass: what does not go through it.
	{
		base.rgb = vec3( 0.0 );
		metal = 0.0;
		rough = 0.05 + 0.25 * rough * rough;
	}
	else if( Look != 0 )
	{
		base.rgb = vec3( 0.17 );
		metal = 0.0;
		rough = 0.6;
	}
#if SOLID_SKIN
	if( SkinId > 0 && Look != 5 )
	{
		if( Look == 0 || Look == 1 )
		{
			base.rgb = skin.colour;
			metal = skin.metal;
			rough = skin.rough;
		}
		else if( Look != 9 )//In a mirror it is the colour of the metal.
			base.rgb *= 0.25 + 1.6 * skin.colour + 0.6 * skin.glow;
		// Its lines stand out a little from the surface.
		vec3 dx = dFdx( at ), dy = dFdy( at ), a = cross( dy, n ), b = cross( n, dx );
		float det = dot( dx, a );
		vec3 slope = ( a * dFdx( skin.height ) + b * dFdy( skin.height ) ) * sign( det ) / max( abs( det ), 1e-9 );
		n = normalize( n - slope * min( 0.004 * Whole, 0.32 / max( length( slope ), 0.001 ) ) );
	}
#endif
	if( Dye.y > 0.0 )
		base.rgb = mix( base.rgb, dot( base.rgb, GREY ) * 1.6 * DyeTint, Dye.y );
	rough = clamp( rough, 0.06, 1.0 );

	vec3 c;
	float cover = 1.0;
	if( Plain == 1 && Look == 0 )
		c = base.rgb * 2.0 * Lamp.y;
	else
	{
		float nv = max( dot( n, v ), 1e-3 ), nl = max( dot( n, KeyDir ), 0.0 ), from = 1.0 - nv, key = nl > 0.0 ? lit( 0, smoothed ) : 0.0;
		vec3 f0 = mix( vec3( 0.04 ), base.rgb, metal );
		vec3 fresnel = f0 + ( max( vec3( 1.0 - rough ), f0 ) - f0 ) * ( from * from * from * from * from );
		vec3 aim = reflect( -v, n ) + 0.34 * at;
		vec3 mirror = Studio * ( fresnel * studio( aim * inversesqrt( max( dot( aim, aim ), 1e-12 ) ), rough ) + f0 * gleam( n, v, KeyDir, nl, nv, rough ) * nl * key * 2.4 );
		// The dancing lamps: near, so that their light runs over the shape as they pass.
		vec3 danced = vec3( 0 ), sparkle = vec3( 0 );
		for( int i = 0; i < Orbs; ++i )
		{
			vec3 to = OrbAt[ i ] - at;
			float d2 = dot( to, to );
			vec3 l = to * inversesqrt( max( d2, 1e-8 ) );
			float ol = max( dot( n, l ), 0.0 );
			if( ol <= 0.0 )
				continue;
			vec3 light = OrbCol[ i ] * ol / ( 0.25 + d2 ) * ( i == 0 ? lit( 1, smoothed ) : 1.0 );
			danced += light;
			sparkle += light * min( gleam( n, v, l, ol, nv, max( rough, 0.12 ) ), 12.0 );
		}
		mirror += ( f0 + 0.02 ) * sparkle * 1.6;
		if( Plain >= 2 && !inside && full && Look != 9 )//A screen shows the clip, behind its glass. One of many shows its piece of it.
		{
			vec2 place = Plain == 3 ? vec2( st.x, 1.0 - st.y ) : vec2( dot( vec4( rest, 1 ), Across ), dot( vec4( rest, 1 ), Up ) );
			c = 2.2 * linear( texture( Env, clamp( place, 0.0, 1.0 ), -0.7 ).rgb ) + 0.35 * mirror;
		}
		else
		{
			vec3 flank = Gel > 0.0 ? mix( CoolCol, WarmCol, smoothstep( -0.34, 0.34, n.x ) ) : vec3( 0.0 );
			vec3 diffuse = vec3( 0.0 );
			if( metal < 0.999 && ( base.r + base.g + base.b ) > 0.0 )
			{
				diffuse = base.rgb * ( 1.0 - metal ) * ( Studio * ( nl * key * DirectTint + 0.55 * studio( n, 1.0 ) + Gel * 0.9 * flank * abs( n.x ) ) + danced );
				diffuse /= 1.0 + 0.3 * dot( diffuse, GREY ); // white paint stays paint and does not become a lamp
			}
			float pale = 0.18 + 0.82 * smoothstep( 0.0, 0.25, dot( base.rgb, GREY ) ); // black things keep a black edge
			vec3 rim = pow( turned, 3.5 ) * pale * mix( RimTint, 2.2 * flank, Gel );
			// What shines in the file shines in its own look only: plaster and chrome do not.
			float far = 7.0 * min( 0.8 * length( rest ), 0.999 );
			float lit = mix( Shine[ int( far ) ], Shine[ int( far ) + 1 ], fract( far ) );
			vec3 glow = Look == 0 ? lit * Glow * ( Has.w > 0.5 ? texture( GlowMap, st ).rgb : vec3( 1 ) ) : vec3( 0 );
#if SOLID_SKIN
			if( SkinId > 0 )
				glow = ( Look == 5 ? 0.15 : 0.5 ) * skin.glow * Lamp.y;
#endif
			c = ( ( diffuse + mirror ) * shadow + rim ) * Lamp.y + 2.0 * glow;
		}
		if( Look == 9 )
		{
			// Clear glass bends what stands behind it, and every colour a little differently. Its own colours tint the light.
			vec3 stain = mix( vec3( 1 ), 0.25 + 1.5 * own / max( max( own.r, max( own.g, own.b ) ), 0.05 ), 0.55 );
			stain = mix( stain, 0.2 + 1.2 * CoolCol, Dye.y );
			float edge = turned * turned, thick = 0.16 + 0.22 * nv;
			if( Onto != 0 )
			{
				vec3 through = vec3( 0 );
				vec2 here = gl_FragCoord.xy / Canvas, narrow = vec2( Canvas.y / Canvas.x, 1.0 );
				for( int k = 0; k < 3; ++k )
				{
					vec3 r = refract( -v, n, 1.0 / ( 1.36 + 0.055 * float( k ) ) );
					vec2 u = here + narrow * ( r.xy + v.xy - 0.10 * n.xy ) * thick * 1.5;
					u = 1.0 - abs( 1.0 - mod( u, 2.0 ) );//At the edge of the clip it comes back in, mirrored.
					through[ k ] = Level * texture( Stage, u * StageMax )[ k ];
				}
				// Dark things behind it get brighter, bright ones keep their colour.
				vec3 light = linear( through );
				c += light * stain * ( 1.0 - 0.75 * edge ) * 1.6 / ( 1.0 + 0.6 * dot( light, GREY ) ) * Lamp.y;
			}
			else
			{
				c += ( 0.055 + 0.14 * edge ) * studio( reflect( -v, n ), 0.34 ) * ( 0.4 + stain ) * Lamp.y;
				cover = clamp( 0.19 + 0.70 * edge + dot( c, GREY ), 0.0, 1.0 );
			}
			c += edge * ( 0.10 + 0.35 * Lamp.w ) * ( 0.3 + stain ) * Lamp.y;
		}
	}
	if( inside && Look != 9 )//Open, it is lit from within.
	{
		float within = max( dot( n, normalize( -at ) ), 0.0 );
		c *= 0.45;
		c += mix( vec3( 1.0, 0.36, 0.09 ), CoolCol, Dye.y ) * ( 0.5 + 1.6 * Lamp.w ) * ( 0.12 + within ) / ( 0.5 + dot( at, at ) ) * smoothstep( 0.02, 0.25, max( Crack, lip.z ) );
	}
	c += fire;
	bool thin = Look == 0 && Glass != 0;
	if( thin )
		cover = clamp( base.a + pow( turned, 3.0 ), 0.0, 1.0 );
	if( Look == 5 )
		c = mix( c, GoldCol, seam ) + fire;
	// The throat of the hole: darker and darker, with a hot rim.
	c *= 1.0 - 0.8 * smoothstep( 0.32, 0.79, sunk );
	c += sunk > 0.0 ? 0.42 * ember * ( 1.0 - smoothstep( 0.0, 0.105, abs( sunk - 0.32 ) ) ) : vec3( 0 );
	c = mix( c, ember, 0.85 * sunk );
	// Highlights far beyond white turn the edges beside them jagged when four samples are averaged: they stop a little above it.
	float most = max( max( c.r, c.g ), c.b );
	if( most > 2.0 )
		c *= ( 2.0 + 4.0 * ( 1.0 - exp( -0.25 * ( most - 2.0 ) ) ) ) / most;
	cover *= there;
	picture = thin ? vec4( c, cover ) : vec4( c * cover, cover ); // glass in a file: the samples it covers do the thinning
	shape = vec4( smoothed * 0.5 + 0.5, away );
}
