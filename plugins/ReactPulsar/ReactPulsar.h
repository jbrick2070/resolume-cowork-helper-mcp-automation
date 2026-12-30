#pragma once
#include <FFGLSDK.h>
#include <cmath>

/// React Pulsar - 1967, the lighthouse in the noise (SOURCE plugin, no inputs).
/// CP1919 stacked-ridgeline identity, rendered STATELESS: every frame draws the
/// full stack procedurally - line i = deterministic noise profile f(row_seed,
/// t - i*P) - so no feedback buffer exists (single-pass GLSL law). The front
/// line is born at the bottom and the history recedes upward; front silhouettes
/// occlude the curves behind them. FFT enters via 0-1 scalars only.
class ReactPulsar : public CFFGLPlugin
{
public:
	ReactPulsar();
	~ReactPulsar();

	//CFFGLPlugin
	FFResult InitGL( const FFGLViewportStruct* vp ) override;
	FFResult ProcessOpenGL( ProcessOpenGLStruct* pGL ) override;
	FFResult DeInitGL() override;

	FFResult SetFloatParameter( unsigned int dwIndex, float value ) override;
	float GetFloatParameter( unsigned int index ) override;

private:
	/// A knob as it is drawn, so that hard hits of the music cannot flash the picture: a single hit gets through at once, up
	/// to three a second, and falls softly. Small steps are followed. It starts at the knob and comes to rest on it.
	/// since is the time since the last large rise, one for all knobs, so that two of them cannot take turns.
	struct Slow
	{
		float now = 0.0f;
		bool young = true;
		void To( float to, double dt, float& since )
		{
			if( young )
				now = to, young = false;
			if( to > now + 0.08f && since > 0.32f )
				since = 0.0f;
			if( since < 0.07f )
				now += ( to > now ? to - now : 0.0f ) * static_cast< float >( 1.0 - exp( -dt / 0.02 ) );
			else if( to - now <= 0.08f )
				now += ( to - now ) * static_cast< float >( 1.0 - exp( -dt / 0.16 ) );
			if( fabs( to - now ) < 0.001f )
				now = to;
		}
		/// For a knob that changes the whole picture, where a soft fall would show one more picture after another: up or down
		/// at once, but not more often than some twice a second, and at the same moments as the other knobs.
		void Step( float to, double dt, float& since )
		{
			if( young )
				now = to, young = false;
			if( fabs( to - now ) <= 0.08f )
				now += ( to - now ) * static_cast< float >( 1.0 - exp( -dt / 0.16 ) );
			else if( since > 0.45f )
				now = to, since = 0.0f;
			else if( since == 0.0f )//Another knob has just taken its step.
				now = to;
			if( fabs( to - now ) < 0.001f )
				now = to;
		}
	};
	Slow drawnLevel, drawnPeriod, drawnStack, drawnBeam, drawnDispersion, drawnGlow;
	float since = 1.0f;//!< Seconds since a drawn knob last took a large rise.

	ffglex::FFGLShader shader;  //!< Compiles and links the ridgeline shader program.
	ffglex::FFGLScreenQuad quad;//!< Renders a full screen quad.
	void* home = nullptr;//!< The GL context InitGL was called in.

	float level;     //!< 0-1, global amplitude - the plot breathes; FFT-link this in Resolume.
	float flux;      //!< 0-1, temporal jitter/energy - the plasma lives.
	float period;    //!< 0-1, log scroll rate 0.5-30 lines/s (placard cites the real 1.4 ms-1.34 s range).
	float stack;     //!< 0-1, number of stacked lines, 8-80.
	float beam;      //!< 0-1, line width 1.5-6 px and core gain 0.7-1.6.
	float dispersion;//!< 0-1, per-line low-order subpulse smear (DM homage).
	float glow;      //!< 0-1, exponential halo radius around each line.

	double lastHostTime;//!< hostTime value seen on the previous frame.
	double localTime;   //!< Accumulated plugin clock in seconds.
	double phaseAcc;    //!< Scroll phase integrated CPU-side in double: live Period
	                    //!< changes stay smooth (no Time*rate jump) and float
	                    //!< precision cannot quantize the scroll on overnight runs.
};
