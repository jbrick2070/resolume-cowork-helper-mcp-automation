#version 410 core
// Drawn for this plugin by Gemini after docs/SHADER_RECIPES.md.

in vec2 uv;                // where this pixel is: 0 to 1, from the lower left
uniform float Time;        // seconds
uniform vec2 Size;         // the picture in pixels
uniform float Bass, Mids, Highs;   // 0 to 1, from the live sound
uniform sampler2D Sound;           // 64 x 32: x = time, y = pitch from low to high
uniform float SoundNow;            // x of the newest column; the picture wraps around
out vec4 color;

// 01_transistor_ladder_vcf.glsl
// Circuit: Balanced 4-Pole Differential Transistor Ladder Low-Pass Filter (-24 dB/oct)
// Booklet methods: 4. Shapes and curves + 3. Colour

float circle( vec2 p, float r ) { return length( p ) - r; }

float box( vec2 p, vec2 b )
{
    vec2 d = abs( p ) - b;
    return length( max( d, 0.0 ) ) + min( max( d.x, d.y ), 0.0 );
}

float segment( vec2 p, vec2 a, vec2 b )
{
    vec2 along = b - a;
    return length( p - a - along * clamp( dot( p - a, along ) / max( dot( along, along ), 1e-6 ), 0.0, 1.0 ) );
}

