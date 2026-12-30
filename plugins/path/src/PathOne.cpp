/// All eight Path plugins in one: pick a picture, then switch on Sort, Relief and Echo, in that order.
/// Built twice, because an FFGL plugin is either a source or an effect. The effect can do both: its Picture
/// knob starts at "Input" (treat this clip) and goes on to the five generators.
#include "PathPlugin.h"

//Each of these files ends by registering its class as a plugin. Here only the classes are wanted.
#undef PATH_PLUGIN
#define PATH_PLUGIN( ... )
#include "PathField.cpp"
#include "PathCells.cpp"
#include "PathEscape.cpp"
#include "PathReaction.cpp"
#include "PathSwarm.cpp"
#include "PathSort.cpp"
#include "PathRelief.cpp"
#include "PathEcho.cpp"
#include <memory>
#include <string>

namespace
{
#ifdef PATH_ONE_SOURCE
const bool kSource = true;
#else
const bool kSource = false;
#endif

struct Stage
{
	std::string title;
	std::unique_ptr< PathPlugin > plugin;
	bool generator;
	bool ready = false, failed = false;
};

std::vector< Stage > Stages()
{
	std::vector< Stage > s;
	s.push_back( { "Field", std::make_unique< PathField >(), true } );
	s.push_back( { "Cells", std::make_unique< PathCells >(), true } );
	s.push_back( { "Escape", std::make_unique< PathEscape >(), true } );
	s.push_back( { "React", std::make_unique< PathReaction >(), true } );
	s.push_back( { "Swarm", std::make_unique< PathSwarm >(), true } );
	s.push_back( { "Sort", std::make_unique< PathSort >(), false } );
	s.push_back( { "Relief", std::make_unique< PathRelief >(), false } );
	s.push_back( { "Echo", std::make_unique< PathEcho >(), false } );
	return s;
}
}// namespace

class PathOne : public PathEffect
{
public:
	PathOne() :
		PathOne( Stages() )
	{
	}
	FFResult DeInitGL() override
	{
		Leaving();
		for( Stage& s : stages )
			if( s.ready )
				s.plugin->DeInitGL();
		for( Stage& s : stages )
			s.ready = false;
		return PathEffect::DeInitGL();
	}
	FFResult SetFloatParameter( unsigned int index, float value ) override
	{
		const FFResult result = PathEffect::SetFloatParameter( index, value );
		if( index == PICTURE || ( index < routes.size() && routes[ index ].child == SWITCH ) )
			ShowControls( true );
		return result;
	}

protected:
	enum { DRIVE, PICTURE, PALETTE, SHARED };
	enum { SWITCH = -1 };

	/// Where a control goes: parameter `child` of a stage, or that stage's on/off switch.
	struct Route
	{
		int stage, child;
	};

	explicit PathOne( std::vector< Stage > list ) :
		PathEffect( kSource ? 0 : 1, Controls( list ) ), stages( std::move( list ) ), routes( Routes( stages ) )
	{
		ShowControls( false );
	}

	static std::vector< Route > Routes( const std::vector< Stage >& list )
	{
		std::vector< Route > r( SHARED, { -1, 0 } );
		for( int s = 0; s < int( list.size() ); ++s )
		{
			if( !list[ s ].generator )
				r.push_back( { s, SWITCH } );
			const std::vector< Param >& own = list[ s ].plugin->Params();
			for( int i = 0; i < int( own.size() ); ++i )
				if( !list[ s ].generator || own[ i ].name != "Palette" )//The generators share one.
					r.push_back( { s, i } );
		}
		return r;
	}

	static std::vector< Param > Controls( const std::vector< Stage >& list )
	{
		std::vector< std::string > pictures;
		if( !kSource )
			pictures.push_back( "Input" );
		for( const Stage& s : list )
			if( s.generator )
				pictures.push_back( s.title == "React" ? "Reaction" : s.title );
		std::vector< Param > c = { { "Drive", 0.0f }, { "Picture", 0.0f, pictures }, { "Palette", 0.0f } };
		const std::vector< Route > r = Routes( list );
		for( size_t i = SHARED; i < r.size(); ++i )
		{
			const Stage& s = list[ r[ i ].stage ];
			if( r[ i ].child == SWITCH )
				c.push_back( { s.title, !kSource && s.title == "Relief" ? 1.0f : 0.0f, {}, true, s.title } );
			else
			{
				const Param& own = s.plugin->Params()[ r[ i ].child ];
				//A stage's own Drive says how much of the shared one it gets.
				c.push_back( { s.title + " " + own.name, r[ i ].child == 0 ? 1.0f : own.value, {}, false, s.title, own.name } );
			}
		}
		return c;
	}

