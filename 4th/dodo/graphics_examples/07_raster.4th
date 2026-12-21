\ A small off-screen raster sprite blitted in 2-D.

\ Pixel space: integer coordinates, origin top-left,
\ x to the right, y down.
\
\ RASTER-NEW makes an off-screen pixel buffer.
\ BEGIN-RASTER/END-RASTER make it the current target
\ for PIXEL!/CLEAR and restore the previous target.
\ The sprite is created and painted once, outside
\ APPITERATE, and freed in APPQUIT.
\
\ BLIT ( src sx sy sw sh dx dy flags -- ) copies a
\ rectangle from a raster into the current target.
\ Pixels equal to TRANSPARENT are skipped. NO-FLIP
\ copies unchanged; FLIP-H and FLIP-V mirror it.

variable sprite
32 32 raster-new sprite !

: paint-sprite ( -- )
	\ An F-shaped sprite on a transparent background.
	sprite @ begin-raster
		transparent clear
		\ Vertical bar: x 6..9, y 4..27.
		10 6 do
			28 4 do
				i j 230 180 50 rgb pixel!
			loop
		loop
		\ Top bar: x 6..25, y 4..9.
		26 6 do
			10 4 do
				i j 230 80 70 rgb pixel!
			loop
		loop
		\ Middle bar: x 6..19, y 14..19.
		20 6 do
			20 14 do
				i j 70 160 230 rgb pixel!
			loop
		loop
	end-raster
;

paint-sprite

fvariable sprite-x
0.0e sprite-x f!

: appiterate
	\ Move 160 pixels per second and wrap after the edge.
	sprite-x f@ delta 160.0e f* f+ sprite-x f!
	sprite-x f@ 640.0e f> if
		-32.0e sprite-x f!
	then

	begin-frame
		20 30 40 rgb clear

		\ Moving sprite.
		sprite @ 0 0 32 32
		sprite-x f@ f>s 200 no-flip blit

		\ Mirrored copies.
		sprite @ 0 0 32 32
		100 60 no-flip blit
		sprite @ 0 0 32 32
		506 60 flip-h blit
		sprite @ 0 0 32 32
		100 340 flip-v blit
		sprite @ 0 0 32 32
		506 340 flip-h flip-v or blit
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	sprite @ destroy
;
