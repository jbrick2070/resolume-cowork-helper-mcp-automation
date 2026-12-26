// The crystal between two polarising filters: which way the fibres lie decides about their colour.
out vec4 fragColor;
vec2 way( vec2 g )
{
	vec2 q = texture( A, g / vec2( World ) ).xy;
	float th = 0.5 * atan( q.y, q.x );
	return vec2( cos( th ), sin( th ) );
}
float grain( vec2 at ) { return hash2( floor( at ) ).x; }
void main()
{
	vec2 g = uv * vec2( World );
	float k = Size.y / float( World.y ), fine = k * 1080.0 / max( Size.y, 1.0 ) * 0.62;
	vec4 q = texture( A, uv ), v = texture( B, uv );
	float sum = grain( g * fine ), broad = grain( g * 0.55 + 77.0 );
	vec2 d = way( g ), fore = g, back = g, df = d, db = -d;
	for( int i = 0; i < 11; ++i )
	{
		fore += df * 0.95;
		back += db * 0.95;
		sum += grain( fore * fine ) + grain( back * fine );
		broad += grain( fore * 0.55 + 77.0 ) + grain( back * 0.55 + 77.0 );
		vec2 nf = way( fore ), nb = way( back );
		df = nf * ( dot( nf, df ) < 0.0 ? -1.0 : 1.0 );
		db = nb * ( dot( nb, db ) < 0.0 ? -1.0 : 1.0 );
	}
	float line = clamp( ( sum / 23.0 - 0.5 ) * 3.6 + 0.5, 0.0, 1.0 ), rope = clamp( ( broad / 23.0 - 0.5 ) * 3.4 + 0.5, 0.0, 1.0 );
	float order = clamp( length( q.xy ), 0.0, 1.0 ), turn = atan( q.y, q.x ) + 0.12 * T;                       // twice the angle
	float light = 0.5 + 0.5 * cos( 2.0 * turn ), hue = 0.5 + 0.5 * cos( turn - 0.8 );
	vec3 cold = mix( vec3( 0.020, 0.050, 0.200 ), vec3( 0.040, 0.720, 0.900 ), light );
	vec3 warm = mix( vec3( 0.120, 0.010, 0.160 ), vec3( 1.000, 0.420, 0.330 ), light );
	vec3 col = mix( cold, warm, smoothstep( 0.30, 0.80, hue ) );
	col *= ( 0.14 + 0.62 * line + 0.42 * rope ) * smoothstep( 0.10, 0.75, order );
	col += vec3( 1.0, 0.93, 0.80 ) * pow( line * rope, 4.0 ) * 0.55 * light;
	// The tears: the ones that swim by themselves are gold, the ones that are carried along violet
	float charge = q.z * 9.0;
	col += vec3( 1.00, 0.76, 0.24 ) * smoothstep( 0.10, 0.75, charge ) * ( 0.75 + 0.6 * Highs ) + vec3( 0.55, 0.25, 1.00 ) * smoothstep( 0.10, 0.75, -charge ) * 0.8;
	col *= 0.85 + 0.5 * smoothstep( 0.0, 0.5, length( v.xy ) );
	fragColor = opaque( col );
}
