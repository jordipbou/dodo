\ A cube through a perspective camera orbiting it.

\ World space: x right, y up, z toward the viewer.
\ Faces are counter-clockwise when seen from outside;
\ back faces are culled.
\
\ Even without creating a camera, DODO has a default
\ one: orthographic, one world unit per pixel, with
\ the origin at the window centre. BEGIN-FRAME resets
\ to it.
\
\ Our camera is created and configured once, here
\ outside APPITERATE, because it lives across frames.
\ Creating it every frame would be expensive.
\ BEGIN-CAMERA selects it for one block; without that
\ block drawing uses the default camera again.
\
\ The camera is a handle made by CAMERA-NEW. Set:
\   CAMERA-POSITION! ( f: x y z -- )
\   LOOK-AT ( f: target-x target-y target-z -- )
\   CAMERA-PERSPECTIVE ( f: vertical-fov-radians -- )
\   CAMERA-CLIP ( f: near far -- )
\ BEGIN-CAMERA ... END-CAMERA apply it to the geometry
\ between them, then restore the previous camera.

fvariable angle
fvariable dt
0.0e angle f!
0.0e dt f!

variable cam
camera-new cam !
\ About 52 degrees; closer than 0.1 or farther than
\ 1000 is clipped.
cam @ 0.9e camera-perspective
cam @ 0.1e 1000.0e camera-clip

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

: update-camera ( -- )
	delta dt f!
	angle f@ dt f@ 0.8e f* f+ angle f!

	\ Circle radius 250, height 140, looking at (0,0,0).
	cam @
	angle f@ fcos 250.0e f*
	140.0e
	angle f@ fsin 250.0e f*
	camera-position!
	cam @ 0.0e 0.0e 0.0e look-at
;

: appiterate
	update-camera

	begin-frame
		20 30 40 rgb clear
		begin-geometry
			\ Select camera that defines a different
			\ orientation and projection than default, 
			\ as well near/far clip distances.
			cam @ begin-camera
				draw-cube
			end-camera
		end-geometry
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	cam @ destroy
;
