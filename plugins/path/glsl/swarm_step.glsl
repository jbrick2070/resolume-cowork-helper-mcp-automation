// One texel is one agent: xy = place, z = heading, w = life left. Each agent smells the trail
// ahead, left and right, and turns toward the strongest. The trail is what the agents drew.
uniform sampler2D State, Trail;
uniform float Dt, Speed, Follow, Sense, Spread, Frame;
out vec4 next;

float smell( vec2 at, vec2 aspect, float heading, float reach )
{
	return texture( Trail, at + reach * vec2( cos( heading ), sin( heading ) ) / aspect ).x;
}

void main()
{
	ivec2 id = ivec2( gl_FragCoord.xy );
	vec4 a = texelFetch( State, id, 0 );
	vec2 aspect = vec2( Size.x / Size.y, 1.0 );
	vec2 dice = hash2( vec2( id ) + Frame * vec2( 57.0, 113.0 ) );

	a.w -= Dt;
	if( a.w <= 0.0 )
	{
		a.xy = hash2( vec2( id ) * 3.0 + Frame );
		a.z = TAU * dice.x;
		a.w = 4.0 + 14.0 * dice.y;
	}

	float reach = mix( 0.004, 0.05, Sense ), arc = mix( 0.25, 1.1, Spread );
	float ahead = smell( a.xy, aspect, a.z, reach );
	float left = smell( a.xy, aspect, a.z + arc, reach );
	float right = smell( a.xy, aspect, a.z - arc, reach );
	float steer = ahead > max( left, right ) ? 0.0 : ( ahead < min( left, right ) ? sign( dice.x - 0.5 ) : sign( left - right ) );
	float rate = Dt * 60.0;
	a.z += steer * Follow * arc * 0.7 * rate;

	vec2 wind = curl( a.xy * aspect * 2.4, T );
	float veer = atan( wind.y, wind.x ) - a.z;
	veer = atan( sin( veer ), cos( veer ) );
	a.z += veer * ( 1.0 - Follow ) * 0.18 * rate + ( dice.y - 0.5 ) * ( 0.12 + 1.6 * Drive ) * rate;

	float pace = Speed * ( 0.75 + 0.5 * hash2( vec2( id ) ).x ) * ( 1.0 + 1.5 * Drive );
	a.xy += pace * Dt * vec2( cos( a.z ), sin( a.z ) ) / aspect;
	if( a.xy != clamp( a.xy, 0.0, 1.0 ) )
		a.w = 0.0;//Gone over the edge: born again somewhere else.
	next = a;
}
