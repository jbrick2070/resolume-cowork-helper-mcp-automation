#pragma once
#include <chrono>
#include <cstdlib>
#include <ctime>

/// What the computer's own clock says: the seconds since midnight, the seconds to the next 1 January, and the year it begins.
/// For the first twelve hours of a year it counts on below zero.
struct NewYear
{
	double now, left;
	int year;
	explicit NewYear( double dt = 0.0 )
	{
		const auto moment = std::chrono::system_clock::now();
		const std::time_t whole = std::chrono::system_clock::to_time_t( moment );
		const double part = std::chrono::duration< double >( moment - std::chrono::system_clock::from_time_t( whole ) ).count();
		std::tm here;
		localtime_s( &here, &whole );
		now = here.tm_hour * 3600.0 + here.tm_min * 60.0 + here.tm_sec + part;
		std::tm next = {};
		next.tm_mday = 1;
		next.tm_isdst = -1;
		next.tm_year = here.tm_year + ( here.tm_yday == 0 && here.tm_hour < 12 ? 0 : 1 );
		year = 1900 + next.tm_year;
		left = double( std::mktime( &next ) - whole ) - part;
		//For the tests: so many seconds are left at the first picture, and they pass as fast as the pictures do.
		static const char* const pretend = std::getenv( "PATH_LEFT" );
		static double gone = 0.0;
		if( pretend )
			left = std::atof( pretend ) - ( gone += dt );
	}
};
