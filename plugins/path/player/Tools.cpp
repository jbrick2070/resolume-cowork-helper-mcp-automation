#include "Tools.h"
#include "Ui.h"
#include <chrono>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <functional>
#include <iomanip>
#include <random>
#include <sstream>
#include <thread>

Bands Pulse( double time, float strength )
{
	const float beat = std::exp( -6.0f * float( std::fmod( time, 0.5 ) ) ) * strength;
	const float off = std::exp( -9.0f * float( std::fmod( time + 0.25, 0.5 ) ) ) * strength;
	return { beat, 0.6f * off, 0.8f * off, 0.7f * beat };
}

std::vector< unsigned char > ReadBack( GLuint texture, int width, int height )
{
	std::vector< unsigned char > pixels( size_t( width ) * height * 4 );
	glBindTexture( GL_TEXTURE_2D, texture );
	glGetTexImage( GL_TEXTURE_2D, 0, GL_RGBA, GL_UNSIGNED_BYTE, pixels.data() );
	glBindTexture( GL_TEXTURE_2D, 0 );
	return pixels;
}

int Describe( const Library& library )
{
	std::printf( "[" );
	for( size_t i = 0; i < library.plugins.size(); ++i )
	{
		const Plugin& p = *library.plugins[ i ];
		std::printf( "%s\n  {\"name\": \"%s\", \"id\": \"%s\", \"kind\": \"%s\", \"params\": {", i ? "," : "", p.name.c_str(), p.id.c_str(), p.isSource ? "source" : "effect" );
		for( size_t k = 0; k < p.params.size(); ++k )
			std::printf( "%s\"%s\": %.4g", k ? ", " : "", p.params[ k ].name.c_str(), p.params[ k ].initial );
		std::printf( "}}" );
	}
	std::printf( "\n]\n" );
	return 0;
}

int Shot( const Library& library, const std::string& text, const std::wstring& file, int frames, int width, int height, float drive )
{
	std::string error;
	const auto look = library.Parse( text, width, height, error );
	if( !look )
	{
		std::fprintf( stderr, "%s\n", error.c_str() );
		return 1;
	}
	GLuint result = 0;
	auto start = std::chrono::steady_clock::now();
	for( int i = 0; i < frames; ++i )
	{
		if( i == frames / 2 )//The first half warms up and is not timed.
		{
			glFinish();
			start = std::chrono::steady_clock::now();
		}
		result = look->Render( 100.0 + i / 60.0, Pulse( i / 60.0, drive ) );
	}
	const std::vector< unsigned char > pixels = ReadBack( result, width, height );
	const double ms = std::chrono::duration< double, std::milli >( std::chrono::steady_clock::now() - start ).count() / ( frames - frames / 2 );
	for( const auto& slot : look->slots )
		if( slot->failed )
			std::printf( "FAILED: %s\n", slot->plugin.name.c_str() );
	double sum = 0;
	for( size_t i = 0; i < pixels.size(); ++i )
		sum += i % 4 < 3 ? pixels[ i ] : 0;
	std::printf( "%s: %.2f ms a frame, mean level %.3f\n", look->name.c_str(), ms, sum / ( pixels.size() * 0.75 * 255 ) );
	return SavePng( file, width, height, pixels ) ? 0 : 1;
}

namespace
{
/// Writes a look for Path One: the generator on its menu, the effects on its switches.
std::string ForPathOne( const Look& look, const std::string& prefix, bool source )
{
	static const char* generators[] = { "Field", "Cells", "Escape", "Reaction", "Swarm" };
	std::ostringstream out;
	out << prefix << ( source ? "Path One Source" : "Path One" ) << " Drive=1 Sort=0 Relief=0 Echo=0";
	for( const auto& slot : look.slots )
	{
		std::string title = slot->plugin.name.substr( 5 );
		if( slot->plugin.isSource )
			for( int g = 0; g < 5; ++g )
			{
				if( title == generators[ g ] )
					out << " Picture=" << g + !source;
			}
		else
			out << " " << title << "=1";
		if( title == "Reaction" )
			title = "React";
		for( size_t i = 0; i < slot->values.size(); ++i )
		{
			const Value& v = slot->values[ i ];
			const bool shared = slot->plugin.isSource && slot->plugin.params[ i ].name == "Palette";
			out << " " << ( shared ? "" : title + "_" ) << slot->plugin.params[ i ].name << "=" << std::setprecision( 9 ) << v.base;
			if( v.amount != 0.0f )
				out << "~" << kBandNames[ v.band ] << ":" << v.amount;
		}
	}
	return out.str();
}
}// namespace

