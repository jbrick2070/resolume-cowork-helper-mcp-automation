#pragma once
#include "Host.h"
#include <string>

/// Command-line jobs. Each needs a current GL context and returns a process exit code.
int Describe( const Library& library );                      //Prints the plugins as JSON.
int Test( const Library& library );                          //Runs every plugin through its paces.
int Compare( const Library& library, const std::wstring& looksFile );//Path One against the separate plugins.
int Shot( const Library& library, const std::string& look, const std::wstring& file, int frames, int width, int height, float drive, const std::string& press = {} );
int Pace( const Library& library, const std::string& looks, const std::string& swap, int frames, int width, int height, const std::string& press = {} );//Times every single frame: a stutter hides in an average.
int Again( const Library& library, const std::string& look, int times, int width, int height );//Starts and closes a look so many times: what stays behind in memory?
int Flash( const Library& library, const std::string& look, const std::string& press );//Flashes a second over a quarter of the picture, under a beat that is worse than any music.
int Film( const Library& library, const std::string& look, int frames, int width, int height, float drive, float from, const std::string& press, const std::string& moves );//Writes every frame to standard output for ffmpeg: rgb0, bottom row first, 60 a second.
bool PlaySong( const std::string& file );                    //From now on the tests hear this .wav file.
Bands Pulse( double time, float strength );                  //That song, or a stand-in for music: two beats a second.
std::vector< unsigned char > ReadBack( GLuint texture, int width, int height );
