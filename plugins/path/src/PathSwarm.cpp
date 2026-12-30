#include "PathPlugin.h"
#include "shaders.h"
#include <algorithm>
#include <cmath>

/// A quarter of a million agents that draw a trail and follow the trail they drew.
class PathSwarm : public PathPlugin
{
public:
	PathSwarm() :
		PathPlugin( 0, { { "Drive", 0.0f }, { "Amount", 0.6f }, { "Speed", 0.4f }, { "Follow", 0.7f }, { "Sense", 0.4f }, { "Spread", 0.35f }, { "Memory", 0.6f }, { "Size", 0.2f }, { "Palette", 0.2f } } )
	{
	}

protected:
	enum { DRIVE, AMOUNT, SPEED, FOLLOW, SENSE, SPREAD, MEMORY, SIZE };
	static const int SIDE = 512;

	bool Compile() override
	{
		glGenVertexArrays( 1, &noVertices );
		sharedShaders.push_back( &draw );
		return Build( step, glsl::swarm_step ) && Build( fade, glsl::swarm_fade ) && Build( ink, glsl::swarm_ink )
			   && draw.Compile( glsl::swarm_draw_vertex, glsl::swarm_draw );
	}
	FFResult DeInitGL() override
	{
		Leaving();
		if( AtHome() )
			glDeleteVertexArrays( 1, &noVertices );
		noVertices = 0;
		return PathPlugin::DeInitGL();
	}
	bool Allocate( int w, int h ) override
	{
		const int rows = std::min( h, 1080 );
		return agents.Create( SIDE, SIDE, GL_RGBA32F, GL_NEAREST, GL_CLAMP_TO_EDGE )
			   && trail.Create( std::max( 1, w * rows / std::max( 1, h ) ), rows, GL_RGBA16F, GL_LINEAR, GL_CLAMP_TO_EDGE );
	}
	void Free() override
	{
		agents.Release();
		trail.Release();
	}
	void Draw() override
	{
		const int count = std::max( 256, int( SIDE * SIDE * P( AMOUNT ) * P( AMOUNT ) ) );
		const float scale = trail.height / 1080.0f, halfWidth = ( 0.6f + 3.0f * P( SIZE ) ) * std::max( scale, 0.5f );
		const float keep = 1.0f - 0.2f * std::pow( 0.02f, P( MEMORY ) );

		for( int i = StepsAt60(); i > 0; --i )
		{
			const float t = float( Drift( 0, 0.15 ) );
			Into( agents );
			Use( step, trail.width, trail.height, t );
			Texture( step, "State", 0, agents.Read() );
			Texture( step, "Trail", 1, trail.Read() );
			step.Set( "Dt", 1.0f / 60.0f );
			step.Set( "Speed", 0.02f + 0.35f * P( SPEED ) * P( SPEED ) );
			step.Set( "Follow", P( FOLLOW ) );
			step.Set( "Sense", P( SENSE ) );
			step.Set( "Spread", P( SPREAD ) );
			step.Set( "Frame", float( ++tick % 100000 ) );
			Quad();
			agents.Swap();

			Into( trail );
			Use( fade, trail.width, trail.height, t );
			Texture( fade, "Trail", 0, trail.Read() );
			fade.Set( "Keep", keep );
			fade.Set( "Blur", 0.12f );
			Quad();

			//Deposits land on the freshly faded back texture, before the swap.
			glUseProgram( draw.GetGLID() );
			draw.Set( "Size", float( trail.width ), float( trail.height ) );
			Texture( draw, "State", 0, agents.Read() );
			draw.Set( "Width", halfWidth );
			draw.Set( "Length", 2.5f * halfWidth );
			draw.Set( "Deposit", 1.0f );
			glEnable( GL_BLEND );
			glBlendFunc( GL_ONE, GL_ONE );
			glBindVertexArray( noVertices );
			glDrawArraysInstanced( GL_TRIANGLE_STRIP, 0, 4, count );
			glBindVertexArray( 0 );
			glBlendFunc( GL_ONE, GL_ZERO );
			glDisable( GL_BLEND );
			trail.Swap();
		}

		//Expose for the average density, so Amount, Size and Memory change the texture and not the level.
		const float area = 4.4f * halfWidth * 2.0f * halfWidth * 1.11f;
		const float mean = count * area / float( trail.width * trail.height ) / ( 1.0f - keep );
		ToHost();
		Use( ink, width, height, 0.0f );
		Texture( ink, "Trail", 0, trail.Read() );
		ink.Set( "Exposure", 0.55f / std::max( mean, 1e-3f ) );
		ink.Set( "Light", 0.7f );
		Quad();
	}

private:
	Shader step, fade, draw, ink;
	Loop agents, trail;
	GLuint noVertices = 0;
	unsigned int tick = 0;
};

PATH_PLUGIN( PathSwarm, "PSWM", "Path Swarm", FF_SOURCE, "Agents that follow the trail they draw" )
