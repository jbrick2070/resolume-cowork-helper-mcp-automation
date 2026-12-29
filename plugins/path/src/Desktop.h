#pragma once
#include <vector>

/// The sound of the whole computer: whatever any program is playing, without a cable through Resolume. Only on Windows.
namespace desktop
{
#ifdef _WIN32
const bool kThere = true;
#else
const bool kThere = false;///< A Mac lets nobody hear other programs without a permission that Resolume would have to ask for.
#endif

/// The spectrum of this moment, in as many steps and as wide as Resolume's own. The first question starts to listen, in a
/// thread that all clips share; when nobody has asked for a few seconds it stops. Never waits. False where there is none.
bool Hear( std::vector< float >& notes );
}// namespace desktop
