\ A rotating cube with a 2-D HUD blitted on top.

\ The HUD is an off-screen Raster painted once outside
\ APPITERATE. BLIT draws it in pixel space, ignoring
\ the camera and model transform. Calling it after
\ the geometry places it on top of the 3-D scene.

variable hud
160 48 raster-new hud !

: paint-hud ( -- )
	hud @ begin-raster
		15 25 40 rgb clear
		\ Green bar.
		116 16 do
			15 8 do
				i j 80 220 120 rgb pixel!
			loop
		loop
		\ Yellow bar.
		86 16 do
			27 20 do
				i j 240 190 60 rgb pixel!
			loop
		loop
		\ Red bar.
		56 16 do
			39 32 do
				i j 230 80 70 rgb pixel!
			loop
		loop
	end-raster
;

paint-hud

variable cam
camera-new cam !
cam @ 0.9e camera-perspective
cam @ 0.1e 1000.0e camera-clip
cam @ 340.0e 200.0e 340.0e camera-position!
cam @ 0.0e 0.0e 0.0e look-at

fvariable angle
fvariable dt
0.0e angle f!
0.0e dt f!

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
	delta dt f!
	angle f@ dt f@ 0.8e f* f+ angle f!

	begin-frame
		20 30 40 rgb clear
		begin-geometry
			cam @ begin-camera
			begin-transform
				angle f@ 0.0e 1.0e 0.0e rotate
				draw-cube
			end-transform
			end-camera
		end-geometry
		\ HUD in pixel space, on top of the 3-D scene.
		hud @ 0 0 160 48 16 16 no-flip blit
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	hud @ destroy
	cam @ destroy
;
