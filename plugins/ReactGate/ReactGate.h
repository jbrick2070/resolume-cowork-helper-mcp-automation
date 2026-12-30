#pragma once
#include <FFGLSDK.h>
#include <cmath>

/// React Gate - 1895 film projection homage.
/// Recreates the mechanical film gate of early cinema: gate weave, vertical
/// judder slips, procedural dust and hairs, shutter flicker, era grading
/// (nitrate / silver / super8), animated grain and trembling frame lines.
class ReactGate : public CFFGLPlugin
{
public:
	ReactGate();
	~ReactGate();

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
	Slow drawnFlicker, drawnEra, drawnMix;
	float since = 1.0f;//!< Seconds since a drawn knob last took a large rise.

	ffglex::FFGLShader shader;  //!< Compiles and links the gate shader program.
	ffglex::FFGLScreenQuad quad;//!< Renders a full screen quad.
	void* home = nullptr;//!< The GL context InitGL was called in.

	float weave;    //!< 0-1, slow sinusoidal frame drift amplitude.
	float judder;   //!< 0-1, probability/strength of vertical frame slips.
	float dust;     //!< 0-1, amount of dust specks and gate hairs.
	float flicker;  //!< 0-1, shutter luminance flicker depth.
	float era;      //!< 0-1, film stock era: nitrate / silver / super8.
	float grain;    //!< 0-1, animated film grain strength.
	float mixAmount;//!< 0-1, dry/wet mix.

	double lastHostTime;//!< hostTime value seen on the previous frame.
	double localTime;   //!< Accumulated plugin clock in seconds.
};
