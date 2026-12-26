// A living liquid crystal: fibres of the cell's skeleton, pushed apart by little motors. They all want to lie the same way,
// the motors bend them until they tear, and at every tear two whirls are born. Beris-Edwards equations with an active stress.
// A: which way the fibres lie (cos and sin of twice the angle, times how orderly they are). B: the current, the pressure.
layout( location = 0 ) out vec4 a;
layout( location = 1 ) out vec4 b;

vec4 qa( ivec2 p ) { return texelFetch( A, ( p + World ) % World, 0 ); }
vec4 qb( ivec2 p ) { return texelFetch( B, ( p + World ) % World, 0 ); }

void main()
{
	ivec2 p = ivec2( gl_FragCoord.xy );
	vec2 at = gl_FragCoord.xy / float( World.y );
	if( Round == 0 )
	{
		float th = 1.6 * fbm( 2.2 * at, 1.0, 3.0, 0.0 ) + 0.4;
		a = vec4( cos( 2.0 * th ), sin( 2.0 * th ), 0.0, 0.0 );
		b = vec4( 0.0 );
		return;
	}
	const ivec2 X = ivec2( 1, 0 ), Y = ivec2( 0, 1 );
	vec4 q = qa( p ), qe = qa( p + X ), qw = qa( p - X ), qn = qa( p + Y ), qs = qa( p - Y );
	vec4 v = qb( p ), ve = qb( p + X ), vw = qb( p - X ), vn = qb( p + Y ), vs = qb( p - Y );
	vec2 dx = 0.5 * ( qe.xy - qw.xy ), dy = 0.5 * ( qn.xy - qs.xy ), around = ( qe + qw + qn + qs - 4.0 * q ).xy;
	vec2 ux = 0.5 * ( ve.xy - vw.xy ), uy = 0.5 * ( vn.xy - vs.xy );
	const float DT = 0.2;
	float whirl = ux.y - uy.x;
	vec2 strain = vec2( 0.5 * ( ux.x - uy.y ), 0.5 * ( ux.y + uy.x ) );
	float order = dot( q.xy, q.xy );
	vec2 dq = -v.x * dx - v.y * dy + whirl * vec2( -q.y, q.x ) + 0.7 * strain + 0.16 * around + 0.05 * q.xy * ( 1.0 - order );
	// The motors: the bass feeds them all, every pitch its own stretch from left to right
	float feed = 0.0085 + 0.012 * Bass + 0.013 * heard( at.x / ( float( World.x ) / float( World.y ) ) ) * ( 0.6 + 0.4 * Mids );
	vec2 push = -feed * vec2( dx.x + dy.y, dx.y - dy.x );
	vec2 dv = 1.0 * ( ve + vw + vn + vs - 4.0 * v ).xy - 0.5 * vec2( ve.z - vw.z, vn.z - vs.z ) + push - 0.004 * v.xy;
	vec2 now = v.xy + DT * dv;
	now /= 1.0 + max( length( now ) - 0.6, 0.0 );
	float press = v.z - DT * 2.0 * ( ux.x + uy.y ) + DT * 0.2 * ( ve.z + vw.z + vn.z + vs.z - 4.0 * v.z );
	vec2 r = dice( p, Round ) - 0.5;
	vec2 nq = q.xy + DT * dq + 0.010 * Highs * r * step( 0.98, dice( p / 6, Round / 16 ).x );
	a = vec4( nq / max( 1.0, length( nq ) / 1.2 ), mix( q.z, dx.x * dy.y - dx.y * dy.x, 0.1 ), 0.0 );
	b = vec4( now, press * 0.9999, 0.0 );
}
