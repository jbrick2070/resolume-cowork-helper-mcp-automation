// The small worlds of the Life pack. Every one remembers two pictures of itself, A and B, and takes whole steps.
uniform sampler2D A, B;
uniform sampler2D Cells;   // one texel a cell: the sum of its places, how many they are, how many lie at its edge
uniform sampler2D Sound;   // the last second and a half: across the time, upwards the pitch
uniform float SoundNow;
uniform float Bass, Mids, Highs, Time;
uniform int Round;         // steps so far
uniform ivec2 World;       // its size

float heard( float pitch ) { return texture( Sound, vec2( SoundNow, clamp( pitch, 0.02, 0.98 ) ) ).r; }
vec2 dice( ivec2 at, int n ) { return vec2( pcg2( uvec2( at ) + uvec2( 7919u, 104729u ) * uint( n ) ) ) / 4294967295.0; }
ivec2 inside( ivec2 p ) { return clamp( p, ivec2( 0 ), World - 1 ); }
vec4 cell( int id ) { return texelFetch( Cells, ivec2( id % 64, id / 64 ), 0 ); }
