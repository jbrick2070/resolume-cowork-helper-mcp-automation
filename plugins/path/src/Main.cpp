// The one door Resolume comes through, and the SDK's own behind it. Resolume loads the clips of the next tab on one thread while it says
// goodbye to those of the last one on another, and nothing in the SDK is made for that. So it is sorted out here, for every plugin:
//
// - All clips of a plugin share one prototype: it knows the names, kinds and defaults of the knobs. Resolume says goodbye once for every
//   clip it unloads, and the SDK then deletes the prototype, which the clips of the next tab still read. Resolume went down with us.
//   So the prototype is built once and stays.
// - One clip is used by one thread at a time. A clip that is gone answers no more, whoever still asks for it.
// - Text goes out as a copy: the clip may get a new one while Resolume still reads.
// - Whatever goes wrong in here is an answer to Resolume, "failed", and never an exception.
//
// Three files of the SDK come in through here and must not be compiled on their own: FFGL.cpp, FFGLLog.cpp and FFGLShader.cpp.
#define plugMain SdkMain
#include <ffgl/FFGL.cpp>
#undef plugMain
#include <atomic>
#include <cstring>
#include <memory>
#include <mutex>
#include <string>
#include <unordered_map>

namespace
{
/// Instead of FFGLLog.cpp, which looks twice whether Resolume listens: in between it may have stopped.
std::atomic< PFNLog > listener( nullptr );

/// The SDK asks for the log of a shader that does not link with the number of the fragment shader, gets nothing, and then writes to
/// wherever a length points that nobody has filled in. So the program it links is remembered here, and that one is asked.
thread_local GLuint linked = 0;
void ProgramLink( GLuint program )
{
	linked = program;
	glLinkProgram( program );
}
void ProgramLog( GLuint, GLsizei room, GLsizei* length, GLchar* text )
{
	*length = 0;
	if( room > 0 )
		text[ 0 ] = 0;
	glGetProgramInfoLog( linked, room, length, text );
}
}// namespace

void FFGLLog::SetLogCallback( PFNLog logCallback )
{
	listener = logCallback;
}
void FFGLLog::LogToHost( const char* text )
{
	const PFNLog tell = listener;
	if( tell && text )
		tell( const_cast< char* >( text ) );
}
#undef glGetProgramInfoLog
#define glGetProgramInfoLog ProgramLog
#undef glLinkProgram
#define glLinkProgram ProgramLink
#include <ffglex/FFGLShader.cpp>

