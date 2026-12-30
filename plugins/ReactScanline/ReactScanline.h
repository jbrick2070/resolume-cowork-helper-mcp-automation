#pragma once
#include <FFGLSDK.h>
#include <cmath>

/// React Scanline - Rutt-Etra style scanline displacement effect.
/// The input image is rebuilt as horizontal scanlines whose vertical position
/// is displaced by the source luminance, producing bright glowing ridges on black.
class ReactScanline : public CFFGLPlugin
{
public:
	ReactScanline();
	~ReactScanline();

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
	Slow drawnDisplace, drawnThickness, drawnGlow, drawnMix;
	double lastHostTime = -1.0;//!< hostTime value seen on the previous frame.
	float since = 1.0f;//!< Seconds since a drawn knob last took a large rise.

	ffglex::FFGLShader shader;  //!< Compiles and links the scanline shader program.
	ffglex::FFGLScreenQuad quad;//!< Renders a full screen quad.
	void* home = nullptr;//!< The GL context InitGL was called in.

	float lines;    //!< 0-1, maps to 16-480 scanlines.
	float displace; //!< 0-1, luminance displacement strength.
	float thickness;//!< 0-1, scanline core thickness relative to line spacing.
	float glow;     //!< 0-1, soft glow falloff around each line.
	float mixAmount;//!< 0-1, dry/wet mix.
};
