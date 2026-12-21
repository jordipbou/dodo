\ The same cube in two viewports with different
\ cameras.

\ A viewport is a rectangle plus an optional camera.
\ VIEWPORT-NEW ( x y w h camera -- viewport ) takes
\ logical pixels with origin top-left; camera 0 means
\ the default camera. BEGIN-VIEWPORT/END-VIEWPORT
\ clip drawing to the rectangle, use the viewport's
\ camera, clear depth inside it, and restore the
\ previous viewport on END. A camera takes its aspect
\ ratio from the active viewport.

variable left-vp
variable right-vp
variable left-cam
variable right-cam

\ Left half: orthographic camera, 1 unit = 1 pixel.
camera-new left-cam !
left-cam @ 480.0e camera-ortho
left-cam @ 0.1e 1000.0e camera-clip
left-cam @ 0.0e 0.0e 500.0e camera-position!
left-cam @ 0.0e 0.0e 0.0e look-at
0 0 320 480 left-cam @ viewport-new left-vp !

\ Right half: perspective camera looking at (0,0,0).
camera-new right-cam !
right-cam @ 0.9e camera-perspective
right-cam @ 0.1e 1000.0e camera-clip
right-cam @ 340.0e 200.0e 340.0e camera-position!
right-cam @ 0.0e 0.0e 0.0e look-at
320 0 320 480 right-cam @ viewport-new right-vp !

: draw-cube ( -- )
	\ Front face (+Z), red.
	230 90 70 rgb vertex-color
	-100.0e -100.0e 100.0e vertex
	100.0e -100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	triangle
	-100.0e -100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	-100.0e 100.0e 100.0e vertex
	triangle

	\ Back face (-Z), yellow.
	230 190 60 rgb vertex-color
	-100.0e -100.0e -100.0e vertex
	-100.0e 100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	triangle
	-100.0e -100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	100.0e -100.0e -100.0e vertex
	triangle

	\ Right face (+X), blue.
	70 130 230 rgb vertex-color
	100.0e -100.0e -100.0e vertex
	100.0e 100.0e 100.0e vertex
	100.0e -100.0e 100.0e vertex
	triangle
	100.0e -100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	100.0e 100.0e 100.0e vertex
	triangle

	\ Left face (-X), green.
	100 200 120 rgb vertex-color
	-100.0e -100.0e 100.0e vertex
	-100.0e 100.0e -100.0e vertex
	-100.0e -100.0e -100.0e vertex
	triangle
	-100.0e -100.0e 100.0e vertex
	-100.0e 100.0e 100.0e vertex
	-100.0e 100.0e -100.0e vertex
	triangle

	\ Top face (+Y), magenta.
	200 100 220 rgb vertex-color
	-100.0e 100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	100.0e 100.0e -100.0e vertex
	triangle
	-100.0e 100.0e 100.0e vertex
	100.0e 100.0e -100.0e vertex
	-100.0e 100.0e -100.0e vertex
	triangle

	\ Bottom face (-Y), cyan.
	100 200 220 rgb vertex-color
	-100.0e -100.0e -100.0e vertex
	100.0e -100.0e -100.0e vertex
	100.0e -100.0e 100.0e vertex
	triangle
	-100.0e -100.0e -100.0e vertex
	100.0e -100.0e 100.0e vertex
	-100.0e -100.0e 100.0e vertex
	triangle
;

: appiterate
	begin-frame
		20 30 40 rgb clear
		left-vp @ begin-viewport
			begin-geometry
				draw-cube
			end-geometry
		end-viewport
		right-vp @ begin-viewport
			begin-geometry
				draw-cube
			end-geometry
		end-viewport
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	left-vp @ destroy
	right-vp @ destroy
	left-cam @ destroy
	right-cam @ destroy
;
