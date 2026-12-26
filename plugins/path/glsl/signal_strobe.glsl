// The rim of a turntable in the light of its strobe lamp. The lamp flashes 101 times a second, far too fast to see, and the dots
// are spaced so that at exactly 33 1/3 turns a minute the next dot has taken the place of the last: the big ones stand still,
// though the platter is turning. The other rows have 171, 176 and 188 dots instead of 182 and stand still at other speeds.
// Bass speeds the motor up, and you see it the way a DJ does: the row that stood still starts to walk.
uniform sampler2D Sound;
uniform float SoundNow, Bass, Mids, Highs, Time, Travel;
out vec4 fragColor;
const float RIM = 0.150, DECK = -0.185, LAP = 1.8;         // height of the rim, the deck below it, seconds a turn
const float COUNT[ 4 ] = float[]( 171.0, 176.0, 182.0, 188.0 ), BIG[ 4 ] = float[]( 0.0088, 0.0112, 0.0150, 0.0112 ), ROW[ 4 ] = float[]( -0.026, -0.057, -0.094, -0.130 );
const vec3 LAMP = vec3( 0.405, -1.105, -0.075 ), RED = vec3( 1.0, 0.30, 0.10 );
float ahead;                                               // how far the motor is ahead of the crystal, in seconds

vec3 room( vec3 d )                                        // what the metal mirrors: a dark club, one long window of light, a violet sign
{
	float up = d.z;
	vec3 c = mix( vec3( 0.020, 0.022, 0.036 ), vec3( 0.060, 0.070, 0.110 ), smoothstep( -0.2, 0.9, up ) );
	c += vec3( 0.75, 0.86, 1.00 ) * smoothstep( 0.10, 0.0, abs( up - 0.52 ) - 0.10 ) * smoothstep( 0.25, 0.0, abs( atan( d.x, -d.y ) + 0.55 ) - 0.55 );
	c += vec3( 0.52, 0.16, 0.95 ) * 0.9 * smoothstep( 0.10, 0.0, abs( up - 0.20 ) - 0.03 ) * smoothstep( 0.2, 0.0, abs( atan( d.x, -d.y ) - 1.0 ) - 0.35 );
	return c;
}
vec3 rim( vec3 p, vec3 rd )
{
	float a = atan( p.y, p.x ), s = a / TAU;
	vec3 out_ = vec3( p.xy, 0.0 ), along = vec3( -p.y, p.x, 0.0 );
	vec3 toLamp = LAMP - p;
	float far2 = dot( toLamp, toLamp );
	toLamp /= sqrt( far2 );
	float glow = 0.050 / ( 0.012 + far2 );
	// The metal between the dots is turned on a lathe: fine lines round and round
	float line = hash2( vec2( floor( p.z * 1500.0 ), 3.0 ) ).x;
	vec3 n = normalize( out_ + vec3( 0, 0, 0.10 * ( line - 0.5 ) ) );
	vec3 col = room( reflect( rd, n ) ) * 0.42 + vec3( 0.030, 0.032, 0.040 );
	col += RED * glow * ( 0.10 + 0.55 * max( dot( n, toLamp ), 0.0 ) );
	float groove = smoothstep( 0.0020, 0.0, abs( p.z + 0.008 ) ) + smoothstep( 0.0020, 0.0, abs( p.z + 0.146 ) );
	col *= 1.0 - 0.7 * min( groove, 1.0 );
	for( int r = 0; r < 4; ++r )
	{
		float up = p.z - ROW[ r ];
		if( abs( up ) > BIG[ r ] * 1.25 )
			continue;
		float walk = ( COUNT[ r ] - 182.0 ) / LAP * Time + COUNT[ r ] / LAP * ahead;
		float x = s * COUNT[ r ] - walk, wide = TAU / COUNT[ r ], soft = fwidth( s * COUNT[ r ] );
		soft = soft > 0.9 * COUNT[ r ] * 0.5 ? 0.02 : soft;    // where the angle starts again
		float id = mod( floor( x ), COUNT[ r ] );
		vec2 q = vec2( ( fract( x ) - 0.5 ) * wide + 0.0006 * ( hash2( vec2( id, float( r ) ) ).x - 0.5 ), up ) / BIG[ r ];
		float d = length( q ), here = smoothstep( 1.0 + 0.10 + 2.0 * soft, 1.0 - 0.10 - 2.0 * soft, d );
		here = mix( here, 0.62, smoothstep( 0.35, 0.9, soft ) );   // too small to tell apart
		// A polished dome. The lamp shows it sharp; what the room shows is smeared by the turning
		vec3 dome = normalize( out_ + 0.95 * ( q.x * along + q.y * vec3( 0, 0, 1 ) ) * min( d, 1.0 ) );
		vec3 back = reflect( rd, dome );
		vec3 lit = RED * glow * ( 0.20 + 1.25 * max( dot( dome, toLamp ), 0.0 ) );
		lit += vec3( 1.0, 0.66, 0.42 ) * glow * ( 2.6 * pow( max( dot( back, toLamp ), 0.0 ), 26.0 ) );
		lit += room( back ) * 1.05 + vec3( 0.10, 0.10, 0.12 );
		col = mix( col * mix( 1.0, 0.30, smoothstep( 1.55, 1.0, d ) ), lit, here );
	}
	return col * ( 0.55 + 0.45 * smoothstep( DECK, -0.06, p.z ) );
}
vec3 top( vec2 p, vec3 eye )                               // the record, seen from above
{
	float l = length( p ), a = atan( p.y, p.x );
	vec3 rd = normalize( vec3( p, 0.0 ) - eye );
	float turn = TAU / LAP * ( Time + ahead );
	if( l > 0.945 )                                        // the edge of the platter
	{
		vec3 n = normalize( vec3( 0.12 * p * sin( 900.0 * l ), 1.0 ) );
		return ( room( reflect( rd, n ) ) * 0.8 + 0.05 ) * ( 1.0 - 0.8 * smoothstep( 0.006, 0.0, abs( l - 0.950 ) ) );
	}
	if( l < 0.330 )                                        // the label turns with the music
	{
		vec2 q = rot( -turn ) * p;
		vec3 c = vec3( 0.98, 0.74, 0.16 );
		float b = atan( q.y, q.x );
		c = mix( c, vec3( 0.10, 0.12, 0.40 ), smoothstep( 0.02, -0.02, sin( b * 5.0 + 18.0 * l ) ) * step( 0.13, l ) * step( l, 0.29 ) );
		c = mix( c, vec3( 0.95, 0.30, 0.22 ), smoothstep( 0.135, 0.130, l ) );
		c *= smoothstep( 0.010, 0.014, l ) * ( 1.0 - 0.6 * smoothstep( 0.006, 0.0, abs( l - 0.322 ) ) );
		return c * 0.62;
	}
	// Grooves. Every one is a round mirror that shows the lamp only where it is turned the right way: two wedges of light that stand still
	float track = l < 0.38 ? 0.0 : fract( ( l - 0.38 ) / 0.110 ), gap = smoothstep( 0.05, 0.02, abs( track - 0.5 ) - 0.455 );
	float ago = fract( ( 0.62 - a ) / TAU ) * LAP;         // when this place passed under the needle, which stands still
	float x = fract( SoundNow - ( ago + 0.03 ) * 60.0 / 64.0 );
	float pitch = clamp( ( l - 0.38 ) / 0.55, 0.0, 1.0 );
	float v = ago < 1.0 ? texture( Sound, vec2( x, 0.04 + 0.9 * pitch ) ).r * smoothstep( 1.0, 0.8, ago ) * step( 0.38, l ) : 0.0;
	float fine = hash2( vec2( floor( l * 900.0 ), 7.0 ) ).x;
	fine = mix( fine, 0.5, smoothstep( 0.0004, 0.0016, fwidth( l ) ) );
	vec3 view = -rd, radial = vec3( p / l, 0.0 ), around = vec3( -radial.y, radial.x, 0.0 );
	vec3 col = vec3( 0.010, 0.011, 0.015 );
	vec3 lights[ 2 ] = vec3[]( normalize( vec3( -0.75, 0.75, 0.75 ) ), normalize( vec3( 0.95, 0.30, 0.45 ) ) );
	vec3 tint[ 2 ] = vec3[]( vec3( 0.62, 0.76, 1.00 ), vec3( 0.62, 0.22, 1.00 ) );
	for( int i = 0; i < 2; ++i )
	{
		float off = dot( normalize( lights[ i ] + view ), around ) + 0.10 * v;
		col += tint[ i ] * ( 0.55 * exp( -off * off * 130.0 ) + 0.10 * exp( -off * off * 9.0 ) ) * ( 0.45 + 0.8 * fine ) * mix( 0.25, 1.0, gap );
	}
	col += mix( vec3( 1.0, 0.36, 0.10 ), vec3( 0.16, 0.62, 1.0 ), pitch ) * v * v * gap * ( 0.9 + 1.0 * fine );
	return col;
}

