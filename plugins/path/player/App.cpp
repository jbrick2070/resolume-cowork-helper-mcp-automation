#include "App.h"
#include "Tools.h"
#include <algorithm>
#include <cmath>
#include <ctime>
#include <fstream>
#include <shlobj.h>
#include <windowsx.h>

namespace
{
App* self = nullptr;
const Colour kInk = { 0.95f, 0.94f, 0.91f, 1.0f }, kQuiet = { 0.62f, 0.62f, 0.62f, 1.0f }, kAccent = { 0.93f, 0.55f, 0.22f, 1.0f };

double Now()
{
	LARGE_INTEGER t, f;
	QueryPerformanceCounter( &t );
	QueryPerformanceFrequency( &f );
	return double( t.QuadPart ) / double( f.QuadPart );
}
float Clamp( float v )
{
	return std::min( std::max( v, 0.0f ), 1.0f );
}
/// A knob's value for a place from 0 to 1 on a slider or a controller: a menu counts in whole lines.
float Scaled( const Plugin::Param& p, float at )
{
	const float v = Clamp( at ) * p.max;
	return p.menu.empty() ? v : std::round( v );
}
std::string Short( float v )
{
	char text[ 16 ];
	std::snprintf( text, sizeof text, "%.2f", v );
	return text;
}
}// namespace

App::App( Library& lib, std::wstring file, int w, int h ) :
	library( lib ), looksFile( std::move( file ) ), width( w ), height( h )
{
	self = this;
}

int App::Run()
{
	SetProcessDpiAwarenessContext( DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 );
	scale = GetDpiForSystem() / 96.0f;
	if( !window.Open( L"Path Player", int( 1280 * scale ), int( 720 * scale ), true, Receive ) || !ui.Init( int( 15 * scale ) ) )
	{
		MessageBoxW( nullptr, L"This computer's graphics driver does not offer OpenGL 4.1.", L"Path Player", MB_ICONERROR );
		return 1;
	}
	ReadLooks();
	if( library.plugins.empty() )
		Say( "No plugins found. Put FFGL .dll files next to Path Player." );
	else
		Launch( 0 );

	double last = Now();
	while( !quit )
	{
		for( MSG m; PeekMessageW( &m, nullptr, 0, 0, PM_REMOVE ); DispatchMessageW( &m ) )
			TranslateMessage( &m );
		const double now = Now(), dt = std::min( now - last, 0.1 );
		last = now;
		clock = now;
		frameMs += ( float( dt * 1000.0 ) - frameMs ) * 0.05f;
		for( const Midi::Message& m : midi.Read() )
			Controller( m );
		bands = audio.Read( dt, gain );
		if( !paused )
		{
			time += dt;
			fade = std::min( fade + dt / std::max( fadeSeconds, 0.001 ), 1.0 );
		}
		if( fade >= 1.0 )
			previous.reset();
		Frame();
		Lights();
		SwapBuffers( window.dc );
	}
	previous.reset();
	look.reset();
	ui.Release();
	return 0;
}

// Looks

void App::ReadLooks()
{
	std::ifstream file( looksFile );
	for( std::string line; std::getline( file, line ); )
		if( !line.empty() && line[ 0 ] != '#' )
			lines.push_back( line );
	if( lines.empty() && !library.plugins.empty() )
		lines.push_back( library.plugins[ 0 ]->name + ": " + library.plugins[ 0 ]->name );
}

void App::Launch( int index )
{
	if( index < 0 || index >= int( lines.size() ) )
		return;
	std::string error;
	auto next = library.Parse( lines[ index ], width, height, error );
	current = index;//Also when the line cannot be loaded: the arrow keys go on from here.
	if( !next )
		return Say( "Look " + std::to_string( index + 1 ) + ": " + error );
	Swap( std::move( next ), shift );
}

void App::Swap( std::unique_ptr< Look > next, bool cut )
{
	//While paused a look that was launched may never have been seen: then the one before it stays on the screen.
	if( cut || !previous || fade > 0.0 )
	{
		previous = std::move( look );
		older = picture;
	}
	look = std::move( next );
	picture = 0;
	fade = cut || !previous ? 1.0 : 0.0;
	selected = look->slots.size() - 1;
	Let();
}