int Compare( const Library& library, const std::wstring& looksFile )
{
	//Path One has to draw exactly what the separate plugins draw: every look, then random settings of every control.
	std::vector< std::string > lines;
	std::ifstream file( looksFile );
	for( std::string line; std::getline( file, line ); )
		if( !line.empty() && line[ 0 ] != '#' && line[ 0 ] != '\r' )
			lines.push_back( line );
	std::mt19937 rng( 11 );
	std::uniform_real_distribution< float > any( 0.0f, 1.0f );
	std::string error;
	int failures = 0, compared = 0;
	auto compare = [ & ]( const std::string& name, const std::string& separate, const std::string& together ) {
		const int w = 320, h = 180;
		const auto a = library.Parse( separate, w, h, error );
		const auto b = a ? library.Parse( together, w, h, error ) : nullptr;
		if( !b )
		{
			std::printf( "FAIL %s: %s\n", name.c_str(), error.c_str() );
			++failures;
			return;
		}
		GLuint x = 0, y = 0;
		for( int i = 0; i < 45; ++i )
		{
			x = a->Render( 5.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
			y = b->Render( 5.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
		}
		const auto p = ReadBack( x, w, h ), q = ReadBack( y, w, h );
		int worst = 0;
		for( size_t k = 0; k < p.size(); ++k )
			worst = std::max( worst, std::abs( int( p[ k ] ) - int( q[ k ] ) ) );
		if( worst > 0 || glGetError() )
		{
			std::printf( "FAIL %s: differs by up to %d of 255\n", name.c_str(), worst );
			++failures;
		}
		++compared;
	};
	for( const std::string& line : lines )
		if( const auto look = library.Parse( line, 16, 16, error ) )
			for( bool source : { true, false } )
				compare( look->name + ( source ? " (source)" : " (effect)" ), look->Text(), ForPathOne( *look, source ? "" : "Path Cells | ", source ) );
		else
			std::printf( "FAIL %s\n", error.c_str() ), ++failures;

	std::vector< std::string > generators, effects = { "Path Sort", "Path Relief", "Path Echo" };
	for( const auto& plugin : library.plugins )
		if( plugin->isSource && plugin->name.rfind( "Path ", 0 ) == 0 )
			generators.push_back( plugin->name );
	for( int round = 0; round < 24; ++round )
	{
		std::string text = generators[ round % generators.size() ];
		for( int e = 0; e < 3; ++e )
			if( round % 8 & ( 1 << e ) )
				text += " | " + effects[ e ];
		const auto look = library.Parse( text, 16, 16, error );
		if( !look )
			continue;
		for( auto& slot : look->slots )
			for( Value& v : slot->values )
				v.base = std::round( any( rng ) * 1000.0f ) / 1000.0f;
		compare( "random " + std::to_string( round ), look->Text(), ForPathOne( *look, "", true ) );
		if( look->slots.size() > 1 )
		{
			const std::string whole = look->Text();
			look->slots.erase( look->slots.begin() );//The same effects on somebody else's picture.
			compare( "random " + std::to_string( round ) + " on input", whole, whole.substr( 0, whole.find( " | " ) ) + ForPathOne( *look, " | ", false ) + " Picture=0" );
		}
	}
	if( failures )
		std::printf( "%d of %d differ\n", failures, compared );
	else
		std::printf( "Path One draws what the separate plugins draw, pixel for pixel, in all %d comparisons\n", compared );
	return failures ? 1 : 0;
}

int Test( const Library& library )
{
	int failures = 0;
	std::mt19937 rng( 7 );
	std::uniform_real_distribution< float > any( 0.0f, 1.0f );
	std::vector< const Plugin* > all;
	for( const auto* list : { &library.plugins, &library.combined } )
		for( const auto& plugin : *list )
			all.push_back( plugin.get() );
	for( const Plugin* plugin : all )
	{
		auto check = [ & ]( bool ok, const char* what ) {
			if( !ok )
				std::printf( "FAIL %s: %s\n", plugin->name.c_str(), what );
			failures += !ok;
		};
		std::string error;
		const std::string source = plugin->isSource ? "" : "Path Cells | ";

		//Runs a look and returns its last frame, checking GL errors and the state handed back every frame.
		auto run = [ & ]( Look& look, int frames, std::function< void( int ) > each ) {
			GLuint out = 0;
			for( int i = 0; i < frames; ++i )
			{
				if( each )
					each( i );
				out = look.Render( 5.0 + i / 60.0, Pulse( i / 60.0, 1.0f ) );
				GLint program, unit, blend = glIsEnabled( GL_BLEND ), texture, buffer, vertices;
				glGetIntegerv( GL_CURRENT_PROGRAM, &program );
				glGetIntegerv( GL_ACTIVE_TEXTURE, &unit );
				glGetIntegerv( GL_TEXTURE_BINDING_2D, &texture );
				glGetIntegerv( GL_ARRAY_BUFFER_BINDING, &buffer );
				glGetIntegerv( GL_VERTEX_ARRAY_BINDING, &vertices );
				if( const GLenum gl = glGetError() )
				{
					check( false, ( "GL error " + std::to_string( gl ) ).c_str() );
					break;
				}
				if( program || unit != GL_TEXTURE0 || blend || texture || buffer || vertices )
				{
					check( false, "left GL state changed" );
					break;
				}
			}
			for( const auto& slot : look.slots )
				check( !slot->failed, "refused to render" );
			return ReadBack( out, look.width, look.height );
		};
		auto spread = []( const std::vector< unsigned char >& pixels ) {
			double sum = 0, squares = 0;
			const size_t n = pixels.size() / 4;
			for( size_t i = 0; i < n; ++i )
			{
				const double v = ( pixels[ i * 4 ] + pixels[ i * 4 + 1 ] + pixels[ i * 4 + 2 ] ) / 765.0;
				sum += v;
				squares += v * v;
			}
			return std::sqrt( std::max( squares / n - sum / n * sum / n, 0.0 ) );
		};

		auto look = library.Parse( source + plugin->name, 640, 360, error );
		check( look != nullptr, error.c_str() );
		if( !look )
			continue;
		Slot& slot = *look->slots.back();
		check( plugin->params.size() > 0 && plugin->name.size() <= 16 && plugin->id.size() == 4, "name, id or parameters malformed" );
		check( spread( run( *look, 90, nullptr ) ) > 0.03, "default picture is flat" );

		for( float value : { 0.0f, 1.0f } )
			run( *look, 20, [ & ]( int ) { for( size_t i = 0; i < slot.values.size(); ++i ) slot.values[ i ].base = value * plugin->params[ i ].max; } );
		run( *look, 240, [ & ]( int i ) { 
			if( i % 4 == 0 )
			{
				const size_t k = rng() % slot.values.size();
				slot.values[ k ].base = any( rng ) * plugin->params[ k ].max;
			}
		} );
		for( size_t i = 0; i < slot.values.size(); ++i )
			slot.values[ i ].base = plugin->params[ i ].initial;
		check( spread( run( *look, 240, nullptr ) ) > 0.03, "does not recover from extreme values" );

		//Every parameter has to change the picture. Path One hides most of its own, and --compare covers them.
		for( size_t i = 0; i < plugin->params.size() && !plugin->combined; ++i )
		{
			std::vector< unsigned char > frame[ 2 ];
			for( int side = 0; side < 2; ++side )
			{
				auto one = library.Parse( source + plugin->name, 320, 180, error );
				for( Value& v : one->slots.back()->values )
					v.base = std::min( std::max( v.base, 0.3f ), 0.7f );//Nothing may be switched off by another parameter.
				one->slots.back()->values[ i ].base = side ? 0.9f : 0.1f;
				frame[ side ] = run( *one, 40, nullptr );
			}
			double difference = 0;
			for( size_t k = 0; k < frame[ 0 ].size(); ++k )
				difference += std::abs( int( frame[ 0 ][ k ] ) - int( frame[ 1 ][ k ] ) );
			check( difference / frame[ 0 ].size() > 0.4, ( "\"" + plugin->params[ i ].name + "\" does nothing" ).c_str() );
		}

		//Resizing, odd sizes, two at once, and giving everything back.
		for( auto [ w, h ] : { std::pair< int, int >{ 1, 1 }, { 97, 333 }, { 1920, 1080 } } )
		{
			auto a = library.Parse( source + plugin->name, w, h, error ), b = library.Parse( source + plugin->name, w, h, error );
			run( *a, 3, nullptr );
			run( *b, 3, nullptr );
			run( *a, 3, nullptr );
		}
		look.reset();
		GLint alive = 0;
		for( GLuint name = 1; name < 4096; ++name )
			alive += glIsTexture( name ) + glIsFramebuffer( name ) + glIsProgram( name ) + glIsBuffer( name ) + glIsVertexArray( name );
		check( alive == 0, ( std::to_string( alive ) + " GL objects leaked" ).c_str() );
		std::printf( "%s: tested\n", plugin->name.c_str() );
		std::fflush( stdout );
	}

	//A clip that stopped playing gives its targets back when another one draws, and still works afterwards.
	auto textures = [] {
		int n = 0;
		for( GLuint name = 1; name < 8192; ++name )
			n += glIsTexture( name );
		return n;
	};
	std::string error;
	std::vector< std::unique_ptr< Look > > first, second;
	auto drawAll = [ & ]( std::vector< std::unique_ptr< Look > >& looks ) {
		for( const Plugin* plugin : all )
			looks.push_back( library.Parse( ( plugin->isSource ? "" : "Path Cells | " ) + plugin->name, 320, 180, error ) );
		for( auto& look : looks )
			look->Render( 5.0, Bands() );
	};
	if( !library.Find( "Path Cells" ) )
	{
		std::printf( "--test needs PathCells.dll in the same folder: it is the picture the effects are tried on\n" );
		return 1;
	}
	const int before = textures();
	drawAll( first );
	const int one = textures() - before;
	std::this_thread::sleep_for( std::chrono::seconds( 11 ) );
	drawAll( second );
	const int own = 2 * int( first.size() );//Each Look has two textures of its own.
	if( textures() - before > one + own )
	{
		std::printf( "FAIL: idle clips kept %d textures\n", textures() - before - one - own );
		++failures;
	}
	for( auto& look : first )
	{
		look->Render( 6.0, Bands() );
		for( const auto& slot : look->slots )
			if( slot->failed || glGetError() )
			{
				std::printf( "FAIL %s: does not come back after being idle\n", slot->plugin.name.c_str() );
				++failures;
			}
	}

	//Avenue makes a preview instance in one GL context and destroys it in another. That must not touch the other one's objects.
	const HDC dc = wglGetCurrentDC();
	const HGLRC main = wglGetCurrentContext(), side = wglCreateContext( dc );
	wglShareLists( main, side );
	std::vector< GLuint > arrays( 256 ), targets( 256 );
	glGenVertexArrays( 256, arrays.data() );
	glGenFramebuffers( 256, targets.data() );
	for( int i = 0; i < 256; ++i )
	{
		glBindVertexArray( arrays[ i ] );//An object exists once it has been bound.
		glBindFramebuffer( GL_FRAMEBUFFER, targets[ i ] );
	}
	glBindVertexArray( 0 );
	glBindFramebuffer( GL_FRAMEBUFFER, 0 );
	auto count = [] {
		int n = 0;
		for( GLuint name = 1; name < 1024; ++name )
			n += glIsVertexArray( name ) + glIsFramebuffer( name );
		return n;
	};
	for( const Plugin* plugin : all )
	{
		const int expected = count();
		wglMakeCurrent( dc, side );
		GLuint texture[ 2 ], fbo;
		glGenTextures( 2, texture );
		for( GLuint t : texture )
		{
			glBindTexture( GL_TEXTURE_2D, t );
			glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, 320, 240, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr );
		}
		glBindTexture( GL_TEXTURE_2D, 0 );
		glGenFramebuffers( 1, &fbo );
		glBindFramebuffer( GL_FRAMEBUFFER, fbo );
		glFramebufferTexture2D( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture[ 0 ], 0 );
		auto slot = std::make_unique< Slot >( *plugin, 320, 240 );
		slot->Render( texture[ 1 ], fbo, 320, 240, 5.0, Bands() );
		glDeleteFramebuffers( 1, &fbo );
		glDeleteTextures( 2, texture );
		wglMakeCurrent( dc, main );
		slot.reset();
		const int lost = expected - count();//Negative where the driver shows one context's framebuffers in the other.
		if( lost > 0 )
		{
			std::printf( "FAIL %s: destroyed %d objects of another GL context\n", plugin->name.c_str(), lost );
			++failures;
		}
	}
	wglDeleteContext( side );
	glDeleteVertexArrays( 256, arrays.data() );
	glDeleteFramebuffers( 256, targets.data() );

	std::printf( failures ? "%d failure(s)\n" : "All plugins pass\n", failures );
	return failures ? 1 : 0;
}
