#include "Host.h"
#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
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
/// The plugins of a look, split at '|', each as its words. File="C:/a b.png" is one word, and the quotes are not part of it.
std::vector< std::vector< std::string > > Words( const std::string& text )
{
	std::vector< std::vector< std::string > > parts;
	std::vector< std::string > words;
	std::string word;
	bool quoted = false, any = false;//any: something stands after the last '|'.
	const auto space = []( char c ) { return std::isspace( static_cast< unsigned char >( c ) ) != 0; };
	const auto end = [ & ] {
		if( !word.empty() )
			words.push_back( word );
		word.clear();
	};
	for( size_t i = 0; i < text.size(); ++i )
	{
		const char c = text[ i ];
		if( quoted )
		{
			//Only a quote at the end of a word closes it: one inside a text stays.
			if( c == '"' && ( i + 1 == text.size() || space( text[ i + 1 ] ) || text[ i + 1 ] == '|' ) )
				quoted = false;
			else
				word += c;
		}
		else if( c == '|' )
		{
			end();
			parts.push_back( std::move( words ) );
			words.clear();
			any = false;
			continue;
		}
		else if( c == '"' && !word.empty() && word.find( '=' ) == word.size() - 1 )
			quoted = true;
		else if( space( c ) )
			end();
		else
			word += c;
		any = true;
	}
	end();
	if( any )
		parts.push_back( std::move( words ) );
	return parts;
}
}// namespace

std::unique_ptr< Plugin > Plugin::Load( const std::wstring& file, std::string& error )
{
	auto plugin = std::make_unique< Plugin >();
	//A test has no business on the internet, and no news in its panel.
#ifdef _WIN32
	SetEnvironmentVariableW( L"DSTER_OFFLINE", L"1" );
#else
	setenv( "DSTER_OFFLINE", "1", 1 );
#endif
	HMODULE module = LoadLibraryW( file.c_str() );
	if( module )
		plugin->entry = reinterpret_cast< decltype( plugin->entry ) >( GetProcAddress( module, "plugMain" ) );
	//What Resolume writes into its log.
	if( const auto listen = reinterpret_cast< void( __stdcall* )( PFNLog ) >( module ? GetProcAddress( module, "SetLogCallback" ) : nullptr ) )
		listen( []( char* text ) { std::fprintf( stderr, "%s\n", text ); } );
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
		const FFUInt32 type = plugin->Call( FF_GET_PARAMETER_TYPE, Number( i ) ).UIntValue;
		if( type == FF_TYPE_BUFFER )
		{
			plugin->sound = i;
			plugin->bins = plugin->Call( FF_GET_NUM_PARAMETER_ELEMENTS, Number( i ) ).UIntValue;
			plugin->params.push_back( { Fixed( static_cast< const char* >( plugin->Call( FF_GET_PARAMETER_NAME, Number( i ) ).PointerValue ), 16 ), 0.0f, 1.0f, false, false, {}, true } );
			continue;
		}
		const bool menu = type == FF_TYPE_OPTION, isFile = type == FF_TYPE_FILE || type == FF_TYPE_TEXT;
		const float max = menu ? float( plugin->Call( FF_GET_NUM_PARAMETER_ELEMENTS, Number( i ) ).UIntValue - 1 ) : 1.0f;
		plugin->params.push_back( { Fixed( static_cast< const char* >( plugin->Call( FF_GET_PARAMETER_NAME, Number( i ) ).PointerValue ), 16 ),
									isFile || type == FF_TYPE_EVENT ? 0.0f : AsFloat( plugin->Call( FF_GET_PARAMETER_DEFAULT, Number( i ) ) ), max, isFile, type == FF_TYPE_EVENT } );
		for( FFUInt32 e = 0; menu && e <= FFUInt32( max ); ++e )
		{
			GetParameterElementNameStruct ask = { i, e };
			const char* line = static_cast< const char* >( plugin->Call( FF_GET_PARAMETER_ELEMENT_NAME, Pointer( &ask ) ).PointerValue );
			plugin->params.back().menu.push_back( line ? line : "" );
		}
	}
	plugin->combined = plugin->name.rfind( "Path One", 0 ) == 0;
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

void Slot::SetFile( const std::string& name )
{
	for( auto& file : files )
	{
		file.second = name;
		const SetParameterStruct set{ FFUInt32( file.first ), Pointer( file.second.c_str() ) };
		plugin.Call( FF_SET_PARAMETER, Pointer( &set ), instance );
	}
}