void App::Let()
{
	zones.clear();//They point into the slots. They are made again with the next picture.
	if( holding )
	{
		holding = false;
		ReleaseCapture();
	}
}

void App::Save()
{
	if( !look )
		return;
	look->name = "Saved " + std::to_string( lines.size() + 1 );
	//A file that does not end in a new line would get the new look glued to its last one.
	char last = '\n';
	if( std::ifstream old{ looksFile, std::ios::binary | std::ios::ate }; old && old.tellg() > 0 )
	{
		old.seekg( -1, std::ios::end );
		old.get( last );
	}
	std::ofstream file( looksFile, std::ios::app );
	if( !( file << ( last == '\n' ? "" : "\n" ) << look->Text() << "\n" ) )
		return Say( "Could not write the looks file" );
	lines.push_back( look->Text() );
	current = int( lines.size() ) - 1;
	Say( "Saved as look " + std::to_string( lines.size() ) );
}

void App::Snapshot()
{
	if( !picture )
		return;
	//The Pictures folder can be elsewhere, with OneDrive for one.
	PWSTR folder = nullptr;
	const bool found = SUCCEEDED( SHGetKnownFolderPath( FOLDERID_Pictures, 0, nullptr, &folder ) );
	const std::wstring pictures = found ? folder : L"";
	CoTaskMemFree( folder );
	if( !found )
		return Say( "Could not find the Pictures folder" );
	wchar_t name[ 64 ];
	const std::time_t t = std::time( nullptr );
	std::wcsftime( name, 64, L"\\path-%Y%m%d-%H%M%S", std::localtime( &t ) );
	std::wstring file = pictures + name + L".png";
	for( int i = 2; GetFileAttributesW( file.c_str() ) != INVALID_FILE_ATTRIBUTES; ++i )//Two in one second both stay.
		file = pictures + name + L"-" + std::to_wstring( i ) + L".png";
	Say( SavePng( file, width, height, ReadBack( picture, width, height ) ) ? "Picture saved in Pictures" : "Could not save the picture" );
}

void App::Mutate( Slot& slot )
{
	std::normal_distribution< float > nudge( 0.0f, 0.12f );
	for( size_t i = 1; i < slot.values.size(); ++i )
		if( const Plugin::Param& p = slot.plugin.params[ i ]; p.name != "Mix" && !p.isFile && !p.isButton && !p.isSound )
			slot.values[ i ].base = Scaled( p, slot.values[ i ].base / std::max( p.max, 1.0f ) + nudge( rng ) );
}

void App::Reset( Slot& slot )
{
	for( size_t i = 0; i < slot.values.size(); ++i )
		slot.values[ i ] = { slot.plugin.params[ i ].initial };
}

void App::Replace( size_t at, int step )
{
	if( const Slot* slot = SlotAt( at ) )
	{
		Let();
		look->slots[ at ] = std::make_unique< Slot >( *library.Next( slot->plugin, step ), width, height );
	}
}

void App::AddEffect()
{
	for( const auto& plugin : library.plugins )
		if( look && !plugin->isSource && look->slots.size() < 8 )
		{
			look->slots.push_back( std::make_unique< Slot >( *plugin, width, height ) );
			selected = look->slots.size() - 1;
			return;
		}
}

void App::Remove( size_t at )
{
	if( SlotAt( at ) && look->slots.size() > 1 )
	{
		Let();
		look->slots.erase( look->slots.begin() + at );
	}
	selected = std::min( selected, look->slots.size() - 1 );
}

void App::Say( const std::string& text )
{
	message = text;
	sayUntil = clock + 4.0;
}

// Input

