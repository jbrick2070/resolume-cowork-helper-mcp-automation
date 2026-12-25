#version 410 core
in vec2 across;
in vec2 heading;
uniform float Deposit;
out vec4 fragColor;

void main()
{
	float d = Deposit * ( 1.0 - across.y * across.y ) * ( 1.0 - across.x * across.x );
	fragColor = vec4( d, d * heading, 0.0 );
}
