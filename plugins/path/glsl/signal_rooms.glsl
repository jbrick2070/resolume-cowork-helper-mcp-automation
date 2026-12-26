// The house from the garden side, without its roof. Every light in it is lit by the sound that has got there; the guests stand where they like and are moved by the wave.
out vec4 fragColor;
const float HIGH = 0.085;
const int GUESTS = 30;
const vec2 GUEST[ GUESTS ] = vec2[]( vec2( -0.54, -0.23 ), vec2( -0.46, -0.10 ), vec2( -0.38, -0.23 ), vec2( -0.36, -0.01 ), vec2( -0.29, -0.14 ), vec2( -0.21, -0.03 ), vec2( -0.52, 0.03 ), vec2( -0.43, -0.31 ), vec2( -0.17, -0.17 ), vec2( -0.57, -0.13 ),
	vec2( -0.63, 0.22 ), vec2( -0.52, 0.26 ), vec2( -0.40, 0.18 ), vec2( -0.20, 0.17 ), vec2( -0.07, 0.315 ), vec2( 0.06, 0.16 ), vec2( 0.10, 0.30 ), vec2( 0.20, 0.03 ), vec2( 0.45, 0.05 ), vec2( 0.62, 0.02 ),
	vec2( 0.01, -0.13 ), vec2( 0.23, -0.09 ), vec2( 0.36, -0.17 ), vec2( 0.54, -0.20 ), vec2( 0.61, -0.12 ), vec2( 0.57, 0.22 ), vec2( 0.33, 0.14 ), vec2( -0.46, -0.42 ), vec2( -0.79, -0.05 ), vec2( 0.79, 0.21 ) );