namespace
{
/// Every clip has one from its first moment to its last.
struct Door
{
	std::recursive_mutex lock;
	bool closed = false;
};
/// Never taken apart: when Resolume ends, a thread may still be on its way in.
struct Doors
{
	std::mutex lock;
	std::unordered_map< void*, std::shared_ptr< Door > > all;
};
Doors& House()
{
	static Doors& doors = *new Doors;
	return doors;
}

void Open( void* clip )
{
	Doors& house = House();
	const auto door = std::make_shared< Door >();
	std::lock_guard< std::mutex > hold( house.lock );
	house.all[ clip ] = door;
}

/// With `last` nobody finds it again. Those who already have it wait at the door and then read that it is closed.
std::shared_ptr< Door > Find( void* clip, bool last )
{
	Doors& house = House();
	std::lock_guard< std::mutex > hold( house.lock );
	const auto found = house.all.find( clip );
	if( found == house.all.end() )
		return nullptr;
	const auto door = found->second;
	if( last )
		house.all.erase( found );
	return door;
}

/// False when it could not be built. Then the next one who asks tries again.
bool Built()
{
	static std::recursive_mutex& lock = *new std::recursive_mutex;
	static std::atomic< bool > built( false );
	if( built )
		return true;
	std::lock_guard< std::recursive_mutex > hold( lock );
	if( !built && initialise() == FF_SUCCESS )
		built = true;
	return built;
}

/// The SDK asks for OpenGL's functions with the first clip, and turns away a second one that comes while it is still asking.
bool Extensions()
{
#if defined( FFGL_WINDOWS )
	if( !wglGetCurrentContext() )
		return false;//The SDK asks only once, so not without a context.
#endif
	static std::mutex& lock = *new std::mutex;
	std::lock_guard< std::mutex > hold( lock );
	return InitGLExts();
}

bool IsText( FFUInt32 knob )
{
	const unsigned int kind = getParameterType( knob );
	return kind == FF_TYPE_TEXT || kind == FF_TYPE_FILE;
}

FFMixed Failed( FFUInt32 functionCode, FFMixed inputValue )
{
	FFMixed answer;
	answer.PointerValue = nullptr;
	if( functionCode == FF_GET_PARAMETER && s_pPrototype && IsText( inputValue.UIntValue ) )
	{
		static char none[] = "";
		answer.PointerValue = none;
		return answer;
	}
	switch( functionCode )
	{
	case FF_GET_INFO:
	case FF_GET_EXTENDED_INFO:
	case FF_GET_PARAMETER_NAME:
	case FF_GET_PARAMETER_ELEMENT_NAME:
	case FF_GET_PARAMETER_DISPLAY:
	case FF_GET_PLUGIN_SHORT_NAME:
	case FF_GET_FILE_PARAMETER_EXTENSION:
	case FF_GET_NUM_ELEMENT_SEPARATORS:
		break;//These are read as text, or counted: rather none than a wrong address.
	default:
		answer.UIntValue = FF_FAIL;
	}
	return answer;
}

/// Good until this thread has asked for 64 more.
FFMixed Copy( const char* text )
{
	static thread_local std::string kept[ 64 ];
	static thread_local unsigned int turn = 0;
	std::string& mine = kept[ turn++ % 64 ];
	mine = text;
	FFMixed answer;
	answer.PointerValue = const_cast< char* >( mine.c_str() );
	return answer;
}

/// Where a plugin has no text for a knob, the SDK answers with this in place of an address.
bool Nothing( const char* text )
{
	return !text || text == reinterpret_cast< const char* >( size_t( FF_FAIL ) );
}

/// What Resolume asks about the plugin and not about a clip, though it may name one. The prototype knows it and never changes, so nobody waits.
bool OfAll( FFUInt32 functionCode )
{
	switch( functionCode )
	{
	case FF_INITIALISE_V2:
	case FF_GET_NUM_PARAMETERS:
	case FF_GET_PARAMETER_NAME:
	case FF_GET_PARAMETER_ELEMENT_NAME://A name from a clip would go with the clip, before Resolume has copied it. No menu ever changes.
	case FF_GET_NUM_PARAMETER_ELEMENTS:
	case FF_GET_PARAMETER_DEFAULT:
	case FF_GET_PARAMETER_TYPE:
	case FF_GET_PARAMETER_USAGE:
	case FF_GET_PLUGIN_CAPS:
	case FF_GET_PLUGIN_SHORT_NAME:
	case FF_GET_NUM_ELEMENT_SEPARATORS:
	case FF_GET_SEPARATOR_ELEMENT_INDEX:
	case FF_GET_RANGE:
	case FF_GET_PARAM_GROUP:
	case FF_GET_NUM_FILE_PARAMETER_EXTENSIONS:
	case FF_GET_FILE_PARAMETER_EXTENSION:
		return true;
	default:
		return false;
	}
}

/// The clip is there, and nobody else is in it.
FFMixed Inside( FFUInt32 functionCode, FFMixed inputValue, CFFGLPlugin* clip )
{
	if( functionCode == FF_GET_PARAMETER && IsText( inputValue.UIntValue ) )
	{
		const char* text = clip->GetTextParameter( inputValue.UIntValue );
		return Nothing( text ) ? Failed( functionCode, inputValue ) : Copy( text );
	}
	if( functionCode == FF_GET_PARAMETER_DISPLAY )
	{
		static std::mutex& lock = *new std::mutex;//The SDK writes the numbers of all clips into the same few bytes, without an end if they are full.
		std::lock_guard< std::mutex > hold( lock );
		const char* text = clip->GetParameterDisplay( inputValue.UIntValue );
		if( Nothing( text ) )
			return Failed( functionCode, inputValue );
		return !IsText( inputValue.UIntValue ) ? Copy( std::string( text, strnlen( text, 16 ) ).c_str() ) : Copy( text );
	}
	return SdkMain( functionCode, inputValue, clip );
}

FFMixed Answer( FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID )
{
	switch( functionCode )
	{
	case FF_GET_INFO:
	case FF_GET_EXTENDED_INFO:
	case FF_GET_THUMBNAIL:
		return SdkMain( functionCode, inputValue, instanceID );
	case FF_DEINITIALISE: {
		FFMixed answer;
		answer.PointerValue = nullptr;
		answer.UIntValue    = FF_SUCCESS;
		return answer;
	}
	default:
		break;
	}
	if( !Built() )
		return Failed( functionCode, inputValue );
	if( functionCode == FF_INSTANTIATE_GL )
	{
		if( !Extensions() )
			return Failed( functionCode, inputValue );
		const FFMixed made = SdkMain( functionCode, inputValue, nullptr );
		if( made.PointerValue && made.UIntValue != FF_FAIL )
		{
			static_cast< CFFGLPlugin* >( made.PointerValue )->m_isConnected = false;//The SDK leaves this uninitialised.
			Open( made.PointerValue );
		}
		return made;
	}
	//The value of a menu's entry is the same for all, as its name is. The entries of the FFT are each clip's own.
	const bool menu = functionCode == FF_GET_PARAMETER_ELEMENT_VALUE && getParameterType( static_cast< const GetParameterElementValueStruct* >( inputValue.PointerValue )->ParameterNumber ) == FF_TYPE_OPTION;
	if( !instanceID || menu || OfAll( functionCode ) )
		return SdkMain( functionCode, inputValue, nullptr );

	const bool last = functionCode == FF_DEINSTANTIATE_GL;
	const auto door = Find( instanceID, last );
	if( !door )
		return Failed( functionCode, inputValue );
	std::lock_guard< std::recursive_mutex > hold( door->lock );
	if( door->closed )
		return Failed( functionCode, inputValue );
	door->closed = last;
	return Inside( functionCode, inputValue, static_cast< CFFGLPlugin* >( instanceID ) );
}
}// namespace

#if defined( FFGL_WINDOWS )
extern "C" __declspec( dllexport ) FFMixed __stdcall plugMain( FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID )
#else
extern "C" __attribute__( ( visibility( "default" ) ) ) FFMixed plugMain( FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID )
#endif
{
	try
	{
		return Answer( functionCode, inputValue, instanceID );
	}
	catch( ... )
	{
		return Failed( functionCode, inputValue );
	}
}
