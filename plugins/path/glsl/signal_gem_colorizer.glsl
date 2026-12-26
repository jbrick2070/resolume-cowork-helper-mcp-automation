#version 410 core
// Drawn for this plugin by Gemini after docs/SHADER_RECIPES.md.

in vec2 uv;                // where this pixel is: 0 to 1, from the lower left
uniform float Time;        // seconds
uniform vec2 Size;         // the picture in pixels
uniform float Bass, Mids, Highs;   // 0 to 1, from the live sound
uniform sampler2D Sound;           // 64 x 32: x = time, y = pitch from low to high
uniform float SoundNow;            // x of the newest column; the picture wraps around
out vec4 color;

// 02_amplitude_window_colorizer.glsl
// Circuit: 4-Level Video Amplitude Window Comparator & RGB Resistor Matrix Colorizer
// Booklet methods: 4. Shapes and curves + 8. Layers of noise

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

// Label "WINDOW COLORIZER"
float lblTitle( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 16.0 * adv + 0.14 ) return 9.0;
    const int s[16] = int[16]( 32, 18, 23, 13, 24, 32, -1, 12, 24, 21, 24, 27, 18, 35, 14, 27 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 15 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 15 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "0.7V LUMA"
float lblLumaIn( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 9.0 * adv + 0.14 ) return 9.0;
    const int s[9] = int[9]( 0, 39, 7, 31, -1, 21, 30, 22, 10 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 8 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 8 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "RGB MATRIX"
float lblRgbBus( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 10.0 * adv + 0.14 ) return 9.0;
    const int s[10] = int[10]( 27, 16, 11, -1, 22, 10, 29, 27, 18, 33 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 9 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 9 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "W1"
float lblW1( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 32, 1 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "W2"
float lblW2( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 32, 2 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "W3"
float lblW3( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 32, 3 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "W4"
float lblW4( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 2.0 * adv + 0.14 ) return 9.0;
    const int s[2] = int[2]( 32, 4 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 1 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 1 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}

// Method 8: Layers of noise (GPU-deterministic integer hash + rotated fBm + domain warp)
float random( ivec2 cell )
{
    uint n = uint( cell.x ) * 1597334677u ^ uint( cell.y ) * 3812015801u;
    n = ( n ^ ( n >> 15 ) ) * 2246822519u;
    return float( n ^ ( n >> 13 ) ) / 4294967295.0;
}

float noise( vec2 p )
{
    ivec2 cell = ivec2( floor( p ) );
    vec2 f = fract( p );
    f = f * f * ( 3.0 - 2.0 * f );
    return mix( mix( random( cell ), random( cell + ivec2( 1, 0 ) ), f.x ),
                mix( random( cell + ivec2( 0, 1 ) ), random( cell + ivec2( 1, 1 ) ), f.x ), f.y );
}

float layers( vec2 p )
{
    float sum = 0.0, strength = 0.5;
    for( int i = 0; i < 5; ++i )
    {
        sum += strength * noise( p );
        p = mat2( 0.8, -0.6, 0.6, 0.8 ) * p * 2.03 + 11.7;
        strength *= 0.5;
    }
    return sum;
}

float vResistorSmall( vec2 p, vec2 c, float h, float w )
{
    vec2 q = p - c;
    if( abs( q.x ) > w * 2.4 || abs( q.y ) > h * 1.4 ) return 9.0;
    float d = 9.0;
    vec2 prev = vec2( 0.0, -h );
    for( int i = 0; i < 5; ++i )
    {
        float t = ( float( i ) + 0.5 ) / 5.0;
        vec2 cur = vec2( ( ( i % 2 ) == 0 ) ? w : -w, mix( -h * 0.75, h * 0.75, t ) );
        d = min( d, segment( q, prev, cur ) );
        prev = cur;
    }
    return min( d, segment( q, prev, vec2( 0.0, h ) ) ) - 0.0024;
}

// Comparator op-amp + gating diode symbol
float comparatorStage( vec2 p, vec2 c )
{
    vec2 q = p - c;
    float tri = min( segment( q, vec2( -0.042, -0.040 ), vec2( -0.042, 0.040 ) ),
                min( segment( p - c, vec2( -0.042, 0.040 ), vec2( 0.038, 0.0 ) ),
                     segment( p - c, vec2( -0.042, -0.040 ), vec2( 0.038, 0.0 ) ) ) );
    // Output gating diode at +0.075
    vec2 d0 = q - vec2( 0.078, 0.0 );
    float dio = min( segment( d0, vec2( -0.016, -0.020 ), vec2( -0.016, 0.020 ) ),
                min( segment( d0, vec2( -0.016, 0.020 ), vec2( 0.016, 0.0 ) ),
                min( segment( d0, vec2( -0.016, -0.020 ), vec2( 0.016, 0.0 ) ),
                     segment( d0, vec2( 0.016, -0.022 ), vec2( 0.016, 0.022 ) ) ) ) );
    return min( tri, dio ) - 0.0028;
}

void main()
{
    float aspect = Size.x / Size.y;
    vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
    float aa = 1.5 / Size.y;

    // Smooth drift without Time * knob
    float drift = 0.09 * Time + 0.55 * smoothAudioShift( 0.08, 0.42 );
    vec2 np = p * 2.35;
    vec2 bend = vec2( layers( np + vec2( drift, 0.0 ) ), layers( np + vec2( 5.2, -0.7 * drift ) ) );
    float camLuma = layers( np + ( 1.65 + 0.85 * Mids ) * ( bend - 0.5 ) );

    // Four comparator voltage threshold windows [lo..hi] shifted smoothly by Bass, Mids, Highs
    float shiftLo = -0.08 * Bass;
    float shiftMid = 0.06 * ( Mids - 0.3 );
    float shiftHi = 0.08 * Highs;
    float th[5] = float[5](
        clamp( 0.14 + shiftLo, 0.04, 0.26 ),
        clamp( 0.33 + 0.5 * shiftLo + 0.4 * shiftMid, 0.27, 0.46 ),
        clamp( 0.52 + shiftMid, 0.47, 0.66 ),
        clamp( 0.70 + 0.4 * shiftMid - 0.3 * shiftHi, 0.67, 0.83 ),
        clamp( 0.90 + 0.5 * shiftHi, 0.84, 0.98 )
    );

    // RGB matrix weights assigned to each comparator window (classic analog colorizer zones)
    const vec3 winCol[4] = vec3[4](
        vec3( 0.26, 0.20, 1.00 ), // W1: deep ultramarine-cyan
        vec3( 0.02, 0.80, 0.95 ), // W2: phosphor emerald
        vec3( 1.00, 0.56, 0.06 ), // W3: warm amber-gold
        vec3( 1.00, 0.10, 0.58 )  // W4: peak magenta-crimson
    );

    // Slice the 2D camera-tube luma field through the 4 voltage windows!
    vec3 fieldCol = vec3( 0.022, 0.030, 0.048 ) + 0.05 * vec3( camLuma );
    float winAct[4];
    for( int k = 0; k < 4; ++k )
    {
        float inLo = smoothstep( th[k] - 0.018, th[k] + 0.018, camLuma );
        float inHi = 1.0 - smoothstep( th[k+1] - 0.018, th[k+1] + 0.018, camLuma );
        float gate = inLo * inHi;
        // Bright edge contour right at the comparator switching thresholds
        float edgeGlow = exp( -90.0 * abs( camLuma - th[k] ) ) + exp( -90.0 * abs( camLuma - th[k+1] ) );
        // The nearer to the threshold, the brighter: every zone fades towards its middle
        float middle = clamp( ( camLuma - th[k] ) / ( th[k+1] - th[k] ), 0.0, 1.0 );
        fieldCol += winCol[k] * ( ( 0.10 + 0.55 * pow( abs( 2.0 * middle - 1.0 ), 3.0 ) ) * gate + 0.20 * edgeGlow );
        winAct[k] = gate;
    }

    // Schematic Layout: Left reference divider & LUMA bus, 4 horizontal window channels, Right RGB matrix
    const float xLuma = -0.68;
    const float xRef  = -0.52;
    const float xCmp  = -0.32;
    const float xBusR =  0.50;
    const float xBusG =  0.60;
    const float xBusB =  0.70;
    // Place 2 channels in upper band and 2 in lower band so a center 3D mesh sits cleanly framed!
    const float chY[4] = float[4]( -0.31, -0.17, 0.17, 0.31 );

    float dWire = 9.0, dComp = 9.0, dNode = 9.0;
    vec3 traceGlow = vec3( 0.0 );

    // Left LUMA IN vertical distribution bus & reference voltage divider spine
    dWire = min( dWire, segment( p, vec2( xLuma, -0.38 ), vec2( xLuma, 0.38 ) ) );
    dWire = min( dWire, segment( p, vec2( xRef, -0.40 ), vec2( xRef, 0.40 ) ) );
    dWire = min( dWire, segment( p, vec2( -0.80, 0.0 ), vec2( xLuma, 0.0 ) ) );
    dNode = min( dNode, abs( circle( p - vec2( -0.81, 0.0 ), 0.014 ) ) - 0.004 );

    // Right R / G / B vertical summing matrix buses + output tap
    dWire = min( dWire, segment( p, vec2( xBusR, -0.38 ), vec2( xBusR, 0.38 ) ) );
    dWire = min( dWire, segment( p, vec2( xBusG, -0.38 ), vec2( xBusG, 0.38 ) ) );
    dWire = min( dWire, segment( p, vec2( xBusB, -0.38 ), vec2( xBusB, 0.38 ) ) );

    for( int k = 0; k < 4; ++k )
    {
        float y = chY[k];
        // Reference ladder resistor
        dComp = min( dComp, vResistorSmall( p, vec2( xRef, y - 0.06 ), 0.030, 0.011 ) );
        // Input feed from LUMA bus (+) and Vref divider (-) into comparator
        dWire = min( dWire, segment( p, vec2( xLuma, y + 0.016 ), vec2( xCmp - 0.042, y + 0.016 ) ) );
        dWire = min( dWire, segment( p, vec2( xRef,  y - 0.016 ), vec2( xCmp - 0.042, y - 0.016 ) ) );
        dNode = min( dNode, circle( p - vec2( xLuma, y + 0.016 ), 0.006 ) );
        dNode = min( dNode, circle( p - vec2( xRef,  y - 0.016 ), 0.006 ) );

        dComp = min( dComp, comparatorStage( p, vec2( xCmp, y ) ) );

        // Horizontal gated signal line across to the R/G/B summing resistor matrix!
        dWire = min( dWire, segment( p, vec2( xCmp + 0.038, y ), vec2( xBusB, y ) ) );

        // Matrix coupling nodes onto R, G, B buses weighted by winCol[k]
        if( winCol[k].r > 0.3 ) dNode = min( dNode, circle( p - vec2( xBusR, y ), 0.008 ) );
        if( winCol[k].g > 0.3 ) dNode = min( dNode, circle( p - vec2( xBusG, y ), 0.008 ) );
        if( winCol[k].b > 0.3 ) dNode = min( dNode, circle( p - vec2( xBusB, y ), 0.008 ) );

        // Live signal packet traveling left-to-right through comparator k when voltage enters window [th_k..th_k+1]!
        if( p.x > xLuma && p.x < xBusB && abs( p.y - y ) < 0.055 )
        {
            float s = ( p.x - xLuma ) / ( xBusB - xLuma );
            float vPacket = clamp( 0.18 + 0.25 * sin( Time * 1.6 - s * 8.0 )
                          + 0.72 * sampleSound( s * 0.85, 0.12 + 0.24 * float( k ) ), 0.0, 1.0 );
            float gated = smoothstep( th[k] - 0.04, th[k] + 0.02, vPacket )
                        * ( 1.0 - smoothstep( th[k+1] - 0.02, th[k+1] + 0.04, vPacket ) );
            float waveY = y + ( ( p.x < xCmp ) ? ( vPacket - 0.5 ) * 0.045 : gated * 0.028 );
            float dPkt = abs( p.y - waveY );
            float activeStrength = ( p.x < xCmp ) ? 0.75 : ( 0.18 + 1.25 * gated );
            traceGlow += winCol[k] * smoothstep( 0.009, 0.0015, dPkt ) * activeStrength;
        }
    }

    // Darken a crisp schematic backing plate slightly around the components so circuit lines pop over contours
    float wireHalo = exp( -110.0 * max( min( dWire, dComp ), 0.0 ) );
    vec3 col = fieldCol * ( 1.0 - 0.45 * clamp( wireHalo * 1.4, 0.0, 1.0 ) );
    col += traceGlow;
    col += vec3( 0.30, 0.75, 0.95 ) * wireHalo * 0.22;

    col = mix( col, vec3( 0.62, 0.82, 0.94 ), smoothstep( 0.0026 + aa, 0.0026 - aa, dWire ) );
    col = mix( col, vec3( 0.98, 0.92, 0.74 ), smoothstep( aa, -aa, dComp ) );
    col = mix( col, vec3( 1.00, 0.98, 0.90 ), smoothstep( aa, -aa, dNode ) );

    // Bold large dark-edged callouts
    col = applyLabelScreen( col, lblTitle( p, vec2( -0.83, 0.42 ), 0.044 ), 0.044, vec3( 0.98, 0.95, 0.85 ), aa );
    col = applyLabelScreen( col, lblLumaIn( p, vec2( -0.84, 0.05 ), 0.036 ), 0.036, vec3( 0.66, 0.94, 1.00 ), aa );
    col = applyLabelScreen( col, lblRgbBus( p, vec2( 0.42, 0.42 ), 0.038 ), 0.038, vec3( 1.00, 0.84, 0.46 ), aa );
    col = applyLabelScreen( col, lblW4( p, vec2( -0.44, 0.34 ), 0.034 ), 0.034, winCol[3] + 0.25, aa );
    col = applyLabelScreen( col, lblW3( p, vec2( -0.44, 0.20 ), 0.034 ), 0.034, winCol[2] + 0.20, aa );
    col = applyLabelScreen( col, lblW2( p, vec2( -0.44, -0.14 ), 0.034 ), 0.034, winCol[1] + 0.20, aa );
    col = applyLabelScreen( col, lblW1( p, vec2( -0.44, -0.28 ), 0.034 ), 0.034, winCol[0] + 0.30, aa );

    color = vec4( clamp( col, 0.0, 1.0 ), 1.0 );
}