LRESULT CALLBACK App::Receive( HWND handle, UINT message, WPARAM w, LPARAM l )
{
	switch( message )
	{
	case WM_CLOSE:
		if( self )
			self->quit = true;
		return 0;
	case WM_KEYDOWN:
	case WM_SYSKEYDOWN:
		if( self && !( message == WM_SYSKEYDOWN && w == VK_F4 ) )
		{
			self->Key( w );
			return 0;
		}
		break;
	case WM_LBUTTONDOWN:
	case WM_RBUTTONDOWN:
	case WM_LBUTTONUP:
	case WM_MOUSEMOVE:
		if( self )
			self->Mouse( message, float( GET_X_LPARAM( l ) ), float( GET_Y_LPARAM( l ) ), 0 );
		return 0;
	case WM_MOUSEWHEEL: {
		POINT at = { GET_X_LPARAM( l ), GET_Y_LPARAM( l ) };
		ScreenToClient( handle, &at );
		if( self )
			self->Mouse( message, float( at.x ), float( at.y ), GET_WHEEL_DELTA_WPARAM( w ) > 0 ? 1 : -1 );
		return 0;
	}
	case WM_SETCURSOR:
		if( self && self->window.fullscreen && !self->panel && LOWORD( l ) == HTCLIENT )
		{
			SetCursor( nullptr );
			return TRUE;
		}
		break;
	}
	return DefWindowProcW( handle, message, w, l );
}

void App::Key( WPARAM key )
{
	switch( key )
	{
	case VK_RIGHT: return Launch( ( current + 1 ) % std::max( 1, int( lines.size() ) ) );
	case VK_LEFT: return Launch( ( current + int( lines.size() ) - 1 ) % std::max( 1, int( lines.size() ) ) );
	case VK_TAB: panel = !panel; return;
	case VK_SPACE: paused = !paused; return;
	case VK_OEM_PLUS: gain = std::min( gain + 0.1f, 3.0f ); return;
	case VK_OEM_MINUS: gain = std::max( gain - 0.1f, 0.0f ); return;
	case 'B': blackout = !blackout; return;
	case 'E': return AddEffect();
	case 'P': return Snapshot();
	case 'S': return Save();
	case 'M':
		if( look )
			for( auto& slot : look->slots )
				Mutate( *slot );
		return;
	case 'F':
	case VK_F11: return window.ToggleFullscreen();
	case VK_ESCAPE:
		if( window.fullscreen )
			window.ToggleFullscreen();
		else
			quit = true;
		return;
	}
	if( key >= '1' && key <= '9' )
		Launch( int( key - '1' ) );
}

void App::Mouse( UINT message, float x, float y, int wheel )
{
	if( message == WM_LBUTTONUP )
	{
		holding = false;
		ReleaseCapture();
	}
	if( message == WM_MOUSEMOVE && holding )
		held.press( Clamp( ( x - held.x ) / held.w ) );
	if( message == WM_LBUTTONUP || message == WM_MOUSEMOVE )
		return;
	for( size_t i = zones.size(); i-- > 0; )
	{
		const Zone zone = zones[ i ];//A copy: the action may rebuild the list.
		if( x < zone.x || y < zone.y || x >= zone.x + zone.w || y >= zone.y + zone.h )
			continue;
		if( message == WM_MOUSEWHEEL && zone.wheel )
			return zone.wheel( wheel );
		if( message == WM_RBUTTONDOWN && zone.alternate )
			return zone.alternate();
		if( message == WM_LBUTTONDOWN && zone.press )
		{
			if( zone.drags )
			{
				held = zone;
				holding = true;
				SetCapture( window.handle );
			}
			return zone.press( ( x - zone.x ) / zone.w );
		}
	}
}

void App::Controller( const Midi::Message& m )
{
	if( m.status == 0xB0 )
		return Knob( m );
	if( m.status == 0x90 )
		return Button( m );
	if( m.status == 0x80 && m.number == 98 )
		shift = false;
}