void main()
{
	vec2 q = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	ahead = 0.0536 * ( Travel - 0.3 * Time );
	vec3 eye = vec3( 0.62 + 0.05 * sin( 0.13 * Time ), -1.47, 0.345 + 0.030 * sin( 0.17 * Time ) );
	vec3 fw = normalize( vec3( 0.105, -0.800, -0.050 ) - eye ), side = normalize( cross( fw, vec3( 0, 0, 1 ) ) ), up = cross( side, fw );
	vec3 rd = normalize( 1.18 * fw + q.x * side + q.y * up );
	vec3 col = vec3( 0 );
	float t = 1e5;
	// The top of the platter
	float s = -eye.z / rd.z;
	vec3 p = eye + rd * s;
	bool above = rd.z < 0.0 && dot( p.xy, p.xy ) < 1.0;
	if( above )
	{
		t = s;
		col = top( p.xy, eye );
		col *= 1.0 / ( 1.0 + 0.10 * s * s );
	}
	// The rim, and the deck with the rim in it
	float b = dot( eye.xy, rd.xy ), aa = dot( rd.xy, rd.xy ), disc = b * b - aa * ( dot( eye.xy, eye.xy ) - 1.0 );
	vec3 side_ = vec3( 0 );
	float ts = disc > 0.0 ? ( -b - sqrt( disc ) ) / aa : 1e5;
	vec3 pr = eye + rd * min( ts, 50.0 );
	bool wall = !above && disc > 0.0 && pr.z <= 0.0 && pr.z > -RIM;
	float td = ( DECK - eye.z ) / rd.z;
	vec3 pd = eye + rd * td;
	bool under = !above && !wall && rd.z < 0.0;
	vec3 from = eye, way = rd;
	if( under )                                            // from the deck the look goes up again
	{
		from = pd;
		way = vec3( rd.xy, -rd.z );
		float bb = dot( from.xy, way.xy ), dd = bb * bb - aa * ( dot( from.xy, from.xy ) - 1.0 );
		ts = dd > 0.0 ? ( -bb - sqrt( dd ) ) / aa : 1e5;
		pr = from + way * min( ts, 50.0 );
	}
	bool seen = wall || ( under && ts > 0.0 && ts < 40.0 && pr.z > -RIM && pr.z < 0.0 );
	vec3 metal = rim( vec3( normalize( pr.xy ), pr.z ), way );
	if( wall )
	{
		col = metal;
		t = ts;
	}
	if( under )
	{
		t = td;
		vec2 grain = hash2( floor( pd.xy * 520.0 ) );
		col = vec3( 0.040, 0.042, 0.052 ) * ( 0.8 + 0.4 * mix( grain.x, 0.5, smoothstep( 0.0008, 0.003, fwidth( pd.x ) + fwidth( pd.y ) ) ) );
		vec2 off = pd.xy - LAMP.xy;
		float near = dot( off, off );
		col += RED * 0.010 / ( 0.020 + near ) * smoothstep( 0.98, 1.06, length( pd.xy ) );
		float mirror = 0.10 + 0.55 * pow( 1.0 + rd.z, 4.0 );
		col += ( seen ? metal : room( way ) * 0.7 ) * mirror;
		col *= mix( 0.35, 1.0, smoothstep( 0.99, 1.12, length( pd.xy ) ) );
		// The crystal has it: a green light, as long as nothing pushes the motor
		float lock = smoothstep( 0.55, 0.10, Bass ), led = length( ( pd.xy - vec2( 0.055, -1.185 ) ) );
		col += vec3( 0.10, 1.00, 0.42 ) * lock * ( 1.3 * smoothstep( 0.016, 0.012, led ) + 0.0012 / ( 0.0010 + led * led ) * 0.22 );
	}
	// The lamp: a small tower, open towards the platter
	{
		vec2 o = eye.xy - LAMP.xy;
		float lb = dot( o, rd.xy ), ld = lb * lb - aa * ( dot( o, o ) - 0.0036 );
		if( ld > 0.0 )
		{
			float tl = ( -lb - sqrt( ld ) ) / aa;
			vec3 h = eye + rd * tl;
			float lid = ( 0.030 - eye.z ) / rd.z;
			vec3 g = eye + rd * lid;
			if( length( g.xy - LAMP.xy ) < 0.060 && lid < t )
			{
				t = lid;
				float ring = length( g.xy - LAMP.xy );
				col = room( reflect( rd, normalize( vec3( 0.25 * sin( 1400.0 * ring ) * ( g.xy - LAMP.xy ) / ring, 1.0 ) ) ) ) * 0.9 + 0.05;
			}
			else if( tl > 0.0 && tl < t && h.z < 0.030 && h.z > DECK )
			{
				t = tl;
				vec3 n = vec3( ( h.xy - LAMP.xy ) / 0.060, 0.0 );
				col = room( reflect( rd, n ) ) * 0.55 + 0.02;
				vec2 in_ = normalize( vec2( -0.30, 1.0 ) );
				float open = smoothstep( 0.25, 0.32, dot( n.xy, in_ ) ) * smoothstep( 0.004, 0.0, abs( h.z + 0.070 ) - 0.052 );
				col = mix( col, RED * 2.0 + vec3( 0.5, 0.35, 0.2 ), open );
			}
		}
	}
	// Its light hangs in the air
	float miss = length( cross( LAMP + vec3( -0.02, 0.05, 0.0 ) - eye, rd ) );
	col += RED * ( 0.0016 / ( 0.004 + miss * miss ) );
	fragColor = vec4( pow( max( col, 0.0 ), vec3( 0.72 ) ), 1.0 );
}
