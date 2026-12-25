#include "PathPlugin.h"
#include "shaders.h"
#include <algorithm>
#include <cmath>
#include <mutex>
using namespace ffglex;

namespace
{
const char kVertex[] = R"(#version 410 core
layout( location = 0 ) in vec4 vPosition;
layout( location = 1 ) in vec2 vUV;
out vec2 uv;
void main()
{
	gl_Position = vPosition;
	uv = vUV;
}
)";

// Pigments, dark to light. The Palette knob slides through them in this order.
const unsigned int kInks[][ 5 ] = {
	{ 0x0b0a0d, 0x3a1410, 0xa3381a, 0xe8893a, 0xf6e3c2 },// iron
	{ 0x0c0709, 0x4a0f26, 0xb3304a, 0xeb8f86, 0xf7e6dc },// madder
	{ 0x05060f, 0x10205c, 0x2e57c8, 0x8db7e8, 0xf3efe2 },// ultramarine
	{ 0x060b0a, 0x0f3a38, 0x2c8a78, 0x9ccfae, 0xf2ead0 },// verdigris
	{ 0x0a0b08, 0x2f3a1d, 0x8a9a2b, 0xe0d34a, 0xf8f4d4 },// sulphur
	{ 0x050505, 0x26282a, 0x6d7174, 0xb9bcbb, 0xf4f2ec },// silver
};
// A deck of clips would otherwise keep every target it ever drew: about 33 MB each at 1080p.
const std::chrono::seconds kIdle( 10 );
std::mutex liveLock;
std::vector< PathPlugin* > live;

const int kInkCount = sizeof( kInks ) / sizeof( kInks[ 0 ] );

void OkLab( unsigned int hex, float out[ 3 ] )
{
	float c[ 3 ];
	for( int i = 0; i < 3; ++i )
	{
		float v = float( ( hex >> ( 16 - 8 * i ) ) & 255 ) / 255.0f;
		c[ i ] = v <= 0.04045f ? v / 12.92f : std::pow( ( v + 0.055f ) / 1.055f, 2.4f );
	}
	float l = std::cbrt( 0.4122214708f * c[ 0 ] + 0.5363325363f * c[ 1 ] + 0.0514459929f * c[ 2 ] );
	float m = std::cbrt( 0.2119034982f * c[ 0 ] + 0.6806995451f * c[ 1 ] + 0.1073969566f * c[ 2 ] );
	float s = std::cbrt( 0.0883024619f * c[ 0 ] + 0.2817188376f * c[ 1 ] + 0.6299787005f * c[ 2 ] );
	out[ 0 ] = 0.2104542553f * l + 0.7936177850f * m - 0.0040720468f * s;
	out[ 1 ] = 1.9779984951f * l - 2.4285922050f * m + 0.4505937099f * s;
	out[ 2 ] = 0.0259040371f * l + 0.7827717662f * m - 0.8086757660f * s;
}
}// namespace

PathPlugin::PathPlugin( unsigned int inputs, std::vector< Param > list ) :
	params( std::move( list ) )
{
	SetMinInputs( inputs );
	SetMaxInputs( inputs );
	hostTime = -1.0;//The SDK leaves this uninitialised.
	for( unsigned int i = 0; i < params.size(); ++i )
	{
		const Param& p = params[ i ];
		if( p.choices.empty() )
			SetParamInfo( i, p.name.c_str(), p.isSwitch ? FF_TYPE_BOOLEAN : FF_TYPE_STANDARD, p.value );
		else
			SetOptionParamInfo( i, p.name.c_str(), unsigned( p.choices.size() ), p.value );
		for( unsigned int k = 0; k < p.choices.size(); ++k )
			SetParamElementInfo( i, k, p.choices[ k ].c_str(), float( k ) );
		if( !p.group.empty() )
			SetParamGroup( i, p.group );
		if( !p.label.empty() )
			SetParamDisplayName( i, p.label, false );
		if( p.name == "Palette" )
			palette = int( i );
	}
	std::lock_guard< std::mutex > hold( liveLock );
	live.push_back( this );
}

PathPlugin::~PathPlugin()
{
	std::lock_guard< std::mutex > hold( liveLock );
	live.erase( std::remove( live.begin(), live.end(), this ), live.end() );
}

