#version 410 core
// Drawn for this plugin by Claude Fable, after docs/SHADER_RECIPES.md.
in vec2 uv;
uniform float Time;
uniform vec2 Size;
uniform float Bass;
uniform float Mids;
uniform float Highs;
uniform sampler2D Sound;
uniform float SoundNow;
out vec4 color;
uniform sampler2D State;

// ---------------------------------------------------------------- the type
// Our own capitals: every letter is at most six strokes, straight or part of a circle, drawn with one round pen.
// Units: the pen's centre runs from 0 (the line the letters stand on) to 6 (their top); round letters reach a little past both.
#define SEG( a, b, c, d ) vec4( a, b, c, d ), vec4( 0.0 )
#define ARC( x, y, r, from, to ) vec4( x, y, r, 0.0 ), vec4( cos( radians( 0.5 * ( ( from ) + ( to ) ) ) ), sin( radians( 0.5 * ( ( from ) + ( to ) ) ) ), cos( radians( 0.5 * ( ( to ) - ( from ) ) ) ), sin( radians( 0.5 * ( ( to ) - ( from ) ) ) ) )
#define NONE vec4( -99.0 ), vec4( 0.0 )
const int GLYPHS = 43;
const vec4 STROKE[ 12 * GLYPHS ] = vec4[](
	/* A */ SEG( 0.0, 0.0, 2.5, 6.05 ), SEG( 2.5, 6.05, 5.0, 0.0 ), SEG( 0.8, 1.8, 4.2, 1.8 ), NONE, NONE, NONE,
	/* B */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 1.55, 6.0 ), SEG( 0.0, 3.2, 1.55, 3.2 ), SEG( 0.0, 0.0, 1.55, 0.0 ), ARC( 1.55, 4.6, 1.4, -90.0, 90.0 ), ARC( 1.55, 1.6, 1.6, -90.0, 90.0 ),
	/* C */ ARC( 3.1, 3.0, 3.1, 42.0, 318.0 ), NONE, NONE, NONE, NONE, NONE,
	/* D */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 1.3, 6.0 ), SEG( 0.0, 0.0, 1.3, 0.0 ), ARC( 1.3, 3.0, 3.0, -90.0, 90.0 ), NONE, NONE,
	/* E */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 3.1, 6.0 ), SEG( 0.0, 3.1, 2.75, 3.1 ), SEG( 0.0, 0.0, 3.2, 0.0 ), NONE, NONE,
	/* F */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 3.0, 6.0 ), SEG( 0.0, 3.0, 2.6, 3.0 ), NONE, NONE, NONE,
	/* G */ ARC( 3.1, 3.0, 3.1, 42.0, 360.0 ), SEG( 6.2, 3.0, 3.6, 3.0 ), NONE, NONE, NONE, NONE,
	/* H */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 4.4, 0.0, 4.4, 6.0 ), SEG( 0.0, 3.05, 4.4, 3.05 ), NONE, NONE, NONE,
	/* I */ SEG( 0.0, 0.0, 0.0, 6.0 ), NONE, NONE, NONE, NONE, NONE,
	/* J */ SEG( 2.95, 6.0, 2.95, 1.45 ), ARC( 1.4, 1.45, 1.55, 200.0, 360.0 ), NONE, NONE, NONE, NONE,
	/* K */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.05, 2.45, 3.9, 6.0 ), SEG( 1.45, 3.72, 4.1, 0.0 ), NONE, NONE, NONE,
	/* L */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 0.0, 3.0, 0.0 ), NONE, NONE, NONE, NONE,
	/* M */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 2.9, 0.9 ), SEG( 2.9, 0.9, 5.8, 6.0 ), SEG( 5.8, 6.0, 5.8, 0.0 ), NONE, NONE,
	/* N */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 4.6, 0.0 ), SEG( 4.6, 0.0, 4.6, 6.0 ), NONE, NONE, NONE,
	/* O */ ARC( 3.1, 3.0, 3.1, 0.0, 360.0 ), NONE, NONE, NONE, NONE, NONE,
	/* P */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 1.5, 6.0 ), SEG( 0.0, 2.8, 1.5, 2.8 ), ARC( 1.5, 4.4, 1.6, -90.0, 90.0 ), NONE, NONE,
	/* Q */ ARC( 3.1, 3.0, 3.1, 0.0, 360.0 ), SEG( 3.8, 1.5, 5.9, -0.6 ), NONE, NONE, NONE, NONE,
	/* R */ SEG( 0.0, 0.0, 0.0, 6.0 ), SEG( 0.0, 6.0, 1.5, 6.0 ), SEG( 0.0, 2.9, 1.5, 2.9 ), ARC( 1.5, 4.45, 1.55, -90.0, 90.0 ), SEG( 1.6, 2.9, 3.5, 0.0 ), NONE,
	/* S */ ARC( 1.48, 4.62, 1.48, 30.0, 270.0 ), ARC( 1.48, 1.52, 1.62, 210.0, 450.0 ), NONE, NONE, NONE, NONE,
	/* T */ SEG( 0.0, 6.0, 4.4, 6.0 ), SEG( 2.2, 6.0, 2.2, 0.0 ), NONE, NONE, NONE, NONE,
	/* U */ SEG( 0.0, 6.0, 0.0, 2.0 ), SEG( 4.2, 6.0, 4.2, 2.0 ), ARC( 2.1, 2.0, 2.1, 180.0, 360.0 ), NONE, NONE, NONE,
	/* V */ SEG( 0.0, 6.0, 2.5, -0.05 ), SEG( 2.5, -0.05, 5.0, 6.0 ), NONE, NONE, NONE, NONE,
	/* W */ SEG( 0.0, 6.0, 1.85, -0.05 ), SEG( 1.85, -0.05, 3.7, 6.0 ), SEG( 3.7, 6.0, 5.55, -0.05 ), SEG( 5.55, -0.05, 7.4, 6.0 ), NONE, NONE,
	/* X */ SEG( 0.0, 0.0, 4.4, 6.0 ), SEG( 0.0, 6.0, 4.4, 0.0 ), NONE, NONE, NONE, NONE,
	/* Y */ SEG( 0.0, 6.0, 2.3, 2.8 ), SEG( 4.6, 6.0, 2.3, 2.8 ), SEG( 2.3, 2.8, 2.3, 0.0 ), NONE, NONE, NONE,
	/* Z */ SEG( 0.0, 6.0, 4.2, 6.0 ), SEG( 4.2, 6.0, 0.0, 0.0 ), SEG( 0.0, 0.0, 4.3, 0.0 ), NONE, NONE, NONE,
	/* 0 */ ARC( 1.7, 4.4, 1.7, 0.0, 180.0 ), ARC( 1.7, 1.6, 1.7, 180.0, 360.0 ), SEG( 0.0, 1.6, 0.0, 4.4 ), SEG( 3.4, 1.6, 3.4, 4.4 ), NONE, NONE,
	/* 1 */ SEG( 2.0, 0.0, 2.0, 6.0 ), SEG( 0.5, 4.7, 2.0, 6.0 ), NONE, NONE, NONE, NONE,
	/* 2 */ ARC( 1.7, 4.4, 1.7, -41.0, 150.0 ), SEG( 2.983, 3.285, 0.1, 0.0 ), SEG( 0.1, 0.0, 3.4, 0.0 ), NONE, NONE, NONE,
	/* 3 */ ARC( 1.65, 4.65, 1.45, -90.0, 155.0 ), ARC( 1.65, 1.55, 1.65, 205.0, 450.0 ), NONE, NONE, NONE, NONE,
	/* 4 */ SEG( 2.6, 6.0, 0.0, 1.7 ), SEG( 0.0, 1.7, 3.5, 1.7 ), SEG( 2.6, 6.0, 2.6, 0.0 ), NONE, NONE, NONE,
	/* 5 */ SEG( 0.6, 6.0, 3.1, 6.0 ), SEG( 0.6, 6.0, 0.42, 3.35 ), ARC( 1.5, 1.8, 1.9, -145.0, 125.0 ), NONE, NONE, NONE,
	/* 6 */ ARC( 1.7, 1.65, 1.75, 0.0, 360.0 ), ARC( 4.95, 1.65, 5.0, 120.0, 180.0 ), NONE, NONE, NONE, NONE,
	/* 7 */ SEG( 0.0, 6.0, 3.4, 6.0 ), SEG( 3.4, 6.0, 1.1, 0.0 ), NONE, NONE, NONE, NONE,
	/* 8 */ ARC( 1.7, 4.65, 1.45, 0.0, 360.0 ), ARC( 1.7, 1.55, 1.65, 0.0, 360.0 ), NONE, NONE, NONE, NONE,
	/* 9 */ ARC( 1.7, 4.35, 1.75, 0.0, 360.0 ), ARC( -1.55, 4.35, 5.0, 300.0, 360.0 ), NONE, NONE, NONE, NONE,
	/* . */ SEG( 0.0, 0.02, 0.0, 0.06 ), NONE, NONE, NONE, NONE, NONE,
	/* , */ SEG( 0.3, 0.1, -0.1, -1.25 ), NONE, NONE, NONE, NONE, NONE,
	/* : */ SEG( 0.0, 0.02, 0.0, 0.06 ), SEG( 0.0, 3.3, 0.0, 3.34 ), NONE, NONE, NONE, NONE,
	/* - */ SEG( 0.0, 2.6, 2.0, 2.6 ), NONE, NONE, NONE, NONE, NONE,
	/* ' */ SEG( 0.15, 6.0, 0.0, 4.8 ), NONE, NONE, NONE, NONE, NONE,
	/* / */ SEG( 0.0, -0.3, 2.6, 6.3 ), NONE, NONE, NONE, NONE, NONE,
	/*   */ NONE, NONE, NONE, NONE, NONE, NONE );
