#include "PathPlugin.h"
#include "shaders.h"
#include <algorithm>
#include <cmath>

/// Noise that looks up noise: domain-warped FBM, lit as a surface.
class PathField : public PathPlugin
{
public:
	PathField() :
		PathPlugin( 0, { { "Drive", 0.0f }, { "Scale", 0.35f }, { "Speed", 0.3f }, { "Warp", 0.55f }, { "Form", 0.0f }, { "Detail", 0.6f }, { "Contrast", 0.5f }, { "Light", 0.45f }, { "Palette", 0.0f } } )
	{
	}

protected:
	enum { DRIVE, SCALE, SPEED, WARP, FORM, DETAIL, CONTRAST, LIGHT };

	bool Compile() override { return Build( surface, glsl::field_height ) && Build( ink, glsl::field_ink ); }
	bool Allocate( int w, int h ) override
	{
		return field.Create( std::max( 1, w / 2 ), std::max( 1, h / 2 ), GL_RGBA16F, GL_LINEAR, GL_CLAMP_TO_EDGE );
	}
	void Free() override { field.Release(); }
	void Draw() override
	{
		const double speed = 1.6 * P( SPEED ) * P( SPEED );
		const float t = float( Drift( 0, speed ) );
		//Drive warps and brightens the whole picture: it is followed so that it cannot flash.
		lit.To( P( DRIVE ), dt, 0.32f, true );
		Into( field );
		Use( surface, field.width, field.height, t );
		surface.Set( "Drive", lit.now );
		surface.Set( "Scale", 0.8f * std::pow( 14.0f, P( SCALE ) ) );
		surface.Set( "Warp", 2.4f * P( WARP ) );
		surface.Set( "Form", P( FORM ) );
		surface.Set( "Octaves", 1.0f + 7.0f * P( DETAIL ) );
		surface.Set( "Drift", 0.17f * t, 0.05f * t );
		Quad();
		field.Swap();

		ToHost();
		Use( ink, width, height, t );
		ink.Set( "Drive", lit.now );
		Texture( ink, "Height", 0, field.Read() );
		ink.Set( "Contrast", 0.3f + 1.5f * P( CONTRAST ) );
		ink.Set( "Light", P( LIGHT ) );
		Quad();
	}

private:
	Shader surface, ink;
	Loop field;
	Slow lit;
};

PATH_PLUGIN( PathField, "PFLD", "Path Field", FF_SOURCE, "Domain-warped noise, lit as a surface" )
