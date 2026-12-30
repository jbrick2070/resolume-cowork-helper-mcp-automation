#pragma once
#include <FFGLSDK.h>
#ifndef _WIN32
#include "Mac.h"
#endif
#include <algorithm>
#include <chrono>
#include <cmath>
#include <memory>
#include <random>
#include <string>
#include <vector>

/// What every Path plugin shares: a table of 0-1 parameters, a clock, the ink ramps and
/// off-screen targets. A plugin adds its shaders and one Draw().
///
/// Parameter 0 is always "Drive". Link it to an FFT band in Resolume.
class PathPlugin : public CFFGLPlugin
{
public:
	~PathPlugin() override;
	FFResult InitGL( const FFGLViewportStruct* vp ) override;
	FFResult DeInitGL() override;
	FFResult ProcessOpenGL( ProcessOpenGLStruct* gl ) override;
	FFResult SetTime( double time ) override;
	/// False while the shaders are not ready, or one did not compile: a source has drawn nothing then.
	bool Drawing() const { return settled && !broken; }
	/// For a plugin that draws inside another one, which has already put the host's state aside.
	FFResult DrawHosted( ProcessOpenGLStruct* gl, int w, int h, double time );
	FFResult SetFloatParameter( unsigned int index, float value ) override;
	float GetFloatParameter( unsigned int index ) override;

	struct Param
	{
		std::string name;
		float value;
		std::vector< std::string > choices = {};///< A menu instead of a slider: value is the index.
		bool isSwitch = false;
		std::string group = {}, label = {};     ///< The fold it is shown in, and its name there.
		bool isButton = false;
		bool isSound = false;                   ///< Takes the spectrum of the music. Resolume shows a menu there: where it comes from.
		std::vector< std::string > files = {};  ///< Takes a file with one of these endings.
		bool isText = false;                    ///< Takes typed words.
		std::string text = {};                  ///< The words at the start.
	};
	const std::vector< Param >& Params() const { return params; }

	/// A linked shader program shared across instances in the same GL context, with cached uniform locations.
	class Shader
	{
	public:
		bool Compile( const char* vertex, const char* fragment );
		bool Compile( const std::string& vertex, const std::string& fragment );
		void Release();
		/// False while the card's driver is still busy with it. good turns false when it did not compile.
		bool Settled( bool& good ) const;
		GLuint GetGLID() const;
		GLint FindUniform( const char* name ) const;
		void Set( const char* name, float v ) const;
		void Set( const char* name, float v1, float v2 ) const;
		void Set( const char* name, float v1, float v2, float v3 ) const;
		void Set( const char* name, float v1, float v2, float v3, float v4 ) const;
		void Set( const char* name, int v ) const;

		struct Program;

		static void Sweep( bool all );             ///< Deletes what was let go in this context: what the driver has finished, or all.

	private:
		std::shared_ptr< Program > program;
	};

protected:
	PathPlugin( unsigned int inputs, std::vector< Param > params );

	/// A pair of float textures: read one, write the other, Swap(). SDK FFGLFBO is not used
	/// because its Release() deletes the depth buffer twice and never the colour texture.
	struct Loop
	{
		GLuint fbo[ 2 ] = {}, tex[ 2 ] = {};
		int width = 0, height = 0, front = 0;
		bool Create( int w, int h, GLint format, GLint filter, GLint wrap );
		void Release();
		GLuint Read() const { return tex[ front ]; }
		GLuint Write() const { return fbo[ 1 - front ]; }
		void Swap() { front = 1 - front; }
	};

	virtual bool Compile() = 0;                 ///< Build the shaders. The driver may still be at it when this returns.
	virtual void Settle() {}                    ///< The shaders are finished: called once, before the first Draw().
	bool Settled();                             ///< False while the driver compiles.
	virtual bool Allocate( int w, int h );      ///< (Re)create targets. Called again when the size changes.
	virtual void Free() {}                      ///< Release targets. Must be safe to call twice.
	virtual void Draw() = 0;                    ///< Render one frame and finish on ToHost().
	virtual bool Again() { return false; }          ///< A shader did not compile. True when there is another one to try instead.
	virtual int TextureUnits() const { return 8; }///< Highest number of texture units Draw() touches.

	float P( int index ) const { return params[ index ].value; }

	/// Light that follows a knob: up at once, but not more often than some three times a second, and down softly.
	/// apart is the shortest time between two rises. With exact it starts at the knob and comes to rest on it, so a knob
	/// that stands still looks as it did without this.
	struct Slow
	{
		float now = 0.0f, since = 1.0f;
		bool young = true;
		void To( float to, double dt, float apart = 0.40f, bool exact = false )
		{
			if( exact && young )
				now = to;
			young = false;
			since += float( dt );
			if( to > now + 0.08f && since > apart )
				since = 0.0f;
			if( since < 0.07f )
				now += std::max( to - now, 0.0f ) * float( 1.0 - std::exp( -dt / 0.02 ) );
			else if( to < now || ( exact && to - now <= 0.08f ) )//A small step up is no flash, and has to get there.
				now += ( to - now ) * float( 1.0 - std::exp( -dt / 0.16 ) );
			if( exact && std::fabs( to - now ) < 0.001f )
				now = to;
		}
	};
	void Turn( int index, float value );        ///< The plugin turns a knob itself and tells Resolume, which then shows it.
	double Drift( int slot, double rate );      ///< Integrates rate over time, so moving a speed knob never jumps.
	float Random() { return std::uniform_real_distribution< float >( 0.0f, 1.0f )( rng ); }
	int StepsAt60();                            ///< Whole 60 Hz steps owed this frame, at most 4.

