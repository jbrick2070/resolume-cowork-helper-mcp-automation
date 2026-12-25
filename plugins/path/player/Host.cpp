#include "Host.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <filesystem>
#include <sstream>

const char* const kBandNames[ 4 ] = { "bass", "mid", "high", "level" };

namespace
{
FFMixed Number( FFUInt32 v )
{
	FFMixed m{};
	m.UIntValue = v;
	return m;
}
FFMixed Pointer( const void* p )
{
	FFMixed m{};
	m.PointerValue = const_cast< void* >( p );
	return m;
}
float AsFloat( FFMixed m )
{
	float f;
	std::memcpy( &f, &m.UIntValue, 4 );
	return f;
}
std::string Fixed( const char* text, size_t size )
{
	return std::string( text, strnlen( text, size ) );
}
bool SameName( std::string a, std::string b )
{
	auto tidy = []( std::string& s ) {
		s.erase( std::remove_if( s.begin(), s.end(), []( char c ) { return c == ' ' || c == '_'; } ), s.end() );
		std::transform( s.begin(), s.end(), s.begin(), []( unsigned char c ) { return char( std::tolower( c ) ); } );
	};
	tidy( a );
	tidy( b );
	return a == b;
}
}// namespace

std::unique_ptr< Plugin > Plugin::Load( const std::wstring& file, std::string& error )
{
	auto plugin = std::make_unique< Plugin >();
	HMODULE module = LoadLibraryW( file.c_str() );
	if( module )
		plugin->entry = reinterpret_cast< decltype( plugin->entry ) >( GetProcAddress( module, "plugMain" ) );
	if( !plugin->entry )
	{
		error = module ? "is not an FFGL plugin" : "could not be loaded (Windows error " + std::to_string( GetLastError() ) + ")";
		if( module )
			FreeLibrary( module );
		return nullptr;
	}
	const auto* info = static_cast< const PluginInfoStruct* >( plugin->Call( FF_GET_INFO, {} ).PointerValue );
	if( !info || info->APIMajorVersion < 2 || info->PluginType > FF_SOURCE || plugin->Call( FF_INITIALISE_V2, {} ).UIntValue != FF_SUCCESS )
	{
		error = "is not an FFGL 2 source or effect";
		FreeLibrary( module );
		return nullptr;
	}
	plugin->name = Fixed( info->PluginName, 16 );
	plugin->id = Fixed( info->PluginUniqueID, 4 );
	plugin->isSource = info->PluginType == FF_SOURCE;
	const FFUInt32 count = plugin->Call( FF_GET_NUM_PARAMETERS, {} ).UIntValue;
	for( FFUInt32 i = 0; i < count; ++i )
	{
		const bool menu = plugin->Call( FF_GET_PARAMETER_TYPE, Number( i ) ).UIntValue == FF_TYPE_OPTION;
		const float max = menu ? float( plugin->Call( FF_GET_NUM_PARAMETER_ELEMENTS, Number( i ) ).UIntValue - 1 ) : 1.0f;
		plugin->params.push_back( { Fixed( static_cast< const char* >( plugin->Call( FF_GET_PARAMETER_NAME, Number( i ) ).PointerValue ), 16 ),
									AsFloat( plugin->Call( FF_GET_PARAMETER_DEFAULT, Number( i ) ) ), max } );
		plugin->combined |= menu;
	}
	return plugin;
}

float Value::At( const Bands& bands, float max ) const
{
	return std::min( std::max( base + amount * bands[ band ], 0.0f ), max );
}

Slot::Slot( const Plugin& p, int w, int h ) :
	plugin( p ), width( w ), height( h )
{
	for( const Plugin::Param& param : p.params )
		values.push_back( { param.initial } );
	const FFGLViewportStruct viewport = { 0, 0, GLuint( w ), GLuint( h ) };
	const FFMixed made = p.Call( FF_INSTANTIATE_GL, Pointer( &viewport ) );
	failed = made.UIntValue == FF_FAIL || made.PointerValue == nullptr;
	if( !failed )
		instance = made.PointerValue;
}

Slot::~Slot()
{
	if( instance )
		plugin.Call( FF_DEINSTANTIATE_GL, {}, instance );
}

bool Slot::Render( GLuint input, GLuint fbo, int w, int h, double time, const Bands& bands )
{
	if( failed )
		return false;
	const FFGLViewportStruct viewport = { 0, 0, GLuint( w ), GLuint( h ) };
	if( w != width || h != height )
		plugin.Call( FF_RESIZE, Pointer( &viewport ), instance );
	width = w;
	height = h;
	for( FFUInt32 i = 0; i < values.size(); ++i )
	{
		const float value = values[ i ].At( bands, plugin.params[ i ].max );
		SetParameterStruct set{ i, {} };
		std::memcpy( &set.NewParameterValue.UIntValue, &value, 4 );
		plugin.Call( FF_SET_PARAMETER, Pointer( &set ), instance );
	}
	plugin.Call( FF_SET_TIME, Pointer( &time ), instance );

	FFGLTextureStruct texture = { FFUInt32( w ), FFUInt32( h ), FFUInt32( w ), FFUInt32( h ), input };
	FFGLTextureStruct* inputs[] = { &texture };
	ProcessOpenGLStruct gl = { plugin.isSource ? 0u : 1u, inputs, fbo };
	glBindFramebuffer( GL_FRAMEBUFFER, fbo );
	glViewport( 0, 0, w, h );
	failed = plugin.Call( FF_PROCESS_OPENGL, Pointer( &gl ), instance ).UIntValue == FF_FAIL;
	return !failed;
}