void PathPlugin::FreeIdle()
{
	std::lock_guard< std::mutex > hold( liveLock );
	drawn = std::chrono::steady_clock::now();
	for( PathPlugin* p : live )
		if( p->width > 0 && p->home == home && drawn - p->drawn > kIdle )
		{
			p->Free();
			p->width = p->height = 0;//It allocates again if it is ever drawn again.
		}
}

FFResult PathPlugin::InitGL( const FFGLViewportStruct* vp )
{
	home = wglGetCurrentContext();
	if( !quad.Initialise() || !Compile() )
	{
		FFGLLog::LogToHost( "Path: a shader did not compile" );
		DeInitGL();
		return FF_FAIL;
	}
	return CFFGLPlugin::InitGL( vp );
}

FFResult PathPlugin::DeInitGL()
{
	//Avenue draws a new plugin's preview in a second GL context and cleans up from its main one. Framebuffers and
	//vertex arrays are numbered per context, so deleting ours there would delete Avenue's own and flatten its whole
	//picture until a restart. Leaving a 320x240 preview behind, once per install, is the lesser evil.
	if( !AtHome() )
	{
		shaders.clear();
		width = height = 0;
		return FF_SUCCESS;
	}
	for( FFGLShader* s : shaders )
		s->FreeGLResources();
	shaders.clear();
	Free();
	width = height = 0;
	quad.Release();
	return FF_SUCCESS;
}

bool PathPlugin::AtHome() const
{
	return wglGetCurrentContext() == home;
}

bool PathPlugin::Allocate( int, int )
{
	return true;
}

FFResult PathPlugin::ProcessOpenGL( ProcessOpenGLStruct* gl )
{
	if( gl->numInputTextures < GetMinInputs() || ( GetMinInputs() > 0 && gl->inputTextures[ 0 ] == nullptr ) )
		return FF_FAIL;

	//A paused or looping host clock must not stop or rewind a simulation.
	dt = hostTime - lastHost;
	if( lastHost < 0.0 || dt <= 0.0 || dt > 0.25 )
		dt = 1.0 / 60.0;
	lastHost = hostTime;
	clock += dt;
	owed += dt * 60.0;
	++frames;

	frame = gl;
	FreeIdle();
	const int w = std::max( 1, int( currentViewport.width ) ), h = std::max( 1, int( currentViewport.height ) );
	if( w != width || h != height )
	{
		Free();
		if( !Allocate( w, h ) )
		{
			Free();
			width = height = 0;
			ToHost();
			return FF_FAIL;
		}
		width = w;
		height = h;
	}
	glDisable( GL_BLEND );
	Draw();

	//Hand the context back the way the host lent it.
	for( int unit = 3; unit >= 0; --unit )
	{
		glActiveTexture( GL_TEXTURE0 + unit );
		glBindTexture( GL_TEXTURE_2D, 0 );
	}
	glUseProgram( 0 );
	return FF_SUCCESS;
}

FFResult PathPlugin::SetFloatParameter( unsigned int index, float value )
{
	if( index >= params.size() || !std::isfinite( value ) )
		return FF_FAIL;
	const float most = params[ index ].choices.empty() ? 1.0f : float( params[ index ].choices.size() - 1 );
	params[ index ].value = std::min( std::max( value, 0.0f ), most );
	return FF_SUCCESS;
}

float PathPlugin::GetFloatParameter( unsigned int index )
{
	return index < params.size() ? params[ index ].value : 0.0f;
}

double PathPlugin::Drift( int slot, double rate )
{
	return drift[ slot ] += rate * dt;
}

int PathPlugin::StepsAt60()
{
	const int steps = std::min( int( owed + 1e-3 ), 4 );
	owed = std::min( owed - steps, 1.0 );
	return steps;
}

bool PathPlugin::Build( FFGLShader& shader, const char* fragment )
{
	shaders.push_back( &shader );
	return shader.Compile( std::string( kVertex ), std::string( glsl::common ) + fragment );
}

void PathPlugin::Use( FFGLShader& shader, int w, int h, float t )
{
	glUseProgram( shader.GetGLID() );
	shader.Set( "Size", float( w ), float( h ) );
	shader.Set( "T", t );
	shader.Set( "Drive", P( 0 ) );
	if( palette >= 0 )
		SetRamp( shader );
}