void Slot::Play( const Bands& bands )
{
	for( FFUInt32 i = 0; i < plugin.bins; ++i )
	{
		//From 0 to 22 kHz: low notes are few and strong, high ones many and weak.
		const float hz = 22050.0f * ( i + 0.5f ) / plugin.bins;
		const float value = bands.notes ? ( *bands.notes )[ size_t( i ) * bands.notes->size() / plugin.bins ] : hz < 170.0f ? 0.5f * bands.bass : hz < 2000.0f ? 0.2f * bands.mid * std::sqrt( 170.0f / hz ) : 0.1f * bands.high * std::sqrt( 2000.0f / hz );
		SetParameterElementValueStruct set{ plugin.sound, i, {} };
		std::memcpy( &set.NewParameterValue.UIntValue, &value, 4 );
		plugin.Call( FF_SET_PARAMETER_ELEMENT_VALUE, Pointer( &set ), instance );
	}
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
		if( plugin.params[ i ].isFile || plugin.params[ i ].isSound )
			continue;
		const float value = values[ i ].At( bands, plugin.params[ i ].max );
		if( plugin.params[ i ].isButton )
			values[ i ].base = 0.0f;//A press acts once: the next picture lets the button go.
		if( i < sent.size() && sent[ i ] == value )//As Resolume does: only what changes.
			continue;
		sent.resize( values.size(), std::nanf( "" ) );
		sent[ i ] = value;
		SetParameterStruct set{ i, {} };
		std::memcpy( &set.NewParameterValue.UIntValue, &value, 4 );
		plugin.Call( FF_SET_PARAMETER, Pointer( &set ), instance );
	}
	Play( bands );
	plugin.Call( FF_SET_TIME, Pointer( &time ), instance );

	FFGLTextureStruct texture = { FFUInt32( w ), FFUInt32( h ), FFUInt32( w ), FFUInt32( h ), input };
	FFGLTextureStruct* inputs[] = { &texture };
	ProcessOpenGLStruct gl = { plugin.isSource ? 0u : 1u, inputs, fbo };
	glBindFramebuffer( GL_FRAMEBUFFER, fbo );
	glViewport( 0, 0, w, h );
	failed = plugin.Call( FF_PROCESS_OPENGL, Pointer( &gl ), instance ).UIntValue == FF_FAIL;
	//The plugin can turn its own knobs: then the player shows what it did.
	ParamEventStruct news[ 128 ];
	GetParamEventsStruct asked = { 128, news };
	if( plugin.Call( FF_GET_PARAMETER_EVENTS, Pointer( &asked ), instance ).UIntValue == FF_SUCCESS )
		for( FFUInt32 e = 0; e < asked.numEvents; ++e )
			if( ( news[ e ].eventFlags & FF_EVENT_FLAG_VALUE ) && news[ e ].ParameterNumber < values.size() )
			{
				const FFUInt32 i = news[ e ].ParameterNumber;
				values[ i ].base = sent[ i ] = AsFloat( plugin.Call( FF_GET_PARAMETER, Number( i ), instance ) );
			}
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
			const auto file = slot.files.find( i );
			if( file != slot.files.end() )
			{
				//In quotes when it would not read back as one word.
				const bool quoted = file->second.find_first_of( " \t|" ) != std::string::npos || file->second.rfind( '"', 0 ) == 0;
				std::string key = slot.plugin.params[ i ].name;
				std::replace( key.begin(), key.end(), ' ', '_' );
				out << " " << key << "=" << ( quoted ? "\"" : "" ) << file->second << ( quoted ? "\"" : "" );
			}
			if( slot.plugin.params[ i ].isButton || slot.plugin.params[ i ].isSound )
				continue;//Nothing to keep: a saved press would press at every opening.
			if( slot.plugin.params[ i ].isFile || ( v.amount == 0.0f && std::fabs( v.base - slot.plugin.params[ i ].initial ) < 0.0005f ) )
				continue;//A file or a text is not a number: written once, above.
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
		std::string end = entry.path().extension().u8string();//.DLL is a .dll too.
		std::transform( end.begin(), end.end(), end.begin(), []( unsigned char c ) { return char( std::tolower( c ) ); } );
#ifdef _WIN32
		if( end != ".dll" )
#else
		if( end != ".bundle" )
#endif
			continue;
		std::string error;
		if( auto plugin = Plugin::Load( entry.path().wstring(), error ) )
			( plugin->combined ? combined : plugins ).push_back( std::move( plugin ) );
		else
			errors.push_back( entry.path().filename().u8string() + " " + error );//UTF-8: any name has one.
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
	if( kind.empty() )
		return &from;
	return kind[ ( at + step + kind.size() ) % kind.size() ];
}

std::unique_ptr< Look > Library::Parse( const std::string& line, int width, int height, std::string& error ) const
{
	auto look = std::make_unique< Look >( width, height );
	const size_t colon = line.find( ':' ), equals = line.find( '=' );
	const bool named = colon != std::string::npos && ( equals == std::string::npos || colon < equals );
	look->name = named ? line.substr( 0, colon ) : "Untitled";

	for( const std::vector< std::string >& part : Words( named ? line.substr( colon + 1 ) : line ) )
	{
		std::string name;
		std::vector< std::string > settings;
		for( const std::string& word : part )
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
			if( i < plugin->params.size() && plugin->params[ i ].isFile )
			{
				slot->files[ i ] = word.substr( eq + 1 );
				const SetParameterStruct set{ FFUInt32( i ), Pointer( slot->files[ i ].c_str() ) };
				if( !slot->failed )
					plugin->Call( FF_SET_PARAMETER, Pointer( &set ), slot->Instance() );
				continue;
			}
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
			if( !plugin->params[ i ].isButton && !plugin->params[ i ].isSound )//Looks saved before may still hold one.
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
