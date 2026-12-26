#pragma once
#include <GL/glew.h>
#include <Windows.h>
#include <string>

/// A Win32 window with an OpenGL 4.1 core context, the version Resolume gives its plugins.
class Window
{
public:
	bool Open( const wchar_t* title, int width, int height, bool visible, WNDPROC proc );
	void ToggleFullscreen();
	/// The current context compiles every shader at once and waits for it: tests need the first frame.
	static void CompileAtOnce();
	bool fullscreen = false;
	HWND handle = nullptr;
	HDC dc = nullptr;

private:
	HGLRC context = nullptr;
	WINDOWPLACEMENT placement = { sizeof( WINDOWPLACEMENT ) };
};
