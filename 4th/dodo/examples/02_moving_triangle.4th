\ A green triangle moving right on a blue background.

\ X position of the triangle's centre, in pixels.
fvariable x
0.0e x f!

\ The triangle moves 200 pixels per second.
\ DELTA gives the time in seconds since the previous
\ frame, so speed does not depend on the frame rate:
\ x = x + 200 * DELTA. The first DELTA returns 0.
: move-triangle ( -- )
	delta 200.0e f* x f@ f+ x f!
	420.0e x f@ f< if
		\ Wrap back to the left edge.
		x f@ 840.0e f- x f!
	then
;

: draw-triangle ( -- )
	\ Set the colour for the vertices that follow.
	0 255 0 rgb vertex-color
	\ Record the three corners around (x, 0).
	x f@ 100.0e f- -100.0e 0.0e vertex
	x f@ 100.0e f+ -100.0e 0.0e vertex
	x f@ 100.0e 0.0e vertex
	triangle
;

: appiterate
	\ Move by the time elapsed since the last frame.
	move-triangle

	begin-frame
		\ Fill with RGB background (r g b, 0..255).
		0 0 255 rgb clear
		\ Start collecting triangles for this frame.
		begin-geometry
			draw-triangle
		\ Draw the collected triangles.
		end-geometry
	\ Present the finished frame on screen.
	end-frame

	SDL-APP-CONTINUE
;