// For every letter: the room to its left, its whole width without the pen's own weight, and the room to its right.
const vec3 METRIC[ GLYPHS ] = vec3[](
	vec3( 0.12, 5.24, 0.12 ), vec3( 0.55, 3.98, 0.28 ), vec3( 0.28, 5.88, 0.20 ), vec3( 0.55, 5.13, 0.28 ), vec3( 0.55, 4.00, 0.25 ),
	vec3( 0.55, 3.70, 0.15 ), vec3( 0.28, 6.88, 0.40 ), vec3( 0.55, 5.50, 0.55 ), vec3( 0.55, 1.10, 0.55 ), vec3( 0.15, 3.65, 0.55 ),
	vec3( 0.55, 4.75, 0.10 ), vec3( 0.55, 3.67, 0.12 ), vec3( 0.55, 6.90, 0.55 ), vec3( 0.55, 5.70, 0.55 ), vec3( 0.28, 6.76, 0.28 ),
	vec3( 0.55, 3.80, 0.15 ), vec3( 0.28, 6.76, 0.28 ), vec3( 0.55, 4.20, 0.15 ), vec3( 0.30, 3.70, 0.30 ), vec3( 0.12, 4.64, 0.12 ),
	vec3( 0.50, 5.20, 0.50 ), vec3( 0.10, 5.20, 0.10 ), vec3( 0.10, 7.60, 0.10 ), vec3( 0.15, 4.70, 0.15 ), vec3( 0.10, 4.80, 0.10 ),
	vec3( 0.25, 4.80, 0.25 ),
	vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ),
	vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ), vec3( 0.45, 4.30, 0.45 ),
	vec3( 0.35, 0.70, 0.35 ), vec3( 0.30, 0.90, 0.35 ), vec3( 0.40, 0.80, 0.40 ), vec3( 0.35, 2.70, 0.35 ), vec3( 0.30, 0.75, 0.30 ),
	vec3( 0.20, 3.00, 0.20 ), vec3( 0.00, 1.50, 0.00 ) );
const float HEAVY = 1.1;//The weight of the pen: the breadth of every stroke.
const float EDGE = 0.9;//How far the dark edge round every letter reaches.
const float FIGURE = 4.3 + HEAVY;//All figures are equally wide, so that a number does not shake while it counts.