	/// The chosen generator, or -1 for the input.
	int Picture() const { return int( P( PICTURE ) + 0.5f ) - ( kSource ? 0 : 1 ); }

	bool Active( int stage ) const
	{
		if( stages[ stage ].generator )
			return stage == Picture();
		for( size_t i = SHARED; i < routes.size(); ++i )
			if( routes[ i ].stage == stage && routes[ i ].child == SWITCH )
				return P( int( i ) ) > 0.5f;
		return false;
	}

	void ShowControls( bool tellHost )
	{
		for( size_t i = SHARED; i < routes.size(); ++i )
			SetParamVisibility( unsigned( i ), routes[ i ].child == SWITCH || Active( routes[ i ].stage ), tellHost );
		SetParamVisibility( PALETTE, Picture() >= 0, tellHost );
	}

	/// Shaders are built the first time a stage is used, so a clip pays only for what it shows.
	bool Ready( Stage& s )
	{
		if( !s.ready && !s.failed )
			s.failed = !( s.ready = s.plugin->InitGL( &currentViewport ) == FF_SUCCESS );
		return s.ready;
	}

	void Draw() override
	{
		std::vector< int > chain;
		for( int s = 0; s < int( stages.size() ); ++s )
			if( Active( s ) && Ready( stages[ s ] ) )
				chain.push_back( s );
		if( Picture() < 0 )
			CopyInput();
		else if( chain.empty() || !stages[ chain[ 0 ] ].generator )
			Blank();

		for( size_t at = 0; at < chain.size(); ++at )
		{
			Stage& s = stages[ chain[ at ] ];
			for( size_t i = SHARED; i < routes.size(); ++i )
				if( routes[ i ].stage == chain[ at ] && routes[ i ].child >= 0 )
					s.plugin->SetFloatParameter( routes[ i ].child, routes[ i ].child == 0 ? P( DRIVE ) * P( int( i ) ) : P( int( i ) ) );
			if( s.generator )
				for( size_t i = 0; i < s.plugin->Params().size(); ++i )
					if( s.plugin->Params()[ i ].name == "Palette" )
						s.plugin->SetFloatParameter( unsigned( i ), P( PALETTE ) );

			const bool last = at + 1 == chain.size();
			const FFGLViewportStruct inside = { 0, 0, GLuint( width ), GLuint( height ) };
			FFGLTextureStruct picture = { FFUInt32( width ), FFUInt32( height ), FFUInt32( width ), FFUInt32( height ), input.Read() };
			FFGLTextureStruct* pictures[] = { &picture };
			ProcessOpenGLStruct gl = { s.generator ? 0u : 1u, pictures, last ? frame->HostFBO : input.Write() };
			s.plugin->Resize( last ? &currentViewport : &inside );
			s.plugin->SetTime( hostTime );
			const FFResult drawn = s.plugin->ProcessOpenGL( &gl );
			if( last )
			{
				//A generator that has not drawn leaves the host's picture as it was: it is made black.
				if( s.generator && !s.plugin->Drawing() )
				{
					ToHost();
					const GLfloat black[ 4 ] = { 0, 0, 0, 1 };
					glClearBufferfv( GL_COLOR, 0, black );
				}
				continue;
			}
			//A generator that is still compiling has drawn nothing: the stages after it get black, not what lies in the buffer.
			//An effect passes its input on meanwhile.
			if( s.generator && !s.plugin->Drawing() )
				Blank();
			else if( drawn == FF_SUCCESS )
				input.Swap();
		}
		if( chain.empty() )
			ShowInput();
	}

private:
	std::vector< Stage > stages;
	std::vector< Route > routes;
};

static CFFGLPluginInfo PluginInfo( PluginFactory< PathOne >, kSource ? "PONS" : "PONE", kSource ? "Path One Source" : "Path One", 2, 1, 1, 0,
								   kSource ? FF_SOURCE : FF_EFFECT, "Five generators and three effects in one", PATH_ABOUT );