float glyphSDF( vec2 p, int c )
{
    if( c < 0 ) return 9.0;
    const vec2 TL = vec2( 0.00, 1.00 ), TC = vec2( 0.30, 1.00 ), TR = vec2( 0.60, 1.00 );
    const vec2 ML = vec2( 0.00, 0.50 ), MC = vec2( 0.30, 0.50 ), MR = vec2( 0.60, 0.50 );
    const vec2 BL = vec2( 0.00, 0.00 ), BC = vec2( 0.30, 0.00 ), BR = vec2( 0.60, 0.00 );
    float d = 9.0;
    uint m = 0u;
    if( c == 0 )       m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<3)|(1u<<4)|(1u<<5)|(1u<<6)|(1u<<7)|(1u<<13)|(1u<<14);
    else if( c == 1 )  m = (1u<<0)|(1u<<10)|(1u<<11)|(1u<<4)|(1u<<5);
    else if( c == 2 )  m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<8)|(1u<<9)|(1u<<6)|(1u<<4)|(1u<<5);
    else if( c == 3 )  m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<9)|(1u<<3)|(1u<<4)|(1u<<5);
    else if( c == 4 )  m = (1u<<7)|(1u<<8)|(1u<<9)|(1u<<2)|(1u<<3);
    else if( c == 5 )  m = (1u<<0)|(1u<<1)|(1u<<7)|(1u<<8)|(1u<<9)|(1u<<3)|(1u<<4)|(1u<<5);
    else if( c == 6 )  m = (1u<<0)|(1u<<1)|(1u<<7)|(1u<<6)|(1u<<4)|(1u<<5)|(1u<<3)|(1u<<8)|(1u<<9);
    else if( c == 7 )  m = (1u<<0)|(1u<<1)|(1u<<13)|(1u<<11);
    else if( c == 8 )  m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<3)|(1u<<4)|(1u<<5)|(1u<<6)|(1u<<7)|(1u<<8)|(1u<<9);
    else if( c == 9 )  m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<3)|(1u<<4)|(1u<<5)|(1u<<7)|(1u<<8)|(1u<<9);
    else if( c == 10 ) m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<3)|(1u<<6)|(1u<<7)|(1u<<8)|(1u<<9);
    else if( c == 11 ) {
        d = min( segment( p, TL, BL ), segment( p, TL, vec2( 0.45, 1.0 ) ) );
        d = min( d, segment( p, vec2( 0.45, 1.0 ), vec2( 0.60, 0.82 ) ) );
        d = min( d, segment( p, vec2( 0.60, 0.82 ), vec2( 0.60, 0.65 ) ) );
        d = min( d, segment( p, vec2( 0.60, 0.65 ), vec2( 0.44, 0.50 ) ) );
        d = min( d, segment( p, ML, vec2( 0.44, 0.50 ) ) );
        d = min( d, segment( p, vec2( 0.44, 0.50 ), vec2( 0.60, 0.35 ) ) );
        d = min( d, segment( p, vec2( 0.60, 0.35 ), vec2( 0.60, 0.18 ) ) );
        d = min( d, segment( p, vec2( 0.60, 0.18 ), vec2( 0.45, 0.0 ) ) );
        return min( d, segment( p, BL, vec2( 0.45, 0.0 ) ) );
    }
    else if( c == 12 ) m = (1u<<0)|(1u<<1)|(1u<<7)|(1u<<6)|(1u<<4)|(1u<<5);
    else if( c == 13 ) {
        d = min( segment( p, TL, BL ), segment( p, TL, vec2( 0.40, 1.0 ) ) );
        d = min( d, segment( p, vec2( 0.40, 1.0 ), vec2( 0.60, 0.74 ) ) );
        d = min( d, segment( p, vec2( 0.60, 0.74 ), vec2( 0.60, 0.26 ) ) );
        d = min( d, segment( p, vec2( 0.60, 0.26 ), vec2( 0.40, 0.0 ) ) );
        return min( d, segment( p, BL, vec2( 0.40, 0.0 ) ) );
    }
    else if( c == 14 ) m = (1u<<0)|(1u<<1)|(1u<<7)|(1u<<6)|(1u<<8)|(1u<<4)|(1u<<5);
    else if( c == 15 ) m = (1u<<0)|(1u<<1)|(1u<<7)|(1u<<6)|(1u<<8);
    else if( c == 16 ) m = (1u<<0)|(1u<<1)|(1u<<7)|(1u<<6)|(1u<<4)|(1u<<5)|(1u<<3)|(1u<<9);
    else if( c == 17 ) m = (1u<<7)|(1u<<6)|(1u<<2)|(1u<<3)|(1u<<8)|(1u<<9);
    else if( c == 18 ) m = (1u<<0)|(1u<<1)|(1u<<10)|(1u<<11)|(1u<<4)|(1u<<5);
    else if( c == 19 ) m = (1u<<1)|(1u<<2)|(1u<<3)|(1u<<4)|(1u<<5)|(1u<<6);
    else if( c == 20 ) m = (1u<<7)|(1u<<6)|(1u<<8)|(1u<<13)|(1u<<15);
    else if( c == 21 ) m = (1u<<7)|(1u<<6)|(1u<<4)|(1u<<5);
    else if( c == 22 ) m = (1u<<7)|(1u<<6)|(1u<<2)|(1u<<3)|(1u<<12)|(1u<<13);
    else if( c == 23 ) return min( min( segment( p, BL, TL ), segment( p, BR, TR ) ), segment( p, TL, BR ) );
    else if( c == 24 ) m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<3)|(1u<<4)|(1u<<5)|(1u<<6)|(1u<<7);
    else if( c == 25 ) m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<7)|(1u<<6)|(1u<<8)|(1u<<9);
    else if( c == 26 ) m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<3)|(1u<<4)|(1u<<5)|(1u<<6)|(1u<<7)|(1u<<15);
    else if( c == 27 ) m = (1u<<0)|(1u<<1)|(1u<<2)|(1u<<7)|(1u<<6)|(1u<<8)|(1u<<9)|(1u<<15);
    else if( c == 28 ) m = (1u<<0)|(1u<<1)|(1u<<7)|(1u<<8)|(1u<<9)|(1u<<3)|(1u<<4)|(1u<<5);
    else if( c == 29 ) m = (1u<<0)|(1u<<1)|(1u<<10)|(1u<<11);
    else if( c == 30 ) m = (1u<<7)|(1u<<6)|(1u<<4)|(1u<<5)|(1u<<2)|(1u<<3);
    else if( c == 31 ) return min( segment( p, TL, BC ), segment( p, TR, BC ) );
    else if( c == 32 ) m = (1u<<7)|(1u<<6)|(1u<<2)|(1u<<3)|(1u<<14)|(1u<<15);
    else if( c == 33 ) m = (1u<<12)|(1u<<13)|(1u<<14)|(1u<<15);
    else if( c == 34 ) m = (1u<<12)|(1u<<13)|(1u<<11);
    else if( c == 35 ) m = (1u<<0)|(1u<<1)|(1u<<13)|(1u<<14)|(1u<<4)|(1u<<5);
    else if( c == 36 ) return min( segment( p, vec2( 0.06, 0.50 ), vec2( 0.54, 0.50 ) ), segment( p, vec2( 0.30, 0.22 ), vec2( 0.30, 0.78 ) ) );
    else if( c == 37 ) return segment( p, vec2( 0.08, 0.50 ), vec2( 0.52, 0.50 ) );
    else if( c == 38 ) return segment( p, BL, TR );
    else if( c == 39 ) return length( p - vec2( 0.30, 0.05 ) ) - 0.03;
    else if( c == 40 ) return min( length( p - vec2( 0.30, 0.26 ) ), length( p - vec2( 0.30, 0.74 ) ) ) - 0.03;
    else if( c == 41 ) return min( segment( p, BL, TR ), min( abs( length( p - vec2( 0.14, 0.82 ) ) - 0.10 ), abs( length( p - vec2( 0.46, 0.18 ) ) - 0.10 ) ) );

    if( ( m & (1u<<0) ) != 0u )  d = min( d, segment( p, TL, TC ) );
    if( ( m & (1u<<1) ) != 0u )  d = min( d, segment( p, TC, TR ) );
    if( ( m & (1u<<2) ) != 0u )  d = min( d, segment( p, TR, MR ) );
    if( ( m & (1u<<3) ) != 0u )  d = min( d, segment( p, MR, BR ) );
    if( ( m & (1u<<4) ) != 0u )  d = min( d, segment( p, BC, BR ) );
    if( ( m & (1u<<5) ) != 0u )  d = min( d, segment( p, BL, BC ) );
    if( ( m & (1u<<6) ) != 0u )  d = min( d, segment( p, ML, BL ) );
    if( ( m & (1u<<7) ) != 0u )  d = min( d, segment( p, TL, ML ) );
    if( ( m & (1u<<8) ) != 0u )  d = min( d, segment( p, ML, MC ) );
    if( ( m & (1u<<9) ) != 0u )  d = min( d, segment( p, MC, MR ) );
    if( ( m & (1u<<10) ) != 0u ) d = min( d, segment( p, TC, MC ) );
    if( ( m & (1u<<11) ) != 0u ) d = min( d, segment( p, MC, BC ) );
    if( ( m & (1u<<12) ) != 0u ) d = min( d, segment( p, TL, MC ) );
    if( ( m & (1u<<13) ) != 0u ) d = min( d, segment( p, MC, TR ) );
    if( ( m & (1u<<14) ) != 0u ) d = min( d, segment( p, BL, MC ) );
    if( ( m & (1u<<15) ) != 0u ) d = min( d, segment( p, MC, BR ) );
    return d;
}

