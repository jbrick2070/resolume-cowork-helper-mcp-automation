#pragma once
#include <FFGLSDK.h>
#include <cmath>

/// React Anamorphic - 1953 CinemaScope lens homage.
/// Recreates the character of anamorphic projection glass: horizontal
/// blue streak flares from thresholded highlights, de-squeeze stretch with
/// vertical-oval vignetting, radial chromatic fringing and focus breathing.
class ReactAnamorphic : public CFFGLPlugin
{
public:
	ReactAnamorphic();
	~ReactAnamorphic();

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
	};
	Slow drawnStreak, drawnThreshold, drawnSqueeze, drawnMix;
	float since = 1.0f;//!< Seconds since a drawn knob last took a large rise.

	ffglex::FFGLShader shader;  //!< Compiles and links the anamorphic shader program.
	ffglex::FFGLScreenQuad quad;//!< Renders a full screen quad.
	void* home = nullptr;//!< The GL context InitGL was called in.

	float streak;   //!< 0-1, horizontal flare streak length/intensity.
	float threshold;//!< 0-1, luma threshold feeding the streak pass.
	float squeeze;  //!< 0-1, horizontal de-squeeze stretch toward 1.33x plus oval vignette.
	float fringe;   //!< 0-1, radial chromatic aberration, up to ~1.2% at edges.
	float breathe;  //!< 0-1, slow focus-breathing zoom oscillation.
	float mixAmount;//!< 0-1, dry/wet mix.

	double lastHostTime;//!< hostTime value seen on the previous frame.
	double localTime;   //!< Accumulated plugin clock in seconds.
};
