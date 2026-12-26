#pragma once
#ifdef _WIN32
#include <GL/glew.h>
#else
#include "Mac.h"
#endif
#include <string>
#include <vector>

struct Colour
{
	float r, g, b, a;
};

/// Rectangles and text, drawn in one batch. Coordinates are pixels from the top left.
class Ui
{
public:
	bool Init( int pixelHeight );
	void Release();
	void Box( float x, float y, float w, float h, Colour colour );
	void Text( float x, float y, const std::string& text, Colour colour );
	float Width( const std::string& text ) const;
	void Picture( float x, float y, float w, float h, GLuint texture, float alpha );//Drawn at once, under later boxes.
	void Begin( int width, int height );
	float Height() const { return float( height ); }
	void Flush();
	int lineHeight = 0;

private:
	struct Glyph
	{
		float x, y, w, h, advance;
	};
	void Quad( float x, float y, float w, float h, float u0, float v0, float u1, float v1, Colour colour );
	void Submit( int mode, GLuint texture );
	std::vector< float > vertices;
	std::vector< Glyph > glyphs;
	GLuint atlas = 0, vao = 0, vbo = 0, program = 0;
	float solidU = 0, solidV = 0;
	int width = 1, height = 1;
};

bool SavePng( const std::wstring& file, int width, int height, const std::vector< unsigned char >& rgba );//Bottom row first.
