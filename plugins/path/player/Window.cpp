#include "Window.h"
#include <GL/wglew.h>

//On laptops with two GPUs, ask for the fast one.
extern "C" __declspec( dllexport ) DWORD NvOptimusEnablement = 1;
extern "C" __declspec( dllexport ) int AmdPowerXpressRequestHighPerformance = 1;

bool Window::Open( const wchar_t* title, int width, int height, bool visible, WNDPROC proc )
{
	const HINSTANCE instance = GetModuleHandleW( nullptr );
	WNDCLASSW type = {};
	type.style = CS_OWNDC;
	type.lpfnWndProc = proc;
	type.hInstance = instance;
	type.hCursor = LoadCursor( nullptr, IDC_ARROW );
	type.lpszClassName = L"PathPlayer";
	RegisterClassW( &type );

	PIXELFORMATDESCRIPTOR pixel = { sizeof pixel, 1, PFD_DRAW_TO_WINDOW | PFD_SUPPORT_OPENGL | PFD_DOUBLEBUFFER, PFD_TYPE_RGBA, 32 };
	auto prepare = [ & ]( HWND window ) {
		HDC to = GetDC( window );
		SetPixelFormat( to, ChoosePixelFormat( to, &pixel ), &pixel );
		return to;
	};

	//A modern context can only be asked for from inside an old one, so a throwaway comes first.
	HWND dummy = CreateWindowW( type.lpszClassName, L"", WS_POPUP, 0, 0, 1, 1, nullptr, nullptr, instance, nullptr );
	HDC dummyDc = prepare( dummy );
	HGLRC old = wglCreateContext( dummyDc );
	wglMakeCurrent( dummyDc, old );
	glewExperimental = GL_TRUE;
	const bool modern = glewInit() == GLEW_OK && WGLEW_ARB_create_context_profile;
	if( modern )
	{
		RECT r = { 0, 0, width, height };
		AdjustWindowRect( &r, WS_OVERLAPPEDWINDOW, FALSE );
		handle = CreateWindowW( type.lpszClassName, title, WS_OVERLAPPEDWINDOW, CW_USEDEFAULT, CW_USEDEFAULT, r.right - r.left, r.bottom - r.top, nullptr, nullptr, instance, nullptr );
		dc = prepare( handle );
		const int attributes[] = { WGL_CONTEXT_MAJOR_VERSION_ARB, 4, WGL_CONTEXT_MINOR_VERSION_ARB, 1, WGL_CONTEXT_PROFILE_MASK_ARB, WGL_CONTEXT_CORE_PROFILE_BIT_ARB, 0 };
		context = wglCreateContextAttribsARB( dc, nullptr, attributes );
	}
	wglMakeCurrent( nullptr, nullptr );
	wglDeleteContext( old );
	DestroyWindow( dummy );
	if( !context || !wglMakeCurrent( dc, context ) )
		return false;
	glewInit();
	glGetError();
	if( wglSwapIntervalEXT )//Not every driver has it.
		wglSwapIntervalEXT( 1 );
	if( visible )
		ShowWindow( handle, SW_SHOW );
	return true;
}

void Window::CompileAtOnce()
{
	for( const char* name : { "glMaxShaderCompilerThreadsKHR", "glMaxShaderCompilerThreadsARB" } )
		if( const auto set = reinterpret_cast< void( WINAPI* )( GLuint ) >( wglGetProcAddress( name ) ) )
			return set( 0 );
}

void Window::ToggleFullscreen()
{
	fullscreen = !fullscreen;
	if( fullscreen )
	{
		GetWindowPlacement( handle, &placement );
		MONITORINFO monitor = { sizeof monitor };
		GetMonitorInfoW( MonitorFromWindow( handle, MONITOR_DEFAULTTONEAREST ), &monitor );
		const RECT& r = monitor.rcMonitor;
		SetWindowLongW( handle, GWL_STYLE, WS_POPUP | WS_VISIBLE );
		SetWindowPos( handle, HWND_TOP, r.left, r.top, r.right - r.left, r.bottom - r.top, SWP_FRAMECHANGED );
	}
	else
	{
		SetWindowLongW( handle, GWL_STYLE, WS_OVERLAPPEDWINDOW | WS_VISIBLE );
		SetWindowPlacement( handle, &placement );
		SetWindowPos( handle, nullptr, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED );
	}
}