const int WIDE = 32;//The longest line, in letters.
//<text>
// Every line of text on the page, letter by letter (0 is A, 26 is the figure 0, 42 is a space); -1 ends a line.
const int LINES = 77;
const int TEXT[ 1069 ] = int[](
	12,0,10,4,42,14,13,4,42,11,14,22,42,18,14,20,13,3,-1,	// 0  MAKE ONE LOW SOUND
	-1,	// 1  
	13,14,22,42,13,14,19,7,8,13,6,-1,	// 2  NOW NOTHING
	5,14,17,42,19,4,13,42,18,4,2,14,13,3,18,-1,	// 3  FOR TEN SECONDS
	7,8,6,7,4,17,-1,	// 4  HIGHER
	-1,	// 5  
	0,13,18,22,4,17,42,19,7,4,42,11,8,13,4,-1,	// 6  ANSWER THE LINE
	-1,	// 7  
	4,21,4,17,24,1,14,3,24,37,-1,	// 8  EVERYBODY,
	0,42,3,8,5,5,4,17,4,13,19,42,13,14,19,4,-1,	// 9  A DIFFERENT NOTE
	2,11,14,18,4,42,24,14,20,17,42,4,24,4,18,-1,	// 10  CLOSE YOUR EYES
	-1,	// 11  
	14,13,4,42,13,14,19,4,36,-1,	// 12  ONE NOTE.
	7,14,11,3,42,8,19,36,-1,	// 13  HOLD IT.
	18,19,0,17,19,42,11,14,22,36,-1,	// 14  START LOW.
	4,13,3,42,7,8,6,7,36,-1,	// 15  END HIGH.
	18,19,0,17,19,42,7,8,6,7,36,-1,	// 16  START HIGH.
	4,13,3,42,11,14,22,36,-1,	// 17  END LOW.
	19,7,17,4,4,42,18,7,14,17,19,42,18,14,20,13,3,18,-1,	// 18  THREE SHORT SOUNDS
	-1,	// 19  
	14,13,4,42,2,11,0,15,36,-1,	// 20  ONE CLAP.
	14,13,11,24,42,14,13,4,36,-1,	// 21  ONLY ONE.
	11,14,22,42,0,13,3,42,7,8,6,7,-1,	// 22  LOW AND HIGH
	0,19,42,19,7,4,42,18,0,12,4,42,19,8,12,4,-1,	// 23  AT THE SAME TIME
	8,6,13,14,17,4,42,19,7,8,18,42,2,0,17,3,-1,	// 24  IGNORE THIS CARD
	-1,	// 25  
	11,14,13,6,4,17,42,19,7,0,13,-1,	// 26  LONGER THAN
	11,0,18,19,42,19,8,12,4,-1,	// 27  LAST TIME
	0,6,0,8,13,-1,	// 28  AGAIN
	-1,	// 29  
	18,0,24,42,18,14,12,4,19,7,8,13,6,-1,	// 30  SAY SOMETHING
	-1,	// 31  
	11,14,22,42,5,14,17,42,14,13,4,42,18,4,2,14,13,3,-1,	// 32  LOW FOR ONE SECOND
	18,8,11,4,13,2,4,42,5,14,17,42,19,4,13,42,18,4,2,14,13,3,18,-1,	// 33  SILENCE FOR TEN SECONDS
	7,8,6,7,42,5,14,17,42,14,13,4,42,18,4,2,14,13,3,-1,	// 34  HIGH FOR ONE SECOND
	19,7,4,42,18,0,12,4,42,19,7,17,4,4,42,18,19,4,15,18,-1,	// 35  THE SAME THREE STEPS
	27,28,42,15,8,19,2,7,42,1,0,13,3,18,42,5,14,17,42,28,42,18,4,2,14,13,3,18,-1,	// 36  12 PITCH BANDS FOR 2 SECONDS
	2,0,13,13,14,19,42,1,4,42,19,4,18,19,4,3,-1,	// 37  CANNOT BE TESTED
	14,13,4,42,15,8,19,2,7,42,5,14,17,42,19,7,17,4,4,42,18,4,2,14,13,3,18,-1,	// 38  ONE PITCH FOR THREE SECONDS
	20,15,42,14,13,4,42,5,8,5,19,7,42,14,5,42,19,7,4,42,18,19,0,21,4,-1,	// 39  UP ONE FIFTH OF THE STAVE
	3,14,22,13,42,14,13,4,42,5,8,5,19,7,42,14,5,42,19,7,4,42,18,19,0,21,4,-1,	// 40  DOWN ONE FIFTH OF THE STAVE
	19,7,17,4,4,37,42,4,0,2,7,42,20,13,3,4,17,42,7,0,11,5,42,0,42,18,4,2,14,13,3,-1,	// 41  THREE, EACH UNDER HALF A SECOND
	14,13,4,42,18,7,14,17,19,42,18,14,20,13,3,37,42,19,7,4,13,42,18,8,11,4,13,2,4,-1,	// 42  ONE SHORT SOUND, THEN SILENCE
	1,14,19,7,42,4,13,3,18,42,14,5,42,19,7,4,42,18,19,0,21,4,42,0,19,42,14,13,2,4,-1,	// 43  BOTH ENDS OF THE STAVE AT ONCE
	13,14,42,2,7,0,13,6,4,42,5,14,17,42,18,8,23,42,18,4,2,14,13,3,18,-1,	// 44  NO CHANGE FOR SIX SECONDS
	11,14,13,6,4,17,42,19,7,0,13,42,19,7,4,42,17,4,2,14,17,3,-1,	// 45  LONGER THAN THE RECORD
	-1,	// 46  
	0,13,24,42,18,14,20,13,3,42,5,14,17,42,7,0,11,5,42,0,42,18,4,2,14,13,3,-1,	// 47  ANY SOUND FOR HALF A SECOND
	4,21,4,13,19,42,18,2,14,17,4,-1,	// 48  EVENT SCORE
	2,0,17,3,-1,	// 49  CARD
	41,27,32,-1,	// 50  /16
	19,4,18,19,38,-1,	// 51  TEST:
	17,14,14,12,-1,	// 52  ROOM
	18,2,17,4,4,13,-1,	// 53  SCREEN
	2,0,17,3,18,-1,	// 54  CARDS
	-1,	// 55  
	13,14,1,14,3,24,42,24,4,19,36,42,19,7,4,42,18,2,17,4,4,13,42,15,11,0,24,18,42,8,13,-1,	// 56  NOBODY YET. THE SCREEN PLAYS IN
	19,7,4,42,17,14,14,12,42,8,18,42,7,4,0,17,3,-1,	// 57  THE ROOM IS HEARD
	11,8,18,19,4,13,8,13,6,-1,	// 58  LISTENING
	13,14,1,14,3,24,36,42,19,7,4,42,18,2,17,4,4,13,42,15,11,0,24,18,36,-1,	// 59  NOBODY. THE SCREEN PLAYS.
	3,14,13,4,42,1,24,42,19,7,4,42,17,14,14,12,-1,	// 60  DONE BY THE ROOM
	3,14,13,4,42,1,24,42,19,7,4,42,18,2,17,4,4,13,-1,	// 61  DONE BY THE SCREEN
	13,14,19,42,3,14,13,4,-1,	// 62  NOT DONE
	19,0,10,4,13,42,14,13,42,19,17,20,18,19,-1,	// 63  TAKEN ON TRUST
	14,15,4,13,42,19,7,4,12,-1,	// 64  OPEN THEM
	5,8,17,18,19,42,19,7,4,42,18,2,17,4,4,13,42,3,17,0,22,18,42,0,42,11,8,13,4,-1,	// 65  FIRST THE SCREEN DRAWS A LINE
	19,14,14,42,11,14,22,-1,	// 66  TOO LOW
	19,14,14,42,7,8,6,7,-1,	// 67  TOO HIGH
	19,7,0,19,42,22,0,18,42,0,42,18,14,20,13,3,-1,	// 68  THAT WAS A SOUND
	8,19,42,12,14,21,4,3,-1,	// 69  IT MOVED
	19,14,14,42,11,14,13,6,-1,	// 70  TOO LONG
	13,14,19,42,4,21,4,17,24,1,14,3,24,-1,	// 71  NOT EVERYBODY
	14,13,11,24,42,11,14,22,-1,	// 72  ONLY LOW
	14,13,11,24,42,7,8,6,7,-1,	// 73  ONLY HIGH
	19,7,0,19,42,8,18,42,13,14,19,42,8,6,13,14,17,8,13,6,42,8,19,-1,	// 74  THAT IS NOT IGNORING IT
	13,4,8,19,7,4,17,42,11,14,22,42,13,14,17,42,7,8,6,7,-1,	// 75  NEITHER LOW NOR HIGH
	19,7,0,19,42,22,0,18,42,19,22,14,-1 );	// 76  THAT WAS TWO
// Where each line begins in that table.
const int START[ LINES ] = int[]( 0, 19, 20, 32, 48, 55, 56, 72, 73, 84, 101, 117, 118, 128, 137, 148, 158, 170, 179, 198, 199, 209, 219, 232, 249, 266, 267, 279, 289, 295, 296, 310, 311, 330, 354, 374, 395, 424, 441, 469, 495, 523, 555, 585, 616, 642, 665, 666, 694, 706, 711, 715, 721, 726, 733, 739, 740, 772, 790, 800, 826, 843, 862, 871, 886, 896, 926, 934, 943, 960, 969, 978, 992, 1001, 1011, 1035, 1056 );
//</text>

// How far a point is from the strokes of one letter. The point is given in the letter's own units.
float glyph( vec2 p, int g )
{
	float d = 99.0;
	for( int k = 0; k < 6; ++k )
	{
		vec4 a = STROKE[ 12 * g + 2 * k ], b = STROKE[ 12 * g + 2 * k + 1 ];
		if( a.x < -90.0 )
			break;
		if( b.x == 0.0 && b.y == 0.0 )
		{
			vec2 ab = a.zw - a.xy, ap = p - a.xy;
			d = min( d, length( ap - ab * clamp( dot( ap, ab ) / max( dot( ab, ab ), 1.0e-6 ), 0.0, 1.0 ) ) );
		}
		else
		{
			//Part of a circle: b.xy points at its middle, b.zw is the cosine and sine of half its opening.
			vec2 q = p - a.xy;
			float len = length( q ), along = dot( q, b.xy );
			if( along >= len * b.z )
				d = min( d, abs( len - a.z ) );
			else
				d = min( d, length( vec2( along, abs( q.x * b.y - q.y * b.x ) ) - a.z * b.zw ) );
		}
	}
	return d;
}

// How far a point is from the lettering of one line of the text table. The line begins at 0 and stands on y = 0.
// Only the letter under the point and its nearest neighbours are looked at.
const float REACH = 1.0;
float lettering( vec2 p, int line, float track )
{
	float d = 99.0, x = 0.0;
	if( p.x < -REACH )
		return d;
	for( int i = 0; i < WIDE; ++i )
	{
		int g = TEXT[ START[ line ] + i ];
		if( g < 0 || p.x < x - REACH )
			break;
		vec3 m = METRIC[ g ];
		float step = m.y + HEAVY + track;
		if( p.x < x + step + REACH )
			d = min( d, glyph( p - vec2( x + m.x + 0.5 * HEAVY, 0.0 ), g ) );
		x += step;
	}
	return d;
}
// The length of a line, from the left edge of its first stroke to the right edge of its last.
float lineWidth( int line, float track )
{
	float x = 0.0, spare = 0.0;
	for( int i = 0; i < WIDE; ++i )
	{
		int g = TEXT[ START[ line ] + i ];
		if( g < 0 )
			break;
		vec3 m = METRIC[ g ];
		x += m.y + HEAVY + track;
		spare = m.z + track;
	}
	return x - spare - METRIC[ max( TEXT[ START[ line ] ], 0 ) ].x;
}

