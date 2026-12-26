#pragma once
#include "Model.h"

/// LoadModel(), once per file: what comes out of it, with its pictures packed, is kept in %LOCALAPPDATA%\3Dster\ready and
/// read from there from then on, in a few thousandths of a second. Saving the .glb again makes a new one.
std::shared_ptr< Model > LoadCooked( const std::string& name );
