#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
uniform sampler2D State;

const float TAU = 6.2831853;
const vec2 HUB = vec2( -0.405, -0.06 );
const float DISC = 0.800;//The disc's radius; the picture's height is 1.
const vec2 LENS = vec2( 0.295, 0.0 );
const float GLASS = 0.360;
const vec3 NEON = vec3( 1.0, 0.27, 0.055 );

int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heardRows( int age, float row ) { return texture( Sound, vec2( ( float( ( head() - age + 128 ) % 64 ) + 0.5 ) / 64.0, ( row + 0.5 ) / 32.0 ) ).r; }
float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float noise( vec2 p )
{
	ivec2 i = ivec2( floor( p ) );
	vec2 f = p - floor( p );
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( mix( hash2( i ), hash2( i + ivec2( 1, 0 ) ), f.x ), mix( hash2( i + ivec2( 0, 1 ) ), hash2( i + ivec2( 1, 1 ) ), f.x ), f.y );
}
float wander( float t, uint seed )
{
	float i = floor( t ), f = t - i;
	f = f * f * ( 3.0 - 2.0 * f );
	return mix( hash( uint( i ) + seed * 7919U ), hash( uint( i ) + 1U + seed * 7919U ), f );
}
float blob( vec2 p, vec2 at, vec2 size ) { vec2 d = ( p - at ) / size; return exp( -dot( d, d ) ); }
float in_( vec2 p, vec2 at, vec2 size, float soft ) { return 1.0 - smoothstep( 1.0 - soft, 1.0 + soft, length( ( p - at ) / size ) ); }