void App::Knob( const Midi::Message& m )
{
	const float v = m.value / 127.0f;
	const int turn = m.value < 64 ? m.value : m.value - 128;//CUE and TEMPO send steps, not positions.
	static float stood[ 16 ][ 128 ];//Where each controller was: a button is pressed as it passes the middle.
	float& before = stood[ m.channel & 15 ][ m.number & 127 ];
	const bool press = before < 0.5f && v >= 0.5f;
	before = v;
	auto set = [ & ]( size_t slot, size_t param ) {
		if( Slot* s = SlotAt( slot ) )
			if( param < s->values.size() && !s->plugin.params[ param ].isFile && !s->plugin.params[ param ].isSound )
			{
				if( !s->plugin.params[ param ].isButton )
					s->values[ param ].base = Scaled( s->plugin.params[ param ], v );
				else if( press )
					s->values[ param ].base = 1.0f;
			}
	};
	if( m.number == 7 )
		set( 0, m.channel );
	else if( m.number >= 48 && m.number < 56 )
		set( 1, m.number - 47 );
	else if( m.number >= 16 && m.number < 24 )
		set( selected, m.number - 15 );
	else if( m.number == 13 )
		gain = std::min( std::max( gain + 0.02f * turn, 0.0f ), 3.0f );
	else if( m.number == 14 )
		master = v;
	else if( m.number == 15 )
		fadeSeconds = 10.0 * v * v;
	else if( m.number == 47 && look )
		for( auto& slot : look->slots )
			for( Value& value : slot->values )
				if( value.amount != 0.0f )
					value.amount = std::min( std::max( value.amount + 0.02f * turn, 0.02f ), 2.0f );
	if( m.number == 64 )
		footswitch = m.value > 63;
}

void App::Button( const Midi::Message& m )
{
	const int n = m.number;
	const size_t track = m.channel - 1;
	Slot* slot = SlotAt( track );
	if( n < 40 )
		return Launch( ( 4 - n / 8 ) * 8 + n % 8 );
	if( n >= 58 && n < 66 )
	{
		if( Slot* s = SlotAt( selected ) )
			if( size_t( n - 57 ) < s->values.size() )
				s->values[ n - 57 ] = { s->plugin.params[ n - 57 ].initial };
		return;
	}
	if( n >= 82 && n <= 86 )
	{
		selected = SlotAt( n - 82 ) ? n - 82 : selected;
		return;
	}
	if( n >= 87 && n <= 90 )
	{
		if( look )
			for( auto& s : look->slots )
				if( !s->values.empty() )
					s->values[ 0 ] = { s->values[ 0 ].base, s->values[ 0 ].amount == 0.0f ? 1.0f : s->values[ 0 ].amount, n - 87 };
		return;
	}
	switch( n )
	{
	case 48: if( slot ) Mutate( *slot ); return;
	case 49: if( slot && !slot->values.empty() ) slot->values[ 0 ].amount = slot->values[ 0 ].amount == 0.0f ? 1.0f : 0.0f; return;
	case 50: if( slot ) slot->bypass = !slot->bypass; return;
	case 51: if( slot ) selected = track; return;
	case 52: if( slot ) Reset( *slot ); return;
	case 66: return Replace( track, 1 );
	case 80: selected = 0; return;
	case 91: paused = !paused; return;
	case 81:
	case 93: blackout = !blackout; return;
	case 94: return Launch( current - 8 );
	case 95: return Launch( current + 8 );
	case 96: return Key( VK_RIGHT );
	case 97: return Key( VK_LEFT );
	case 98: shift = true; return;
	case 99: return Key( 'M' );
	case 100: return Launch( current );
	case 101: return Snapshot();
	case 102: panel = !panel; return;
	case 103: return Save();
	}
}

void App::Lights()
{
	for( int i = 0; i < 40; ++i )
		midi.Light( 1, ( 4 - i / 8 ) * 8 + i % 8, i == current ? 9 : i < int( lines.size() ) ? 43 : 0 );
	for( int i = 0; i < 8; ++i )
	{
		const Slot* slot = SlotAt( i );
		midi.Light( i + 1, 50, slot && !slot->bypass );
		midi.Light( i + 1, 51, slot && selected == size_t( i ) );
		midi.Light( i + 1, 49, slot && !slot->values.empty() && slot->values[ 0 ].amount != 0.0f );
		if( i < 5 )
			midi.Light( 1, 82 + i, slot ? ( selected == size_t( i ) ? 9 : 43 ) : 0 );
	}
	midi.Light( 1, 91, !paused );
	midi.Light( 1, 93, blackout );
	midi.Light( 1, 102, panel );
}

