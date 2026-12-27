#pragma once
#include <deque>
#include <filesystem>
#include <string>
#include <vector>
struct cgltf_data;
struct cgltf_options;

/// Files in other forms than plain glTF. An .fbx, .obj or .stl becomes a .glb in memory, and what is packed inside a .glb
/// is unpacked, so that one reader does for all of them.

/// The folders in which pictures and colours of a model are looked for.
std::vector< std::filesystem::path > Homes( const std::filesystem::path& model );

/// Hands a .glb or .gltf back as it is. When it cannot be read, `error` says why.
std::vector< char > AsGlb( const std::string& path, std::vector< char > bytes, std::string& error, float* core = nullptr );

/// Holds what was unpacked for as long as the file is being read.
struct Unpacked
{
	std::deque< std::vector< char > > bytes;
	std::deque< std::vector< char > > accessors, views;///< cgltf's own structures, which only Foreign.cpp and Model.cpp know.
};

/// Draco and meshopt. False when something in there is damaged.
bool Unpack( cgltf_data* data, Unpacked& held );

/// Lets a .gltf find the files beside it, whatever the letters in their path, and none from elsewhere. `model` must stay.
void ReadBeside( cgltf_options& options, const std::string& model );

/// A picture that a file names: written out inside the name, or a file beside it. Never one from elsewhere.
std::vector< char > PictureOf( const std::string& model, const std::string& name );