	void Leaving();                             ///< First of all in every DeInitGL(): no other clip tidies up in here from now on.
	bool AtHome() const;                        ///< False when called from another GL context than InitGL was.
	bool PreAllocate( const FFGLViewportStruct* vp );///< Allocate targets at InitGL time so frame 0 has no allocation spike.
	bool Build( ffglex::FFGLShader& shader, const char* fragment );
	bool Build( Shader& shader, const char* fragment );
	bool Start( Shader& shader, const std::string& fragment );///< While clips run: the driver works on it in the background. Use it once it is Settled().
	void Use( ffglex::FFGLShader& shader, int w, int h, float t );
	void Use( const Shader& shader, int w, int h, float t );
	void Texture( ffglex::FFGLShader& shader, const char* name, int unit, GLuint texture );
	void Texture( const Shader& shader, const char* name, int unit, GLuint texture );
	void Into( const Loop& loop );              ///< Draw to the loop's back texture.
	void ToHost();                              ///< Draw to Resolume.
	void Quad() { quad.Draw(); }

	/// While one lives, pictures can be sent to the card as they lie in memory; the host's settings come back after it.
	class Unpack
	{
	public:
		Unpack();
		~Unpack();
		Unpack( const Unpack& ) = delete;

	private:
		GLint had[ 7 ] = {}, buffer = 0, unit = 0, picture = 0;
	};

	std::vector< ffglex::FFGLShader* > shaders; ///< Freed for you.
	std::vector< Shader* > sharedShaders;       ///< Freed for you.
	ProcessOpenGLStruct* frame = nullptr;
	int width = 0, height = 0;
	double dt = 0.0, clock = 0.0;
	unsigned int frames = 0;

private:
	void Pass();                                ///< The input, unchanged, without a shader.
	void Tick();
	bool Fit( int w, int h );
	void SetRamp( ffglex::FFGLShader& shader );
	void SetRamp( const Shader& shader );
	void FreeIdle();                            ///< Takes the targets back from instances that stopped drawing.
	std::vector< Param > params;
	std::chrono::steady_clock::time_point drawn;
	void* home = nullptr;                       ///< The GL context this instance was made in.
	bool going = false;                         ///< It is being closed.
	int palette = -1;
	bool settled = false, broken = false;       ///< broken: a shader did not compile.
	double drift[ 6 ] = {};
	double lastHost = -1.0, owed = 0.0;
	ffglex::FFGLScreenQuad quad;
	std::mt19937 rng{ 1967 };
};

/// Copies the host texture into a plain one: the host's may be padded, and has no mips.
class PathEffect : public PathPlugin
{
protected:
	using PathPlugin::PathPlugin;
	bool Compile() override;
	bool Allocate( int w, int h ) override;
	void Free() override;
	void CopyInput( bool mips = false );
	void ShowInput();                           ///< Draws the copy, unchanged, to Resolume.
	void Blank();                               ///< Black instead of a copy.
	Loop input;

private:
	Shader copy;
};

#define PATH_ABOUT "Path. Free, MIT licence" ///< What Resolume shows as the plugin's own text. 3Dster has its own.

/// The plugin's id card as it lies in the file: FFGL's own struct. The SDK fills its copy in when the plugin starts, so whoever only reads
/// the file, like the upload page of Juicebar, would find no name and no id. tools/card.py looks whether it is there.
constexpr PluginInfoStruct IdCard( const char* id, const char* name, FFUInt32 type )
{
	PluginInfoStruct card{};
	card.APIMajorVersion = 2;
	card.APIMinorVersion = 1;
	for( int i = 0; i < 4; ++i )
		card.PluginUniqueID[ i ] = id[ i ];
	for( int i = 0; i < 16 && name[ i ]; ++i )
		card.PluginName[ i ] = name[ i ];
	card.PluginType = type;
	return card;
}
#ifdef _MSC_VER // Nothing in the plugin uses the card. The linker has to keep it all the same.
#define PATH_KEEP __pragma( comment( linker, "/include:PathIdCard" ) )
#define PATH_USED
#else
#define PATH_KEEP
#define PATH_USED __attribute__( ( used ) )
#endif
#define PATH_PLUGIN( Class, id, name, type, about )                                                        \
	PATH_KEEP extern "C" PATH_USED const PluginInfoStruct PathIdCard = IdCard( id, name, type );           \
	static CFFGLPluginInfo PluginInfo( PluginFactory< Class >, id, name, 2, 1, 1, 0, type, about, PATH_ABOUT );