// Drawing

void App::Frame()
{
	RECT client;
	GetClientRect( window.handle, &client );
	const int w = std::max( 1, int( client.right ) ), h = std::max( 1, int( client.bottom ) );
	//Paused, the last picture is shown again: the plugins would go on, as they take a step when the time stands still.
	if( !paused || picture == 0 )
	{
		if( !paused && previous )
			older = previous->Render( time, bands );
		picture = look ? look->Render( time, bands ) : 0;
	}
	const GLuint old = previous ? older : 0;

	glBindFramebuffer( GL_FRAMEBUFFER, 0 );
	glViewport( 0, 0, w, h );
	glClearColor( 0, 0, 0, 1 );
	glClear( GL_COLOR_BUFFER_BIT );
	ui.Begin( w, h );
	const float fit = std::min( float( w ) / width, float( h ) / height ), pw = width * fit, ph = height * fit;
	const float x = ( w - pw ) / 2, y = ( h - ph ) / 2;
	if( old )
		ui.Picture( x, y, pw, ph, old, 1.0f );
	if( picture )
		ui.Picture( x, y, pw, ph, picture, float( fade * fade * ( 3.0 - 2.0 * fade ) ) );
	ui.Box( 0, 0, float( w ), float( h ), { 0, 0, 0, blackout || footswitch ? 1.0f : 1.0f - master } );
	zones.clear();
	if( panel )
		Panel();
	if( clock < sayUntil )
	{
		const float line = float( ui.lineHeight );
		ui.Box( ( w - ui.Width( message ) ) / 2 - line, h - 3 * line, ui.Width( message ) + 2 * line, 2 * line, { 0.05f, 0.05f, 0.05f, 0.9f } );
		ui.Text( ( w - ui.Width( message ) ) / 2, h - 2.5f * line, message, kInk );
	}
	ui.Flush();
}

void App::Slider( float x, float y, float w, Slot& slot, size_t i )
{
	const float line = float( ui.lineHeight ), label = w * 0.32f, bar = w * 0.44f;
	Value& v = slot.values[ i ];
	const Plugin::Param& knob = slot.plugin.params[ i ];
	const float most = std::max( knob.max, 1.0f ), now = v.At( bands, knob.max );
	ui.Text( x, y, slot.plugin.params[ i ].name, kQuiet );
	const float top = y + line * 0.42f, thick = std::max( 2.0f, line * 0.2f );
	ui.Box( x + label, top, bar, thick, { 1, 1, 1, 0.16f } );
	ui.Box( x + label, top, bar * Clamp( v.base / most ), thick, { 0.85f, 0.85f, 0.83f, 1.0f } );
	if( v.amount != 0.0f )
		ui.Box( x + label + bar * Clamp( std::min( v.base, now ) / most ), top, bar * Clamp( std::fabs( now - v.base ) / most ), thick, kAccent );
	ui.Text( x + label + bar + line * 0.4f, y, v.amount != 0.0f ? std::string( kBandNames[ v.band ] ) + " " + Short( v.amount ).substr( 0, v.amount < 0.0f ? 4 : 3 ) : Short( v.base ), v.amount != 0.0f ? kAccent : kQuiet );

	Value* value = &v;
	const float initial = slot.plugin.params[ i ].initial;
	auto wheel = [ value ]( int step ) { value->amount = std::round( std::min( std::max( value->amount + 0.1f * step, -1.0f ), 1.0f ) * 10.0f ) / 10.0f; };
	const Plugin::Param* param = &knob;//The plugin's own list: it stays as long as the player runs.
	//A button is pressed once by a click, not again and again by dragging.
	zones.push_back( { x + label, y, bar, line, [ value, param ]( float at ) { value->base = param->isButton ? 1.0f : Scaled( *param, at ); }, [ value, initial ] { *value = { initial }; }, wheel, !knob.isButton } );
	zones.push_back( { x + label + bar, y, w - label - bar, line, [ value ]( float ) {
						  if( value->amount == 0.0f )
							  value->amount = 0.5f;
						  else
							  value->band = ( value->band + 1 ) % 4;
					  },
					   [ value ] { value->amount = 0.0f; }, wheel, false } );
}