vec2 spot( vec2 p ) { return clamp( p / vec2( float( World.x ) / float( World.y ), 1.0 ) + 0.5, 0.003, 0.997 ); }
vec4 air( vec2 p ) { return textureLod( A, spot( p ), 0.0 ); }
vec4 plan( vec2 p ) { return textureLod( B, spot( p ), 0.0 ); }
vec4 exact( vec2 p ) { return texelFetch( B, inside( ivec2( spot( p ) * vec2( World ) ) ), 0 ); }
float over( float d, float up ) { return length( max( vec2( d, up ), 0.0 ) ) + min( max( d, up ), 0.0 ); }
float solid( vec3 p )
{
	vec4 h = plan( p.xy );
	float fence = max( abs( p.x ) - 0.790, abs( p.y ) - 0.415 );                       // the wall of the garden is lower
	return min( over( h.r, p.z - ( fence > 0.0 ? 0.030 : HIGH ) ), over( h.g, p.z - fract( exact( p.xy ).b ) ) );
}
float pawn( vec3 p )                                       // like the men of a board game
{
	float z = clamp( ( p.z - 0.010 ) / 0.040, 0.0, 1.0 );
	float body = length( vec3( p.xy, p.z - 0.010 - 0.040 * z ) ) - mix( 0.0165, 0.0060, sqrt( z ) );
	return min( min( body, length( p - vec3( 0, 0, 0.060 ) ) - 0.0130 ), over( length( p.xy ) - 0.0190, abs( p.z - 0.0035 ) - 0.0035 ) );
}
vec3 gel( float room )
{
	int r = int( room + 0.5 );
	return r == 1 ? vec3( 1.00, 0.13, 0.55 ) : r == 2 ? vec3( 1.00, 0.68, 0.20 ) : r == 3 ? vec3( 0.20, 0.95, 0.50 ) : r == 4 ? vec3( 1.00, 0.27, 0.10 ) : r == 5 ? vec3( 0.12, 0.66, 1.00 )
		 : r == 6 ? vec3( 0.46, 0.26, 1.00 ) : r == 7 ? vec3( 0.15, 0.95, 0.90 ) : r == 8 ? vec3( 0.80, 0.92, 0.18 ) : vec3( 0.16, 0.30, 0.60 );
}
vec3 ground( vec2 p, float room )
{
	int r = int( room + 0.5 );
	if( r == 1 || r == 8 )                                 // boards
	{
		float row = floor( p.y / 0.022 ), x = p.x / 0.17 + hash2( vec2( row, 3 ) ).x;
		vec2 h = hash2( vec2( floor( x ), row ) );
		float gap = min( abs( fract( p.y / 0.022 ) - 0.5 ), 9.0 );
		return vec3( 0.62, 0.42, 0.28 ) * ( 0.72 + 0.40 * h.x ) * ( 1.0 - 0.45 * smoothstep( 0.44, 0.50, gap ) ) * ( 1.0 - 0.45 * smoothstep( 0.49, 0.50, abs( fract( x ) - 0.5 ) ) );
	}
	if( r == 2 || r == 7 )                                 // tiles
	{
		float s = r == 2 ? 0.036 : 0.020;
		vec2 c = floor( p / s ), f = abs( fract( p / s ) - 0.5 );
		return mix( vec3( 0.86 ), mod( c.x + c.y, 2.0 ) < 0.5 ? vec3( 0.18, 0.20, 0.24 ) : vec3( 0.86 ), r == 2 ? 1.0 : 0.25 ) * ( 1.0 - 0.5 * smoothstep( 0.44, 0.49, max( f.x, f.y ) ) );
	}
	if( r == 0 )
		return vec3( 0.09, 0.19, 0.11 ) * ( 0.9 + 0.18 * flow( p * 24.0, 0.0 ) ) * ( 0.9 + 0.35 * flow( p * 170.0, 1.0 ) );
	if( r == 5 )
		return mix( vec3( 0.52 ), abs( p.y - 0.035 ) < 0.030 ? vec3( 0.75, 0.62, 0.45 ) * ( 0.8 + 0.3 * step( 0.5, fract( p.x * 14.0 + 3.0 * abs( p.y - 0.035 ) ) ) ) : vec3( 0.52 ), 1.0 );
	return r == 3 ? vec3( 0.58, 0.50, 0.42 ) * ( 0.86 + 0.20 * step( 0.5, fract( ( p.x + p.y ) * 16.0 ) ) * step( 0.5, fract( ( p.x - p.y ) * 16.0 ) ) ) : r == 4 ? vec3( 0.42 ) * ( 0.9 + 0.2 * flow( p * 40.0, 2.0 ) ) : vec3( 0.55, 0.50, 0.62 ) * ( 0.92 + 0.12 * flow( p * 160.0, 2.0 ) );
}
vec3 paint( int thing, vec3 p, vec3 n )
{
	if( thing < 2 )                                        // loudspeakers: the cones look into the room
	{
		vec2 c = vec2( p.y - ( thing == 0 ? -0.2775 : 0.0175 ), p.z );
		float big = length( c - vec2( 0, 0.028 ) ), small = length( c - vec2( 0, 0.062 ) );
		if( n.x > 0.5 )
			return mix( vec3( 0.05 ), vec3( 0.95, 0.60, 0.15 ), smoothstep( 0.0015, 0.0, abs( big - 0.020 ) - 0.001 ) + smoothstep( 0.0015, 0.0, abs( small - 0.010 ) - 0.001 ) ) + vec3( 0.5 ) * smoothstep( 0.007, 0.005, big );
		return vec3( 0.07 );
	}
	if( thing == 2 )                                       // the desk with two records
	{
		vec2 c = vec2( p.x + 0.672, abs( p.y + 0.130 ) - 0.048 );
		float l = length( c ), w = 5.0 * Time;
		vec3 top = vec3( 0.12, 0.12, 0.15 );
		if( n.z > 0.5 )
		{
			top = mix( top, vec3( 0.02 ) + 0.10 * pow( abs( cos( atan( c.y, c.x ) - 0.6 ) ), 12.0 ), smoothstep( 0.024, 0.0232, l ) );
			top = mix( top, vec3( 1.0, 0.35, 0.10 ) * ( dot( c, vec2( cos( w ), sin( w ) ) ) > 0.0 ? 1.0 : 0.6 ), smoothstep( 0.0086, 0.0078, l ) );
			top = mix( top, vec3( 0.3, 1.0, 0.9 ), step( abs( p.y + 0.130 ), 0.010 ) * step( 0.5, fract( p.x * 130.0 ) ) * step( abs( p.x + 0.672 ), 0.018 ) );
		}
		return top;
	}
	return thing == 3 ? vec3( 0.80, 0.18, 0.20 ) * ( p.y < -0.330 ? 1.15 : 0.9 ) : thing == 4 ? vec3( 0.55, 0.36, 0.22 ) : thing == 5 ? ( length( ( p.xy - vec2( -0.56, 0.330 ) ) * vec2( 1.0, 1.3 ) ) < 0.018 ? vec3( 0.15 ) : vec3( 0.90, 0.88, 0.84 ) ) : thing == 6 ? vec3( 0.82, 0.30, 0.22 )
		 : thing == 7 ? vec3( 0.66, 0.42, 0.24 ) : thing == 8 ? ( n.z > 0.5 && abs( p.x - 0.35 ) < 0.075 && abs( p.x - 0.35 ) > 0.045 && abs( p.y - 0.24 ) < 0.040 ? vec3( 0.05, 0.07, 0.10 ) : vec3( 0.95, 0.75, 0.12 ) ) : thing == 9 ? ( p.y < -0.310 ? vec3( 0.95 ) : vec3( 0.25, 0.42, 0.85 ) ) : thing == 10 ? vec3( 0.50, 0.32, 0.20 )
		 : thing == 11 ? ( n.z > 0.5 && over( abs( p.x - 0.37 ) - 0.058, abs( p.y + 0.3175 ) - 0.020 ) < 0.0 ? vec3( 0.25, 0.75, 0.95 ) : vec3( 0.95 ) ) : thing == 12 ? ( n.x < -0.5 || n.z > 0.5 ? 0.35 + 0.65 * cos( vec3( 0.0, 2.1, 4.2 ) + 6.3 * hash2( vec2( floor( p.y * 170.0 ), 5 ) ).x ) : vec3( 0.4, 0.25, 0.15 ) ) : thing == 13 ? vec3( 0.62, 0.42, 0.25 )
		 : vec3( 0.14, 0.40, 0.16 ) * ( 0.7 + 0.7 * hash2( floor( p.xy * 260.0 ) ).x );
}

