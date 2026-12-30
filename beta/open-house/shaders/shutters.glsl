// name: Shutters
// params: Slats=0.4 Panels=0.3 Open=0.4 Slant=0.5 Sweep=0.6 Tone=0.5 Cue=0.0 Speed=0.3
// memory: off
// Louvred shutters with the party behind them. Drive tilts the slats, and now and then a car sends its light across.
// Dark for the last minute, back in the fourth minute of the year. Idea: Astra.
uniform float Slats, Panels, Open, Slant, Sweep, Tone;
out vec4 fragColor;

void main()
{
	vec2 p = ( uv - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
	float mine = Left > 0.0 ? smoothstep( 61.0, 65.0, Left ) : smoothstep( 205.0, 260.0, -Left );
	vec3 warm = mix( vec3( 1.0, 0.45, 0.30 ), vec3( 1.0, 0.72, 0.28 ), min( Tone * 2.0, 1.0 ) );
	warm = mix( warm, vec3( 0.50, 1.0, 0.82 ), max( Tone * 2.0 - 1.0, 0.0 ) );
	vec3 cool = mix( vec3( 0.95, 0.30, 0.55 ), vec3( 0.35, 0.55, 1.0 ), Tone );
	p = rot( ( Slant - 0.5 ) * 1.4 ) * p;
	float wide = 1.0 / mix( 1.2, 5.5, Panels ), id = floor( p.x / wide + 0.5 ), x = ( p.x / wide + 0.5 - id ) - 0.5;
	vec2 r = hash2( vec2( id, 5.0 ) );
	float swing = 0.5 + 0.5 * sin( T * ( 0.25 + 0.3 * r.x ) + r.y * TAU );      // each shutter breathes on its hinge
	float face = 1.0 - 0.45 * swing;
	float n = mix( 7.0, 26.0, Slats ), row = p.y * n + 0.15 * sin( id * 2.0 ), f = abs( fract( row ) - 0.5 ) * 2.0;
	float tilt = clamp( mix( 0.10, 0.75, Open ) * ( 0.65 + 0.35 * sin( T * 0.5 + floor( row ) * 0.35 + id ) ) + 0.40 * Drive, 0.03, 0.92 );
	float soft = 2.0 * n / Size.y + 0.02;
	float gap = smoothstep( 1.0 - tilt - soft, 1.0 - tilt + soft, f );
	float frame = smoothstep( 0.0, 0.02, face * 0.5 - 0.02 - abs( x ) ), slit = smoothstep( 0.012, 0.0, abs( abs( x ) - face * 0.5 - 0.01 ) );
	vec2 lit = p - vec2( 0.5 * sin( T * 0.13 ), 0.15 * cos( T * 0.17 ) );
	vec3 room = mix( cool, warm, smoothstep( 1.1, 0.0, length( lit ) ) );
	float who = flow( vec2( p.x * 2.2 + 9.0, T * 0.35 ), T * 0.3 );              // people pass behind the slats
	room *= 0.45 + 0.55 * smoothstep( -0.25, 0.15, who + 0.3 * p.y );
	vec3 c = room * gap * frame * 0.95 + warm * slit * 0.5;
	c += room * 0.07 * frame * ( 1.0 - gap ) * ( 1.0 - f );                      // the slat itself catches a little
	float at = fract( T * 0.045 ) * 3.6 - 1.8, off = p.x + 0.35 * p.y - at, beam = exp( -8.0 * off * off );
	c += mix( warm, vec3( 1 ), 0.6 ) * beam * Sweep * 0.35 * frame * ( 1.0 - gap ) * smoothstep( 1.0, 0.2, f );
	fragColor = opaque( c * mine );
}
