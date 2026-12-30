#include "PathPlugin.h"
#include "Ears.h"
#include "shaders.h"
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <map>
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
//These and all others like them are never taken apart: when Resolume ends, one of its threads may still be in here.
std::mutex& liveLock = *new std::mutex;
std::vector< PathPlugin* >& live = *new std::vector< PathPlugin* >;

const int kInkCount = sizeof( kInks ) / sizeof( kInks[ 0 ] );

struct InkTable
{
	float lab[ kInkCount ][ 5 ][ 3 ] = {};
	InkTable()
	{
		for( int i = 0; i < kInkCount; ++i )
			for( int k = 0; k < 5; ++k )
			{
				const unsigned int hex = kInks[ i ][ k ];
				float c[ 3 ];
				for( int j = 0; j < 3; ++j )
				{
					float v = float( ( hex >> ( 16 - 8 * j ) ) & 255 ) / 255.0f;
					c[ j ] = v <= 0.04045f ? v / 12.92f : std::pow( ( v + 0.055f ) / 1.055f, 2.4f );
				}
				float l = std::cbrt( 0.4122214708f * c[ 0 ] + 0.5363325363f * c[ 1 ] + 0.0514459929f * c[ 2 ] );
				float m = std::cbrt( 0.2119034982f * c[ 0 ] + 0.6806995451f * c[ 1 ] + 0.1073969566f * c[ 2 ] );
				float s = std::cbrt( 0.0883024619f * c[ 0 ] + 0.2817188376f * c[ 1 ] + 0.6299787005f * c[ 2 ] );
				lab[ i ][ k ][ 0 ] = 0.2104542553f * l + 0.7936177850f * m - 0.0040720468f * s;
				lab[ i ][ k ][ 1 ] = 1.9779984951f * l - 2.4285922050f * m + 0.4505937099f * s;
				lab[ i ][ k ][ 2 ] = 0.0259040371f * l + 0.7827717662f * m - 0.8086757660f * s;
			}
	}
};

const InkTable& Inks()
{
	static const InkTable table;
	return table;
}

GLuint CompileStage( GLenum stage, const char* source )
{
	const GLuint id = glCreateShader( stage );
	glShaderSource( id, 1, &source, nullptr );
	glCompileShader( id );
	return id;
}

/// How the driver of this context compiles: while we wait for it, or on threads of its own.
enum class Compiler
{
	AtOnce,///< The host wants no threads: every shader is finished before InitGL returns.
	Waits, ///< The driver knows no threads.
	Threads
};
Compiler Driver()
{
	static const bool known = [] {
		GLint n = 0;
		glGetIntegerv( GL_NUM_EXTENSIONS, &n );
		for( GLint i = 0; i < n; ++i )
			if( const char* name = reinterpret_cast< const char* >( glGetStringi( GL_EXTENSIONS, i ) ) )
				if( !std::strcmp( name, "GL_KHR_parallel_shader_compile" ) || !std::strcmp( name, "GL_ARB_parallel_shader_compile" ) )
					return true;
		return false;
	}();
#ifdef __APPLE__//There the driver cannot be told, so the tests tell the plugin.
	static const bool tested = std::getenv( "PATH_AT_ONCE" ) != nullptr;
	if( tested )
		return Compiler::AtOnce;
#endif
	if( !known )
		return Compiler::Waits;
	GLint threads = 0;
	glGetIntegerv( 0x91B0, &threads );//GL_MAX_SHADER_COMPILER_THREADS, the same number in ARB and KHR
	if( threads == 0 )
		return Compiler::AtOnce;
	//Nvidia's driver says it has threads, but uses them only after somebody has asked for them.
	static thread_local HGLRC asked = nullptr;
	if( asked != wglGetCurrentContext() )
	{
		asked = wglGetCurrentContext();
		for( const char* name : { "glMaxShaderCompilerThreadsKHR", "glMaxShaderCompilerThreadsARB" } )
			if( const auto set = reinterpret_cast< void( WINAPI* )( GLuint ) >( wglGetProcAddress( name ) ) )
			{
				set( GLuint( threads ) );
				break;
			}
	}
	return Compiler::Threads;
}

