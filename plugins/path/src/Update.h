#pragma once
#include <optional>
#include <string>

/// Asks GitHub once a day whether there is a newer 3Dster, after an hour again if no answer comes that can be read. Once for everything this
/// user runs on the computer, not for each clip: what it knows, and
/// whether it may ask at all, stands in one small file. Everything slow is done on a thread of its own, so a frame never waits.
/// It sends the version and nothing else, it downloads nothing, and what comes back is only ever read as a number.
namespace update
{
/// Call it with every frame. Once a minute it looks into the file, and asks when a day is over.
void Moment();
bool On();
/// Counts for every clip, both plugins and every program on this computer.
void Switch( bool on );
/// "1.1.0" when that is out and newer than this one, otherwise empty.
std::string Newer();
/// Goes up when On() or Newer() may say something else.
unsigned int Changes();
/// Opens our page in the browser. Always the same address, never one that came with an answer.
void OpenPage();

/// For the tests: the newest finished release of 3Dster in what GitHub answers that has its file for one system, the one
/// whose name ends so. Empty when there is none, and nothing at all when the answer is not a whole list.
std::optional< std::string > Newest( const std::string& answer, const std::string& ending );
bool IsNewer( const std::string& version, const std::string& than );
}// namespace update
