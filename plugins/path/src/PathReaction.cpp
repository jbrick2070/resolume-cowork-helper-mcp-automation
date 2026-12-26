#include "PathPlugin.h"
#include "shaders.h"
#include <algorithm>
#include <cmath>

/// Gray-Scott reaction-diffusion. Every rise in Drive drops new seeds into the dish.
class PathReaction : public PathPlugin
{
public:
	PathReaction() :
		PathPlugin( 0, { { "Drive", 0.0f }, { "Form", 0.25f }, { "Speed", 0.6f }, { "Grain", 0.6f }, { "Flow", 0.15f }, { "Seeds", 0.2f }, { "Contrast", 0.6f }, { "Light", 0.5f }, { "Palette", 0.6f } } )
	{
	}

protected:
	enum { DRIVE, FORM, SPEED, GRAIN, FLOW, SEEDS, CONTRAST, LIGHT };

	bool Compile() override { return Build( step, glsl::reaction_step ) && Build( ink, glsl::reaction_ink ); }
	bool Allocate( int w, int h ) override
	{
		const int rows = std::min( h, 540 );
		if( !dish.Create( std::max( 1, w * rows / std::max( 1, h ) ), rows, GL_RG32F, GL_LINEAR, GL_REPEAT ) )
			return false;
		//32-bit: half floats round the small feed terms away and thin spots die out.
		const GLfloat food[ 4 ] = { 1.0f, 0.0f, 0.0f, 1.0f };
		Into( dish );
		glClearBufferfv( GL_COLOR, 0, food );
		dish.Swap();
		young = 24;
		return true;
	}
	void Free() override { dish.Release(); }
	void Draw() override
	{
		//A new dish is grown before anybody has time to wait for it, but not all in one frame: that would be a dropped one.
		for( int i = 0; i < 4 && young > 0; ++i, --young )
			Step( 30, true );
		const bool beat = P( DRIVE ) > lastDrive + 0.12f;
		lastDrive = P( DRIVE );
		const int passes = StepsAt60() * ( 2 + int( 18.0f * P( SPEED ) ) );
		if( passes > 0 )
			Step( passes, beat || Random() < 0.12f * P( SEEDS ) );
		ToHost();
		Use( ink, width, height, 0.0f );
		Texture( ink, "State", 0, dish.Read() );
		ink.Set( "Light", P( LIGHT ) );
		ink.Set( "Contrast", P( CONTRAST ) );
		Quad();
	}

private:
	/// Feed and kill are only interesting along a thin crescent, so one knob walks the crescent.
	void FeedKill( float& feed, float& kill ) const
	{
		static const float path[][ 2 ] = {
			{ 0.0300f, 0.0620f },//spots that divide
			{ 0.0545f, 0.0620f },//coral
			{ 0.0390f, 0.0580f },//holes
			{ 0.0290f, 0.0570f },//mazes
			{ 0.0260f, 0.0510f },//churn
			{ 0.0140f, 0.0450f },//waves
		};
		const float x = 5.0f * P( FORM );
		const int i = std::min( int( x ), 4 );
		feed = path[ i ][ 0 ] + ( x - i ) * ( path[ i + 1 ][ 0 ] - path[ i ][ 0 ] );
		kill = path[ i ][ 1 ] + ( x - i ) * ( path[ i + 1 ][ 1 ] - path[ i ][ 1 ] );
	}

	/// Seeds and flow go into the first pass only.
	void Step( int passes, bool seed )
	{
		static const char* names[] = { "Seeds[0]", "Seeds[1]", "Seeds[2]", "Seeds[3]", "Seeds[4]", "Seeds[5]" };
		float feed, kill;
		FeedKill( feed, kill );
		Use( step, dish.width, dish.height, float( Drift( 0, 0.3 ) ) );
		step.Set( "Feed", feed );
		step.Set( "Kill", kill );
		step.Set( "Grain", 0.3f + 0.7f * P( GRAIN ) );
		step.Set( "Flow", 0.004f * P( FLOW ) );
		const int drops = seed ? 1 + int( 5.0f * std::max( P( SEEDS ), P( DRIVE ) ) ) : 0;
		for( int i = 0; i < 6; ++i )
			step.Set( names[ i ], Random(), Random(), i < drops ? 0.008f + 0.02f * Random() : 0.0f, 0.0f );
		for( int i = 0; i < passes; ++i )
		{
			if( i == 1 )
			{
				step.Set( "Flow", 0.0f );
				for( const char* name : names )
					step.Set( name, 0.0f, 0.0f, 0.0f, 0.0f );
			}
			Into( dish );
			Texture( step, "State", 0, dish.Read() );
			Quad();
			dish.Swap();
		}
	}

	Shader step, ink;
	Loop dish;
	float lastDrive = 0.0f;
	int young = 0;///< Rounds of growing a new dish still needs.
};

PATH_PLUGIN( PathReaction, "PRXN", "Path Reaction", FF_SOURCE, "Reaction-diffusion that is reseeded by the music" )
