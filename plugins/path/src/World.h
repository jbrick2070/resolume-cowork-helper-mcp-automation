#pragma once
#include <FFGLSDK.h>
#include <algorithm>

/// A small world that a shader keeps alive: two pictures of it, A and B, in two copies. One is read while the other is written.
/// Its cells are added up in a third picture, one texel a cell.
class World
{
public:
	int width = 0, height = 0;
	int round = 0;///< Steps since the beginning. 0: the next step makes the world.

	/// alone: the rules write one picture, not two. ring: the left edge joins the right one. nearest: it is read point by point.
	bool Create( int w, int h, bool alone, bool ring, bool nearest )
	{
		Release();
		GLint host = 0;
		glGetIntegerv( GL_FRAMEBUFFER_BINDING, &host );
		width = w;
		height = h;
		const int layers = alone ? 1 : 2;
		glGenTextures( 5, tex );
		glGenFramebuffers( 3, fbo );
		glGenVertexArrays( 1, &none );
		bool ok = true;
		for( int i = 0; i < 5; ++i )
		{
			const bool sums = i == 4;
			if( alone && ( i == 1 || i == 3 ) )
				continue;
			glBindTexture( GL_TEXTURE_2D, tex[ i ] );
			glTexImage2D( GL_TEXTURE_2D, 0, GL_RGBA32F, sums ? 64 : w, sums ? 32 : h, 0, GL_RGBA, GL_FLOAT, nullptr );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, sums || nearest ? GL_NEAREST : GL_LINEAR );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, sums || nearest ? GL_NEAREST : GL_LINEAR );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, ring ? GL_REPEAT : GL_CLAMP_TO_EDGE );
			glTexParameteri( GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE );
		}
		const GLenum both[] = { GL_COLOR_ATTACHMENT0, GL_COLOR_ATTACHMENT1 };
		const GLfloat zero[ 4 ] = {};
		for( int i = 0; i < 3; ++i )
		{
			glBindFramebuffer( GL_FRAMEBUFFER, fbo[ i ] );
			glFramebufferTexture2D( GL_FRAMEBUFFER, both[ 0 ], GL_TEXTURE_2D, tex[ 2 * i ], 0 );
			if( i < 2 && !alone )
				glFramebufferTexture2D( GL_FRAMEBUFFER, both[ 1 ], GL_TEXTURE_2D, tex[ 2 * i + 1 ], 0 );
			glDrawBuffers( i < 2 ? layers : 1, both );
			ok = ok && glCheckFramebufferStatus( GL_FRAMEBUFFER ) == GL_FRAMEBUFFER_COMPLETE;
			for( int k = 0; ok && k < ( i < 2 ? layers : 1 ); ++k )
				glClearBufferfv( GL_COLOR, k, zero );
		}
		glBindTexture( GL_TEXTURE_2D, 0 );
		glBindFramebuffer( GL_FRAMEBUFFER, GLuint( host ) );
		front = round = 0;
		if( !ok )
			Release();
		return ok;
	}
	void Release()
	{
		glDeleteTextures( 5, tex );
		glDeleteFramebuffers( 3, fbo );
		glDeleteVertexArrays( 1, &none );
		std::fill( tex, tex + 5, 0u );
		std::fill( fbo, fbo + 3, 0u );
		none = 0;
		width = height = round = 0;
	}
	GLuint A() const { return tex[ 2 * front ]; }
	GLuint B() const { return tex[ 2 * front + 1 ]; }
	GLuint Cells() const { return tex[ 4 ]; }
	void Into() const
	{
		glBindFramebuffer( GL_FRAMEBUFFER, fbo[ 1 - front ] );
		glViewport( 0, 0, width, height );
	}
	void Swap()
	{
		front = 1 - front;
		++round;
	}
	/// Every point goes to its cell's texel. The program for it is in use already.
	void AddUp() const
	{
		const GLfloat zero[ 4 ] = {};
		const GLboolean sized = glIsEnabled( GL_PROGRAM_POINT_SIZE );
		glBindFramebuffer( GL_FRAMEBUFFER, fbo[ 2 ] );
		glViewport( 0, 0, 64, 32 );
		glClearBufferfv( GL_COLOR, 0, zero );
		glEnable( GL_PROGRAM_POINT_SIZE );
		glEnable( GL_BLEND );
		glBlendFunc( GL_ONE, GL_ONE );
		glBindVertexArray( none );
		glDrawArrays( GL_POINTS, 0, width * height );
		glBindVertexArray( 0 );
		glBlendFunc( GL_ONE, GL_ZERO );
		glDisable( GL_BLEND );
		if( !sized )
			glDisable( GL_PROGRAM_POINT_SIZE );
	}

private:
	GLuint tex[ 5 ] = {}, fbo[ 3 ] = {}, none = 0;
	int front = 0;
};