// ---------------------------------------------------------------- the page
const float MARGIN = 9.0;
const vec3 GROUND = vec3( 0.0030, 0.0150, 0.0205 ), WHITE = vec3( 0.90, 0.88, 0.82 ), RED = vec3( 0.80, 0.070, 0.028 ), FRESH = vec3( 1.0, 0.20, 0.07 );
float pixel;//The size of a pixel in page units. The page is 100 units high on a wide screen.
vec2 page;//The size of the page.
vec2 s0;//The lower left corner of the stave,
float sWide, sHigh;//and its size.
bool live;//Whether the scorekeeper (the simulation pass) is there.
float extra;//Small lettering is drawn with a heavier pen, so that it carries across a hall.

float hash( uint n ) { n ^= n >> 16; n *= 0x7feb352dU; n ^= n >> 15; n *= 0x846ca68bU; n ^= n >> 16; return float( n ) * ( 1.0 / 4294967296.0 ); }
float hash2( ivec2 p ) { return hash( uint( p.x ) * 1973U + uint( p.y ) * 9277U + 0x9e3779b9U ); }
float sdSegment( vec2 p, vec2 a, vec2 b ) { vec2 d = b - a; return length( p - a - d * clamp( dot( p - a, d ) / max( dot( d, d ), 1.0e-9 ), 0.0, 1.0 ) ); }

// Lay lettering over the picture: first a dark edge that is deepest at the letter and melts away, then the letter.
// d is the distance in letter units, scale is pixels for one unit.
void lay( inout vec3 c, float d, float scale, vec3 paint, float alpha )
{
	float beyond = d - 0.5 * HEAVY - extra, shade = clamp( 1.0 - beyond / EDGE, 0.0, 1.0 );
	c = mix( c, vec3( 0.0 ), 0.85 * shade * shade * alpha );
	c = mix( c, paint, clamp( 0.5 - beyond * scale, 0.0, 1.0 ) * alpha );
}
// One line of the text table, `cap` high. It stands on at.y; its first stroke begins at at.x, or its last ends there.
void write( inout vec3 c, vec2 P, int line, vec2 at, float cap, bool fromRight, vec3 paint, float alpha )
{
	float unit = cap / ( 6.0 + HEAVY ), track = cap < 4.5 ? 0.55 : 0.0;//Small lettering is set a little wider.
	extra = cap < 4.5 ? 0.16 : 0.0;
	vec2 p = ( P - at ) / unit;
	p.y -= 0.5 * HEAVY;
	if( alpha <= 0.002 || p.y < -2.4 || p.y > 7.6 || TEXT[ START[ line ] ] < 0 )
		return;
	p.x += fromRight ? lineWidth( line, track ) + METRIC[ TEXT[ START[ line ] ] ].x : METRIC[ TEXT[ START[ line ] ] ].x;
	lay( c, lettering( p, line, track ), unit / pixel, paint, alpha );
}
// A number in bold figures whose last figure ends at `at`. It turns over like a counter when the value passes a whole
// number: the old figure leaves upward while the new one comes from below.
void number( inout vec3 c, vec2 P, float value, int least, vec2 at, float cap, vec3 paint, float alpha )
{
	float unit = cap / ( 6.0 + HEAVY );
	extra = cap < 4.5 ? 0.16 : 0.0;
	vec2 p = ( P - at ) / unit;
	p.y -= 0.5 * HEAVY;
	p.x -= 0.45;
	if( alpha <= 0.002 || p.y < -5.5 || p.y > 11.5 || p.x > 0.0 || p.x < -5.0 * FIGURE )
		return;
	float lower = floor( value ), turn = 1.0 - smoothstep( 0.0, 0.22, value - lower );//1: the lower number shows. 0: the higher.
	float cell = floor( -p.x / FIGURE ), tens = pow( 10.0, cell );
	vec2 q = vec2( p.x + ( cell + 1.0 ) * FIGURE - 0.45 - 0.5 * HEAVY, p.y );
	float a = mod( floor( lower / tens ), 10.0 ), b = mod( floor( ( lower + 1.0 ) / tens ), 10.0 );
	bool showA = int( cell ) < least || lower >= tens, showB = int( cell ) < least || lower + 1.0 >= tens;
	if( a == b || turn >= 1.0 )
	{
		if( showA )
			lay( c, glyph( q, 26 + int( a ) ), unit / pixel, paint, alpha );
		return;
	}
	float window = clamp( 1.0 - ( abs( q.y - 3.0 ) - 3.6 ) / 1.6, 0.0, 1.0 );//Figures fade as they leave their line.
	if( showA )
		lay( c, glyph( q + vec2( 0.0, 3.4 * ( 1.0 - turn ) ), 26 + int( a ) ), unit / pixel, paint, alpha * turn * window );
	if( showB )
		lay( c, glyph( q - vec2( 0.0, 3.4 * turn ), 26 + int( b ) ), unit / pixel, paint, alpha * ( 1.0 - turn ) * window );
}
// How many figures a number needs.
float figures( float value ) { return value < 9.5 ? 1.0 : value < 99.5 ? 2.0 : value < 999.5 ? 3.0 : 4.0; }

// ---------------------------------------------------------------- the deck (the same text as in 07_event_score.sim.glsl)
const int ZONE = 0, QUIET = 1, HOLD = 2, SLOPE = 3, COUNT = 4, CHORD = 5, BOTH = 6, ECHO = 7, TRUST = 8, SAME = 9, LONGER = 10, AGAIN = 11;
const int CARDS = 16;
const int KIND[ CARDS ] = int[]( ZONE, QUIET, ZONE, ECHO, CHORD, TRUST, HOLD, SLOPE, SLOPE, COUNT, COUNT, BOTH, SAME, LONGER, AGAIN, ZONE );
const vec4 PARAM[ CARDS ] = vec4[](
	vec4( 0.0, 0.25, 1.0, 0.0 ),//Make one low sound: the zone from, to; seconds.
	vec4( 0.0, 0.0, 10.0, 0.0 ),//Now nothing for ten seconds: seconds.
	vec4( 0.5, 1.0, 1.0, 0.0 ),//Higher.
	vec4( 0.0, 0.0, 0.0, 0.0 ),//Answer the line.
	vec4( 12.0, 0.0, 2.0, 0.0 ),//Everybody, a different note: bands that must sound at once; seconds.
	vec4( 0.0, 0.0, 7.5, 0.0 ),//Close your eyes: seconds until it is taken on trust.
	vec4( 0.075, 0.0, 3.0, 0.0 ),//One note, hold it: how far the pitch may stray; seconds.
	vec4( 1.0, 0.2, 1.0, 0.0 ),//Start low, end high: direction; the climb, as a share of the stave; the least seconds it takes.
	vec4( -1.0, 0.2, 1.0, 0.0 ),//Start high, end low.
	vec4( 3.0, 30.0, 0.0, 0.0 ),//Three short sounds: how many; the longest a short sound may last, in frames; silence after.
	vec4( 1.0, 30.0, 3.0, 0.0 ),//One clap, only one.
	vec4( 0.0, 0.0, 1.0, 0.0 ),//Low and high at the same time: seconds.
	vec4( 0.0, 0.0, 6.0, 0.0 ),//Ignore this card: seconds without change.
	vec4( 0.0, 0.0, 0.0, 0.0 ),//Longer than last time: the seconds come from the record.
	vec4( 0.0, 0.0, 0.0, 0.0 ),//Again: the card before, once more.
	vec4( 0.0, 1.0, 0.5, 0.0 ) );//Say something.
const float SPAN[ CARDS ] = float[]( 12.0, 16.0, 12.0, 14.0, 12.0, 10.0, 14.0, 12.0, 12.0, 12.0, 12.0, 12.0, 10.0, 16.0, 12.0, 10.0 );//Seconds across the stave.
const int ORDER[ CARDS ] = int[]( 0, 1, 7, 2, 11, 15, 14, 12, 8, 13, 4, 5, 3, 9, 6, 10 );//The first time through the deck.
const float ANSWER = 190.0;//Frames the screen takes to draw the line that is to be answered.
const float CAP[ CARDS ] = float[]( 8.0, 8.0, 19.6, 10.0, 8.0, 11.0, 8.0, 8.0, 8.0, 8.0, 8.0, 8.0, 9.5, 8.0, 19.6, 12.0 );//How high each card's first line is set.

