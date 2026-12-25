#include "Ui.h"
#include <Windows.h>
#include <algorithm>
#include <cmath>
#include <wincodec.h>
#include <wrl/client.h>

namespace
{
const char kVertex[] = R"(#version 410 core
layout( location = 0 ) in vec2 at;
layout( location = 1 ) in vec2 uvIn;
layout( location = 2 ) in vec4 colourIn;
uniform vec2 Size;
out vec2 uv;
out vec4 colour;
void main()
{
	gl_Position = vec4( at.x / Size.x * 2.0 - 1.0, 1.0 - at.y / Size.y * 2.0, 0.0, 1.0 );
	uv = uvIn;
	colour = colourIn;
}
)";
const char kFragment[] = R"(#version 410 core
in vec2 uv;
in vec4 colour;
uniform sampler2D Image;
uniform int Picture;
out vec4 fragColor;
void main()
{
	fragColor = Picture == 1 ? vec4( texture( Image, uv ).rgb * colour.rgb, colour.a ) : vec4( colour.rgb, colour.a * texture( Image, uv ).r );
}
)";
const int ATLAS = 512;
}// namespace

bool Ui::Init( int pixelHeight )
{
	program = glCreateProgram();
	for( auto [ type, source ] : { std::pair< GLenum, const char* >{ GL_VERTEX_SHADER, kVertex }, { GL_FRAGMENT_SHADER, kFragment } } )
	{
		const GLuint shader = glCreateShader( type );
		glShaderSource( shader, 1, &source, nullptr );
		glCompileShader( shader );
		glAttachShader( program, shader );
		glDeleteShader( shader );
	}
	glLinkProgram( program );
	GLint linked = 0;
	glGetProgramiv( program, GL_LINK_STATUS, &linked );

	//Windows draws the letters once, white on black, into a bitmap that becomes the atlas.
	BITMAPINFO info = { { sizeof( BITMAPINFOHEADER ), ATLAS, -ATLAS, 1, 32, BI_RGB } };
	void* bits = nullptr;
	HDC dc = CreateCompatibleDC( nullptr );
	HBITMAP bitmap = CreateDIBSection( dc, &info, DIB_RGB_COLORS, &bits, nullptr, 0 );
	HFONT font = CreateFontW( -pixelHeight, 0, 0, 0, FW_MEDIUM, 0, 0, 0, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, 0, L"Segoe UI" );
	HGDIOBJ oldBitmap = SelectObject( dc, bitmap ), oldFont = SelectObject( dc, font );
	SetTextColor( dc, RGB( 255, 255, 255 ) );
	SetBkMode( dc, TRANSPARENT );
	TEXTMETRICW metrics;
	GetTextMetricsW( dc, &metrics );
	lineHeight = metrics.tmHeight;
	int x = 8, y = 0;
	for( char c = 32; c < 127; ++c )
	{
		SIZE size;
		GetTextExtentPoint32A( dc, &c, 1, &size );
		if( x + size.cx + 4 > ATLAS )
		{
			x = 0;
			y += lineHeight + 2;
		}
		TextOutA( dc, x + 1, y, &c, 1 );
		glyphs.push_back( { float( x ), float( y ), float( size.cx + 2 ), float( lineHeight ), float( size.cx ) } );
		x += size.cx + 4;
	}
	GdiFlush();
	std::vector< unsigned char > alpha( ATLAS * ATLAS );
	for( int i = 0; i < ATLAS * ATLAS; ++i )
		alpha[ i ] = static_cast< unsigned char* >( bits )[ i * 4 + 1 ];
	for( int i = 0; i < 4; ++i )
		for( int j = 0; j < 4; ++j )
			alpha[ i * ATLAS + j ] = 255;//A white corner, for plain boxes.
	solidU = solidV = 2.0f / ATLAS;
	SelectObject( dc, oldBitmap );
	SelectObject( dc, oldFont );
	DeleteObject( font );
	DeleteObject( bitmap );
	DeleteDC( dc );

	glGenTextures( 1, &atlas );
	glBindTexture( GL_TEXTURE_2D, atlas );
	glPixelStorei( GL_UNPACK_ALIGNMENT, 1 );
	glTexImage2D( GL_TEXTURE_2D, 0, GL_R8, ATLAS, ATLAS, 0, GL_RED, GL_UNSIGNED_BYTE, alpha.data() );
	glPixelStorei( GL_UNPACK_ALIGNMENT, 4 );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR );
	glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR );
	glBindTexture( GL_TEXTURE_2D, 0 );

	glGenVertexArrays( 1, &vao );
	glGenBuffers( 1, &vbo );
	glBindVertexArray( vao );
	glBindBuffer( GL_ARRAY_BUFFER, vbo );
	const int sizes[] = { 2, 2, 4 };
	for( int i = 0, offset = 0; i < 3; offset += sizes[ i++ ] )
	{
		glEnableVertexAttribArray( i );
		glVertexAttribPointer( i, sizes[ i ], GL_FLOAT, GL_FALSE, 32, reinterpret_cast< void* >( size_t( offset * 4 ) ) );
	}
	glBindVertexArray( 0 );
	glBindBuffer( GL_ARRAY_BUFFER, 0 );
	return linked == GL_TRUE;
}