vec3 applyLabelScreen( vec3 col, float d, float h, vec3 ink, float aa )
{
    float rFill = 0.125 * h;
    float rEdge = 0.275 * h;
    float e = smoothstep( rEdge + aa, rEdge - aa, d );
    float f = smoothstep( rFill + aa, rFill - aa, d );
    col = mix( col, vec3( 0.015, 0.018, 0.025 ), e * 0.96 );
    return mix( col, ink, f );
}

float soundHead()
{
    return ( SoundNow > 1.0001 ) ? fract( SoundNow / 64.0 ) : fract( SoundNow );
}

float sampleSound( float age, float pitch )
{
    float x = fract( soundHead() - clamp( age, 0.0, 0.985 ) );
    return texture( Sound, vec2( x, clamp( pitch, 0.02, 0.98 ) ) ).r;
}

float smoothAudioShift( float pitchLo, float pitchHi )
{
    float acc = 0.0;
    float head = soundHead();
    for( int i = 0; i < 16; ++i )
    {
        float u = ( float( i ) + 0.5 ) / 16.0;
        float w = sin( 3.14159265 * u );
        float x = fract( head - u * 0.95 );
        acc += w * 0.5 * ( texture( Sound, vec2( x, pitchLo ) ).r + texture( Sound, vec2( x, pitchHi ) ).r );
    }
    return acc / 10.18;
}

