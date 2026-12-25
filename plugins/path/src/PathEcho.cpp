#include "PathPlugin.h"
#include "shaders.h"
#include <algorithm>
#include <cmath>

/// Feedback inside feedback: a slow memory of the picture bends the fast one.
class PathEcho : public PathEffect
{
public:
	PathEcho() :
		PathEffect( 1, { { "Drive", 0.0f }, { "Memory", 0.5f }, { "Zoom", 0.55f }, { "Turn", 0.5f }, { "Bend", 0.3f }, { "Bleed", 0.0f }, { "Slowness", 0.6f }, { "Mix", 1.0f } } )
	{
	}

protected:
	enum { DRIVE, MEMORY, ZOOM, TURN, BEND, BLEED, SLOWNESS, MIX };

	bool Compile() override
	{
		return PathEffect::Compile() && Build( slowStep, glsl::echo_slow ) && Build( fastStep, glsl::echo_fast ) && Build( out, glsl::echo_out );
	}
	bool Allocate( int w, int h ) override
	{
		return PathEffect::Allocate( w, h ) && fast.Create( w, h, GL_RGBA16F, GL_LINEAR, GL_CLAMP_TO_EDGE )
			   && slow.Create( std::max( 1, w / 4 ), std::max( 1, h / 4 ), GL_RGBA16F, GL_LINEAR, GL_CLAMP_TO_EDGE );
	}
	void Free() override
	{
		PathEffect::Free();
		fast.Release();
		slow.Release();
	}
	void Draw() override
	{
		CopyInput();
		for( int i = StepsAt60(); i > 0; --i )
		{
			Into( slow );
			Use( slowStep, slow.width, slow.height, 0.0f );
			Texture( slowStep, "Fast", 0, fast.Read() );
			Texture( slowStep, "Slow", 1, slow.Read() );
			slowStep.Set( "Rate", 0.5f * std::pow( 0.02f, P( SLOWNESS ) ) );
			Quad();
			slow.Swap();

			Into( fast );
			Use( fastStep, width, height, 0.0f );
			Texture( fastStep, "Input", 0, input.Read() );
			Texture( fastStep, "Fast", 1, fast.Read() );
			Texture( fastStep, "Slow", 2, slow.Read() );
			fastStep.Set( "Keep", 1.0f - 0.3f * std::pow( 0.01f, P( MEMORY ) ) );
			fastStep.Set( "Zoom", std::exp( 0.08f * ( 0.5f - P( ZOOM ) ) ) );
			fastStep.Set( "Turn", 0.08f * ( P( TURN ) - 0.5f ) );
			fastStep.Set( "Bend", 0.06f * P( BEND ) );
			fastStep.Set( "Bleed", P( BLEED ) );
			Quad();
			fast.Swap();
		}
		ToHost();
		Use( out, width, height, 0.0f );
		Texture( out, "Input", 0, input.Read() );
		Texture( out, "Fast", 1, fast.Read() );
		out.Set( "Mix", P( MIX ) );
		Quad();
	}

private:
	ffglex::FFGLShader slowStep, fastStep, out;
	Loop fast, slow;
};

PATH_PLUGIN( PathEcho, "PECH", "Path Echo", FF_EFFECT, "Feedback bent by a slower feedback" )
