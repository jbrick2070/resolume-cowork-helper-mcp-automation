#include "PathPlugin.h"
#include "shaders.h"
#include <cmath>

/// Cellular noise: a tiled domain that relaxes from a square grid into a Voronoi diagram.
class PathCells : public PathPlugin
{
public:
	PathCells() :
		PathPlugin( 0, { { "Drive", 0.0f }, { "Scale", 0.4f }, { "Speed", 0.3f }, { "Jitter", 1.0f }, { "Edge", 0.25f }, { "Rings", 0.0f }, { "Fill", 0.6f }, { "Depth", 0.0f }, { "Palette", 0.4f } } )
	{
	}

protected:
	enum { DRIVE, SCALE, SPEED, JITTER, EDGE, RINGS, FILL, DEPTH };

	bool Compile() override { return Build( cells, glsl::cells ); }
	void Draw() override
	{
		const float t = float( Drift( 0, 2.5 * P( SPEED ) * P( SPEED ) ) );
		ToHost();
		Use( cells, width, height, t );
		//Drive lights cells all over the picture: it is followed so that it cannot flash. 3Dster's hits come a third of a
		//second apart or more and all get through.
		lit.To( P( DRIVE ), dt, 0.32f, true );
		cells.Set( "Drive", lit.now );
		cells.Set( "Scale", 1.6f * std::pow( 14.0f, P( SCALE ) ) );
		cells.Set( "Jitter", P( JITTER ) );
		cells.Set( "Edge", P( EDGE ) );
		cells.Set( "Rings", P( RINGS ) );
		cells.Set( "Fill", P( FILL ) );
		cells.Set( "Depth", P( DEPTH ) );
		cells.Set( "Drift", 0.11f * t, 0.07f * t );
		Quad();
	}

private:
	Shader cells;
	Slow lit;
};

PATH_PLUGIN( PathCells, "PCEL", "Path Cells", FF_SOURCE, "Voronoi cells with borders, rings and veins" )