/// Work on shaders that cannot be left to the driver, a little in every picture: all clips together share it.
class Slice
{
public:
	Slice()
	{
		const auto now = std::chrono::steady_clock::now();
		//A new picture: a pause since the last call, or on a very fast screen, where there is none, enough time since the
		//last share. A single shader can take much longer than its share; what it took does not count as waiting.
		if( now - last > std::chrono::milliseconds( 5 ) || now - given - spent > std::chrono::milliseconds( 5 ) )
		{
			given = now;
			spent = {};
		}
		start = now;
	}
	bool Left() const { return spent < std::chrono::milliseconds( 2 ); }
	~Slice()
	{
		const auto now = std::chrono::steady_clock::now();
		spent += now - start;
		last = now;
	}

private:
	std::chrono::steady_clock::time_point start;
	static inline thread_local std::chrono::steady_clock::time_point last, given;
	static inline thread_local std::chrono::steady_clock::duration spent;
};

std::mutex& programLock = *new std::mutex;
auto& programCache = *new std::map< std::pair< void*, std::string >, std::weak_ptr< PathPlugin::Shader::Program > >;
auto& leaving = *new std::vector< std::shared_ptr< PathPlugin::Shader::Program > >;///< Nobody wants them any more, but the driver is still compiling.
std::atomic< bool > anyLeaving = false;
}// namespace

struct PathPlugin::Shader::Program
{
	struct Uniform
	{
		const char* ptr;
		std::string name;
		GLint location;
	};

	void* context = nullptr;
	GLuint id = 0, stages[ 2 ] = {};
	bool started = false, settled = false, good = false;
	std::string text;///< The vertex shader, a zero, the fragment shader: until it is started.
	mutable std::vector< Uniform > uniforms;

	/// Nothing is asked here: the first question would wait for the driver.
	void Start()
	{
		started = true;
		stages[ 0 ] = CompileStage( GL_VERTEX_SHADER, text.c_str() );
		stages[ 1 ] = CompileStage( GL_FRAGMENT_SHADER, text.c_str() + std::strlen( text.c_str() ) + 1 );
		for( const GLuint stage : stages )
			glAttachShader( id, stage );
		glLinkProgram( id );
		std::string().swap( text );
	}

	/// Asking for the result waits until the driver has it.
	void Settle()
	{
		if( settled )
			return;
		if( !started )
			Start();
		settled = true;
		GLint ok = GL_FALSE;
		glGetProgramiv( id, GL_LINK_STATUS, &ok );
		good = ok == GL_TRUE;
		if( !good )
		{
			char log[ 1024 ] = {};
			glGetProgramInfoLog( id, sizeof( log ), nullptr, log );
			FFGLLog::LogToHost( log );
		}
		for( GLuint& stage : stages )
		{
			char log[ 1024 ] = {};
			glGetShaderiv( stage, GL_COMPILE_STATUS, &ok );
			if( !good && ok != GL_TRUE )
				glGetShaderInfoLog( stage, sizeof( log ), nullptr, log );
			if( log[ 0 ] )
				FFGLLog::LogToHost( log );
			glDetachShader( id, stage );
			glDeleteShader( stage );
			stage = 0;
		}
	}

	Program( void* ctx, GLuint prog ) : context( ctx ), id( prog ) {}
	~Program()
	{
		if( !id || wglGetCurrentContext() != context )
			return;
		for( const GLuint stage : stages )
			if( stage )
				glDeleteShader( stage );
		glDeleteProgram( id );
	}
	Program( const Program& ) = delete;

	GLint Find( const char* name ) const
	{
		for( const Uniform& u : uniforms )
			if( u.ptr == name )
				return u.location;
		for( const Uniform& u : uniforms )
			if( u.name == name )
				return u.location;
		const GLint loc = glGetUniformLocation( id, name );
		uniforms.push_back( { name, name, loc } );
		return loc;
	}
};

