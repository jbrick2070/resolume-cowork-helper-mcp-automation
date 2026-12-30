#version 410 core
// What is light and nothing else: sparks, strings, the dancing lamps and their tails, and the little that a shadow needs.
in vec3 at, facing, rest;
in vec2 st;
in vec4 tint;
in vec3 lip;
in float height, away, sunk, live;
layout( location = 0 ) out vec4 picture;
layout( location = 1 ) out vec4 shape;
uniform sampler2D ColourMap;
uniform int Kind;       // 1 a shadow, 2 sparks, 3 strings, 4 lamps
uniform float Lathe, Rings, Much, Cutoff, Distance;
uniform vec2 Cover;     // for a shadow: the material's own alpha, and whether it has a picture
uniform vec2 Dye;
uniform vec3 CoolCol, WarmCol, DyeTint;

vec3 linear( vec3 c ) { return mix( c / 12.92, pow( ( c + 0.055 ) / 1.055, vec3( 2.4 ) ), step( 0.04045, c ) ); }

void main()
{
	shape = vec4( 0 );
	if( Kind == 1 )
	{
		if( Lathe > 0.0 && fract( ( height - 0.5 ) * Rings ) > 1.0 - 0.36 * Lathe )
			discard;
		if( Cutoff > 0.0 && Cover.x * tint.a * ( Cover.y > 0.5 ? texture( ColourMap, st ).a : 1.0 ) < Cutoff )// as model.glsl cuts it
			discard;
		picture = vec4( 0 );
		return;
	}
	float a = live;
	vec3 c;
	if( Kind == 3 )
	{
		if( Lathe > 0.0 && fract( ( height - 0.5 ) * Rings ) > 1.0 - 0.36 * Lathe )
			discard;
		float faces = dot( normalize( facing ), normalize( vec3( 0, 0, Distance ) - at ) );
		a *= Much * ( faces < 0.0 ? 0.35 : 1.0 );
		c = mix( CoolCol, WarmCol, smoothstep( 0.15, 0.85, height ) ) * 1.5 + 0.02 + 0.35 * live * live;
	}
	else
	{
		vec2 q = 2.0 * gl_PointCoord - 1.0;
		float l = dot( q, q );
		if( l > 1.0 )
			discard;
		if( Kind == 2 )
		{
			c = linear( tint.rgb );
			c = mix( c, dot( c, vec3( 0.2126, 0.7152, 0.0722 ) ) * 1.6 * DyeTint, Dye.y );
			c = c * 2.2 + 0.05 + 1.6 * live * live * mix( CoolCol, vec3( 1 ), 0.35 );
			a *= ( 1.0 - l ) * 0.9;
		}
		else
		{
			a *= exp( -5.0 * l ) - exp( -5.0 );
			c = tint.rgb * ( tint.a > 0.5 ? 2.2 : 1.1 ) + ( tint.a > 0.5 ? 7.0 * exp( -18.0 * l ) * live : 0.0 );
		}
	}
	a *= smoothstep( 0.12, 0.55, away ) * ( 1.0 - smoothstep( 0.92, 1.0, sunk ) );
	picture = vec4( c * a, clamp( a, 0.0, 1.0 ) );
}
