#include "PathPlugin.h"
#include "shaders.h"
#include <cmath>

/// Julia sets whose constant walks the edge of the Mandelbrot set.
class PathEscape : public PathPlugin
{
public:
	PathEscape() :
		PathPlugin( 0, { { "Drive", 0.0f }, { "Orbit", 0.3f }, { "Speed", 0.25f }, { "Offset", 0.4f }, { "Zoom", 0.25f }, { "Turn", 0.0f }, { "Bands", 0.4f }, { "Trap", 0.4f }, { "Palette", 0.4f } } )
	{
	}

protected:
	enum { DRIVE, ORBIT, SPEED, OFFSET, ZOOM, TURN, BANDS, TRAP };

	bool Compile() override { return Build( julia, glsl::escape ); }
	void Draw() override
	{
		const double tau = 6.283185307179586, speed = P( SPEED ) * P( SPEED );
		ToHost();
		Use( julia, width, height, float( Drift( 0, 2.0 * speed ) ) );
		julia.Set( "Orbit", float( std::fmod( tau * P( ORBIT ) + Drift( 1, 0.35 * speed ), tau ) ) );
		julia.Set( "Offset", -0.05f + 0.15f * P( OFFSET ) );
		julia.Set( "Zoom", 3.2f * std::pow( 0.08f, P( ZOOM ) ) );
		julia.Set( "Turn", float( tau * P( TURN ) + Drift( 2, 0.12 * speed ) ) );
		julia.Set( "Bands", P( BANDS ) );
		julia.Set( "Trap", P( TRAP ) );
		Quad();
	}

private:
	ffglex::FFGLShader julia;
};

PATH_PLUGIN( PathEscape, "PESC", "Path Escape", FF_SOURCE, "Julia sets along the edge of the Mandelbrot set" )
