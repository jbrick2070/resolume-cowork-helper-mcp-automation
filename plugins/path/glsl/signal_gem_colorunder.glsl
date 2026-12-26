#version 410 core
// Drawn for this plugin by Gemini after docs/SHADER_RECIPES.md.

in vec2 uv;                // where this pixel is: 0 to 1, from the lower left
uniform float Time;        // seconds
uniform vec2 Size;         // the picture in pixels
uniform float Bass, Mids, Highs;   // 0 to 1, from the live sound
uniform sampler2D Sound;           // 64 x 32: x = time, y = pitch from low to high
uniform float SoundNow;            // x of the newest column; the picture wraps around
out vec4 color;

// 03_helical_color_under_vcr.glsl
// Circuit: Helical-Scan Video Tape Recorder - FM Luma (3.4-4.4 MHz) & Color-Under (629 kHz) Schematic
// Booklet methods: 4. Shapes and curves + 2. Read a picture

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

// Applies bold large stroke + crisp dark outer edge in screen-ready or linear color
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

// Label "LPF"
float lblLpf( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 3.0 * adv + 0.14 ) return 9.0;
    const int s[3] = int[3]( 21, 25, 15 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 2 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 2 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "EMPH"
float lblPre( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 4.0 * adv + 0.14 ) return 9.0;
    const int s[4] = int[4]( 14, 22, 25, 17 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 3 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 3 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "VCO"
float lblVco( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 3.0 * adv + 0.14 ) return 9.0;
    const int s[3] = int[3]( 31, 12, 24 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 2 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 2 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "BPF"
float lblBpf( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 3.0 * adv + 0.14 ) return 9.0;
    const int s[3] = int[3]( 11, 25, 15 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 2 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 2 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "LO"
float lblLo( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 21, 24 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "COLOR-UNDER VCR"
float lblTitle( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 15.0 * adv + 0.14 ) return 9.0;
    const int s[15] = int[15]( 12, 24, 21, 24, 27, 37, 30, 23, 13, 14, 27, -1, 31, 12, 27 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 14 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 14 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "FM LUMA 4.4M"
float lblFmLuma( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 12.0 * adv + 0.14 ) return 9.0;
    const int s[12] = int[12]( 15, 22, -1, 21, 30, 22, 10, -1, 4, 39, 4, 22 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 11 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 11 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "629KHZ CHROMA"
float lblChroma( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 13.0 * adv + 0.14 ) return 9.0;
    const int s[13] = int[13]( 6, 2, 9, 20, 17, 35, -1, 12, 17, 27, 24, 22, 10 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 12 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 12 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "ROTARY XFMR"
float lblXfmr( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 11.0 * adv + 0.14 ) return 9.0;
    const int s[11] = int[11]( 27, 24, 29, 10, 27, 34, -1, 33, 15, 22, 27 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 10 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 10 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "HEAD A/B"
float lblDrum( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 8.0 * adv + 0.14 ) return 9.0;
    const int s[8] = int[8]( 17, 14, 10, 13, -1, 10, 38, 11 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 7 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 7 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "CTL SYNC"
float lblCtl( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 8.0 * adv + 0.14 ) return 9.0;
    const int s[8] = int[8]( 12, 29, 21, -1, 28, 34, 23, 12 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 7 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 7 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}

// Method 2: Read a picture - exact integer texelFetch & shifted texture reads from Sound / Image
float fetchSoundBin( int ageCols, int bin )
{
    int headCol = int( floor( soundHead() * 64.0 ) ) & 63;
    int col = ( headCol - ageCols + 64 ) & 63;
    return texelFetch( Sound, ivec2( col, clamp( bin, 0, 31 ) ), 0 ).r;
}

// The same between two columns, so that the stripes have no steps
float soundBin( float ageCols, int bin )
{
    int a = int( floor( ageCols ) );
    return mix( fetchSoundBin( a, bin ), fetchSoundBin( min( a + 1, 63 ), bin ), fract( ageCols ) );
}

float blockStage( vec2 p, vec2 c, vec2 b )
{
    return abs( box( p - c, b ) ) - 0.0028;
}

void main()
{
    float aspect = Size.x / Size.y;
    vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
    float aa = 1.5 / Size.y;

    // Steady capstan transport + bounded Sound drift (never Time * knob!)
    float tapeScroll = 0.22 * Time + 0.45 * smoothAudioShift( 0.04, 0.25 );
    float drumAngle  = 1.65 * Time + 1.15 * smoothAudioShift( 0.15, 0.55 );

    // Head-switching tracking bar near bottom of frame (authentic helical VCR switching line!)
    float switchY = -0.35 + 0.025 * Bass * sin( Time * 7.0 );
    float headSwitchSkew = 0.045 * ( 0.18 + 0.82 * Bass ) * exp( -35.0 * max( switchY - p.y + 0.04, 0.0 ) ) * step( p.y, switchY + 0.03 );

    // Slanted diagonal helical magnetic tape tracks across the background!
    vec2 tp = p + vec2( headSwitchSkew, 0.0 );
    float slantCoord = ( tp.x + tapeScroll ) * 7.5 + tp.y * 4.2; // Helical track index across oxide tape
    float trackIdx = floor( slantCoord );
    float trackFrac = fract( slantCoord );
    float headParity = mod( trackIdx, 2.0 ); // Head A (+6 deg azimuth) vs Head B (-6 deg azimuth)
    float trackGuard = smoothstep( 0.04, 0.12, trackFrac ) * ( 1.0 - smoothstep( 0.88, 0.96, trackFrac ) );

    // Method 2: Read Sound & Image with separate FM luma and delayed heterodyne chroma lookups!
    float trackAge = clamp( abs( tp.x + 0.55 ) * 36.0, 0.0, 59.0 );
    float trackLumaSig = soundBin( trackAge, 5 ) * 0.65 + soundBin( trackAge, 13 ) * 0.45;
    float trackChromaSig = soundBin( trackAge + 3.0, 23 );

    // Azimuth FM luma fringes (+/- 6 deg tilt per alternating head!) + 629 kHz color-under sub-wave
    float azTilt = ( headParity < 0.5 ) ? 0.24 : -0.24;
    float alongTrack = tp.y * 28.0 - tp.x * 16.0;
    float fmFreq = 1.0 + 0.55 * ( 0.25 + trackLumaSig + 0.45 * Mids );
    float fmCarrier = 0.5 + 0.5 * sin( alongTrack * fmFreq * 2.1 + trackFrac * azTilt * 16.0 );
    float colorUnderPhase = alongTrack * 0.42 + headParity * 1.5708; // 90-deg quadrant phase rotation!
    vec3 chromaTint = 0.5 + 0.5 * cos( colorUnderPhase + vec3( 0.0, 2.094, 4.188 ) );

    vec3 tapeCol = vec3( 0.032, 0.028, 0.036 ); // Deep magnetic oxide base
    tapeCol += vec3( 0.09, 0.13, 0.17 ) * trackGuard * ( 0.35 + 0.65 * fmCarrier );
    tapeCol += chromaTint * trackGuard * ( 0.06 + 0.34 * ( trackChromaSig + 0.35 * Highs ) );

    // Linear CTL sync track pulses along bottom tape edge (y = -0.43)
    if( abs( p.y - ( -0.43 ) ) < 0.022 )
    {
        float ctl = step( 0.55, fract( ( p.x + tapeScroll * 1.3 ) * 11.0 ) );
        tapeCol += vec3( 0.95, 0.52, 0.16 ) * ctl * ( 0.35 + 0.65 * Bass );
    }

    // Schematic Circuit Overlay: Upper FM Luma Rail + Lower 629 kHz Color-Under Rail + Rotary Transformer + Drum
    const float yFM  =  0.27;
    const float yCU  = -0.23;
    float dWire = 9.0, dComp = 9.0, dNode = 9.0;

    // Input split on left (-0.76, 0.02) to Upper FM Rail and Lower Color-Under Rail
    dWire = min( dWire, segment( p, vec2( -0.80, 0.02 ), vec2( -0.70, 0.02 ) ) );
    dWire = min( dWire, segment( p, vec2( -0.70, yCU ), vec2( -0.70, yFM ) ) );
    dNode = min( dNode, circle( p - vec2( -0.70, 0.02 ), 0.008 ) );

    // Upper Rail: LPF -> PRE-EMPH -> FM VCO -> Rotary XFMR
    dComp = min( dComp, blockStage( p, vec2( -0.50, yFM ), vec2( 0.085, 0.048 ) ) );
    dComp = min( dComp, blockStage( p, vec2( -0.24, yFM ), vec2( 0.085, 0.048 ) ) );
    dComp = min( dComp, blockStage( p, vec2(  0.02, yFM ), vec2( 0.085, 0.048 ) ) );
    dWire = min( dWire, segment( p, vec2( -0.70, yFM ), vec2( -0.585, yFM ) ) );
    dWire = min( dWire, segment( p, vec2( -0.415, yFM ), vec2( -0.325, yFM ) ) );
    dWire = min( dWire, segment( p, vec2( -0.155, yFM ), vec2( -0.065, yFM ) ) );
    dWire = min( dWire, segment( p, vec2(  0.105, yFM ), vec2(  0.26,  yFM ) ) );

    // Lower Rail: 3.58M BPF -> Balanced Ring Mixer (x 4.21M LO) -> 629k LPF -> Rotary XFMR
    dComp = min( dComp, blockStage( p, vec2( -0.50, yCU ), vec2( 0.085, 0.048 ) ) );
    // Balanced heterodyne mixer circle with X cross + local oscillator tap below
    vec2 mixC = vec2( -0.24, yCU );
    float dMix = abs( circle( p - mixC, 0.048 ) ) - 0.0028;
    dMix = min( dMix, segment( p, mixC + vec2( -0.032, -0.032 ), mixC + vec2( 0.032, 0.032 ) ) - 0.0026 );
    dMix = min( dMix, segment( p, mixC + vec2( -0.032,  0.032 ), mixC + vec2( 0.032, -0.032 ) ) - 0.0026 );
    dComp = min( dComp, dMix );
    // Local oscillator symbol feeding mixer from yCU - 0.10
    vec2 loC = vec2( -0.24, yCU - 0.11 );
    dComp = min( dComp, abs( circle( p - loC, 0.026 ) ) - 0.0026 );
    dWire = min( dWire, segment( p, loC + vec2( 0.0, 0.026 ), mixC + vec2( 0.0, -0.048 ) ) );

    dComp = min( dComp, blockStage( p, vec2( 0.02, yCU ), vec2( 0.085, 0.048 ) ) );
    dWire = min( dWire, segment( p, vec2( -0.70, yCU ), vec2( -0.585, yCU ) ) );
    dWire = min( dWire, segment( p, vec2( -0.415, yCU ), vec2( -0.288, yCU ) ) );
    dWire = min( dWire, segment( p, vec2( -0.192, yCU ), vec2( -0.065, yCU ) ) );
    dWire = min( dWire, segment( p, vec2(  0.105, yCU ), vec2(  0.26,  yCU ) ) );

    // Summing node into Rotary Transformer (x = 0.26..0.38)
    dWire = min( dWire, segment( p, vec2( 0.26, yCU ), vec2( 0.26, yFM ) ) );
    dWire = min( dWire, segment( p, vec2( 0.26, 0.02 ), vec2( 0.31, 0.02 ) ) );
    dNode = min( dNode, circle( p - vec2( 0.26, 0.02 ), 0.008 ) );

    // Rotary Transformer: primary stationary coil + air-gap core bars + secondary spinning coil
    for( int k = -2; k <= 2; ++k )
    {
        float cy = 0.02 + float( k ) * 0.036;
        dComp = min( dComp, abs( circle( p - vec2( 0.325, cy ), 0.018 ) ) - 0.0026 );
        dComp = min( dComp, abs( circle( p - vec2( 0.395, cy ), 0.018 ) ) - 0.0026 );
    }
    dComp = min( dComp, segment( p, vec2( 0.360, -0.09 ), vec2( 0.360, 0.13 ) ) - 0.0024 );

    // Tilted 2-Head Helical Drum on the Right Wing (center 0.62, 0.02)
    vec2 drumC = vec2( 0.62, 0.02 );
    dComp = min( dComp, abs( circle( p - drumC, 0.175 ) ) - 0.0035 );
    dComp = min( dComp, abs( circle( p - drumC, 0.135 ) ) - 0.0022 );
    // Tape wrap omega guides around the tilted drum
    dWire = min( dWire, segment( p, vec2( 0.415, 0.02 ), drumC - vec2( 0.135, 0.0 ) ) );
    vec2 hDir = vec2( cos( drumAngle ), sin( drumAngle ) );
    vec2 headA = drumC + 0.165 * hDir;
    vec2 headB = drumC - 0.165 * hDir;
    dComp = min( dComp, segment( p, drumC, headA ) - 0.0026 );
    dComp = min( dComp, segment( p, drumC, headB ) - 0.0026 );
    dNode = min( dNode, box( p - headA, vec2( 0.016, 0.016 ) ) );
    dNode = min( dNode, box( p - headB, vec2( 0.016, 0.016 ) ) );

    // Live signals visibly traveling through Upper FM Rail and Lower 629 kHz Color-Under Rail!
    vec3 sigGlow = vec3( 0.0 );
    if( p.x > -0.70 && p.x < 0.26 && abs( p.y - ( yFM + 0.082 ) ) < 0.055 )
    {
        float u = ( p.x - ( -0.70 ) ) / 0.96;
        float env = sampleSound( u * 0.75, 0.32 );
        // Before FM VCO (x < 0.02): baseband luma envelope; After FM VCO: tight frequency-modulated carrier!
        float w = ( p.x < 0.02 )
            ? ( 0.028 * ( env - 0.3 ) + 0.014 * sin( Time * 2.2 - u * 10.0 ) )
            : ( 0.026 * sin( ( u * 95.0 - Time * 4.0 ) * ( 1.0 + 0.65 * env + 0.35 * Mids ) ) );
        sigGlow += vec3( 0.62, 0.96, 1.00 ) * smoothstep( 0.008, 0.0015, abs( p.y - ( yFM + 0.082 + w ) ) );
    }
    if( p.x > -0.70 && p.x < 0.26 && abs( p.y - ( yCU + 0.082 ) ) < 0.055 )
    {
        float u = ( p.x - ( -0.70 ) ) / 0.96;
        float env = 0.25 + 0.75 * sampleSound( u * 0.75, 0.74 );
        // Before Mixer (x < -0.24): tight 3.58 MHz burst; After Mixer: wide down-converted 629 kHz color-under wave!
        float freq = ( p.x < -0.24 ) ? 120.0 : 26.0;
        float w = 0.026 * env * sin( u * freq - Time * 3.1 );
        vec3 cHue = 0.55 + 0.45 * cos( u * 9.0 - Time * 1.4 + vec3( 0.0, 2.1, 4.2 ) );
        sigGlow += cHue * smoothstep( 0.0085, 0.0015, abs( p.y - ( yCU + 0.082 + w ) ) ) * 1.25;
    }

    // Inductive glow across Rotary Transformer & active Head A / Head B tips
    float xfmrGlow = exp( -28.0 * length( p - vec2( 0.36, 0.02 ) ) ) * ( 0.20 + 0.65 * ( Mids + Highs ) );
    float headGlow = ( exp( -45.0 * length( p - headA ) ) + exp( -45.0 * length( p - headB ) ) )
                   * ( 0.25 + 0.75 * max( Bass, Highs ) );

    float halo = exp( -115.0 * max( min( dWire, dComp ), 0.0 ) );
    vec3 col = tapeCol * ( 1.0 - 0.35 * clamp( halo, 0.0, 1.0 ) );
    col += sigGlow;
    col += vec3( 0.35, 0.85, 1.00 ) * xfmrGlow * 0.55;
    col += vec3( 1.00, 0.58, 0.22 ) * headGlow * 0.65;
    col += vec3( 0.35, 0.78, 0.95 ) * halo * 0.24;

    col = mix( col, vec3( 0.64, 0.88, 0.98 ), smoothstep( 0.0026 + aa, 0.0026 - aa, dWire ) );
    col = mix( col, vec3( 0.98, 0.90, 0.70 ), smoothstep( aa, -aa, dComp ) );
    col = mix( col, vec3( 1.00, 0.70, 0.30 ), smoothstep( aa, -aa, dNode ) );

    col = applyLabelScreen( col, lblTitle( p, vec2( -0.83, 0.42 ), 0.044 ), 0.044, vec3( 0.98, 0.94, 0.84 ), aa );
    col = applyLabelScreen( col, lblFmLuma( p, vec2( -0.60, 0.17 ), 0.035 ), 0.035, vec3( 0.64, 0.97, 1.00 ), aa );
    col = applyLabelScreen( col, lblChroma( p, vec2( -0.14, -0.33 ), 0.035 ), 0.035, vec3( 1.00, 0.72, 0.90 ), aa );
    col = applyLabelScreen( col, lblXfmr( p, vec2( 0.20, 0.17 ), 0.032 ), 0.032, vec3( 0.98, 0.88, 0.62 ), aa );
    col = applyLabelScreen( col, lblDrum( p, vec2( 0.49, 0.23 ), 0.036 ), 0.036, vec3( 1.00, 0.76, 0.38 ), aa );
    const vec3 boxInk = vec3( 1.00, 0.97, 0.88 );
    col = applyLabelScreen( col, lblLpf( p, vec2( -0.541, yFM - 0.018 ), 0.036 ), 0.036, boxInk, aa );
    col = applyLabelScreen( col, lblPre( p, vec2( -0.297, yFM - 0.018 ), 0.036 ), 0.036, boxInk, aa );
    col = applyLabelScreen( col, lblVco( p, vec2( -0.021, yFM - 0.018 ), 0.036 ), 0.036, boxInk, aa );
    col = applyLabelScreen( col, lblBpf( p, vec2( -0.541, yCU - 0.018 ), 0.036 ), 0.036, boxInk, aa );
    col = applyLabelScreen( col, lblLpf( p, vec2( -0.021, yCU - 0.018 ), 0.036 ), 0.036, boxInk, aa );
    col = applyLabelScreen( col, lblLo( p, vec2( -0.335, yCU - 0.126 ), 0.034 ), 0.034, vec3( 1.00, 0.72, 0.90 ), aa );
    col = applyLabelScreen( col, lblCtl( p, vec2( -0.83, -0.40 ), 0.032 ), 0.032, vec3( 1.00, 0.64, 0.28 ), aa );

    color = vec4( clamp( col, 0.0, 1.0 ), 1.0 );
}
