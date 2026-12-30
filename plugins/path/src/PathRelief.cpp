#include "PathPlugin.h"
#include "shaders.h"

/// Convolution filters as one look: slope, edges, sharpening and an ink ramp.
class PathRelief : public PathEffect
{
public:
	PathRelief() :
		PathEffect( 1, { { "Drive", 0.0f }, { "Radius", 0.15f }, { "Edge", 0.0f }, { "Relief", 0.4f }, { "Angle", 0.35f }, { "Sharpen", 0.0f }, { "Tint", 0.0f }, { "Palette", 0.0f }, { "Mix", 1.0f } } )
	{
	}

protected:
	enum { DRIVE, RADIUS, EDGE, RELIEF, ANGLE, SHARPEN, TINT, PALETTE, MIX };

	bool Compile() override { return PathEffect::Compile() && Build( relief, glsl::relief ); }
	void Draw() override
	{
		CopyInput( true );
		ToHost();
		Use( relief, width, height, 0.0f );
		//Drive deepens the relief and its light: it is followed so that it cannot flash.
		lit.To( P( DRIVE ), dt, 0.32f, true );
		relief.Set( "Drive", lit.now );
		Texture( relief, "Copy", 0, input.Read() );
		relief.Set( "Radius", P( RADIUS ) );
		relief.Set( "Edge", P( EDGE ) );
		relief.Set( "Relief", 1.5f * P( RELIEF ) );
		relief.Set( "Angle", 6.2831853f * P( ANGLE ) );
		relief.Set( "Sharpen", P( SHARPEN ) );
		relief.Set( "Tint", P( TINT ) );
		relief.Set( "Mix", P( MIX ) );
		Quad();
	}

private:
	ffglex::FFGLShader relief;
	Slow lit;
};

PATH_PLUGIN( PathRelief, "PRLF", "Path Relief", FF_EFFECT, "Edges, emboss lighting and an ink ramp" )