Look::Look( int w, int h ) :
	width( w ), height( h )
{
	glGenTextures( 2, tex );
	glGenFramebuffers( 2, fbo );
	for( int i = 0; i < 2; ++i )
	{
		glBindTexture( GL_TEXTURE_2D, tex[ i ] );
		glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA8, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE );
		glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
		glBindFramebuffer( GL_FRAMEBUFFER, fbo[ i ] );
		glFramebufferTexture2D( GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, tex[ i ], 0 );
	}
	glBindTexture( GL_TEXTURE_2D, 0 );
	glBindFramebuffer( GL_FRAMEBUFFER, 0 );
}

Look::~Look()
{
	glDeleteFramebuffers( 2, fbo );
	glDeleteTextures( 2, tex );
}

GLuint Look::Render( double time, const Bands& bands )
{
	int front = 0;
	glBindFramebuffer( GL_FRAMEBUFFER, fbo[ front ] );
	const GLfloat black[ 4 ] = { 0, 0, 0, 1 };
	glClearBufferfv( GL_COLOR, 0, black );
	for( auto& slot : slots )
		if( !slot->bypass && slot->Render( tex[ front ], fbo[ 1 - front ], width, height, time, bands ) )
			front = 1 - front;
	return tex[ front ];
}

std::string Look::Text() const
{
	std::ostringstream out;
	out << name << ":";
	for( size_t s = 0; s < slots.size(); ++s )
	{
		const Slot& slot = *slots[ s ];
		out << ( s ? " | " : " " ) << slot.plugin.name;
		for( size_t i = 0; i < slot.values.size(); ++i )
		{
			const Value& v = slot.values[ i ];
			if( v.amount == 0.0f && std::fabs( v.base - slot.plugin.params[ i ].initial ) < 0.0005f )
				continue;
			std::string param = slot.plugin.params[ i ].name;
			std::replace( param.begin(), param.end(), ' ', '_' );
			out << " " << param << "=" << std::round( v.base * 1000.0f ) / 1000.0f;
			if( v.amount != 0.0f )
				out << "~" << kBandNames[ v.band ] << ":" << std::round( v.amount * 1000.0f ) / 1000.0f;
		}
	}
	return out.str();
}

void Library::LoadFolder( const std::wstring& folder )
{
	std::error_code ignored;
	for( const auto& entry : std::filesystem::directory_iterator( folder, ignored ) )
	{
		if( entry.path().extension() != L".dll" )
			continue;
		std::string error;
		if( auto plugin = Plugin::Load( entry.path().wstring(), error ) )
			( plugin->combined ? combined : plugins ).push_back( std::move( plugin ) );
		else
			errors.push_back( entry.path().filename().string() + " " + error );
	}
	std::sort( plugins.begin(), plugins.end(), []( const auto& a, const auto& b ) {
		return a->isSource != b->isSource ? a->isSource : a->name < b->name;
	} );
}

const Plugin* Library::Find( const std::string& name ) const
{
	for( const auto* list : { &plugins, &combined } )
		for( const auto& plugin : *list )
			if( SameName( plugin->name, name ) )
				return plugin.get();
	return nullptr;
}

const Plugin* Library::Next( const Plugin& from, int step ) const
{
	std::vector< const Plugin* > kind;
	int at = 0;
	for( const auto& plugin : plugins )
		if( plugin->isSource == from.isSource )
		{
			if( plugin.get() == &from )
				at = int( kind.size() );
			kind.push_back( plugin.get() );
		}
	return kind[ ( at + step + kind.size() ) % kind.size() ];
}

std::unique_ptr< Look > Library::Parse( const std::string& line, int width, int height, std::string& error ) const
{
	auto look = std::make_unique< Look >( width, height );
	const size_t colon = line.find( ':' ), equals = line.find( '=' );
	const bool named = colon != std::string::npos && ( equals == std::string::npos || colon < equals );
	look->name = named ? line.substr( 0, colon ) : "Untitled";

	std::stringstream parts( named ? line.substr( colon + 1 ) : line );
	for( std::string part; std::getline( parts, part, '|' ); )
	{
		std::string name;
		std::vector< std::string > settings;
		std::stringstream words( part );
		for( std::string word; words >> word; )
			if( word.find( '=' ) == std::string::npos )
				name += word;
			else
				settings.push_back( word );
		const Plugin* plugin = Find( name );
		if( !plugin )
		{
			error = "no plugin called \"" + name + "\"";
			return nullptr;
		}
		auto slot = std::make_unique< Slot >( *plugin, width, height );
		for( const std::string& word : settings )
		{
			const size_t eq = word.find( '=' );
			size_t i = 0;
			while( i < plugin->params.size() && !SameName( plugin->params[ i ].name, word.substr( 0, eq ) ) )
				++i;
			char band[ 8 ] = "";
			Value value;
			const int found = std::sscanf( word.c_str() + eq + 1, "%f~%7[a-z]:%f", &value.base, band, &value.amount );
			while( value.band < 4 && found > 1 && std::strcmp( band, kBandNames[ value.band ] ) )
				++value.band;
			if( i == plugin->params.size() || ( found != 1 && found != 3 ) || value.band == 4 )
			{
				error = "\"" + word + "\" does not fit " + plugin->name;
				return nullptr;
			}
			slot->values[ i ] = value;
		}
		look->slots.push_back( std::move( slot ) );
	}
	if( look->slots.empty() )
	{
		error = "the look is empty";
		return nullptr;
	}
	return look;
}