// The n-th card of the evening. The first sixteen come in a set order; after that every sixteen are shuffled anew.
int deal( int n )
{
	int round = n / CARDS, i = n - CARDS * round;
	if( round > 0 )
	{
		uint h = uint( round ) * 2654435761U;
		h ^= h >> 15;
		i = int( ( uint( i ) * ( ( h & 7U ) * 2U + 1U ) + ( h >> 8 ) ) & 15U );//An odd step and a shift: every card once.
	}
	return ORDER[ i ];
}
// The three steps of the line that is to be answered: 0 low, 1 middle, 2 high; neighbours differ.
vec3 steps( int n )
{
	uint h = uint( hash( uint( n ) * 7919U + 17U ) * 4096.0 );
	float a = float( h % 3U ), b = mod( a + 1.0 + float( ( h >> 4 ) & 1U ), 3.0 ), c = mod( b + 1.0 + float( ( h >> 6 ) & 1U ), 3.0 );
	return vec3( a, b, c );
}
vec2 zone( float z ) { return z < 0.5 ? vec2( 0.0, 0.25 ) : z < 1.5 ? vec2( 0.25, 0.5 ) : vec2( 0.5, 1.0 ); }

// ---------------------------------------------------------------- the sound
int head() { return int( SoundNow < 1.0 ? floor( 64.0 * fract( SoundNow ) ) : mod( floor( SoundNow ), 64.0 ) ); }
float heard( int age, int row ) { return texelFetch( Sound, ivec2( ( head() - age + 128 ) % 64, clamp( row, 0, 31 ) ), 0 ).r; }
// The sound picture between its columns and rows, without steps.
float heardSoft( float age, float row )
{
	float a = clamp( age, 0.0, 62.0 ), r = clamp( row, 0.0, 31.0 );
	int k = int( a ), j = int( r );
	vec2 w = smoothstep( 0.0, 1.0, vec2( a - float( k ), r - float( j ) ) );
	return mix( mix( heard( k, j ), heard( k + 1, j ), w.x ), mix( heard( k, j + 1 ), heard( k + 1, j + 1 ), w.x ), w.y );
}

// ---------------------------------------------------------------- what the scorekeeper knows about a card
struct Card
{
	int card, n, e;//Which card of the deck it is, the how-manieth of the evening, and the card whose test it uses ("again").
	float span, f, phase, p, g;//Frames across the stave; frames it has been open; 0 open, 1 the screen plays, 2 room, 3 screen, 4 nobody, 5 trust; how much is earned; frames in this state.
	vec2 anchor;//Where an attempt began: seconds, pitch. (For a card that counts: x is the frames since the number changed.)
	float aux, wasHeard;
	vec4 events;//The seconds of up to three things that happened, and how many.
	float seconds, patience, begun, first;//What the test asks for; how long the screen waits; when it began to play; whether the room was sounding at the start.
};
Card bank( int x )
{
	vec4 b0 = texelFetch( State, ivec2( x, 0 ), 0 ), b1 = texelFetch( State, ivec2( x + 1, 0 ), 0 ), b2 = texelFetch( State, ivec2( x + 2, 0 ), 0 );
	vec4 b3 = texelFetch( State, ivec2( x + 3, 0 ), 0 ), b4 = texelFetch( State, ivec2( x + 4, 0 ), 0 );
	return Card( int( b0.x ), int( b0.y ), int( b0.z ), b0.w, b1.x, b1.y, b1.z, b1.w, b2.xy, b2.z, b2.w, b3, b4.x, b4.y, b4.z, b4.w );
}
// Without the scorekeeper a card is only a matter of the clock: the n-th card, f frames old, nothing judged.
Card byClock( int n, float f )
{
	int card = deal( n ), e = card;
	if( KIND[ e ] == AGAIN )
		e = n > 0 && KIND[ deal( n - 1 ) ] != AGAIN ? deal( n - 1 ) : 0;
	int kind = KIND[ e ];
	vec2 anchor = vec2( kind == COUNT || kind == ECHO ? 1000.0 : f / 60.0, kind == SLOPE ? ( PARAM[ e ].x > 0.0 ? 0.14 : 0.74 ) : 0.4 );
	return Card( card, n, e, 840.0, f, 0.0, 0.0, 0.0, anchor, 0.0, 0.0, vec4( 0.0 ), kind == LONGER ? 2.5 : PARAM[ e ].z, 1.0e6, -1.0, 0.0 );
}
// The pens at frame i of a card: x where the room's pen was, y how hard it pressed, z how broad the sound was, w where the
// screen's own pen was (-1: lifted). Without the scorekeeper only the last second is known, straight from the sound picture.
vec4 trace( int i, int row, float f )
{
	if( i < 0 || float( i ) > f - 0.5 )
		return vec4( 0.3, 0.0, 0.0, -1.0 );
	if( live )
		return texelFetch( State, ivec2( i, row ), 0 );
	int age = int( f ) - 1 - i;
	if( age > 61 || row != 2 )
		return vec4( 0.3, 0.0, 0.0, -1.0 );
	float top = 0.0, sum = 0.0, at = 0.0, plain = 0.0, plainAt = 0.0, plainSquare = 0.0;
	for( int r = 3; r < 32; ++r )
	{
		float v = heard( age, r ), w = v * v, y = float( r );
		top = max( top, v );
		sum += w;
		at += w * y;
		plain += v;
		plainAt += v * y;
		plainSquare += v * y * y;
	}
	float centre = plainAt / max( plain, 1.0e-6 );
	return vec4( clamp( ( at / max( sum, 1.0e-6 ) - 3.0 ) / 26.0, 0.0, 1.0 ), smoothstep( 0.04, 0.12, top ),
		sqrt( max( plainSquare / max( plain, 1.0e-6 ) - centre * centre, 0.0 ) ) / 26.0, -1.0 );
}

// ---------------------------------------------------------------- the stave
// A box on the stave, from lo to hi (seconds, pitch), leaning by `lean` (pitch a second). What the card asks for is drawn in
// pale dashes; what has been earned of it, up to the second `earned`, is inked: hatched, or (a box that is to stay empty)
// only its outline is drawn firm. A box ends where the stave ends.
void box( inout vec3 c, vec2 Q, float ax, vec2 lo, vec2 hi, float lean, float earned, bool hatched, vec3 ink, float alpha )
{
	float across = sWide / ax, from = lo.x;
	lo.x = clamp( lo.x, 0.0, across );
	hi.x = clamp( hi.x, 0.0, across );
	if( hi.x - lo.x < 0.03 )
		return;
	vec2 a = s0 + vec2( lo.x * ax, lo.y * sHigh ), b = s0 + vec2( hi.x * ax, hi.y * sHigh );
	float tilt = lean * sHigh / ax, squash = inversesqrt( 1.0 + tilt * tilt );
	vec2 R = vec2( Q.x, Q.y - tilt * ( Q.x - s0.x - from * ax ) ), q = abs( R - 0.5 * ( a + b ) ) - 0.5 * ( b - a );
	q.y *= squash;
	float d = max( q.x, q.y );
	if( d > 0.5 )
		return;
	float inside = clamp( 0.5 - d / pixel, 0.0, 1.0 );
	float thin = clamp( 0.5 - ( abs( d ) - 0.07 ) / pixel, 0.0, 1.0 ), firm = clamp( 0.5 - ( abs( d ) - 0.13 ) / pixel, 0.0, 1.0 );
	float along = q.x > q.y ? R.y : Q.x;
	float dash = clamp( 0.5 - ( abs( fract( along / 1.2 ) - 0.5 ) - 0.27 ) * 1.2 / pixel, 0.0, 1.0 );
	float done = clamp( 0.5 + ( s0.x + earned * ax - Q.x ) / pixel, 0.0, 1.0 );
	float hatch = hatched ? clamp( 0.5 - ( abs( fract( ( Q.x + Q.y ) / 1.4 ) - 0.5 ) - 0.15 ) * 1.4 / ( 1.414 * pixel ), 0.0, 1.0 ) : 0.0;
	c = mix( c, WHITE, alpha * ( 1.0 - done ) * max( 0.035 * inside, 0.65 * thin * dash ) );
	c = mix( c, ink, alpha * done * max( inside * ( hatched ? 0.10 + ( ink.g > 0.5 ? 0.9 : 0.5 ) * hatch : 0.07 ), firm ) );
}

