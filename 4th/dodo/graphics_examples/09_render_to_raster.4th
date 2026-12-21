\ Render geometry into a Raster, then blit it.

\ Geometry can target a Raster just like the display.
\ BEGIN-RASTER/END-RASTER select it as current target;
\ BEGIN-GEOMETRY/END-GEOMETRY render into it. This uses
\ the render-to-raster capability; it needs the display
\ renderer. The finished raster is then blitted like
\ any other image.

variable raster
320 240 raster-new raster !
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
		\ draw to a raster
		raster @ begin-raster
			40 50 70 rgb clear
			begin-geometry
				cam @ begin-camera
				begin-transform
					angle f@ 0.0e 1.0e 0.0e rotate
					draw-cube
				end-transform
				end-camera
			end-geometry
		end-raster
		\ copy raster to frame
		raster @ 0 0 320 240
		160 120 no-flip blit
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	raster @ destroy
	cam @ destroy
;