void Ui::Release()
{
	glDeleteProgram( program );
	glDeleteTextures( 1, &atlas );
	glDeleteBuffers( 1, &vbo );
	glDeleteVertexArrays( 1, &vao );
}

void Ui::Quad( float x, float y, float w, float h, float u0, float v0, float u1, float v1, Colour c )
{
	const float corner[ 4 ][ 4 ] = { { x, y, u0, v0 }, { x + w, y, u1, v0 }, { x, y + h, u0, v1 }, { x + w, y + h, u1, v1 } };
	for( int i : { 0, 1, 2, 2, 1, 3 } )
		vertices.insert( vertices.end(), { corner[ i ][ 0 ], corner[ i ][ 1 ], corner[ i ][ 2 ], corner[ i ][ 3 ], c.r, c.g, c.b, c.a } );
}

void Ui::Box( float x, float y, float w, float h, Colour colour )
{
	Quad( x, y, w, h, solidU, solidV, solidU, solidV, colour );
}

void Ui::Text( float x, float y, const std::string& text, Colour colour )
{
	x = std::floor( x );
	y = std::floor( y );
	for( char c : text )
	{
		const Glyph& g = glyphs[ c < 32 || c > 126 ? '?' - 32 : c - 32 ];
		Quad( x - 1, y, g.w, g.h, g.x / ATLAS, g.y / ATLAS, ( g.x + g.w ) / ATLAS, ( g.y + g.h ) / ATLAS, colour );
		x += g.advance;
	}
}

float Ui::Width( const std::string& text ) const
{
	float w = 0;
	for( char c : text )
		w += glyphs[ c < 32 || c > 126 ? '?' - 32 : c - 32 ].advance;
	return w;
}

void Ui::Picture( float x, float y, float w, float h, GLuint texture, float alpha )
{
	Submit( 0, atlas );
	Quad( x, y, w, h, 0, 1, 1, 0, { 1, 1, 1, alpha } );
	Submit( 1, texture );
}

void Ui::Submit( int mode, GLuint texture )
{
	if( vertices.empty() )
		return;
	glUseProgram( program );
	glUniform2f( glGetUniformLocation( program, "Size" ), float( width ), float( height ) );
	glUniform1i( glGetUniformLocation( program, "Picture" ), mode );
	glBindTexture( GL_TEXTURE_2D, texture );
	glEnable( GL_BLEND );
	glBlendFunc( GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA );
	glBindVertexArray( vao );
	glBindBuffer( GL_ARRAY_BUFFER, vbo );
	glBufferData( GL_ARRAY_BUFFER, vertices.size() * 4, vertices.data(), GL_STREAM_DRAW );
	glDrawArrays( GL_TRIANGLES, 0, GLsizei( vertices.size() / 8 ) );
	glBindBuffer( GL_ARRAY_BUFFER, 0 );
	glBindVertexArray( 0 );
	glBindTexture( GL_TEXTURE_2D, 0 );
	glBlendFunc( GL_ONE, GL_ZERO );
	glDisable( GL_BLEND );
	glUseProgram( 0 );
	vertices.clear();
}

void Ui::Begin( int w, int h )
{
	width = w;
	height = h;
}

void Ui::Flush()
{
	Submit( 0, atlas );
}

bool SavePng( const std::wstring& file, int width, int height, const std::vector< unsigned char >& rgba )
{
	using Microsoft::WRL::ComPtr;
	std::vector< unsigned char > bgr( size_t( width ) * height * 3 );
	for( int y = 0; y < height; ++y )
		for( int x = 0; x < width; ++x )
			for( int c = 0; c < 3; ++c )
				bgr[ ( size_t( y ) * width + x ) * 3 + c ] = rgba[ ( size_t( height - 1 - y ) * width + x ) * 4 + 2 - c ];
	ComPtr< IWICImagingFactory > factory;
	ComPtr< IWICStream > stream;
	ComPtr< IWICBitmapEncoder > encoder;
	ComPtr< IWICBitmapFrameEncode > frame;
	WICPixelFormatGUID format = GUID_WICPixelFormat24bppBGR;
	return SUCCEEDED( CoCreateInstance( CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS( &factory ) ) )
		   && SUCCEEDED( factory->CreateStream( &stream ) ) && SUCCEEDED( stream->InitializeFromFilename( file.c_str(), GENERIC_WRITE ) )
		   && SUCCEEDED( factory->CreateEncoder( GUID_ContainerFormatPng, nullptr, &encoder ) )
		   && SUCCEEDED( encoder->Initialize( stream.Get(), WICBitmapEncoderNoCache ) ) && SUCCEEDED( encoder->CreateNewFrame( &frame, nullptr ) )
		   && SUCCEEDED( frame->Initialize( nullptr ) ) && SUCCEEDED( frame->SetSize( width, height ) ) && SUCCEEDED( frame->SetPixelFormat( &format ) )
		   && SUCCEEDED( frame->WritePixels( height, width * 3, UINT( bgr.size() ), bgr.data() ) ) && SUCCEEDED( frame->Commit() )
		   && SUCCEEDED( encoder->Commit() );
}