void PathPlugin::SetRamp( FFGLShader& shader )
{
	static const char* names[] = { "Ramp[0]", "Ramp[1]", "Ramp[2]", "Ramp[3]", "Ramp[4]" };
	const float x = P( palette ) * float( kInkCount - 1 );
	const int i = std::min( int( x ), kInkCount - 2 );
	const float f = x - float( i );
	for( int k = 0; k < 5; ++k )
	{
		float a[ 3 ], b[ 3 ];
		OkLab( kInks[ i ][ k ], a );
		OkLab( kInks[ i + 1 ][ k ], b );
		shader.Set( names[ k ], a[ 0 ] + f * ( b[ 0 ] - a[ 0 ] ), a[ 1 ] + f * ( b[ 1 ] - a[ 1 ] ), a[ 2 ] + f * ( b[ 2 ] - a[ 2 ] ) );
	}
}

void PathPlugin::Texture( FFGLShader& shader, const char* name, int unit, GLuint texture )
{
	glActiveTexture( GL_TEXTURE0 + unit );
	glBindTexture( GL_TEXTURE_2D, texture );
	shader.Set( name, unit );
}

void PathPlugin::Into( const Loop& loop )
{
	glBindFramebuffer( GL_FRAMEBUFFER, loop.Write() );
	glViewport( 0, 0, loop.width, loop.height );
}

void PathPlugin::ToHost()
{
	glBindFramebuffer( GL_FRAMEBUFFER, frame->HostFBO );
	glViewport( currentViewport.x, currentViewport.y, currentViewport.width, currentViewport.height );
}

bool PathPlugin::Loop::Create( int w, int h, GLint format, GLint filter, GLint wrap )
{
	Release();
	width = w;
	height = h;
	GLint host = 0;
	glGetIntegerv( GL_FRAMEBUFFER_BINDING, &host );
	glGenTextures( 2, tex );
	glGenFramebuffers( 2, fbo );
	bool ok = true;
	for( int i = 0; i < 2; ++i )
	{
		glBindTexture( GL_TEXTURE_2D, tex[ i ] );
		glTexImage2D( GL_TEXTURE_2D, 0, format, w, h, 0, GL_RGBA, GL_FLOAT, nullptr );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, wrap );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, wrap );
		glBindFramebuffer( GL_FRAMEBUFFER, fbo[ i ] );
		glFramebufferTexture2D( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, tex[ i ], 0 );
		ok = ok && glCheckFramebufferStatus( GL_FRAMEBUFFER ) == GL_FRAMEBUFFER_COMPLETE;
		const GLfloat zero[ 4 ] = {};
		glClearBufferfv( GL_COLOR, 0, zero );
	}
	glBindTexture( GL_TEXTURE_2D, 0 );
	glBindFramebuffer( GL_FRAMEBUFFER, host );
	return ok;
}

void PathPlugin::Loop::Release()
{
	glDeleteFramebuffers( 2, fbo );
	glDeleteTextures( 2, tex );
	fbo[ 0 ] = fbo[ 1 ] = tex[ 0 ] = tex[ 1 ] = 0;
	width = height = front = 0;
}

bool PathEffect::Compile()
{
	return Build( copy, glsl::copy );
}

bool PathEffect::Allocate( int w, int h )
{
	return input.Create( w, h, GL_RGBA8, GL_LINEAR, GL_CLAMP_TO_EDGE );
}

void PathEffect::Free()
{
	input.Release();
}

void PathEffect::CopyInput( bool mips )
{
	const FFGLTextureStruct& src = *frame->inputTextures[ 0 ];
	const FFGLTexCoords max = GetMaxGLTexCoords( src );
	Into( input );
	Use( copy, width, height, 0.0f );
	Texture( copy, "Input", 0, src.Handle );
	copy.Set( "MaxUV", max.s, max.t );
	Quad();
	input.Swap();
	if( mips )
	{
		glActiveTexture( GL_TEXTURE0 );
		glBindTexture( GL_TEXTURE_2D, input.Read() );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR );
		glGenerateMipmap( GL_TEXTURE_2D );
	}
}

void PathEffect::ShowInput()
{
	ToHost();
	Use( copy, width, height, 0.0f );
	Texture( copy, "Input", 0, input.Read() );
	copy.Set( "MaxUV", 1.0f, 1.0f );
	Quad();
}

void PathEffect::Blank()
{
	Into( input );
	const GLfloat black[ 4 ] = { 0, 0, 0, 1 };
	glClearBufferfv( GL_COLOR, 0, black );
	input.Swap();
}
