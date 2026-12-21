\ A window with a green triangle on a blue background.

\ A window is the canvas where a film is projected.
\ A frame is one picture of that film: the scene
\ drawn by one appiterate call.

\ The window starts automatically on the first
\ begin-frame if the user did not start it.

\ The default camera has the following properties:
\   - x grows to the right and y grows upwards,
\   - the origin (0,0) is the centre of the window,
\   - one unit is one pixel (640x480 spans x -320..320
\     and y -240..240).
\ Coordinates are floating point, hence the "e" suffix
\ (0.0e).

: appiterate
	\ Start a new frame; opens the window on first use
	\ with the default 640x480 size.
	begin-frame

	\ Fill with RGB background (r g b, 0..255).
	0 0 255 rgb clear

	\ Start collecting triangles for this frame.
	begin-geometry
		\ Set the colour for the vertices that follow.
		0 255 0 rgb vertex-color
		\ Record one corner: x y z. z is 0, so the
		\ triangle lies flat on the screen.
		-100.0e -100.0e 0.0e vertex
		100.0e -100.0e 0.0e vertex
		0.0e 100.0e 0.0e vertex
		\ Use the last three vertices for one filled
		\ triangle.
		triangle
	\ Draw the collected triangles.
	end-geometry

	\ Present the finished frame on screen.
	end-frame

	\ Ask the host to call APPITERATE again for the
	\ next frame. Returning SDL-APP-SUCCESS instead
	\ would end the application after this frame.
	SDL-APP-CONTINUE
;
