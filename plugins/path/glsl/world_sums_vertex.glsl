#version 410 core
// Every point of the world goes to the place of its cell and is added up there: that is how big and where the cells are.
uniform sampler2D A;
uniform ivec2 World;
flat out vec4 mine;
void main()
{
	ivec2 p = ivec2( gl_VertexID % World.x, gl_VertexID / World.x );
	int id = int( texelFetch( A, p, 0 ).r + 0.5 );
	mine = vec4( vec2( p ) + 0.5, 1.0, 0.0 );
	gl_Position = vec4( ( vec2( id % 64, id / 64 ) + 0.5 ) / vec2( 64.0, 32.0 ) * 2.0 - 1.0, 0.0, 1.0 );
	gl_PointSize = 1.0;
}