// What the scorekeeper says, above the stave. Verdicts for the room are said in the room's colour.
void remarkLine( inout vec3 c, vec2 Q, float code, float count, float alpha )
{
	if( code < 0.5 || alpha <= 0.002 )
		return;
	int line = 55 + int( code );
	vec2 at = vec2( MARGIN, s0.y + sHigh + 3.6 );
	vec3 paint = code == 5.0 || code == 8.0 ? FRESH : WHITE;
	write( c, Q, line, at, 3.6, false, paint, alpha );
	if( code == 1.0 )
		number( c, Q, count, 1, at + vec2( 3.6 / ( 6.0 + HEAVY ) * ( lineWidth( line, 0.55 ) + FIGURE + 2.2 ), 0.0 ), 3.6, WHITE, alpha );
}

// Everything that belongs to one card: its form and its lines on the stave, its words, its figures. A card that comes or
// goes is drawn a little to the side (`slide`) and thinner (`alpha`); the page itself never moves.
void show( inout vec3 c, vec2 P, Card s, int row, float slide, float alpha, bool current, vec4 ear, vec4 remark )
{
	if( alpha <= 0.002 )
		return;
	vec2 Q = vec2( P.x - slide, P.y );
	int kind = KIND[ s.e ];
	vec4 par = PARAM[ s.e ];
	float tp = s.f / 60.0, across = s.span / 60.0, ax = sWide / across;//Where the pen is, in seconds; page units for a second.
	bool decided = s.phase > 1.5, byScreen = s.phase == 1.0 || s.phase == 3.0, open = current && !decided;
	vec3 ink = byScreen ? WHITE : RED;
	vec3 pattern = steps( s.n );
	float wait = kind == ECHO ? ANSWER : 0.0;

	// ---- the stave of this card
	if( Q.y > s0.y - 3.0 && Q.y < s0.y + sHigh + 2.0 && Q.x > s0.x - 2.0 && Q.x < s0.x + sWide + 2.0 )
	{
		float t = ( Q.x - s0.x ) / ax, y = ( Q.y - s0.y ) / sHigh;
		//A tick for every second, a longer one for every fifth.
		float k = floor( t + 0.5 );
		if( k >= 0.0 && k <= across + 0.01 && Q.y < s0.y - 0.55 && Q.y > s0.y - ( mod( k, 5.0 ) < 0.5 ? 2.1 : 1.3 ) )
			c = mix( c, WHITE, alpha * 0.45 * clamp( 0.5 - ( abs( t - k ) * ax - 0.06 ) / pixel, 0.0, 1.0 ) );

		//Where the card wants the sound: a pale band across the whole stave.
		if( ( ( kind == ZONE && par.y - par.x < 0.9 ) || kind == BOTH ) && y > 0.0 && y < 1.0 && t > 0.0 && t < across )
			c = mix( c, WHITE, alpha * 0.05 * ( kind == BOTH ? step( 0.25, abs( y - 0.375 ) - 0.125 + 0.25 ) * ( y < 0.25 || y > 0.5 ? 1.0 : 0.0 ) : step( par.x, y ) * step( y, par.y ) ) );
		//The form the card asks for.
		float T = s.seconds, t0 = tp - s.p * T;
		if( kind == ZONE )
			box( c, Q, ax, vec2( t0, par.x ), vec2( t0 + T, par.y ), 0.0, tp, true, ink, alpha );
		else if( kind == QUIET )
			box( c, Q, ax, vec2( t0, 0.0 ), vec2( t0 + T, 1.0 ), 0.0, tp, false, ink, alpha );
		else if( kind == HOLD )
			box( c, Q, ax, vec2( t0, s.anchor.y - par.x ), vec2( t0 + T, s.anchor.y + par.x ), 0.0, tp, true, ink, alpha );
		else if( kind == LONGER )
			box( c, Q, ax, vec2( t0, s.anchor.y - 0.06 ), vec2( t0 + T, s.anchor.y + 0.06 ), 0.0, tp, true, ink, alpha );
		else if( kind == CHORD )
			box( c, Q, ax, vec2( t0, 0.0 ), vec2( t0 + T, 1.0 ), 0.0, tp, true, ink, alpha );
		else if( kind == BOTH )
		{
			box( c, Q, ax, vec2( t0, 0.0 ), vec2( t0 + T, 0.25 ), 0.0, tp, true, ink, alpha );
			box( c, Q, ax, vec2( t0, 0.5 ), vec2( t0 + T, 1.0 ), 0.0, tp, true, ink, alpha );
		}
		else if( kind == SLOPE )
		{
			//A ramp from where the breath was lowest to this moment. The line has to meet its far end.
			float reach = max( tp - s.anchor.x, 1.5 );
			box( c, Q, ax, vec2( s.anchor.x, s.anchor.y - 0.05 ), vec2( s.anchor.x + reach, s.anchor.y + 0.05 ), par.x * par.y / reach, s.anchor.x + reach * s.p, true, ink, alpha );
		}
		else if( kind == COUNT )
		{
			float last = tp;
			for( int j = 0; j < int( par.x ); ++j )
			{
				bool got = float( j ) < min( s.events.w, par.x );
				float tj = got ? s.events[ j ] : tp + 0.5 + 0.7 * ( float( j ) - s.events.w );
				box( c, Q, ax, vec2( tj, 0.08 ), vec2( tj + 0.3, 0.92 ), 0.0, got ? 1.0e3 : -1.0, true, ink, alpha );
				last = tj + 0.3;
			}
			if( par.z > 0.0 )
				box( c, Q, ax, vec2( last + 0.15, 0.0 ), vec2( last + 0.15 + par.z, 1.0 ), 0.0, s.events.w > 0.5 ? tp : -1.0, false, ink, alpha );
		}
		else if( kind == ECHO && s.f >= ANSWER )
		{
			for( int j = 0; j < 3; ++j )
			{
				vec2 z = zone( pattern[ j ] );
				float behind = float( j ) - s.events.w;//Below zero: this step has been answered. Zero: it is being answered.
				float tj = behind < 0.0 ? s.events[ j ] - 0.4 : tp - 0.4 * s.aux + 0.55 * behind;
				box( c, Q, ax, vec2( tj, z.x ), vec2( tj + 0.4, z.y ), 0.0, behind < 0.0 ? 1.0e3 : behind < 0.5 ? tp : -1.0, true, ink, alpha );
			}
		}

		//The last second, straight from the sound picture: wet ink behind the pen, out of which the line is drawn.
		float age = ( tp - t ) * 60.0;
		if( open && age > 0.0 && age < 62.0 && y > 0.0 && y < 1.0 )
			c = mix( c, FRESH, alpha * 0.4 * heardSoft( age, 3.0 + 26.0 * y ) * pow( 1.0 - age / 62.0, 1.5 ) );

		//The lines. The room's is a brush: it presses down when a sound begins, and it is broad where many pitches sound at once.
		float fi = t * 60.0 - 1.0, step = ax / 60.0;
		int i = int( floor( fi ) );
		float between = fi - float( i );
		vec4 A = trace( i - 1, row, s.f ), B = trace( i, row, s.f ), C = trace( i + 1, row, s.f ), D = trace( i + 2, row, s.f );
		float rB = B.y * ( 0.17 + 9.0 * B.z ), rC = C.y * ( 0.17 + 9.0 * C.z ), yB = s0.y + sHigh * B.x, yC = s0.y + sHigh * C.x;
		float upper = ( Q.y - mix( yB + rB, yC + rC, between ) ) * inversesqrt( 1.0 + ( yC + rC - yB - rB ) * ( yC + rC - yB - rB ) / ( step * step ) );
		float lower = ( mix( yB - rB, yC - rC, between ) - Q.y ) * inversesqrt( 1.0 + ( yC - rC - yB + rB ) * ( yC - rC - yB + rB ) / ( step * step ) );
		float stroke = clamp( 0.5 - max( upper, lower ) / pixel, 0.0, 1.0 ) * clamp( 2.0 * mix( rB, rC, between ) / pixel, 0.0, 1.0 );
		c = mix( c, mix( RED, FRESH, open ? clamp( 1.0 - age / 50.0, 0.0, 1.0 ) : 0.0 ), alpha * stroke );
		//The screen's own line is ruled: a white bar with square steps, as broad as a marker. For a chord it rules four lines, for both ends two.
		int rules = kind == CHORD ? 4 : kind == BOTH ? 2 : 1;
		vec2 here = vec2( Q.x - s0.x, Q.y - s0.y );
		float ruled = 99.0;
		for( int j = 0; j < rules; ++j )
		{
			float shift = sHigh * ( rules == 4 ? 0.25 * float( j ) - 0.375 : rules == 2 ? 0.625 * float( j ) - 0.375 : 0.0 );
			vec2 a = vec2( float( i ) * step, sHigh * A.w + shift ), b = vec2( float( i + 1 ) * step, sHigh * B.w + shift );
			vec2 d = vec2( float( i + 2 ) * step, sHigh * C.w + shift ), e = vec2( float( i + 3 ) * step, sHigh * D.w + shift );
			if( A.w >= 0.0 && B.w >= 0.0 ) ruled = min( ruled, sdSegment( here, a, b ) );
			if( B.w >= 0.0 && C.w >= 0.0 ) ruled = min( ruled, sdSegment( here, b, d ) );
			if( C.w >= 0.0 && D.w >= 0.0 ) ruled = min( ruled, sdSegment( here, d, e ) );
		}
		c = mix( c, vec3( 0.0 ), alpha * 0.75 * clamp( 0.5 - ( ruled - 0.85 ) / pixel, 0.0, 1.0 ) );
		c = mix( c, vec3( 1.0, 0.98, 0.93 ), alpha * clamp( 0.5 - ( ruled - 0.5 ) / pixel, 0.0, 1.0 ) );

		//The pen: a hairline at this moment, and a point where the sound is.
		if( current )
		{
			float xp = s0.x + tp * ax;
			if( Q.y > s0.y - 2.1 && Q.y < s0.y + sHigh + 1.2 )
				c = mix( c, WHITE, alpha * ( decided ? 0.25 : 0.6 ) * clamp( 0.5 - ( abs( Q.x - xp ) - 0.05 ) / pixel, 0.0, 1.0 ) );
			float own = trace( int( s.f ) - 1, row, s.f ).w;//Where the screen's own pen is, if it is down.
			if( !decided && ( own < 0.0 || rules == 1 ) )
			{
				//The room's point is a ring that fills with ink when there is a sound. The screen's is plain white.
				float wet = own < 0.0 ? ear.y : 1.0, d = length( Q - vec2( xp, s0.y + sHigh * ( own < 0.0 ? ear.x : own ) ) );
				c = mix( c, vec3( 0.0 ), alpha * 0.7 * clamp( 0.5 - ( d - 0.95 ) / pixel, 0.0, 1.0 ) );
				c = mix( c, own < 0.0 ? mix( WHITE, FRESH, wet ) : WHITE, alpha * clamp( 0.5 - ( d - 0.65 ) / pixel, 0.0, 1.0 ) );
				c = mix( c, GROUND, alpha * ( 1.0 - wet ) * clamp( 0.5 - ( d - 0.36 ) / pixel, 0.0, 1.0 ) );
			}
		}
	}

	// ---- the words of this card
	//A card with few words says them large: no two cards need look alike.
	float top = page.y - 13.5, second = top - 19.6, cap = CAP[ s.card ];
	write( c, Q, 2 * s.card, vec2( MARGIN, top - cap ), cap, false, WHITE, alpha );
	write( c, vec2( P.x - 1.25 * slide, P.y ), 2 * s.card + 1, vec2( MARGIN, second ), 8.0, false, WHITE, alpha );
	//Top left: the number of the card. Top right: the name of its test.
	if( P.y > page.y - 9.0 && P.y < page.y - 3.0 )
	{
		float small = 2.8, unit = small / ( 6.0 + HEAVY ), right = page.x - MARGIN, base = page.y - 7.4;
		write( c, Q, 32 + s.e, vec2( right, base ), small, true, WHITE, alpha );
		write( c, Q, 51, vec2( right - unit * lineWidth( 32 + s.e, 0.55 ) - 2.0, base ), small, true, WHITE, 0.7 * alpha );
		write( c, Q, 49, vec2( MARGIN, base ), small, false, WHITE, 0.7 * alpha );
		number( c, Q, float( s.card + 1 ), 2, vec2( MARGIN + 16.6, base ), small, WHITE, alpha );
		write( c, Q, 50, vec2( MARGIN + 17.4, base ), small, false, WHITE, 0.7 * alpha );
	}
	//Above the stave: what the scorekeeper says. A new remark comes up from below while the one before sinks away.
	float base = s0.y + sHigh + 3.6;
	if( P.y > base - 4.0 && P.y < base + 7.0 )
	{
		float count = ( s.patience - min( ear.w, s.f - wait ) ) / 60.0 + 1.0;
		if( !live )
			remarkLine( c, Q, current ? 3.0 : 0.0, 0.0, alpha );
		else if( !current )
			remarkLine( c, Q, s.phase == 4.0 && kind == COUNT && par.x < 1.5 && s.events.w > 1.5 ? 21.0 : s.phase + 3.0, 0.0, alpha );
		else
		{
			float a = clamp( remark.z / 12.0, 0.0, 1.0 );
			a = a * a * ( 3.0 - 2.0 * a );
			remarkLine( c, Q + vec2( 0.0, 2.0 * a ), remark.y, count, alpha * ( 1.0 - a ) );
			remarkLine( c, Q - vec2( 0.0, 2.0 * ( 1.0 - a ) ), remark.x, count, alpha * a );
		}
	}
	//Top right, large: what is still to do, in figures.
	float figure = -1.0;
	if( kind == QUIET || kind == SAME || kind == HOLD || kind == LONGER )
		figure = ( 1.0 - s.p ) * s.seconds;
	else if( kind == COUNT )
		figure = max( par.x - s.events.w, 0.0 ) + 0.3 * clamp( 1.0 - s.anchor.x / 18.0, 0.0, 1.0 );
	else if( kind == ECHO )
		figure = 3.0 - s.events.w + 0.3 * clamp( 1.0 - s.anchor.x / 18.0, 0.0, 1.0 );
	if( figure >= 0.0 )
		number( c, vec2( P.x - 0.6 * slide, P.y ), figure, 1, vec2( page.x - MARGIN, second ), 19.6, WHITE, alpha );
}