#ifdef __APPLE__
namespace
{
/// Apple's driver never gives back what it holds for a program, about 0.2 MB, not even after glDeleteProgram. So each one
/// is made once and stays for the next clip that wants it. The context is held too: another one at the same address would
/// find programs in the cache that it does not have. Both stay until nobody else holds the context.
void Keep( const std::shared_ptr< PathPlugin::Shader::Program >& program, void* context )
{
	static auto& kept = *new std::vector< std::shared_ptr< PathPlugin::Shader::Program > >;
	static auto& contexts = *new std::vector< void* >;
	//Nobody but us holds this one any more: it goes, and what was made in it goes with it.
	contexts.erase( std::remove_if( contexts.begin(), contexts.end(), [ context ]( void* old ) {
		if( old == context || CGLGetContextRetainCount( static_cast< CGLContextObj >( old ) ) > 1 )
			return false;
		kept.erase( std::remove_if( kept.begin(), kept.end(), [ old ]( const auto& p ) { return p->context == old; } ), kept.end() );
		for( auto i = programCache.begin(); i != programCache.end(); )
			i = i->first.first == old ? programCache.erase( i ) : std::next( i );
		CGLReleaseContext( static_cast< CGLContextObj >( old ) );
		return true;
	} ), contexts.end() );
	kept.push_back( program );
	if( std::find( contexts.begin(), contexts.end(), context ) == contexts.end() )
		contexts.push_back( CGLRetainContext( static_cast< CGLContextObj >( context ) ) );
}
}// namespace
#endif

/// To delete a program that is being compiled would wait for the driver, a third of a second for a long one. So it stays
/// until it is finished, and whoever asks for the same shader meanwhile gets it back.
void PathPlugin::Shader::Release()
{
	if( program && program->context == wglGetCurrentContext() && program.use_count() == 1 && program->started && !program->settled )
	{
		std::lock_guard< std::mutex > hold( programLock );
		leaving.push_back( std::move( program ) );
		anyLeaving = true;
	}
	program.reset();
}

void PathPlugin::Shader::Sweep( bool all )
{
	if( !anyLeaving )
		return;
	std::vector< std::shared_ptr< Program > > gone;//They are deleted after the lock is open again.
	void* const ctx = wglGetCurrentContext();
	std::lock_guard< std::mutex > hold( programLock );
	for( size_t i = 0; i < leaving.size(); )
	{
		GLint done = GL_TRUE;
		if( leaving[ i ]->context == ctx && !all && !leaving[ i ]->settled && Driver() == Compiler::Threads )
			glGetProgramiv( leaving[ i ]->id, 0x91B1, &done );//GL_COMPLETION_STATUS
		if( leaving[ i ]->context == ctx && done == GL_TRUE )
		{
			gone.push_back( std::move( leaving[ i ] ) );
			leaving.erase( leaving.begin() + i );
		}
		else
			++i;
	}
	anyLeaving = !leaving.empty();
}

bool PathPlugin::Shader::Compile( const char* vertex, const char* fragment )
{
	Release();
	if( !vertex || !vertex[ 0 ] || !fragment || !fragment[ 0 ] )
		return false;
	void* ctx = wglGetCurrentContext();
	if( !ctx )
		return false;
	std::string key;
	key.reserve( std::strlen( vertex ) + std::strlen( fragment ) + 1 );
	key.append( vertex );
	key.push_back( '\0' );
	key.append( fragment );
	{
		std::lock_guard< std::mutex > hold( programLock );
		//One that failed is not handed on: the next clip tries again.
		if( auto found = programCache[ { ctx, key } ].lock(); found && ( !found->settled || found->good ) )
		{
			program = std::move( found );
			return true;
		}
	}

	auto made = std::make_shared< Program >( ctx, glCreateProgram() );
	made->text = key;
	if( Driver() == Compiler::AtOnce )
	{
		made->Settle();
		if( !made->good )
			return false;
	}
	{
		std::lock_guard< std::mutex > hold( programLock );
		programCache[ { ctx, key } ] = made;
#ifdef __APPLE__
		Keep( made, ctx );
#endif
	}
	program = std::move( made );
	return true;
}

bool PathPlugin::Shader::Compile( const std::string& vertex, const std::string& fragment )
{
	return Compile( vertex.c_str(), fragment.c_str() );
}

bool PathPlugin::Shader::Settled( bool& good ) const
{
	if( program && !program->settled )
	{
		const Slice slice;
		if( !slice.Left() )
			return false;
		if( !program->started )
			program->Start();
		GLint done = GL_TRUE;
		if( Driver() == Compiler::Threads )
			glGetProgramiv( program->id, 0x91B1, &done );//GL_COMPLETION_STATUS
		if( done != GL_TRUE )
			return false;
		program->Settle();
	}
	good = good && ( !program || program->good );
	return true;
}