void main()
{
	vec2 q = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float swing = 0.16 * sin( 0.071 * Time );
	vec3 eye = vec3( 1.05 * sin( swing ), -0.86 * cos( swing ), 1.20 + 0.05 * sin( 0.093 * Time ) );
	vec3 fw = normalize( vec3( 0.0, -0.020, 0.0 ) - eye ), side = normalize( cross( fw, vec3( 0, 0, 1 ) ) ), up = cross( side, fw );
	vec3 rd = normalize( 1.56 * fw + q.x * side + q.y * up );
	float t = ( HIGH + 0.001 - eye.z ) / rd.z, floor_ = -eye.z / rd.z;
	float hit = -1.0;
	for( int i = 0; i < 48 && t < floor_; ++i )
	{
		float d = solid( eye + rd * t );
		if( d < 0.0006 ) { hit = t; break; }
		t += max( d * 0.95, 0.0008 );
	}
	float end = hit > 0.0 ? hit : floor_;
	// The guests: only those that lie near the ray are looked at closely
	int who = -1;
	vec3 from = vec3( 0 );
	for( int i = 0; i < GUESTS; ++i )
	{
		vec3 c = vec3( GUEST[ i ], 0.045 ) - eye;
		float along = dot( c, rd );
		if( dot( c, c ) - along * along > 0.0036 || along - 0.07 > end )
			continue;
		const float e = 0.012;
		vec4 here = air( GUEST[ i ] );
		vec2 pull = vec2( air( GUEST[ i ] + vec2( e, 0 ) ).r - air( GUEST[ i ] - vec2( e, 0 ) ).r, air( GUEST[ i ] + vec2( 0, e ) ).r - air( GUEST[ i ] - vec2( 0, e ) ).r );
		vec3 foot = vec3( GUEST[ i ] - 0.030 * clamp( pull, -1.0, 1.0 ), 0.045 * clamp( here.r, 0.0, 1.0 ) );
		float s = along - 0.07;
		for( int k = 0; k < 22 && s < min( along + 0.07, end ); ++k )
		{
			float d = pawn( eye + rd * s - foot );
			if( d < 0.0005 ) { end = s; who = i; from = foot; break; }
			s += d;
		}
	}
	vec3 p = eye + rd * end, col;
	vec4 here = exact( p.xy ), wave = air( p.xy );
	float glow = 1.0 - exp( -2.6 * sqrt( wave.b ) );
	vec3 lamp = gel( here.a );
	if( who >= 0 )
	{
		const vec2 e = vec2( 0.0006, -0.0006 );
		vec3 h = p - from, n = normalize( e.xyy * pawn( h + e.xyy ) + e.yyx * pawn( h + e.yyx ) + e.yxy * pawn( h + e.yxy ) + e.xxx * pawn( h + e.xxx ) );
		vec4 home = exact( GUEST[ who ] );
		vec3 coat = 0.55 + 0.45 * cos( vec3( 0.0, 2.1, 4.2 ) + TAU * ( float( who ) * 0.381966 ) );
		glow = 1.0 - exp( -1.7 * sqrt( air( GUEST[ who ] ).b ) );
		lamp = gel( home.a );
		col = coat * ( vec3( 0.30, 0.30, 0.36 ) * ( 0.6 + 0.4 * n.z ) + mix( lamp, vec3( 1.0 ), 0.55 ) * ( 0.15 + 1.5 * glow ) * max( dot( n, normalize( vec3( -0.4, -0.35, 0.85 ) ) ), 0.0 ) );
		col += vec3( 0.8 ) * pow( max( dot( reflect( rd, n ), normalize( vec3( -0.4, -0.35, 0.85 ) ) ), 0.0 ), 30.0 ) * ( 0.25 + glow );
	}
	else if( hit > 0.0 )
	{
		const vec2 e = vec2( 0.0012, 0.0 );
		vec3 n = normalize( vec3( solid( p + e.xyy ) - solid( p - e.xyy ), solid( p + e.yxy ) - solid( p - e.yxy ), solid( p + e.yyx ) - solid( p - e.yyx ) ) );
		vec4 h = plan( p.xy );
		vec3 before = p + 0.014 * vec3( n.xy, 0.0 );       // the air in front of this face lights it
		glow = 1.0 - exp( -2.6 * sqrt( air( before.xy ).b ) );
		lamp = gel( exact( before.xy ).a );
		bool wall = h.r < h.g;
		vec3 coat = wall ? vec3( 0.93, 0.88, 0.80 ) : paint( int( exact( p.xy - 0.004 * n.xy ).b ), p, n );
		col = coat * ( vec3( 0.20, 0.21, 0.27 ) * ( 0.55 + 0.45 * n.z ) + mix( lamp, vec3( 1.0 ), wall ? 0.05 : 0.45 ) * ( 0.05 + 1.25 * glow ) * ( n.z > 0.5 ? ( wall ? 0.10 : 0.75 ) : 0.80 - 4.0 * p.z ) );
		if( wall && n.z > 0.5 )
			col = coat * ( abs( p.x ) > 0.735 || abs( p.y ) > 0.375 ? 0.35 : 0.78 );
		if( wall && n.y < -0.5 && p.y < -0.36 && p.y > -0.40 )                             // windows to the garden
		{
			vec2 w = vec2( abs( fract( p.x / 0.09 + 0.5 ) - 0.5 ) * 0.09, abs( p.z - 0.048 ) );
			vec2 in_ = p.xy + vec2( 0.0, 0.035 );
			vec4 room = exact( vec2( ( floor( p.x / 0.09 + 0.5 ) ) * 0.09, -0.335 ) );
			float pane = smoothstep( 0.0008, -0.0008, max( w.x - 0.026, w.y - 0.019 ) ) * smoothstep( 0.0006, 0.0014, min( w.x, w.y ) );
			col = mix( col, mix( gel( room.a ), vec3( 1.0 ), 0.25 ) * ( 0.10 + 1.5 * ( 1.0 - exp( -2.6 * sqrt( air( in_ ).b ) ) ) ), pane );
		}
	}
	else
	{
		const float e = 0.004;
		vec2 slope = vec2( air( p.xy + vec2( e, 0 ) ).r - air( p.xy - vec2( e, 0 ) ).r, air( p.xy + vec2( 0, e ) ).r - air( p.xy - vec2( 0, e ) ).r );
		vec3 n = normalize( vec3( -2.6 * slope, 1.0 ) );
		vec3 sun = normalize( vec3( -0.55, 0.45, 0.70 ) );
		float shade = 1.0, h = plan( p.xy ).r, f = plan( p.xy ).g;
		shade *= ( 0.45 + 0.55 * smoothstep( 0.0, 0.035, h ) ) * ( 0.55 + 0.45 * smoothstep( 0.0, 0.020, f ) );
		for( int i = 0; i < GUESTS; ++i )
		{
			vec2 d = p.xy - GUEST[ i ];
			shade *= 1.0 - 0.55 * exp( -dot( d, d ) * 2600.0 );
		}
		vec3 stuff = ground( p.xy, here.a );
		// The light goes with the wave: bright on its crest, dark in its trough
		float lit = max( 0.10, 0.66 + 0.50 * clamp( wave.r / ( 0.04 + 0.55 * sqrt( wave.b ) ), -1.3, 2.4 ) + 1.5 * ( dot( n, sun ) - sun.z ) );
		vec3 light = mix( lamp, vec3( 1.0 ), 0.10 ) * ( 0.20 + 1.85 * glow ) * lit;
		col = stuff * shade * ( ( here.a > 0.5 ? vec3( 0.10, 0.11, 0.17 ) : vec3( 0.55, 0.75, 1.15 ) ) + light );
		float crest = clamp( wave.r - 0.12, 0.0, 1.5 );
		col += ( lamp * 0.55 + 0.22 ) * crest * crest * ( 0.4 + 0.6 * shade ) + vec3( 1.0 ) * pow( max( dot( reflect( rd, n ), sun ), 0.0 ), 24.0 ) * smoothstep( 0.02, 0.3, length( slope ) ) * 0.45 * ( here.a > 0.5 ? 1.0 : 0.3 );
	}
	col = 1.0 - exp( -1.75 * col );
	col *= 1.0 - 0.32 * dot( q, q );
	fragColor = vec4( col, 1.0 );
}
