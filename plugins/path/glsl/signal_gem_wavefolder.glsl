#version 410 core
// Drawn for this plugin by Gemini after docs/SHADER_RECIPES.md.

in vec2 uv;                // where this pixel is: 0 to 1, from the lower left
uniform float Time;        // seconds
uniform vec2 Size;         // the picture in pixels
uniform float Bass, Mids, Highs;   // 0 to 1, from the live sound
uniform sampler2D Sound;           // 64 x 32: x = time, y = pitch from low to high
uniform float SoundNow;            // x of the newest column; the picture wraps around
out vec4 color;

// 04_analog_patch_wavefolder.glsl
// Circuit: Analog Video Image Processor - RC Differentiator, Full-Wave Rectifier & Diode Wavefolder
// Booklet methods: 11. Better filters + 4. Shapes and curves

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

// Label "IMAGE PROCESSOR"
float lblTitle( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 15.0 * adv + 0.14 ) return 9.0;
    const int s[15] = int[15]( 18, 22, 10, 16, 14, -1, 25, 27, 24, 12, 14, 28, 28, 24, 27 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 14 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 14 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "DV/DT DIFF"
float lblDiff( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 10.0 * adv + 0.14 ) return 9.0;
    const int s[10] = int[10]( 13, 31, 38, 13, 29, -1, 13, 18, 15, 15 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 9 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 9 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "FULL RECT"
float lblRect( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 9.0 * adv + 0.14 ) return 9.0;
    const int s[9] = int[9]( 15, 30, 21, 21, -1, 27, 14, 12, 29 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 8 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 8 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "DIODE FOLD"
float lblFold( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 10.0 * adv + 0.14 ) return 9.0;
    const int s[10] = int[10]( 13, 18, 24, 13, 14, -1, 15, 24, 21, 13 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 9 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 9 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}
// Label "VIDEO OUT"
float lblOut( vec2 p, vec2 origin, float h )
{
    const float adv = 0.86;
    vec2 lp = ( p - origin ) / h;
    if( lp.y < -0.34 || lp.y > 1.34 || lp.x < -0.34 || lp.x > 9.0 * adv + 0.14 ) return 9.0;
    const int s[9] = int[9]( 31, 18, 13, 14, 24, -1, 24, 30, 29 );
    int i0 = clamp( int( floor( lp.x / adv ) ), 0, 8 );
    float d = glyphSDF( vec2( lp.x - float( i0 ) * adv, lp.y ), s[i0] );
    int i1 = clamp( i0 + ( ( lp.x - float( i0 ) * adv < 0.30 ) ? -1 : 1 ), 0, 8 );
    if( i1 != i0 ) d = min( d, glyphSDF( vec2( lp.x - float( i1 ) * adv, lp.y ), s[i1] ) );
    return d * h;
}

// Underlying analog oscillator + Sound + Image luminance field to differentiate, rectify & diode-fold
float rawVideoField( vec2 at, float phase )
{
    vec2 q = ( at - 0.5 ) * vec2( Size.x / Size.y, 1.0 );
    float r = length( q );
    float ang = atan( q.y, r > 0.0 ? q.x : 1.0 );
    float sBand = sampleSound( clamp( r * 0.85, 0.0, 0.95 ), 0.18 + 0.65 * ( 0.5 + 0.5 * sin( ang * 2.0 ) ) );
    float osc1 = 0.5 + 0.5 * sin( q.x * 8.5 + phase + 2.2 * sBand );
    float osc2 = 0.5 + 0.5 * cos( q.y * 7.0 - phase * 0.7 + 1.8 * sin( r * 9.0 - phase ) );
    return 0.5 * ( osc1 + osc2 ) + 0.35 * sBand;
}

float opAmpSym( vec2 p, vec2 c )
{
    vec2 q = p - c;
    return min( segment( q, vec2( -0.050, -0.048 ), vec2( -0.050, 0.048 ) ),
           min( segment( q, vec2( -0.050,  0.048 ), vec2(  0.054, 0.0 ) ),
                segment( q, vec2( -0.050, -0.048 ), vec2(  0.054, 0.0 ) ) ) ) - 0.0030;
}

float hDiode( vec2 p, vec2 c, float dir )
{
    vec2 q = p - c;
    q.x *= dir;
    return min( segment( q, vec2( -0.016, -0.018 ), vec2( -0.016, 0.018 ) ),
           min( segment( q, vec2( -0.016,  0.018 ), vec2(  0.016, 0.0 ) ),
           min( segment( q, vec2( -0.016, -0.018 ), vec2(  0.016, 0.0 ) ),
                segment( q, vec2(  0.016, -0.020 ), vec2(  0.016, 0.020 ) ) ) ) ) - 0.0026;
}

void main()
{
    float aspect = Size.x / Size.y;
    vec2 p = ( uv - 0.5 ) * vec2( aspect, 1.0 );
    float aa = 1.5 / Size.y;
    float phase = 1.15 * Time + 0.75 * smoothAudioShift( 0.10, 0.50 );

    // Method 11: Better filters - weighted 1-2-1 Sobel spatial differentiation (analog dV/dt + |dV/dt|)
    vec2 e = 2.5 / Size;
    float across = 0.0, down = 0.0;
    for( int i = -1; i <= 1; ++i )
    {
        float w = ( i == 0 ) ? 2.0 : 1.0; // weights 1 2 1
        across += w * ( rawVideoField( uv + e * vec2( 1.0, float( i ) ), phase )
                      - rawVideoField( uv + e * vec2( -1.0, float( i ) ), phase ) );
        down   += w * ( rawVideoField( uv + e * vec2( float( i ), 1.0 ), phase )
                      - rawVideoField( uv + e * vec2( float( i ), -1.0 ), phase ) );
    }
    // Stage 1: Differentiator slope, Stage 2: Full-Wave Rectification length(), Stage 3: Diode Wavefolding!
    float rectEdge = length( vec2( across, down ) ) * ( 1.6 + 1.8 * Mids );
    float foldGain = 1.6 + 3.6 * Bass + 1.4 * Highs;
    float folded = abs( fract( rectEdge * foldGain * 0.5 + 0.25 ) * 2.0 - 1.0 );
    float dirHue = atan( down, across ) / 6.2831853 + 0.5;

    vec3 edgeTint = 0.55 + 0.45 * cos( 6.2831853 * ( dirHue + vec3( 0.0, 0.33, 0.67 ) ) );
    vec3 bg = vec3( 0.022, 0.026, 0.040 );
    bg += edgeTint * pow( folded, 1.5 ) * ( 0.42 + 0.48 * clamp( rectEdge * 1.4, 0.0, 1.0 ) );

    // Three-Stage Analog Patch Schematic framed along top & bottom rails (leaves center expressive + 3D-friendly)
    const float ySch = 0.25;
    const float xU1 = -0.46; // Stage 1: RC Differentiator Op-Amp
    const float xU2 =  0.00; // Stage 2: Precision Full-Wave Rectifier Op-Amp
    const float xU3 =  0.46; // Stage 3: Diode Clamping Wavefolder Op-Amp

    float dWire = 9.0, dComp = 9.0, dNode = 9.0;

    // Stage 1: Input series capacitor C_diff + Op-Amp U1 + Feedback resistor R_f
    vec2 cIn = vec2( -0.64, ySch );
    dWire = min( dWire, segment( p, vec2( -0.78, ySch ), cIn - vec2( 0.014, 0.0 ) ) );
    dComp = min( dComp, segment( p, cIn + vec2( -0.014, -0.028 ), cIn + vec2( -0.014, 0.028 ) ) - 0.003 );
    dComp = min( dComp, segment( p, cIn + vec2(  0.014, -0.028 ), cIn + vec2(  0.014, 0.028 ) ) - 0.003 );
    dWire = min( dWire, segment( p, cIn + vec2( 0.014, 0.0 ), vec2( xU1 - 0.050, ySch ) ) );
    dComp = min( dComp, opAmpSym( p, vec2( xU1, ySch ) ) );
    // Feedback loop over U1
    dWire = min( dWire, segment( p, vec2( xU1 - 0.075, ySch ), vec2( xU1 - 0.075, ySch + 0.085 ) ) );
    dWire = min( dWire, segment( p, vec2( xU1 + 0.075, ySch ), vec2( xU1 + 0.075, ySch + 0.085 ) ) );
    dComp = min( dComp, abs( box( p - vec2( xU1, ySch + 0.085 ), vec2( 0.040, 0.014 ) ) ) - 0.0026 );
    dWire = min( dWire, segment( p, vec2( xU1 - 0.075, ySch + 0.085 ), vec2( xU1 - 0.040, ySch + 0.085 ) ) );
    dWire = min( dWire, segment( p, vec2( xU1 + 0.040, ySch + 0.085 ), vec2( xU1 + 0.075, ySch + 0.085 ) ) );

    // Interconnect Stage 1 -> Stage 2 + Precision Rectifier Steering Diodes D1, D2
    dWire = min( dWire, segment( p, vec2( xU1 + 0.054, ySch ), vec2( xU2 - 0.050, ySch ) ) );
    dComp = min( dComp, opAmpSym( p, vec2( xU2, ySch ) ) );
    dComp = min( dComp, hDiode( p, vec2( xU2 + 0.095, ySch ), 1.0 ) );
    dComp = min( dComp, hDiode( p, vec2( xU2, ySch + 0.085 ), -1.0 ) );
    dWire = min( dWire, segment( p, vec2( xU2 - 0.075, ySch ), vec2( xU2 - 0.075, ySch + 0.085 ) ) );
    dWire = min( dWire, segment( p, vec2( xU2 - 0.075, ySch + 0.085 ), vec2( xU2 - 0.018, ySch + 0.085 ) ) );
    dWire = min( dWire, segment( p, vec2( xU2 + 0.018, ySch + 0.085 ), vec2( xU2 + 0.070, ySch + 0.085 ) ) );
    dWire = min( dWire, segment( p, vec2( xU2 + 0.070, ySch ), vec2( xU2 + 0.070, ySch + 0.085 ) ) );

    // Interconnect Stage 2 -> Stage 3 + Antiparallel Wavefolding Clamping Diodes D3, D4
    dWire = min( dWire, segment( p, vec2( xU2 + 0.112, ySch ), vec2( xU3 - 0.050, ySch ) ) );
    dComp = min( dComp, opAmpSym( p, vec2( xU3, ySch ) ) );
    dComp = min( dComp, hDiode( p, vec2( xU3, ySch + 0.075 ), 1.0 ) );
    dComp = min( dComp, hDiode( p, vec2( xU3, ySch + 0.115 ), -1.0 ) );
    dWire = min( dWire, segment( p, vec2( xU3 - 0.070, ySch ), vec2( xU3 - 0.070, ySch + 0.115 ) ) );
    dWire = min( dWire, segment( p, vec2( xU3 + 0.070, ySch ), vec2( xU3 + 0.070, ySch + 0.115 ) ) );
    dWire = min( dWire, segment( p, vec2( xU3 - 0.070, ySch + 0.075 ), vec2( xU3 + 0.070, ySch + 0.075 ) ) );
    dWire = min( dWire, segment( p, vec2( xU3 - 0.070, ySch + 0.115 ), vec2( xU3 + 0.070, ySch + 0.115 ) ) );
    dWire = min( dWire, segment( p, vec2( xU3 + 0.054, ySch ), vec2( 0.78, ySch ) ) );

    // Banana Patch Jacks & Hanging Catenary Patch Cords along the lower panel (-0.24..-0.36)
    const float jX[4] = float[4]( -0.68, -0.23, 0.23, 0.68 );
    for( int j = 0; j < 4; ++j )
    {
        vec2 jp = vec2( jX[j], -0.23 );
        dNode = min( dNode, abs( circle( p - jp, 0.018 ) ) - 0.0045 );
        dWire = min( dWire, segment( p, vec2( jX[j], ySch ), jp + vec2( 0.0, 0.018 ) ) );
    }

    // Live Transforming Signal Scopes inside each Patch Cord Span (Ramp -> dV/dt -> |dV/dt| -> Folded!)
    vec3 cordGlow = vec3( 0.0 );
    for( int s = 0; s < 3; ++s )
    {
        float x0 = jX[s], x1 = jX[s + 1];
        if( p.x >= x0 - 0.02 && p.x <= x1 + 0.02 )
        {
            float u = clamp( ( p.x - x0 ) / ( x1 - x0 ), 0.0, 1.0 );
            float sag = -0.23 - 0.11 * sin( 3.14159265 * u );
            float dCord = abs( p.y - sag ) - 0.0032;
            dWire = min( dWire, dCord );

            // Compute exact stage waveform above each patch cord!
            float age = ( float( s ) + u ) * 0.28;
            float baseWave = sin( Time * 2.4 - u * 9.4 ) * ( 0.35 + 0.85 * sampleSound( age, 0.22 ) )
                           + 0.45 * sampleSound( age, 0.62 ) * sin( u * 22.0 );
            float sig = baseWave;
            if( s == 0 )      sig = cos( Time * 2.4 - u * 9.4 ) * ( 0.40 + 0.95 * ( Mids + sampleSound( age, 0.35 ) ) ); // dV/dt spike
            else if( s == 1 ) sig = abs( cos( Time * 2.4 - u * 9.4 ) ) * ( 0.50 + 0.95 * ( Mids + sampleSound( age, 0.45 ) ) ) - 0.25; // |dV/dt|
            else              sig = abs( fract( baseWave * ( 1.2 + 2.2 * Bass ) + 0.25 ) * 2.0 - 1.0 ) - 0.45; // Diode folded!

            float wy = -0.13 + 0.055 * clamp( sig, -1.1, 1.1 );
            vec3 sCol = ( s == 0 ) ? vec3( 0.45, 0.92, 1.00 ) : ( ( s == 1 ) ? vec3( 0.40, 1.00, 0.68 ) : vec3( 1.00, 0.62, 0.28 ) );
            cordGlow += sCol * smoothstep( 0.009, 0.0016, abs( p.y - wy ) ) * 1.15;
        }
    }

    float halo = exp( -115.0 * max( min( dWire, dComp ), 0.0 ) );
    vec3 col = bg * ( 1.0 - 0.38 * clamp( halo, 0.0, 1.0 ) );
    col += cordGlow;
    col += vec3( 0.35, 0.82, 0.98 ) * halo * 0.24;

    col = mix( col, vec3( 0.68, 0.88, 0.98 ), smoothstep( 0.0026 + aa, 0.0026 - aa, dWire ) );
    col = mix( col, vec3( 0.98, 0.90, 0.72 ), smoothstep( aa, -aa, dComp ) );
    col = mix( col, vec3( 1.00, 0.72, 0.32 ), smoothstep( aa, -aa, dNode ) );

    col = applyLabelScreen( col, lblTitle( p, vec2( -0.83, 0.42 ), 0.044 ), 0.044, vec3( 0.98, 0.95, 0.84 ), aa );
    col = applyLabelScreen( col, lblDiff( p, vec2( -0.62, 0.14 ), 0.034 ), 0.034, vec3( 0.56, 0.95, 1.00 ), aa );
    col = applyLabelScreen( col, lblRect( p, vec2( -0.15, 0.14 ), 0.034 ), 0.034, vec3( 0.52, 1.00, 0.74 ), aa );
    col = applyLabelScreen( col, lblFold( p, vec2(  0.30, 0.14 ), 0.034 ), 0.034, vec3( 1.00, 0.72, 0.38 ), aa );
    col = applyLabelScreen( col, lblOut( p, vec2( 0.52, -0.42 ), 0.036 ), 0.036, vec3( 0.98, 0.86, 0.52 ), aa );

    color = vec4( clamp( col, 0.0, 1.0 ), 1.0 );
}
