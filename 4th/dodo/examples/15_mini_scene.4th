\ Mini scene: a lit cube on a ground plane, an orbit
\ camera, and a 2-D HUD overlay.

\ Controls: Left/Right orbit, Up/Down tilt; joystick
\ axes 0 and 1 also steer. Close the window or
\ press ESC.
\
\ This combines camera, lighting, input, time, geometry
\ and a HUD blit with the existing APIs.

variable cam
camera-new cam !
cam @ 0.9e camera-perspective
cam @ 0.1e 1000.0e camera-clip

fvariable dt
fvariable yaw
fvariable pitch
0.0e dt f!
0.6e yaw f!
0.3e pitch f!

variable joy 0 joy !

: update-joystick ( -- )
	joy @ ?dup if
		dup joystick-connected? 0= if
			joystick-close 0 joy !
		else
			drop
		then
	then
	joy @ 0= joystick-count 0> and if
		0 joystick-open joy !
	then
;

: joystick-steer ( -- )
	joy @ 0= if exit then
	joy @ joystick-connected? 0= if exit then
	joy @ joystick-axis-count 2 < if exit then
	yaw f@ joy @ 0 joystick-axis
	dt f@ 1.5e f* f* f+ yaw f!
	pitch f@ joy @ 1 joystick-axis
	dt f@ 0.8e f* f* f- pitch f!
;

: update-camera ( -- )
	KEY-LEFT key-held? if
		yaw f@ dt f@ 1.2e f* f- yaw f!
	then
	KEY-RIGHT key-held? if
		yaw f@ dt f@ 1.2e f* f+ yaw f!
	then
	KEY-UP key-held? if
		pitch f@ dt f@ 0.8e f* f+ pitch f!
	then
	KEY-DOWN key-held? if
		pitch f@ dt f@ 0.8e f* f- pitch f!
	then
	joystick-steer
	pitch f@ -0.2e fmax 1.0e fmin pitch f!

	cam @
	yaw f@ fcos pitch f@ fcos f* 460.0e f*
	pitch f@ fsin 460.0e f*
	yaw f@ fsin pitch f@ fcos f* 460.0e f*
	camera-position!
	cam @ 0.0e 0.0e 0.0e look-at
;

: draw-ground ( -- )
	60 110 70 rgb vertex-color
	-300.0e -120.0e 300.0e vertex
	300.0e -120.0e 300.0e vertex
	300.0e -120.0e -300.0e vertex
	triangle
	-300.0e -120.0e 300.0e vertex
	300.0e -120.0e -300.0e vertex
	-300.0e -120.0e -300.0e vertex
	triangle
;

: draw-cube ( -- )
	\ One base colour; lighting shades the faces.
	210 170 120 rgb vertex-color
	-100.0e -100.0e 100.0e vertex
	100.0e -100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	triangle
	-100.0e -100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	-100.0e 100.0e 100.0e vertex
	triangle

	-100.0e -100.0e -100.0e vertex
	-100.0e 100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	triangle
	-100.0e -100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	100.0e -100.0e -100.0e vertex
	triangle

	100.0e -100.0e -100.0e vertex
	100.0e 100.0e 100.0e vertex
	100.0e -100.0e 100.0e vertex
	triangle
	100.0e -100.0e -100.0e vertex
	100.0e 100.0e -100.0e vertex
	100.0e 100.0e 100.0e vertex
	triangle

	-100.0e -100.0e 100.0e vertex
	-100.0e 100.0e -100.0e vertex
	-100.0e -100.0e -100.0e vertex
	triangle
	-100.0e -100.0e 100.0e vertex
	-100.0e 100.0e 100.0e vertex
	-100.0e 100.0e -100.0e vertex
	triangle

	-100.0e 100.0e 100.0e vertex
	100.0e 100.0e 100.0e vertex
	100.0e 100.0e -100.0e vertex
	triangle
	-100.0e 100.0e 100.0e vertex
	100.0e 100.0e -100.0e vertex
	-100.0e 100.0e -100.0e vertex
	triangle

	-100.0e -100.0e -100.0e vertex
	100.0e -100.0e -100.0e vertex
	100.0e -100.0e 100.0e vertex
	triangle
	-100.0e -100.0e -100.0e vertex
	100.0e -100.0e 100.0e vertex
	-100.0e -100.0e 100.0e vertex
	triangle
;

variable hud
160 48 raster-new hud !

: paint-hud ( -- )
	hud @ begin-raster
		15 25 40 rgb clear
		116 16 do
			15 8 do
				i j 80 220 120 rgb pixel!
			loop
		loop
		86 16 do
			27 20 do
				i j 240 190 60 rgb pixel!
			loop
		loop
		56 16 do
			39 32 do
				i j 230 80 70 rgb pixel!
			loop
		loop
	end-raster
;

paint-hud

: appiterate
	KEY-ESCAPE key-held? if SDL-APP-SUCCESS exit then
	delta dt f!
	update-joystick
	update-camera

	begin-frame
		20 30 40 rgb clear
		0.2e 0.9e -0.4e 0.8e 0.6e light!
		\ Flush ground as its own batch: painter sorting is
		\ per batch, and the huge ground triangles would
		\ otherwise sort unpredictably against cube faces.
		cam @ begin-camera
		begin-geometry
			draw-ground
		end-geometry
		begin-geometry
			draw-cube
		end-geometry
		end-camera
		hud @ 0 0 160 48 16 16 no-flip blit
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	hud @ destroy
	cam @ destroy
	joy @ ?dup if joystick-close then
;
