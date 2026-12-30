#include "PathPlugin.h"
#include "Files.h"
#include "shaders.h"
#include <cmath>
using namespace ffglex;

namespace
{
enum Knob { kDrive, kLook, kSize, kTurn, kTiltX, kTiltY, kMoveX, kMoveY, kDraw, kFlow, kSpeed, kGlow, kRipple, kHue, kTint };
}

/// A picture with see-through parts, or a schematic that draws itself and sends pulses along its lines.
/// A schematic is a PNG whose colours are orders to the pen: red = how much ink, green = when it is drawn,
/// blue = what it is (0 outline, 128 a line that carries a signal, 255 lettering).
class PathPicture : public PathPlugin
{
public:
	PathPicture() :
		PathPlugin( 0, { { "Drive", 0.0f },
						 { "Look", 0.0f, { "Picture", "Schematic" } },
						 { "Size", 0.5f }, { "Turn", 0.5f }, { "Tilt X", 0.5f }, { "Tilt Y", 0.5f }, { "Move X", 0.5f }, { "Move Y", 0.5f },
						 { "Draw", 1.0f }, { "Flow", 0.5f }, { "Speed", 0.4f }, { "Glow", 0.3f }, { "Ripple", 0.0f }, { "Hue", 0.52f }, { "Tint", 0.0f } } ),
		file( unsigned( Params().size() ) )
	{
		SetFileParamInfo( file, "File", { "png", "jpg", "jpeg" }, "" );
	}

	FFResult SetTextParameter( unsigned int index, const char* value ) override
	{
		if( index != file )
			return FF_FAIL;
		const std::string wanted = value ? value : "";
		//The same picture picked again after it was saved again. A host that sends the name all the time is nobody picking it.
		const auto now = std::chrono::steady_clock::now();
		const bool hand = now - named > std::chrono::milliseconds( 500 );
		named = now;
		if( wanted != name || !asked || ( hand && Version( FindFile( name, L"pictures", L".png" ) ) != shown ) )
		{
			name = wanted;
			Ask();
		}
		return FF_SUCCESS;
	}

	char* GetTextParameter( unsigned int index ) override
	{
		return index == file ? const_cast< char* >( name.c_str() ) : nullptr;
	}

	FFResult DeInitGL() override
	{
		Leaving();
		if( AtHome() )
			glDeleteTextures( 1, &picture );
		picture = 0;
		asked = false;
		job = {};
		return PathPlugin::DeInitGL();
	}

protected:
	bool Compile() override
	{
		return Build( show, glsl::picture );
	}

	void Draw() override
	{
		if( !asked )
			Ask();
		if( job.valid() && job.wait_for( std::chrono::seconds( 0 ) ) == std::future_status::ready )
		{
			Upload( *job.get() );
			job = {};
		}
		const float flow = float( std::fmod( Drift( 0, 0.6 * P( kSpeed ) ), 1.0 ) );
		const float wave = float( std::fmod( Drift( 1, 2.0 ), 6.283185307 ) );
		ToHost();
		if( picture == 0 )
		{
			const GLfloat none[ 4 ] = {};
			glClearBufferfv( GL_COLOR, 0, none );
			return;
		}
		Use( show, width, height, wave );
		//Drive swells the picture, and brightens it with Glow: it is followed so that it cannot flash.
		lit.To( P( kDrive ), dt, 0.32f, true );
		show.Set( "Drive", lit.now );
		Texture( show, "Picture", 0, picture );
		show.Set( "Shape", float( pictureWidth ), float( pictureHeight ) );
		show.Set( "Look", int( P( kLook ) + 0.5f ) );
		show.Set( "Scale", 2.0f * P( kSize ) * ( 1.0f + ( P( kLook ) > 0.5f ? 0.03f : 0.12f ) * lit.now ) );
		show.Set( "Turn", ( P( kTiltX ) - 0.5f ) * 2.4f, ( P( kTiltY ) - 0.5f ) * 2.4f, ( P( kTurn ) - 0.5f ) * 6.2831853f );
		show.Set( "Move", 2.0f * P( kMoveX ) - 1.0f, 2.0f * P( kMoveY ) - 1.0f );
		show.Set( "Pen", P( kDraw ), P( kFlow ) * ( 1.0f + lit.now ), flow, P( kGlow ) );
		show.Set( "Ripple", P( kRipple ) );
		show.Set( "Dye", P( kHue ), P( kTint ) );
		Quad();
	}

private:
	static std::string Version( const std::string& path )
	{
		return path.empty() ? path : path + Stamp( path );
	}

	void Ask()
	{
		asked = true;
		job = {};//Whatever was on its way is not wanted any more.
		const std::string path = FindFile( name, L"pictures", L".png" );
		shown = Version( path );
		if( !path.empty() )
			job = Reader< Image >::Read( path, &LoadImageFile );
		else if( !name.empty() )
			FFGLLog::LogToHost( ( "Path Picture: there is no " + name + ", neither there nor in the pictures folder beside the plugin" ).c_str() );
	}

	void Upload( const Image& image )
	{
		if( !image.error.empty() )
		{
			FFGLLog::LogToHost( ( "Path Picture: " + name + " " + image.error ).c_str() );
			return;//The last picture stays.
		}
		if( picture == 0 )
			glGenTextures( 1, &picture );
		pictureWidth = image.width;
		pictureHeight = image.height;
		const Unpack guard;
		glBindTexture( GL_TEXTURE_2D, picture );
		glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, image.width, image.height, 0, GL_RGBA, GL_UNSIGNED_BYTE, image.pixels.data() );
		glGenerateMipmap( GL_TEXTURE_2D );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
	}

	const unsigned int file;///< The number of the File parameter: the last one.
	std::string name;
	std::string shown;///< The file that was asked for last, and which version of it.
	bool asked = false;
	std::chrono::steady_clock::time_point named{};///< When the host last sent the name.
	std::shared_future< std::shared_ptr< Image > > job;
	GLuint picture = 0;
	int pictureWidth = 1, pictureHeight = 1;
	FFGLShader show;
	Slow lit;
};

PATH_PLUGIN( PathPicture, "PPIC", "Path Picture", FF_SOURCE, "A picture, or a schematic that draws itself and carries the music along its lines" )