void main()
{
	float u = min( Size.y / 100.0, Size.x / 150.0 );
	pixel = 1.0 / u;
	page = Size / u;
	vec2 P = uv * page;
	s0 = vec2( MARGIN, 21.0 );
	sWide = page.x - 2.0 * MARGIN;
	sHigh = clamp( page.y - 73.0, 26.0, 1.1 * sWide );
	live = textureSize( State, 0 ).y > 8;

	Card now, was;
	vec4 ear = vec4( 0.3, 0.0, 0.0, 0.0 ), tally = vec4( 0.0 ), remark = vec4( 3.0, 0.0, 1000.0, 0.0 );
	if( live )
	{
		now = bank( 0 );
		was = bank( 8 );
		ear = texelFetch( State, ivec2( 16, 0 ), 0 );
		tally = texelFetch( State, ivec2( 17, 0 ), 0 );
		remark = texelFetch( State, ivec2( 20, 0 ), 0 );
	}
	else
	{
		int n = int( floor( Time / 14.0 ) );
		now = byClock( n, ( Time - 14.0 * float( n ) ) * 60.0 );
		was = byClock( max( n - 1, 0 ), 840.0 );
		was.phase = n > 0 ? 4.0 : 0.0;
		vec4 pen = trace( int( now.f ) - 1, 2, now.f );
		ear = vec4( pen.x, pen.y, 0.0, 0.0 );
	}

	// ---- the ground: one deep colour, a little darker towards the corners. It never changes.
	vec2 v = ( uv - 0.5 ) * vec2( 1.1, 1.3 );
	vec3 c = GROUND * ( 1.1 - 0.5 * dot( v, v ) );

	// ---- what stays: the rules of the stave with a tick for every band of pitch, the head of the page, the ledger
	if( P.x > s0.x - 1.6 && P.x < s0.x + sWide + 0.2 && P.y > s0.y - 0.3 && P.y < s0.y + sHigh + 0.3 )
	{
		float y = ( P.y - s0.y ) / sHigh, k = floor( 4.0 * y + 0.5 ), r = floor( 26.0 * y + 0.5 );
		if( P.x > s0.x )
			c = mix( c, WHITE, 0.3 * clamp( 0.5 - ( abs( y - 0.25 * k ) * sHigh - 0.055 ) / pixel, 0.0, 1.0 ) );
		else if( P.x < s0.x - 0.45 && P.x > s0.x - ( mod( r, 13.0 ) < 0.5 ? 1.5 : 1.0 ) )
			c = mix( c, WHITE, 0.35 * clamp( 0.5 - ( abs( y - r / 26.0 ) * sHigh - 0.045 ) / pixel, 0.0, 1.0 ) );
	}
	//The drawing: every line of the evening stays on the stave and pales slowly. The room's ink is red, the screen's chalk.
	if( live && P.x > s0.x && P.x < s0.x + sWide && P.y > s0.y && P.y < s0.y + sHigh )
	{
		vec2 a = vec2( ( P.x - s0.x ) / sWide * 1280.0, ( P.y - s0.y ) / sHigh * 128.0 ) - 0.5, w = fract( a );
		ivec2 i = ivec2( floor( a ) ), lo = ivec2( 0, 8 ), hi = ivec2( 1279, 135 );
		vec2 kept = mix( mix( texelFetch( State, clamp( i + ivec2( 0, 8 ), lo, hi ), 0 ).rg, texelFetch( State, clamp( i + ivec2( 1, 8 ), lo, hi ), 0 ).rg, w.x ),
			mix( texelFetch( State, clamp( i + ivec2( 0, 9 ), lo, hi ), 0 ).rg, texelFetch( State, clamp( i + ivec2( 1, 9 ), lo, hi ), 0 ).rg, w.x ), w.y );
		c = mix( c, 0.5 * RED, 0.62 * kept.r );
		c = mix( c, 0.42 * WHITE, 0.7 * kept.g );
	}
	float head = page.y - 9.6, foot = 14.6;
	if( P.x > MARGIN && P.x < page.x - MARGIN )
		c = mix( c, WHITE, 0.35 * clamp( 0.5 - ( min( abs( P.y - head ), abs( P.y - foot ) ) - 0.055 ) / pixel, 0.0, 1.0 ) );

	// ---- the cards: the one before leaves to the left, then the one on show comes from the right
	float tau = now.f / 60.0, come = clamp( ( tau - 0.5 ) / 0.65, 0.0, 1.0 ), go = clamp( tau / 0.6, 0.0, 1.0 );
	if( was.phase > 1.5 && go < 1.0 )
		show( c, P, was, 3, -13.0 * go * go, 1.0 - go * go * ( 3.0 - 2.0 * go ), false, ear, remark );
	show( c, P, now, 2, 13.0 * ( 1.0 - come ) * ( 1.0 - come ) * ( 1.0 - come ), come * come * ( 3.0 - 2.0 * come ), true, ear, remark );

	// ---- the ledger: the two sums, and a mark for every card of the evening, in order
	float done = float( now.n ) + ( now.phase > 1.5 ? 1.0 : 0.0 ), fresh = now.phase > 1.5 ? clamp( now.g / 24.0, 0.0, 1.0 ) : 1.0;
	if( P.y < foot - 0.8 )
	{
		float room = tally.x + tally.w, screen = tally.y, unit = 5.2 / ( 6.0 + HEAVY );
		if( fresh < 1.0 && ( now.phase == 2.0 || now.phase == 5.0 ) ) room += 0.3 * fresh - 1.0;
		if( fresh < 1.0 && now.phase == 3.0 ) screen += 0.3 * fresh - 1.0;
		if( live )
		{
			write( c, P, 52, vec2( MARGIN, 10.6 ), 2.5, false, FRESH, 1.0 );
			write( c, P, 53, vec2( MARGIN + 19.0, 10.6 ), 2.5, false, WHITE, 1.0 );
			number( c, P, room, 1, vec2( MARGIN + unit * ( FIGURE * figures( room ) - 0.45 ), 3.6 ), 5.2, FRESH, 1.0 );
			number( c, P, screen, 1, vec2( MARGIN + 19.0 + unit * ( FIGURE * figures( screen ) - 0.45 ), 3.6 ), 5.2, WHITE, 1.0 );
		}
		else
		{
			write( c, P, 54, vec2( MARGIN, 10.6 ), 2.5, false, WHITE, 1.0 );
			number( c, P, done, 1, vec2( MARGIN + unit * ( FIGURE * figures( done ) - 0.45 ), 3.6 ), 5.2, WHITE, 1.0 );
		}
		//The marks stand in fives. When the row is full the whole tally is drawn narrower, so that the evening always fits.
		const float EACH = 1.55, FIVE = 5.0 * EACH + 1.5;
		float x0 = MARGIN + 44.0, shown = min( done, 600.0 ), skipped = done - shown;
		float need = ( shown - 1.0 + fresh ) * EACH + floor( max( shown - 1.0, 0.0 ) / 5.0 ) * 1.5 + 0.5;
		float narrow = min( 1.0, ( page.x - MARGIN - x0 ) / max( need, 1.0 ) );
		float X = ( P.x - x0 ) / narrow + 0.5 * ( EACH - 0.6 ), group = floor( X / FIVE ), within = floor( ( X - group * FIVE ) / EACH );
		float index = skipped + 5.0 * group + within;
		if( X >= 0.0 && within < 5.0 && index < done && P.y > 3.0 && P.y < 13.6 )
		{
			float who = 3.0, grow = 1.0;
			if( live && index == float( now.n ) )
			{
				who = now.phase;
				grow = fresh;
			}
			else if( live )
				who = texelFetch( State, ivec2( int( mod( index, 1280.0 ) ), 1 ), 0 ).x;
			float brim = 0.36 * narrow, tall = who == 4.0 ? 2.0 : 9.2;//A card nobody did leaves only a stub.
			vec2 m = vec2( ( X - group * FIVE - ( within + 0.5 ) * EACH ) * narrow, P.y - 3.6 );
			float d = sdSegment( m, vec2( 0.0, brim ), vec2( 0.0, brim + ( tall - 2.0 * brim ) * grow ) ) - brim;
			vec3 paint = !live ? mix( GROUND, WHITE, 0.6 ) : who == 3.0 ? WHITE : who == 4.0 ? mix( GROUND, WHITE, 0.55 ) : RED;
			c = mix( c, vec3( 0.0 ), 0.6 * clamp( 0.5 - ( d - 0.16 ) / pixel, 0.0, 1.0 ) );
			if( who == 5.0 && narrow > 0.5 )
				c = mix( c, paint, clamp( 0.5 - ( abs( d + 0.09 ) - 0.09 ) / pixel, 0.0, 1.0 ) );//Taken on trust: a hollow mark.
			else
				c = mix( c, paint, clamp( 0.5 - d / pixel, 0.0, 1.0 ) );
		}
	}

	//Encode once, then a little noise in the last bit so that the ground does not band.
	color = vec4( pow( clamp( c, 0.0, 1.0 ), vec3( 1.0 / 2.2 ) ) + ( hash2( ivec2( gl_FragCoord.xy ) ) - 0.5 ) / 255.0, 1.0 );
}
