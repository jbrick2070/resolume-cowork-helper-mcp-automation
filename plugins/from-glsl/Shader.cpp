#include "PathPlugin.h"
#include "shaders.h"// written by make.py: glsl::common and one namespace `self` for this plugin

#include <cmath>
#include <ctime>

/// Seconds until the next local 1 January, and the year it begins. For the first 12 hours of a year it counts on below zero.
struct NewYear
{
	double left;
	int year;
	NewYear()
	{
		const auto now = std::chrono::system_clock::now();
		const std::time_t whole = std::chrono::system_clock::to_time_t( now );
		std::tm here;
		localtime_s( &here, &whole );
		std::tm next = {};
		next.tm_mday = 1;
		next.tm_isdst = -1;
		next.tm_year = here.tm_year + ( here.tm_yday == 0 && here.tm_hour < 12 ? 0 : 1 );
		year = 1900 + next.tm_year;
		left = std::chrono::duration< double >( std::chrono::system_clock::from_time_t( std::mktime( &next ) ) - now ).count();
	}
};

/// Any shader written to the contract in README.md, as a Resolume source.
class ShaderPlugin : public PathPlugin
{
public:
	ShaderPlugin() :
		PathPlugin( 0, self::params )
	{
		for( size_t i = 0; i < Params().size(); ++i )
		{
			std::string uniform;
			for( char c : Params()[ i ].name )
				if( c != ' ' )
					uniform += c;
			uniforms.push_back( uniform );
			if( uniform == "Speed" )
				speed = int( i );
			if( uniform == "Trim" )
				trim = int( i );
			if( uniform == "Rehearse" )
				rehearse = int( i );
		}
	}

protected:
	bool Compile() override { return Build( image, self::image ) && ( !self::memory || Build( step, self::step ) ); }
	bool Allocate( int w, int h ) override
	{
		count = 0;
		const int k = self::memory ? self::memory : 1;
		return !self::memory || state.Create( std::max( 1, w / k ), std::max( 1, h / k ), GL_RGBA32F, GL_LINEAR, GL_REPEAT );
	}
	void Free() override { state.Release(); }
	void Draw() override
	{
		SetLeft();
		const float t = float( Drift( 0, 2.0 * ( speed < 0 ? 0.5 : P( speed ) ) ) );
		if( self::memory )
			for( int n = StepsAt60() * self::steps; n > 0; --n )
			{
				Into( state );
				Set( step, state.width, state.height, t );
				Quad();
				state.Swap();
				++count;
			}
		ToHost();
		Set( image, width, height, t );
		Quad();
	}

private:
	/// Trim moves midnight by up to a minute either way. With Rehearse above 0.5, every second full minute on the PC's clock
	/// is midnight. That needs no memory, so clips that start at different times still agree.
	void SetLeft()
	{
		const NewYear next;
		year = next.year;
		left = next.left;
		if( rehearse >= 0 && P( rehearse ) > 0.5f )
			left = std::remainder( left, 120.0 );
		if( trim >= 0 )
			left += ( P( trim ) - 0.5 ) * 120.0;
	}
	void Set( ffglex::FFGLShader& shader, int w, int h, float t )
	{
		Use( shader, w, h, t );
		for( size_t i = 1; i < uniforms.size(); ++i )
			shader.Set( uniforms[ i ].c_str(), P( int( i ) ) );
		shader.Set( "Frame", count );
		shader.Set( "Left", float( left ) );
		shader.Set( "Year", year );
		if( self::memory )
			Texture( shader, "State", 0, state.Read() );
	}

	ffglex::FFGLShader image, step;
	Loop state;
	std::vector< std::string > uniforms;
	int speed = -1, trim = -1, rehearse = -1, count = 0, year = 0;
	double left = 0.0;
};

static CFFGLPluginInfo PluginInfo( PluginFactory< ShaderPlugin >, self::id, self::name, 2, 1, 1, 0, FF_SOURCE, self::about, self::credit );
