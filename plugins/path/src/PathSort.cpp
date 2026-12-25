#include "PathPlugin.h"
#include "shaders.h"
#include <algorithm>

/// Pixel sorting that never finishes: strips of the live picture keep arriving.
class PathSort : public PathEffect
{
public:
	PathSort() :
		PathEffect( 1, { { "Drive", 0.0f }, { "Floor", 0.25f }, { "Speed", 0.5f }, { "Refresh", 0.25f }, { "Direction", 0.0f }, { "Mix", 1.0f } } )
	{
	}

protected:
	enum { DRIVE, FLOOR, SPEED, REFRESH, DIRECTION, MIX };

	bool Compile() override
	{
		return PathEffect::Compile() && Build( feed, glsl::sort_feed ) && Build( step, glsl::sort_step ) && Build( out, glsl::sort_out );
	}
	bool Allocate( int w, int h ) override
	{
		return PathEffect::Allocate( w, h ) && state.Create( w, h, GL_RGBA8, GL_NEAREST, GL_CLAMP_TO_EDGE );
	}
	void Free() override
	{
		PathEffect::Free();
		state.Release();
	}
	void Draw() override
	{
		const int direction = std::min( int( 4.0f * P( DIRECTION ) ), 3 );//right, left, up, down
		const float vertical = direction > 1 ? 1.0f : 0.0f, sign = direction % 2 ? -1.0f : 1.0f;
		CopyInput();
		for( int i = StepsAt60(); i > 0; --i )
		{
			Into( state );
			Use( feed, width, height, 0.0f );
			Texture( feed, "Input", 0, input.Read() );
			Texture( feed, "State", 1, state.Read() );
			feed.Set( "Refresh", 0.002f + 0.3f * P( REFRESH ) * P( REFRESH ) );
			feed.Set( "Frame", float( ++tick % 100000 ) );
			feed.Set( "Vertical", vertical );
			Quad();
			state.Swap();

			Use( step, width, height, 0.0f );
			step.Set( "Floor", P( FLOOR ) * ( 1.0f - 0.7f * P( DRIVE ) ) );
			step.Set( "Vertical", vertical );
			step.Set( "Sign", sign );
			for( int pass = int( 32.0f * P( SPEED ) * P( SPEED ) + 0.5f ); pass > 0; --pass )
			{
				Into( state );
				Texture( step, "State", 0, state.Read() );
				step.Set( "Odd", float( ++passes & 1 ) );
				Quad();
				state.Swap();
			}
		}
		ToHost();
		Use( out, width, height, 0.0f );
		Texture( out, "Input", 0, input.Read() );
		Texture( out, "State", 1, state.Read() );
		out.Set( "Mix", P( MIX ) );
		Quad();
	}

private:
	ffglex::FFGLShader feed, step, out;
	Loop state;
	unsigned int tick = 0, passes = 0;
};

PATH_PLUGIN( PathSort, "PSRT", "Path Sort", FF_EFFECT, "Pixel sorting that keeps being fed" )