// The announcer: a head of light and shade, made for thirty-two lines. x and y run from -1 to 1.
float announcer( vec2 p, float mouth )
{
	if( ivec2( 1 ).x > 8 )
	{
		vec3 seen = vec4( 0.0 ).rgb;
		return 1.3 * dot( seen * seen, vec3( 0.3, 0.6, 0.1 ) );
	}
	float turn = 0.9 * ( wander( Time / 3.7, 31U ) - 0.5 ), nod = 0.22 * ( wander( Time / 2.9, 32U ) - 0.5 );
	float blink = smoothstep( 0.93, 0.97, wander( Time * 1.9, 33U ) );
	p.x *= 0.80;
	p -= vec2( 0.10 * turn, 0.10 + 0.4 * nod );
	vec2 f = p - vec2( 0.26 * turn, 0.3 * nod );//Features lie nearer than the head and move further.
	float head_ = in_( p, vec2( 0.0, 0.06 ), vec2( 0.47, 0.66 ), 0.10 );
	float neck = in_( p, vec2( 0.0, -0.72 ), vec2( 0.23, 0.34 ), 0.15 );
	float coat = in_( p, vec2( 0.0, -1.32 ), vec2( 0.90, 0.62 ), 0.08 );
	float v = 0.10 + 0.05 * p.y;
	v = mix( v, 0.20 + 0.50 * in_( p, vec2( 0.0, -0.98 ), vec2( 0.15, 0.32 ), 0.2 ), coat );
	v = mix( v, 0.42, neck );
	v = mix( v, 0.86 - 0.42 * smoothstep( 0.05, 0.50, abs( p.x + 0.16 + 0.2 * turn ) ), head_ );
	float hair = head_ * smoothstep( 0.38, 0.45, p.y + 0.35 * p.x * p.x + 0.08 * p.x );
	v = mix( v, 0.09 + 0.22 * blob( p, vec2( -0.15, 0.62 ), vec2( 0.16, 0.05 ) ), hair );
	for( float s = -1.0; s < 2.0; s += 2.0 )
	{
		v -= head_ * 0.50 * blob( f, vec2( s * 0.185, 0.17 ), vec2( 0.125, 0.085 ) );
		v += 0.42 * ( 1.0 - blink ) * blob( f, vec2( s * 0.185 + 0.05 * turn, 0.145 ), vec2( 0.060, 0.030 ) );
		v -= head_ * 0.42 * blob( f, vec2( s * 0.19, 0.275 + 0.03 * mouth ), vec2( 0.120, 0.026 ) );
	}
	v += head_ * 0.22 * blob( f, vec2( -0.015, 0.00 ), vec2( 0.040, 0.16 ) );
	v -= head_ * 0.30 * blob( f, vec2( 0.045, -0.105 ), vec2( 0.09, 0.035 ) );
	v -= head_ * 0.70 * blob( f, vec2( 0.0, -0.30 - 0.04 * mouth ), vec2( 0.155, 0.042 + 0.12 * mouth ) );
	return clamp( v, 0.02, 1.2 );
}
// What the sender sends. u counts lines (0 to 32), and its fraction is the place along the line.
float sent( float u, float share, float mouth )
{
	u = mod( u, 32.0 );
	float line = floor( u ), along = u - line;
	float picture = announcer( vec2( ( line + 0.5 ) / 16.0 - 1.0, along * 2.0 - 1.0 ), mouth );
	float ages = along * 58.0;
	int k = int( ages );
	float row = min( line, 31.0 );
	float s = mix( heardRows( k, row ), heardRows( k + 1, row ), ages - float( k ) );
	return mix( picture, 0.055 + 1.25 * pow( max( s, 0.0 ), 0.62 ) + 0.12 * picture, share );
}
// Metal that is round about an axis: a bright band where the turned surface mirrors the window, and its opposite.
float turned( vec2 e, float fine )
{
	float a = atan( e.y, e.x );
	return 0.22 + 0.62 * pow( 0.5 + 0.5 * cos( 2.0 * ( a - 0.95 ) ), 5.0 ) + 0.22 * pow( 0.5 + 0.5 * cos( 2.0 * ( a + 0.72 ) ), 9.0 ) + fine;
}

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float fit = max( 1.0, 1.50 / ( Size.x / Size.y ) );//An upright screen sees the machine from further back.
	p *= fit;
	float pixel = fit / Size.y;
	float hunt = 1.6 * sin( Time * 0.31 ) * sin( Time * 0.13 );
	vec4 a = vec4( hunt, 0.0, Bass, 0.0 ), c = vec4( Mids, Highs, smoothstep( 0.03, 0.2, 0.5 * Bass + 0.3 * Mids + 0.2 * Highs ), 0.6 );
	float hand = 0.0, warm = 0.4;
	if( textureSize( State, 0 ).x >= 8 && textureSize( State, 0 ).y >= 2 )
	{
		vec4 b = texelFetch( State, ivec2( 1, 0 ), 0 );
		a = texelFetch( State, ivec2( 0, 0 ), 0 );
		c = texelFetch( State, ivec2( 2, 0 ), 0 );
		hand = b.z; warm = b.y;
	}
	float slip = a.x, rate = a.y;
	float tooth = TAU / 32.0;
	float rot = -slip * tooth;//One line out of step is one hole's distance: the disc and the picture tell the same story.

	// ---- walnut behind everything
	float grain = noise( vec2( p.x * 3.0 + 0.8 * noise( p * vec2( 1.5, 7.0 ) ), p.y * 46.0 ) ) * 0.6 + noise( vec2( p.x * 9.0, p.y * 170.0 ) ) * 0.4;
	vec3 wood = mix( vec3( 0.050, 0.021, 0.010 ), vec3( 0.135, 0.062, 0.027 ), grain );
	wood *= 0.16 + 0.42 * smoothstep( 0.9, -0.7, length( p - vec2( -0.5, 0.65 ) ) - 0.4 );
	vec3 col = wood;

	// ---- the disc
	vec2 e = p - HUB;
	float r = length( e ), ang = atan( e.y, e.x );
	float lampThere = exp( -dot( p - LENS, p - LENS ) / 0.13 );//The lamp stands behind the lens.
	float cover = clamp( 0.5 + ( DISC - r ) / pixel, 0.0, 1.0 );
	col *= 1.0 - 0.72 * exp( -max( r - DISC, 0.0 ) * 26.0 );//The disc's shadow on the wood.
	{
		float rings = noise( vec2( r * 420.0, 3.0 ) ) * 0.05 + noise( vec2( r * 130.0, 9.0 ) ) * 0.04;
		vec3 m = vec3( 0.046, 0.049, 0.057 ) * ( turned( e, rings - 0.04 ) + 0.10 );
		//The holes, one for each line, each a little nearer to the hub than the last.
		float n = floor( ( ang - rot ) / tooth + 0.5 );
		float k = mod( n, 32.0 );
		float hr = mix( 0.748, 0.530, k / 31.0 );
		vec2 h = e - hr * vec2( cos( n * tooth + rot ), sin( n * tooth + rot ) );
		float d = length( h ) - 0.0092;
		float hole = clamp( 0.5 - d / pixel, 0.0, 1.0 );
		float rim = exp( -abs( d ) * 420.0 );
		vec3 through = NEON * ( 0.22 + 2.4 * lampThere ) * c.w + vec3( 0.012, 0.006, 0.004 );
		//Every fourth hole is numbered by a punched dot nearer the edge.
		float mark = length( e - 0.774 * vec2( cos( floor( n / 4.0 + 0.5 ) * 4.0 * tooth + rot ), sin( floor( n / 4.0 + 0.5 ) * 4.0 * tooth + rot ) ) ) - 0.0045;
		m *= 1.0 - 0.6 * clamp( 0.5 - mark / pixel, 0.0, 1.0 );
		m += vec3( 0.08, 0.075, 0.07 ) * rim * ( 0.4 + 0.6 * step( 0.0, h.y ) );
		m += NEON * 0.030 * lampThere * c.w;
		//Six long windows, cut to make it light.
		float six = TAU / 6.0, w = abs( ang - rot - six * floor( ( ang - rot ) / six + 0.5 ) ) * r;
		float win = max( abs( r - 0.402 ) - 0.082, 0.070 * smoothstep( 0.2, 0.6, r ) + 0.034 - ( six * 0.5 * r - w ) );
		float cut = clamp( 0.5 - win / pixel, 0.0, 1.0 );
		m = mix( m + vec3( 0.10 ) * exp( -abs( win ) * 260.0 ), wood * 0.22, cut );
		m = mix( m, through, hole );
		m *= 0.75 + 0.25 * smoothstep( 0.0, 0.010, DISC - r );
		col = mix( col, m, cover );
	}
	// ---- the toothed wheel on its axle, in brass, between two pole pieces
	vec3 brass = vec3( 0.36, 0.205, 0.062 );
	{
		float t = abs( fract( ( ang - rot ) / tooth ) - 0.5 );
		float edge = 0.238 + 0.017 * smoothstep( 0.17, 0.30, t );
		float d = r - edge;
		col *= 1.0 - 0.55 * exp( -max( d, 0.0 ) * 55.0 );
		float in2 = clamp( 0.5 - d / pixel, 0.0, 1.0 );
		vec3 m = brass * ( turned( e, 0.05 * noise( vec2( r * 500.0, 1.0 ) ) ) * ( 0.80 + 0.2 * smoothstep( 0.0, 0.006, -d ) ) );
		m *= 1.0 - 0.5 * exp( -abs( r - 0.200 ) * 300.0 ) - 0.5 * exp( -abs( r - 0.082 ) * 300.0 );
		float five = TAU / 5.0, q = ang - rot - five * floor( ( ang - rot ) / five + 0.5 );
		float bore = length( vec2( r * cos( q ) - 0.140, r * sin( q ) ) ) - 0.033;
		m = mix( m, vec3( 0.018, 0.012, 0.010 ), clamp( 0.5 - bore / pixel, 0.0, 1.0 ) );
		m += brass * 0.6 * exp( -abs( bore ) * 420.0 ) * step( 0.0, bore );
		float axle = r - 0.034;
		m = mix( m, vec3( 0.24, 0.25, 0.28 ) * turned( e, 0.0 ), clamp( 0.5 - axle / pixel, 0.0, 1.0 ) );
		float slot = max( abs( dot( e, vec2( -sin( rot ), cos( rot ) ) ) ) - 0.0045, r - 0.027 );
		m = mix( m, vec3( 0.02 ), clamp( 0.5 - slot / pixel, 0.0, 1.0 ) );
		col = mix( col, m, in2 );
		for( float s = -1.0; s < 2.0; s += 2.0 )//The coils that hold the wheel to the sender's pulses.
		{
			vec2 g = vec2( e.x, s * e.y - 0.355 );
			float core = max( abs( g.x ) - 0.030, max( abs( g.y ) - 0.095, 0.262 - r ) );
			float coil = max( abs( g.x ) - 0.062, abs( g.y - 0.012 ) - 0.052 ) - 0.006;
			col *= 1.0 - 0.6 * exp( -max( min( core, coil ), 0.0 ) * 60.0 );
			col = mix( col, vec3( 0.070, 0.074, 0.085 ) * ( 0.5 + 0.7 * smoothstep( 0.03, -0.02, g.x ) ), clamp( 0.5 - core / pixel, 0.0, 1.0 ) );
			float wire = 0.55 + 0.45 * sin( g.y * 900.0 );
			vec3 silk = mix( vec3( 0.014, 0.036, 0.024 ), vec3( 0.032, 0.078, 0.052 ), wire ) * ( 1.25 - 180.0 * g.x * g.x );
			col = mix( col, silk, clamp( 0.5 - coil / pixel, 0.0, 1.0 ) );
		}
	}
	// ---- the lens in its ring, and in it the picture
	vec2 q = p - LENS;
	float l = length( q );
	float ring = l - ( GLASS + 0.052 );
	col *= 1.0 - 0.80 * exp( -max( ring, 0.0 ) * 24.0 ) * smoothstep( 0.35, -0.3, ( q.y - 0.4 * q.x ) );
	col *= 1.0 - 0.45 * exp( -max( ring, 0.0 ) * 60.0 );
	{
		float s = ( l - GLASS ) / 0.052;//0 at the glass, 1 at the outer edge
		vec2 n = q / max( l, 1.0e-4 );
		float bulge = cos( 3.1415927 * clamp( s, 0.0, 1.0 ) );//Leans inwards at the glass and outwards at the edge.
		vec3 nrm = normalize( vec3( -n * bulge, 0.65 ) );
		vec3 to = normalize( vec3( -0.50, 0.72, 0.62 ) );
		float shine = pow( max( dot( nrm, normalize( to + vec3( 0.0, 0.0, 1.0 ) ) ), 0.0 ), 34.0 );
		vec3 m = brass * ( 0.13 + 0.62 * max( dot( nrm, to ), 0.0 ) ) + vec3( 1.0, 0.86, 0.60 ) * shine * 0.75;
		float knurl = smoothstep( 0.66, 0.74, s );
		m *= 1.0 - knurl * 0.42 * ( 0.5 + 0.5 * sin( atan( q.y, q.x ) * 200.0 ) );
		m *= 1.0 - 0.6 * exp( -abs( s - 0.70 ) * 60.0 );
		m += NEON * 0.26 * c.w * smoothstep( 0.42, 0.0, s ) * ( 0.6 + 0.4 * bulge );
		float three = TAU / 6.0, sa = atan( q.y, q.x ) - three * 0.5, sc = sa - three * floor( sa / three + 0.5 );
		vec2 sp = vec2( l * cos( sc ) - ( GLASS + 0.0235 ), l * sin( sc ) );
		float screw = length( sp ) - 0.0080;
		vec3 sm = vec3( 0.55, 0.40, 0.19 ) * ( 0.5 + 40.0 * dot( sp, vec2( 0.3, 0.7 ) ) );
		sm *= 1.0 - 0.85 * step( abs( dot( sp, vec2( 0.8, 0.6 ) ) ), 0.0014 );
		m = mix( m * ( 1.0 - 0.7 * exp( -abs( screw ) * 500.0 ) ), sm, clamp( 0.5 - screw / pixel, 0.0, 1.0 ) );
		col = mix( col, m, clamp( 0.5 - ring / pixel, 0.0, 1.0 ) );
	}
	float glass = clamp( 0.5 - ( l - GLASS ) / pixel, 0.0, 1.0 );
	if( glass > 0.0 )
	{
		vec2 g = q / GLASS;
		float g2 = dot( g, g );
		g *= 1.0 + 0.10 * g2 + 0.05 * g2 * g2;//The lens is thick.
		//The lines are arcs about the hub, and the picture is a little wider at its outer end, as every picture off a disc is.
		const float FAR = 3.3;
		vec2 v = g + vec2( FAR, 0.0 );
		float rad = length( v ), turn = atan( v.y, v.x );
		float x = ( rad - ( FAR - 0.70 ) ) / 1.40 * 32.0, along = turn / 0.480 + 0.5;
		vec3 pic = vec3( 0.0030, 0.0016, 0.0013 );
		float gate = smoothstep( 0.0, 0.012, along ) * smoothstep( 1.0, 0.988, along ) * smoothstep( -0.05, 0.05, x ) * smoothstep( 32.05, 31.95, x );
		if( gate > 0.0 )
		{
			float line = clamp( floor( x ), 0.0, 31.0 ), across = x - line - 0.5;
			//Out of step. The picture is one long thread of thirty-two lines, wound off at the wrong moment; and since the disc slips
			//while it is being wound, the later lines are more wrong than the first.
			float u = line + along + slip - rate * 0.08 * ( 1.0 - ( line + along ) / 32.0 );
			float value = 0.0;
			for( int k = 0; k < 4; ++k ) value += ( k == 0 ? 0.42 : k == 1 ? 0.28 : k == 2 ? 0.18 : 0.12 ) * sent( u - 0.016 * float( k ), c.z, c.x );//The lamp is slow.
			float lineWide = pixel * 32.0 / ( 1.40 * GLASS );
			float body = 1.0 - smoothstep( 0.26 - lineWide * 0.5, 0.54 + lineWide * 0.5, abs( across ) );
			float uneven = 0.80 + 0.40 * hash( uint( line ) + 71U );//No two holes were drilled alike.
			value = pow( max( value, 0.0 ), 1.75 ) * mix( 0.22, 1.0, body ) * uneven;
			pic += mix( NEON, vec3( 1.0, 0.46, 0.16 ), smoothstep( 0.5, 1.3, value ) ) * value * 1.9 * gate;
		}
		//The glow in the glass, and what the glass mirrors: a tall window and the brass round it.
		float mean = mix( 0.34, 0.10 + 0.5 * a.w, c.z );
		pic += NEON * ( 0.006 + 0.035 * mean ) * exp( -1.3 * g2 );
		pic *= 1.0 - 0.45 * smoothstep( 0.75, 1.0, g2 );
		vec2 wq = ( q / GLASS - vec2( -0.48, 0.52 ) ) * mat2( 0.92, 0.39, -0.39, 0.92 );
		float pane = smoothstep( 0.17, 0.12, abs( wq.x ) ) * smoothstep( 0.25, 0.20, abs( wq.y ) ) * ( 1.0 - 0.7 * smoothstep( 0.022, 0.010, abs( wq.x ) ) ) * ( 1.0 - 0.7 * smoothstep( 0.022, 0.010, abs( wq.y + 0.03 ) ) );
		pic += vec3( 0.014, 0.019, 0.026 ) * pane * ( 1.0 - g2 * 0.4 );
		pic += vec3( 0.05, 0.030, 0.012 ) * smoothstep( 0.86, 1.0, l / GLASS ) * ( 0.4 + 0.6 * max( dot( q / max( l, 1.0e-4 ), vec2( 0.55, -0.83 ) ), 0.0 ) );
		col = mix( col, pic, glass );
	}
	col += ( col * mix( 1.1, 4.5, smoothstep( 0.052, 0.075, l - GLASS ) ) + 0.006 ) * NEON * c.w * ( 1.0 - glass ) * exp( -max( l - GLASS, 0.0 ) * 7.0 );//Orange light on everything near.
	// ---- the knob that brings the picture back into its frame
	{
		vec2 kq = p - vec2( 0.790, -0.375 );
		float kl = length( kq ), kd = kl - 0.066, ka = atan( kq.y, kq.x ) + 0.9 * hand + 0.30 * slip;
		col *= 1.0 - 0.7 * exp( -max( kd, 0.0 ) * 45.0 );
		float flute = 0.5 + 0.5 * cos( ka * 18.0 );
		vec3 m = vec3( 0.030, 0.016, 0.012 ) * ( 0.8 + 1.4 * smoothstep( -0.05, 0.05, kq.y - 0.4 * kq.x ) ) * mix( 0.55 + 0.6 * flute, 1.0, smoothstep( 0.056, 0.050, kl ) );
		m += vec3( 0.20, 0.17, 0.15 ) * exp( -dot( kq - vec2( -0.018, 0.022 ), kq - vec2( -0.018, 0.022 ) ) * 3800.0 );
		float point = max( abs( kl * sin( ka - 1.5707963 ) ) - 0.0030, abs( kl * cos( ka - 1.5707963 ) - 0.036 ) - 0.014 );
		m = mix( m, vec3( 0.40, 0.34, 0.24 ), clamp( 0.5 - point / pixel, 0.0, 1.0 ) );
		col = mix( col, m, clamp( 0.5 - kd / pixel, 0.0, 1.0 ) );
	}
	vec2 s = uv - 0.5;
	col *= 1.0 - 0.75 * dot( s, s );
	col *= 1.9;
	float most = max( col.r, max( col.g, col.b ) ), held = 1.0 - exp( -most );
	col *= held / max( most, 1.0e-5 );
	col = pow( clamp( col, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) );
	color = vec4( col + ( hash2( ivec2( gl_FragCoord.xy ) ) - 0.5 ) / 255.0, 1.0 );
}