// Label "LADDER VCF -24DB"
float lblTitle( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 16.0 * adv + 0.14 ) return 9.0;
    const int s[16] = int[16]( 21, 10, 13, 13, 14, 27, -1, 31, 12, 15, -1, 37, 2, 4, 13, 11 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 15 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 15 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "+12V RAIL"
float lblPlusV( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 9.0 * adv + 0.14 ) return 9.0;
    const int s[9] = int[9]( 36, 1, 2, 31, -1, 27, 10, 18, 21 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 8 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 8 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "-12V SINK"
float lblMinusV( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 9.0 * adv + 0.14 ) return 9.0;
    const int s[9] = int[9]( 37, 1, 2, 31, -1, 28, 18, 23, 20 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 8 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 8 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "AUDIO IN"
float lblAudioIn( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 8.0 * adv + 0.14 ) return 9.0;
    const int s[8] = int[8]( 10, 30, 13, 18, 24, -1, 18, 23 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 7 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 7 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "CUTOFF CV"
float lblCutoff( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 9.0 * adv + 0.14 ) return 9.0;
    const int s[9] = int[9]( 12, 30, 29, 24, 15, 15, -1, 12, 31 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 8 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 8 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "RES LOOP"
float lblResLoop( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 8.0 * adv + 0.14 ) return 9.0;
    const int s[8] = int[8]( 27, 14, 28, -1, 21, 24, 24, 25 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 7 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 7 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "LP OUT"
float lblLpOut( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 6.0 * adv + 0.14 ) return 9.0;
    const int s[6] = int[6]( 21, 25, -1, 24, 30, 29 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 5 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 5 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "C1"
float lblC1( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 12, 1 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "C2"
float lblC2( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 12, 2 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "C3"
float lblC3( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 12, 3 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "C4"
float lblC4( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 12, 4 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}

vec3 toLight( vec3 c ) { return pow( max( c, 0.0 ), vec3( 2.2 ) ); }
vec3 toScreen( vec3 c ) { return pow( max( c, 0.0 ), vec3( 1.0 / 2.2 ) ); }

vec3 signalPalette( float x )
{
    vec3 slate  = toLight( vec3( 0.05, 0.11, 0.18 ) );
    vec3 copper = toLight( vec3( 0.92, 0.46, 0.12 ) );
    vec3 beam   = toLight( vec3( 0.52, 0.96, 1.00 ) );
    x = clamp( x, 0.0, 1.0 );
    return ( x < 0.5 ) ? mix( slate, copper, x * 2.0 ) : mix( copper, beam, x * 2.0 - 1.0 );
}

float npnTransistor( vec2 p, vec2 c, float r, float dir )
{
    vec2 q = p - c;
    q.x *= dir;
    float ring = abs( circle( q, r ) ) - 0.0028;
    float baseBar = segment( q, vec2( -0.35 * r, -0.48 * r ), vec2( -0.35 * r, 0.48 * r ) ) - 0.0036;
    float baseLead = segment( q, vec2( -r, 0.0 ), vec2( -0.35 * r, 0.0 ) ) - 0.0026;
    float colSlope = segment( q, vec2( -0.35 * r, 0.22 * r ), vec2( 0.34 * r, 0.68 * r ) ) - 0.0028;
    float emiSlope = segment( q, vec2( -0.35 * r, -0.22 * r ), vec2( 0.34 * r, -0.68 * r ) ) - 0.0028;
    vec2 tip = vec2( 0.30 * r, -0.65 * r );
    float arr1 = segment( q, tip, tip + vec2( -0.24 * r, 0.04 * r ) ) - 0.0026;
    float arr2 = segment( q, tip, tip + vec2( -0.08 * r, 0.22 * r ) ) - 0.0026;
    return min( min( ring, min( baseBar, baseLead ) ), min( min( colSlope, emiSlope ), min( arr1, arr2 ) ) );
}

float hCapacitor( vec2 p, vec2 c, float gap, float plateH, float span )
{
    vec2 q = p - c;
    float leadL = segment( q, vec2( -span, 0.0 ), vec2( -gap, 0.0 ) );
    float leadR = segment( q, vec2( gap, 0.0 ), vec2( span, 0.0 ) );
    float pL = segment( q, vec2( -gap, -plateH ), vec2( -gap, plateH ) );
    float pR = segment( q, vec2( gap, -plateH ), vec2( gap, plateH ) );
    return min( min( leadL, leadR ), min( pL, pR ) ) - 0.0030;
}

float vResistor( vec2 p, vec2 c, float h, float w )
{
    vec2 q = p - c;
    if( abs( q.x ) > w * 2.5 || abs( q.y ) > h * 1.4 ) return 9.0;
    float d = 9.0;
    vec2 prev = vec2( 0.0, -h );
    for( int i = 0; i < 6; ++i )
    {
        float t = ( float( i ) + 0.5 ) / 6.0;
        float sx = ( ( i % 2 ) == 0 ) ? w : -w;
        vec2 cur = vec2( sx, mix( -h * 0.78, h * 0.78, t ) );
        d = min( d, segment( q, prev, cur ) );
        prev = cur;
    }
    d = min( d, segment( q, prev, vec2( 0.0, h ) ) );
    return d - 0.0026;
}

float ladderWave( float age, float stage, float cutoffOpen, float idlePhase )
{
    float eLow  = sampleSound( age, 0.08 );
    float eMid  = sampleSound( age, 0.40 );
    float eHigh = sampleSound( age, 0.80 );
    float low  = ( 0.22 + 1.10 * eLow ) * sin( idlePhase - age * 18.0 );
    float mid  = ( 0.08 + 0.95 * eMid ) * sin( idlePhase * 2.4 - age * 52.0 );
    float high = ( 0.03 + 0.85 * eHigh ) * sin( idlePhase * 4.1 - age * 128.0 );
    float passMid  = pow( clamp( 0.22 + 0.70 * cutoffOpen, 0.0, 1.0 ), stage * 0.95 );
    float passHigh = pow( clamp( 0.05 + 0.60 * cutoffOpen, 0.0, 1.0 ), stage * 1.85 );
    return low + mid * passMid + high * passHigh;
}

void main()
{
    float aspect = Size.x / Size.y;
    vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
    float aa = 1.5 / Size.y;

    float idlePhase = Time * 1.85;
    float cutoffCV = clamp( 0.18 + 0.58 * Bass + 0.30 * Mids, 0.0, 1.0 );
    float resAmt   = clamp( 0.12 + 0.62 * Highs + 0.34 * Mids, 0.0, 1.0 );

    vec3 bg = toLight( vec3( 0.028, 0.052, 0.088 ) );
    vec2 gFine = abs( fract( p * 20.0 ) - 0.5 );
    vec2 gMaj  = abs( fract( p * 4.0 ) - 0.5 );
    bg += toLight( vec3( 0.04, 0.09, 0.15 ) ) * smoothstep( 0.025, 0.0, min( gFine.x, gFine.y ) ) * 0.35;
    bg += toLight( vec3( 0.08, 0.18, 0.28 ) ) * smoothstep( 0.012, 0.0, min( gMaj.x, gMaj.y ) ) * 0.45;

    const float xBias = -0.34;
    const float xL    = -0.18;
    const float xR    =  0.18;
    const float xRes  =  0.52;
    const float yTop  =  0.39;
    const float yBot  = -0.41;

    float dWire = 9.0, dComp = 9.0, dNodes = 9.0, pulseGlow = 0.0;

    dWire = min( dWire, segment( p, vec2( -0.78, yTop ), vec2( 0.78, yTop ) ) );
    dWire = min( dWire, segment( p, vec2( -0.78, yBot ), vec2( 0.78, yBot ) ) );
    dWire = min( dWire, segment( p, vec2( xL + 0.019, -0.32 ), vec2( xL + 0.019, yTop ) ) );
    dWire = min( dWire, segment( p, vec2( xR - 0.019, -0.32 ), vec2( xR - 0.019, yTop ) ) );
    dWire = min( dWire, segment( p, vec2( xBias, yBot ), vec2( xBias, yTop ) ) );

    dComp = min( dComp, vResistor( p, vec2( xL + 0.019, 0.335 ), 0.038, 0.013 ) );
    dComp = min( dComp, vResistor( p, vec2( xR - 0.019, 0.335 ), 0.038, 0.013 ) );

    const float rungY[4] = float[4]( -0.14, -0.01, 0.12, 0.25 );
    for( int i = 0; i < 4; ++i )
    {
        float ry = rungY[i];
        float stageF = float( i + 1 );
        dComp = min( dComp, npnTransistor( p, vec2( xL, ry ), 0.044, 1.0 ) );
        dComp = min( dComp, npnTransistor( p, vec2( xR, ry ), 0.044, -1.0 ) );
        dWire = min( dWire, segment( p, vec2( xBias, ry + 0.048 ), vec2( xR + 0.044, ry + 0.048 ) ) );
        dWire = min( dWire, segment( p, vec2( xL - 0.044, ry ), vec2( xL - 0.044, ry + 0.048 ) ) );
        dWire = min( dWire, segment( p, vec2( xR + 0.044, ry ), vec2( xR + 0.044, ry + 0.048 ) ) );
        dNodes = min( dNodes, circle( p - vec2( xBias, ry + 0.048 ), 0.007 ) );
        dComp = min( dComp, vResistor( p, vec2( xBias, ry - 0.020 ), 0.036, 0.013 ) );
        dComp = min( dComp, hCapacitor( p, vec2( 0.0, ry ), 0.016, 0.028, xR - 0.019 ) );
        dNodes = min( dNodes, circle( p - vec2( xL + 0.019, ry ), 0.007 ) );
        dNodes = min( dNodes, circle( p - vec2( xR - 0.019, ry ), 0.007 ) );

        float age = 0.16 + 0.16 * stageF;
        float hfShunt = sampleSound( age, 0.50 + 0.12 * float( i ) ) * ( 1.30 - 0.20 * stageF );
        // Electric displacement field between capacitor plates!
        float capBox = exp( -32.0 * length( ( p - vec2( 0.0, ry ) ) * vec2( 1.0, 1.8 ) ) );
        pulseGlow += capBox * ( 0.06 + 1.85 * hfShunt );
    }
    dComp = min( dComp, vResistor( p, vec2( xBias, 0.34 ), 0.034, 0.013 ) );
    dComp = min( dComp, vResistor( p, vec2( xBias, -0.28 ), 0.040, 0.013 ) );

    float yDrv = -0.28;
    dComp = min( dComp, npnTransistor( p, vec2( xL, yDrv ), 0.046, 1.0 ) );
    dComp = min( dComp, npnTransistor( p, vec2( xR, yDrv ), 0.046, -1.0 ) );
    dWire = min( dWire, segment( p, vec2( xL + 0.019, -0.32 ), vec2( xR - 0.019, -0.32 ) ) );
    dWire = min( dWire, segment( p, vec2( 0.0, -0.32 ), vec2( 0.0, yBot ) ) );
    dComp = min( dComp, min( abs( circle( p - vec2( 0.0, -0.365 ), 0.026 ) ) - 0.0028,
                             abs( circle( p - vec2( 0.0, -0.355 ), 0.018 ) ) - 0.0024 ) );
    dWire = min( dWire, segment( p, vec2( -0.76, -0.365 ), vec2( -0.026, -0.365 ) ) );

    // Left Wing: Unfiltered multi-harmonic AUDIO IN waveform entering Q1 base
    dWire = min( dWire, segment( p, vec2( -0.76, yDrv ), vec2( xL - 0.046, yDrv ) ) );
    dNodes = min( dNodes, abs( circle( p - vec2( -0.77, yDrv ), 0.014 ) ) - 0.004 );
    if( p.x > -0.80 && p.x < -0.38 && abs( p.y - 0.04 ) < 0.18 )
    {
        float uIn = ( p.x - ( -0.80 ) ) / 0.42;
        float wIn = ladderWave( uIn * 0.30, 0.0, 1.0, idlePhase ) * 0.062;
        bg += signalPalette( 0.90 ) * smoothstep( 0.0095, 0.0016, abs( p.y - ( 0.04 + wIn ) ) ) * 1.30;
    }

    // Differential waves climbing the Left (+) & Right (-) transistor rails, losing high harmonics rung by rung!
    if( p.y > yDrv && p.y < 0.30 && abs( abs( p.x ) - abs( xL + 0.019 ) ) < 0.11 )
    {
        float uClimb = clamp( ( p.y - yDrv ) / ( 0.30 - yDrv ), 0.0, 1.0 );
        float stageHere = uClimb * 4.0;
        float ageClimb = 0.24 + uClimb * 0.52;
        float polarity = ( p.x < 0.0 ) ? 1.0 : -1.0;
        float railX = ( p.x < 0.0 ) ? ( xL + 0.019 ) : ( xR - 0.019 );
        float gate = smoothstep( 0.0, 0.30, cutoffCV + 0.18 - 0.20 * uClimb );
        float waveX = railX + polarity * 0.042 * gate * ladderWave( ageClimb, stageHere, cutoffCV, idlePhase );
        bg += signalPalette( 0.55 + 0.45 * gate ) * smoothstep( 0.009, 0.0016, abs( p.x - waveX ) ) * ( 0.55 + 0.85 * gate );
    }

    // Differential Summing Op-Amp & LP OUT smooth filtered wave
    vec2 opC = vec2( 0.39, 0.28 );
    float dOp = min( segment( p, opC + vec2( -0.045, -0.048 ), opC + vec2( -0.045, 0.048 ) ),
                min( segment( p, opC + vec2( -0.045, 0.048 ), opC + vec2( 0.052, 0.0 ) ),
                     segment( p, opC + vec2( -0.045, -0.048 ), opC + vec2( 0.052, 0.0 ) ) ) ) - 0.0030;
    dComp = min( dComp, dOp );
    dWire = min( dWire, segment( p, vec2( xL + 0.019, 0.298 ), vec2( opC.x - 0.045, 0.298 ) ) );
    dWire = min( dWire, segment( p, vec2( xR - 0.019, 0.262 ), vec2( opC.x - 0.045, 0.262 ) ) );
    dWire = min( dWire, segment( p, opC + vec2( 0.052, 0.0 ), vec2( 0.76, 0.28 ) ) );
    dNodes = min( dNodes, abs( circle( p - vec2( 0.77, 0.28 ), 0.014 ) ) - 0.004 );

    if( p.x > 0.44 && p.x < 0.82 && abs( p.y - 0.14 ) < 0.13 )
    {
        float uOut = ( p.x - 0.44 ) / 0.38;
        float wOut = ladderWave( 0.74 + uOut * 0.24, 4.0, cutoffCV, idlePhase ) * 0.068;
        wOut += 0.026 * resAmt * sin( idlePhase * 3.1 - uOut * 16.0 );
        bg += signalPalette( 0.98 ) * smoothstep( 0.010, 0.0018, abs( p.y - ( 0.14 + wOut ) ) ) * 1.35;
    }

    // Outer Resonance Feedback Loop (xRes = 0.52) back down to Q2 base
    dWire = min( dWire, segment( p, vec2( xRes, 0.28 ), vec2( xRes, yDrv ) ) );
    dWire = min( dWire, segment( p, vec2( xR + 0.046, yDrv ), vec2( xRes, yDrv ) ) );
    dComp = min( dComp, vResistor( p, vec2( xRes, -0.02 ), 0.052, 0.016 ) );
    dNodes = min( dNodes, circle( p - vec2( xRes, 0.28 ), 0.007 ) );

    if( p.y > yDrv && p.y < 0.28 && abs( p.x - xRes ) < 0.09 )
    {
        float uRes = ( 0.28 - p.y ) / ( 0.28 - yDrv );
        float resWave = resAmt * ( 0.030 * sin( idlePhase * 3.4 - uRes * 20.0 )
                      + 0.042 * sampleSound( 0.72 + uRes * 0.25, 0.48 ) * sin( uRes * 32.0 ) );
        float dRes = abs( p.x - ( xRes + 0.032 + resWave ) );
        bg += toLight( vec3( 1.0, 0.52, 0.18 ) ) * smoothstep( 0.0085, 0.0015, dRes ) * ( 0.25 + 1.25 * resAmt );
    }

    float packetPhase = fract( idlePhase * 0.22 + smoothAudioShift( 0.06, 0.35 ) * 1.8 );
    float wireMask = smoothstep( 0.0032 + aa, 0.0032 - aa, dWire );
    float wireHalo = exp( -120.0 * max( dWire, 0.0 ) );
    float packet = 0.5 + 0.5 * sin( ( p.y * 9.0 - p.x * 5.0 ) - packetPhase * 6.2831853 );
    float energy = 0.22 + 0.78 * clamp( Bass * 0.6 + Mids * 0.5 + Highs * 0.3, 0.0, 1.0 );

    vec3 col = bg;
    col += signalPalette( 0.78 ) * pulseGlow * 0.65;
    col += signalPalette( 0.35 + 0.55 * packet * energy ) * wireHalo * ( 0.20 + 0.48 * energy );
    col = mix( col, signalPalette( 0.40 + 0.48 * packet * energy ), wireMask );
    col = mix( col, toLight( vec3( 0.96, 0.84, 0.60 ) ), smoothstep( aa, -aa, dComp ) );
    col = mix( col, toLight( vec3( 0.70, 0.98, 1.00 ) ), smoothstep( aa, -aa, dNodes ) );

    vec3 scr = toScreen( col );
    scr = applyLabelScreen( scr, lblTitle( p, vec2( -0.83, 0.43 ), 0.044 ), 0.044, vec3( 0.98, 0.94, 0.82 ), aa );
    scr = applyLabelScreen( scr, lblPlusV( p, vec2( 0.46, 0.43 ), 0.036 ), 0.036, vec3( 1.00, 0.72, 0.36 ), aa );
    scr = applyLabelScreen( scr, lblAudioIn( p, vec2( -0.82, -0.23 ), 0.038 ), 0.038, vec3( 0.58, 0.96, 1.00 ), aa );
    scr = applyLabelScreen( scr, lblCutoff( p, vec2( -0.82, -0.34 ), 0.036 ), 0.036, vec3( 1.00, 0.76, 0.34 ), aa );
    scr = applyLabelScreen( scr, lblMinusV( p, vec2( 0.44, -0.47 ), 0.035 ), 0.035, vec3( 0.82, 0.66, 0.48 ), aa );
    scr = applyLabelScreen( scr, lblLpOut( p, vec2( 0.54, 0.32 ), 0.040 ), 0.040, vec3( 0.65, 1.00, 0.94 ), aa );
    scr = applyLabelScreen( scr, lblResLoop( p, vec2( 0.58, -0.05 ), 0.034 ), 0.034, vec3( 1.00, 0.64, 0.32 ), aa );
    scr = applyLabelScreen( scr, lblC1( p, vec2( -0.03, -0.195 ), 0.030 ), 0.030, vec3( 0.86, 0.95, 1.00 ), aa );
    scr = applyLabelScreen( scr, lblC2( p, vec2( -0.03, -0.065 ), 0.030 ), 0.030, vec3( 0.86, 0.95, 1.00 ), aa );
    scr = applyLabelScreen( scr, lblC3( p, vec2( -0.03,  0.065 ), 0.030 ), 0.030, vec3( 0.86, 0.95, 1.00 ), aa );
    scr = applyLabelScreen( scr, lblC4( p, vec2( -0.03,  0.195 ), 0.030 ), 0.030, vec3( 0.86, 0.95, 1.00 ), aa );

    color = vec4( clamp( scr, 0.0, 1.0 ), 1.0 );
}