void App::Panel()
{
	const float line = float( ui.lineHeight ), pad = line * 0.7f, w = 320.0f * scale, inner = w - 2 * pad;
	size_t rows = 0;
	for( size_t s = 0; look && s < look->slots.size(); ++s )
		rows += look->slots[ s ]->values.size();
	auto height = [ & ] { return pad * 2 + line * ( 8.2f + rows * 1.1f + ( look ? look->slots.size() * 1.9f : 0 ) ); };
	const bool folded = look && height() > ui.Height();//Too tall for the window: open only the selected plugin.
	if( folded )
		rows = SlotAt( selected ) ? SlotAt( selected )->values.size() : 0;
	const float tall = height();
	ui.Box( 0, 0, w, tall, { 0.04f, 0.04f, 0.045f, 0.84f } );

	float y = pad;
	ui.Text( pad, y, look ? std::to_string( current + 1 ) + "  " + look->name : "No look", kInk );
	zones.push_back( { 0, y, w * 0.5f, line, [ this ]( float ) { Key( VK_LEFT ); }, nullptr, nullptr, false } );
	zones.push_back( { w * 0.5f, y, w * 0.5f, line, [ this ]( float ) { Key( VK_RIGHT ); }, nullptr, nullptr, false } );
	y += line * 1.4f;

	for( int i = 0; i < 4; ++i )
	{
		const float each = inner / 4;
		ui.Box( pad + i * each, y, ( each - 4 * scale ) * bands[ i ], line * 0.2f, kAccent );
		ui.Text( pad + i * each, y + line * 0.2f, kBandNames[ i ], kQuiet );
	}
	y += line * 1.6f;

	for( size_t s = 0; look && s < look->slots.size(); ++s )
	{
		Slot& slot = *look->slots[ s ];
		const std::string mark = slot.failed ? " (failed)" : slot.bypass ? " (off)" : "";
		ui.Text( pad, y, slot.plugin.name + mark, s == selected ? kInk : Colour{ 0.82f, 0.81f, 0.78f, 1.0f } );
		ui.Text( pad + inner - ui.Width( "swap  off  x" ), y, s ? "swap  off  x" : "swap  off", kQuiet );
		const float third = ui.Width( "swap  " ), start = pad + inner - ui.Width( "swap  off  x" );
		zones.push_back( { start, y, third, line, [ this, s ]( float ) { Replace( s, 1 ); }, [ this, s ] { Replace( s, -1 ); }, nullptr, false } );
		zones.push_back( { start + third, y, ui.Width( "off  " ), line, [ this, s ]( float ) { look->slots[ s ]->bypass ^= true; }, nullptr, nullptr, false } );
		if( s )
			zones.push_back( { pad + inner - ui.Width( "x " ), y, ui.Width( "x " ), line, [ this, s ]( float ) { Remove( s ); }, nullptr, nullptr, false } );
		zones.push_back( { pad, y, start - pad, line, [ this, s ]( float ) { selected = s; }, nullptr, nullptr, false } );
		y += line * 1.25f;
		for( size_t i = 0; i < slot.values.size() && ( !folded || s == selected ); ++i )
			if( !slot.plugin.params[ i ].isSound && !slot.plugin.params[ i ].isFile )//A file or a text has no slider.
				Slider( pad, y, inner, slot, i ), y += line * 1.1f;
		y += line * 0.65f;
	}
	ui.Text( pad, y, "+ effect", kInk );
	zones.push_back( { pad, y, inner, line, [ this ]( float ) { AddEffect(); }, nullptr, nullptr, false } );
	y += line * 1.4f;
	ui.Text( pad, y, "Left/Right look   M mutate   S save   P picture", kQuiet );
	ui.Text( pad, y + line, "Space pause   B blackout   F full screen   Tab hide", kQuiet );
	ui.Text( pad, y + 2 * line, std::to_string( int( 1000.0f / std::max( frameMs, 0.1f ) + 0.5f ) ) + " fps   audio x" + Short( gain ).substr( 0, 3 ) + "   " + midi.status, kQuiet );
}
