#version 410 core
// One instanced quad per agent, stretched along its heading.
uniform sampler2D State;
uniform vec2 Size;
uniform float Width, Length;
out vec2 across;
out vec2 heading;

void main()
{
	int side = textureSize( State, 0 ).x;
	vec4 a = texelFetch( State, ivec2( gl_InstanceID % side, gl_InstanceID / side ), 0 );
	across = vec2( gl_VertexID & 1, gl_VertexID >> 1 ) * 2.0 - 1.0;
	heading = vec2( cos( a.z ), sin( a.z ) );
	vec2 at = a.xy * Size + heading * across.x * Length + vec2( -heading.y, heading.x ) * across.y * Width;
	gl_Position = vec4( at / Size * 2.0 - 1.0, 0.0, 1.0 );
}
