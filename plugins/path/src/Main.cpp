// The one door Resolume comes through, and the SDK's own behind it.
//
// All clips of a plugin share one prototype: it knows the names, kinds and defaults of the knobs. Resolume says goodbye once for every
// clip it unloads, and the SDK then deletes the prototype. When a tab is changed quickly, the clips of the next tab are being loaded on
// another thread at that very moment and still read it: Resolume went down with us. So the prototype is built once and stays.
#define plugMain SdkMain
#include <ffgl/FFGL.cpp>
#undef plugMain

#if defined( FFGL_WINDOWS )
extern "C" __declspec( dllexport ) FFMixed __stdcall plugMain( FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID )
#else
extern "C" __attribute__( ( visibility( "default" ) ) ) FFMixed plugMain( FFUInt32 functionCode, FFMixed inputValue, FFInstanceID instanceID )
#endif
{
	if( functionCode == FF_GET_INFO )
		return SdkMain( functionCode, inputValue, instanceID );
	static const FFResult built = initialise();//Threads that come at the same time wait here for the first of them.
	if( functionCode == FF_INITIALISE_V2 || functionCode == FF_DEINITIALISE || built != FF_SUCCESS )
	{
		FFMixed answer;
		answer.UIntValue = functionCode == FF_DEINITIALISE ? FF_SUCCESS : built;
		return answer;
	}
	return SdkMain( functionCode, inputValue, instanceID );
}
