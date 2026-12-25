#pragma once
#include "Host.h"
#include <string>

/// Command-line jobs. Each needs a current GL context and returns a process exit code.
int Describe( const Library& library );                      //Prints the plugins as JSON.
int Test( const Library& library );                          //Runs every plugin through its paces.
int Compare( const Library& library, const std::wstring& looksFile );//Path One against the separate plugins.
int Shot( const Library& library, const std::string& look, const std::wstring& file, int frames, int width, int height, float drive );
Bands Pulse( double time, float strength );                  //A stand-in for music: two beats a second.
std::vector< unsigned char > ReadBack( GLuint texture, int width, int height );