GLuint PathPlugin::Shader::GetGLID() const
{
	return program ? program->id : 0;
}

GLint PathPlugin::Shader::FindUniform( const char* name ) const
{
	return program ? program->Find( name ) : -1;
}

void PathPlugin::Shader::Set( const char* name, float v ) const
{
	glUniform1f( FindUniform( name ), v );
}
void PathPlugin::Shader::Set( const char* name, float v1, float v2 ) const
{
	glUniform2f( FindUniform( name ), v1, v2 );
}
void PathPlugin::Shader::Set( const char* name, float v1, float v2, float v3 ) const
{
	glUniform3f( FindUniform( name ), v1, v2, v3 );
}
void PathPlugin::Shader::Set( const char* name, float v1, float v2, float v3, float v4 ) const
{
	glUniform4f( FindUniform( name ), v1, v2, v3, v4 );
}
void PathPlugin::Shader::Set( const char* name, int v ) const
{
	glUniform1i( FindUniform( name ), v );
}

PathPlugin::PathPlugin( unsigned int inputs, std::vector< Param > list ) :
	params( std::move( list ) )
{
	SetMinInputs( inputs );
	SetMaxInputs( inputs );
	hostTime = -1.0;//The SDK leaves this uninitialised.
	for( unsigned int i = 0; i < params.size(); ++i )
	{
		const Param& p = params[ i ];
		if( p.isSound )
			SetBufferParamInfo( i, p.name.c_str(), Ears::kBins, FF_USAGE_FFT );
		else if( !p.files.empty() )
			SetFileParamInfo( i, p.name.c_str(), p.files, p.text.c_str() );
		else if( p.isText )
			SetParamInfo( i, p.name.c_str(), FF_TYPE_TEXT, p.text.c_str() );
		else if( p.choices.empty() )
			SetParamInfo( i, p.name.c_str(), p.isButton ? FF_TYPE_EVENT : p.isSwitch ? FF_TYPE_BOOLEAN : FF_TYPE_STANDARD, p.value );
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
	Shader::Sweep( false );
	std::lock_guard< std::mutex > hold( liveLock );
	drawn = std::chrono::steady_clock::now();
	for( PathPlugin* p : live )
		if( !p->going && p->home == home && p->width > 0 && drawn - p->drawn > kIdle )
		{
			p->Free();
			p->width = p->height = 0;//It allocates again if it is ever drawn again.
		}
}

FFResult PathPlugin::InitGL( const FFGLViewportStruct* vp )
{
	{
		std::lock_guard< std::mutex > hold( liveLock );
		home = wglGetCurrentContext();
		going = false;
	}
	settled = broken = false;
	if( !quad.Initialise() || !Compile() || ( Settled() && broken ) )
	{
		FFGLLog::LogToHost( "Path: a shader did not compile" );
		DeInitGL();
		return FF_FAIL;
	}
	return CFFGLPlugin::InitGL( vp );
}

bool PathPlugin::Settled()
{
	if( settled )
		return true;
	bool good = true, all = true;
	for( const Shader* s : sharedShaders )
		all = s->Settled( good ) && all;
	if( !all )
		return false;
	settled = true;
	broken = !good;
	if( good )
		Settle();
	else
		FFGLLog::LogToHost( "Path: a shader did not compile" );
	return true;
}

void PathPlugin::Pass()
{
	const FFGLTextureStruct& in = *frame->inputTextures[ 0 ];
	GLuint from = 0;
	glGenFramebuffers( 1, &from );
	glBindFramebuffer( GL_READ_FRAMEBUFFER, from );
	glFramebufferTexture2D( GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, in.Handle, 0 );
	glBindFramebuffer( GL_DRAW_FRAMEBUFFER, frame->HostFBO );
	const FFGLViewportStruct& v = currentViewport;
	glBlitFramebuffer( 0, 0, in.Width, in.Height, v.x, v.y, v.x + v.width, v.y + v.height, GL_COLOR_BUFFER_BIT, GL_LINEAR );
	ToHost();
	glDeleteFramebuffers( 1, &from );
}

/// Another clip may be freeing the textures of this one right now, because it was not drawn for a while. This waits until it is done.
void PathPlugin::Leaving()
{
	std::lock_guard< std::mutex > hold( liveLock );
	going = true;
}

FFResult PathPlugin::DeInitGL()
{
	Leaving();
	//Avenue draws a new plugin's preview in a second GL context and cleans up from its main one. Framebuffers and
	//vertex arrays are numbered per context, so deleting ours there would delete Avenue's own and flatten its whole
	//picture until a restart. Leaving a 320x240 preview behind, once per install, is the lesser evil.
	for( Shader* s : sharedShaders )
		s->Release();
	sharedShaders.clear();
	if( !AtHome() )
	{
		shaders.clear();
		std::lock_guard< std::mutex > hold( liveLock );
		home = nullptr;//FreeIdle leaves it alone from here on.
		width = height = 0;
		return FF_SUCCESS;
	}
	for( FFGLShader* s : shaders )
		s->FreeGLResources();
	shaders.clear();
	Free();
	width = height = 0;
	quad.Release();
	bool last = true;
	{
		std::lock_guard< std::mutex > hold( liveLock );
		for( const PathPlugin* p : live )
			last = last && ( p == this || p->home != home );
		home = nullptr;
	}
	Shader::Sweep( last );//The context may be gone after this.
	return FF_SUCCESS;
}

bool PathPlugin::AtHome() const
{
	return home && wglGetCurrentContext() == home;
}

bool PathPlugin::PreAllocate( const FFGLViewportStruct* vp )
{
	if( !vp || vp->width == 0 || vp->height == 0 )
		return true;
	const int w = std::max( 1, int( vp->width ) ), h = std::max( 1, int( vp->height ) );
	if( w == width && h == height )
		return true;
	Free();
	if( !Allocate( w, h ) )
	{
		Free();
		width = height = 0;
		return false;
	}
	width = w;
	height = h;
	std::lock_guard< std::mutex > hold( liveLock );
	drawn = std::chrono::steady_clock::now();
	return true;
}

bool PathPlugin::Allocate( int, int )
{
	return true;
}

FFResult PathPlugin::ProcessOpenGL( ProcessOpenGLStruct* gl )
{
	if( gl->numInputTextures < GetMinInputs() || ( GetMinInputs() > 0 && gl->inputTextures[ 0 ] == nullptr ) )
		return FF_FAIL;

	frame = gl;
	//The first clip on this computer: the driver needs up to a second for the shaders. The show goes on meanwhile.
	if( broken && Again() )
		settled = broken = false;
	if( !Settled() || broken )
	{
		if( GetMinInputs() > 0 )
			Pass();
		return broken ? FF_FAIL : FF_SUCCESS;
	}
	Tick();
	FreeIdle();
	if( !Fit( std::max( 1, int( currentViewport.width ) ), std::max( 1, int( currentViewport.height ) ) ) )
		return FF_FAIL;
	//What a frame may find switched on, and must leave as it was.
	const GLenum switches[] = { GL_BLEND, GL_DEPTH_TEST, GL_CULL_FACE, GL_STENCIL_TEST, GL_FRAMEBUFFER_SRGB,
		GL_COLOR_LOGIC_OP, GL_SAMPLE_ALPHA_TO_COVERAGE, GL_SAMPLE_COVERAGE, GL_SAMPLE_MASK, GL_POLYGON_OFFSET_FILL, GL_SCISSOR_TEST };
	GLboolean had[ std::size( switches ) ], mask = GL_TRUE;
	GLint depth = GL_LESS, unit = GL_TEXTURE0, blend[ 4 ] = { GL_ONE, GL_ZERO, GL_ONE, GL_ZERO }, sampler[ 9 ] = {}, sum[ 2 ] = { GL_FUNC_ADD, GL_FUNC_ADD }, face = GL_CCW, cull = GL_BACK;
	for( size_t i = 0; i < std::size( switches ); ++i )
	{
		had[ i ] = glIsEnabled( switches[ i ] );
		if( had[ i ] )
			glDisable( switches[ i ] );
	}
	glGetIntegerv( GL_DEPTH_FUNC, &depth );
	glGetBooleanv( GL_DEPTH_WRITEMASK, &mask );
	glGetIntegerv( GL_ACTIVE_TEXTURE, &unit );
	const GLenum factors[] = { GL_BLEND_SRC_RGB, GL_BLEND_DST_RGB, GL_BLEND_SRC_ALPHA, GL_BLEND_DST_ALPHA };
	for( int i = 0; i < 4; ++i )
		glGetIntegerv( factors[ i ], &blend[ i ] );
	glGetIntegerv( GL_BLEND_EQUATION_RGB, &sum[ 0 ] );
	glGetIntegerv( GL_BLEND_EQUATION_ALPHA, &sum[ 1 ] );
	glGetIntegerv( GL_FRONT_FACE, &face );
	glGetIntegerv( GL_CULL_FACE_MODE, &cull );
	glBlendEquation( GL_FUNC_ADD );
	glFrontFace( GL_CCW );
	glCullFace( GL_BACK );
	GLboolean colours[ 4 ] = { GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE };
	glGetBooleanv( GL_COLOR_WRITEMASK, colours );
	if( !colours[ 0 ] || !colours[ 1 ] || !colours[ 2 ] || !colours[ 3 ] )
		glColorMask( GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE );
	const int units = std::min( std::max( TextureUnits(), 1 ), 9 );
	for( int i = 0; i < units; ++i )//The host's samplers would overrule how our textures want to be read.
	{
		glActiveTexture( GL_TEXTURE0 + i );
		glGetIntegerv( GL_SAMPLER_BINDING, &sampler[ i ] );
		if( sampler[ i ] )
			glBindSampler( i, 0 );
	}
	glActiveTexture( GL_TEXTURE0 );
	Draw();

	//Hand the context back the way the host lent it.
	for( int u = units - 1; u >= 0; --u )
	{
		glActiveTexture( GL_TEXTURE0 + u );
		glBindTexture( GL_TEXTURE_2D, 0 );
	}
	for( int i = 0; i < units; ++i )
		if( sampler[ i ] )
			glBindSampler( i, sampler[ i ] );
	if( !colours[ 0 ] || !colours[ 1 ] || !colours[ 2 ] || !colours[ 3 ] )
		glColorMask( colours[ 0 ], colours[ 1 ], colours[ 2 ], colours[ 3 ] );
	glActiveTexture( unit );
	for( size_t i = 0; i < std::size( switches ); ++i )
		had[ i ] ? glEnable( switches[ i ] ) : glDisable( switches[ i ] );
	glDepthFunc( depth );
	glDepthMask( mask );
	glBlendFuncSeparate( blend[ 0 ], blend[ 1 ], blend[ 2 ], blend[ 3 ] );
	glBlendEquationSeparate( sum[ 0 ], sum[ 1 ] );
	glFrontFace( face );
	glCullFace( cull );
	glUseProgram( 0 );
	return FF_SUCCESS;
}

FFResult PathPlugin::SetTime( double time )
{
	//A time that is no number would stay in the clock, and in all that is counted from it, for good.
	return std::isfinite( time ) ? CFFGLPlugin::SetTime( time ) : FF_FAIL;
}

/// The time since the last frame.
void PathPlugin::Tick()
{
	//A paused or looping host clock must not stop or rewind a simulation.
	dt = hostTime - lastHost;
	if( dt > 0.25 )//Resolume counts in thousandths of a second, other hosts in seconds.
		dt *= 0.001;
	if( lastHost < 0.0 || dt <= 0.0 || dt > 0.25 )
		dt = 1.0 / 60.0;
	lastHost = hostTime;
	clock += dt;
	owed += dt * 60.0;
	++frames;
}

/// Makes the textures again when the picture has another size.
bool PathPlugin::Fit( int w, int h )
{
	if( w == width && h == height )
		return true;
	Free();
	if( !Allocate( w, h ) )
	{
		Free();
		width = height = 0;
		ToHost();
		return false;
	}
	width = w;
	height = h;
	return true;
}

FFResult PathPlugin::DrawHosted( ProcessOpenGLStruct* gl, int w, int h, double time )
{
	hostTime = time;
	currentViewport = { 0, 0, GLuint( std::max( 1, w ) ), GLuint( std::max( 1, h ) ) };
	frame = gl;
	if( broken && Again() )
		settled = broken = false;
	if( !Settled() || broken )
		return FF_FAIL;
	Tick();
	{
		std::lock_guard< std::mutex > hold( liveLock );
		drawn = std::chrono::steady_clock::now();
	}
	if( !Fit( currentViewport.width, currentViewport.height ) )
		return FF_FAIL;
	glActiveTexture( GL_TEXTURE0 );
	Draw();
	glActiveTexture( GL_TEXTURE0 );
	glBindTexture( GL_TEXTURE_2D, 0 );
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

void PathPlugin::Turn( int index, float value )
{
	if( params[ index ].value == value )
		return;
	params[ index ].value = value;
	RaiseParamEvent( unsigned( index ), FF_EVENT_FLAG_VALUE );
}

float PathPlugin::GetFloatParameter( unsigned int index )
{
	return index < params.size() ? params[ index ].value : 0.0f;
}

namespace
{
const GLenum kUnpack[] = { GL_UNPACK_ALIGNMENT, GL_UNPACK_ROW_LENGTH, GL_UNPACK_IMAGE_HEIGHT, GL_UNPACK_SKIP_PIXELS, GL_UNPACK_SKIP_ROWS, GL_UNPACK_SKIP_IMAGES, GL_UNPACK_SWAP_BYTES };
}

PathPlugin::Unpack::Unpack()
{
	for( int i = 0; i < 7; ++i )
	{
		glGetIntegerv( kUnpack[ i ], &had[ i ] );
		glPixelStorei( kUnpack[ i ], i == 0 ? 4 : 0 );
	}
	//With the host's buffer bound, a pointer to a picture would be read as a place in that buffer.
	glGetIntegerv( GL_PIXEL_UNPACK_BUFFER_BINDING, &buffer );
	glBindBuffer( GL_PIXEL_UNPACK_BUFFER, 0 );
	glGetIntegerv( GL_ACTIVE_TEXTURE, &unit );
	glActiveTexture( GL_TEXTURE0 );
	glGetIntegerv( GL_TEXTURE_BINDING_2D, &picture );
}

PathPlugin::Unpack::~Unpack()
{
	glActiveTexture( GL_TEXTURE0 );
	glBindTexture( GL_TEXTURE_2D, picture );
	glActiveTexture( unit );
	glBindBuffer( GL_PIXEL_UNPACK_BUFFER, buffer );
	for( int i = 0; i < 7; ++i )
		glPixelStorei( kUnpack[ i ], had[ i ] );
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

bool PathPlugin::Build( Shader& shader, const char* fragment )
{
	sharedShaders.push_back( &shader );
	return shader.Compile( kVertex, std::string( glsl::common ) + fragment );
}

bool PathPlugin::Start( Shader& shader, const std::string& fragment )
{
	return shader.Compile( kVertex, fragment );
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

void PathPlugin::Use( const Shader& shader, int w, int h, float t )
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
	const auto& lab = Inks().lab;
	for( int k = 0; k < 5; ++k )
	{
		const float *a = lab[ i ][ k ], *b = lab[ i + 1 ][ k ];
		shader.Set( names[ k ], a[ 0 ] + f * ( b[ 0 ] - a[ 0 ] ), a[ 1 ] + f * ( b[ 1 ] - a[ 1 ] ), a[ 2 ] + f * ( b[ 2 ] - a[ 2 ] ) );
	}
}

void PathPlugin::SetRamp( const Shader& shader )
{
	static const char* names[] = { "Ramp[0]", "Ramp[1]", "Ramp[2]", "Ramp[3]", "Ramp[4]" };
	const float x = P( palette ) * float( kInkCount - 1 );
	const int i = std::min( int( x ), kInkCount - 2 );
	const float f = x - float( i );
	const auto& lab = Inks().lab;
	for( int k = 0; k < 5; ++k )
	{
		const float *a = lab[ i ][ k ], *b = lab[ i + 1 ][ k ];
		shader.Set( names[ k ], a[ 0 ] + f * ( b[ 0 ] - a[ 0 ] ), a[ 1 ] + f * ( b[ 1 ] - a[ 1 ] ), a[ 2 ] + f * ( b[ 2 ] - a[ 2 ] ) );
	}
}

void PathPlugin::Texture( FFGLShader& shader, const char* name, int unit, GLuint texture )
{
	glActiveTexture( GL_TEXTURE0 + unit );
	glBindTexture( GL_TEXTURE_2D, texture );
	shader.Set( name, unit );
}

void PathPlugin::Texture( const Shader& shader, const char* name, int unit, GLuint texture )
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
