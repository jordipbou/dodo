\ A flat-lit cube and a smooth-shaded octahedron.

\ LIGHT! ( f: ambient diffuse lx ly lz -- ) sets one
\ world-space directional light. (lx, ly, lz) points
\ toward the light. A surface is lit by
\ ambient + diffuse * max(0, normal dot light).
\ BEGIN-FRAME resets the light to unlit (diffuse 0).
\ Here the light turns with the camera, so it stays
\ fixed in view while the objects appear to rotate.
\
\ Flat TRIANGLE uses the face normal from winding.
\ SMOOTH-TRIANGLE interpolates the per-vertex normals
\ set with VN, giving Gouraud shading.

fvariable angle
fvariable dt
0.0e angle f!
0.0e dt f!

variable cam
camera-new cam !
cam @ 0.9e camera-perspective
cam @ 0.1e 1000.0e camera-clip

: draw-cube ( -- )
	\ One base colour for all faces; the light shows
	\ which way each face points.
	210 170 120 rgb vertex-color
	\ Front face (+Z).
	-100.0e -100.0e 100.0e vertex
	100.0e -100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	triangle
	-100.0e -100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	-100.0e 100.0e 100.0e vertex
	triangle

	\ Back face (-Z).
	-100.0e -100.0e -100.0e vertex
	-100.0e 100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	triangle
	-100.0e -100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	100.0e -100.0e -100.0e vertex
	triangle

	\ Right face (+X).
	100.0e -100.0e -100.0e vertex
	100.0e 100.0e 100.0e vertex
	100.0e -100.0e 100.0e vertex
	triangle
	100.0e -100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	100.0e 100.0e 100.0e vertex
	triangle

	\ Left face (-X).
	-100.0e -100.0e 100.0e vertex
	-100.0e 100.0e -100.0e vertex
	-100.0e -100.0e -100.0e vertex
	triangle
	-100.0e -100.0e 100.0e vertex
	-100.0e 100.0e 100.0e vertex
	-100.0e 100.0e -100.0e vertex
	triangle

	\ Top face (+Y).
	-100.0e 100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	100.0e 100.0e -100.0e vertex
	triangle
	-100.0e 100.0e 100.0e vertex
	100.0e 100.0e -100.0e vertex
	-100.0e 100.0e -100.0e vertex
	triangle

	\ Bottom face (-Y).
	-100.0e -100.0e -100.0e vertex
	100.0e -100.0e -100.0e vertex
	100.0e -100.0e 100.0e vertex
	triangle
	-100.0e -100.0e -100.0e vertex
	100.0e -100.0e 100.0e vertex
	-100.0e -100.0e 100.0e vertex
	triangle
;

: smooth-vertex ( f: x y z nx ny nz -- )
	vn vertex
;

: draw-octahedron ( -- )
	\ All faces share one pale colour; the normals give
	\ the shading gradient.
	200 200 200 rgb vertex-color

	\ +X, +Y, +Z face.
	100.0e 0.0e 0.0e 1.0e 0.0e 0.0e smooth-vertex
	0.0e 100.0e 0.0e 0.0e 1.0e 0.0e smooth-vertex
	0.0e 0.0e 100.0e 0.0e 0.0e 1.0e smooth-vertex
	smooth-triangle

	\ +Y, -X, +Z face.
	0.0e 100.0e 0.0e 0.0e 1.0e 0.0e smooth-vertex
	-100.0e 0.0e 0.0e -1.0e 0.0e 0.0e smooth-vertex
	0.0e 0.0e 100.0e 0.0e 0.0e 1.0e smooth-vertex
	smooth-triangle

	\ -X, -Y, +Z face.
	-100.0e 0.0e 0.0e -1.0e 0.0e 0.0e smooth-vertex
	0.0e -100.0e 0.0e 0.0e -1.0e 0.0e smooth-vertex
	0.0e 0.0e 100.0e 0.0e 0.0e 1.0e smooth-vertex
	smooth-triangle

	\ -Y, +X, +Z face.
	0.0e -100.0e 0.0e 0.0e -1.0e 0.0e smooth-vertex
	100.0e 0.0e 0.0e 1.0e 0.0e 0.0e smooth-vertex
	0.0e 0.0e 100.0e 0.0e 0.0e 1.0e smooth-vertex
	smooth-triangle

	\ +X, -Z, +Y face.
	100.0e 0.0e 0.0e 1.0e 0.0e 0.0e smooth-vertex
	0.0e 0.0e -100.0e 0.0e 0.0e -1.0e smooth-vertex
	0.0e 100.0e 0.0e 0.0e 1.0e 0.0e smooth-vertex
	smooth-triangle

	\ -X, +Y, -Z face.
	-100.0e 0.0e 0.0e -1.0e 0.0e 0.0e smooth-vertex
	0.0e 100.0e 0.0e 0.0e 1.0e 0.0e smooth-vertex
	0.0e 0.0e -100.0e 0.0e 0.0e -1.0e smooth-vertex
	smooth-triangle

	\ -X, -Z, -Y face.
	-100.0e 0.0e 0.0e -1.0e 0.0e 0.0e smooth-vertex
	0.0e 0.0e -100.0e 0.0e 0.0e -1.0e smooth-vertex
	0.0e -100.0e 0.0e 0.0e -1.0e 0.0e smooth-vertex
	smooth-triangle

	\ +X, -Y, -Z face.
	100.0e 0.0e 0.0e 1.0e 0.0e 0.0e smooth-vertex
	0.0e -100.0e 0.0e 0.0e -1.0e 0.0e smooth-vertex
	0.0e 0.0e -100.0e 0.0e 0.0e -1.0e smooth-vertex
	smooth-triangle
;

: draw-scene ( -- )
	begin-transform
		-140.0e 0.0e 0.0e translate
		draw-cube
	end-transform
	begin-transform
		140.0e 0.0e 0.0e translate
		draw-octahedron
	end-transform
;

: update-camera ( -- )
	delta dt f!
	angle f@ dt f@ 0.5e f* f+ angle f!

	cam @
	angle f@ fcos 460.0e f*
	160.0e
	angle f@ fsin 460.0e f*
	camera-position!
	cam @ 0.0e 0.0e 0.0e look-at
;

: update-light ( -- )
	\ Use the camera's angle so the light direction turns
	\ with the camera: toward the viewer, slightly above.
	0.2e 0.9e
	angle f@ fcos
	0.4e
	angle f@ fsin
	light!
;

: appiterate
	\ The camera handle is not reset by BEGIN-FRAME, so
	\ update it before (or after) starting the frame, it
	\ does not matter.
	update-camera

	begin-frame
		20 30 40 rgb clear
		\ LIGHT! sets per-frame state, which BEGIN-FRAME
		\ resets, so update the light inside the frame.
		update-light
		begin-geometry
			cam @ begin-camera
				draw-scene
			end-camera
		end-geometry
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	cam @ destroy
;
