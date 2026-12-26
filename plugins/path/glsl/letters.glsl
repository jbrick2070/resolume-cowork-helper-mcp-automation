// Letters and digits drawn by Gemini for this plugin: 0 to 9, then A to Z as 10 to 35.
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
