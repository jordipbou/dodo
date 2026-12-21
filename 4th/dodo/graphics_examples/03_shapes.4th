\ Two overlapping shapes in one geometry block.

\ Both shapes are collected in one BEGIN-GEOMETRY
\ block and drawn as one batch. Z decides what is
\ closer: the triangle (z = 0.5) covers the square
\ (z = 0) even though the triangle is drawn first.

: draw-triangle ( -- )
	\ Set the colour for the vertices that follow.
	0 255 0 rgb vertex-color
	\ Three corners around (0, 0), at z = 0.5.
	-100.0e -100.0e 0.5e vertex
	100.0e -100.0e 0.5e vertex
	0.0e 100.0e 0.5e vertex
	triangle
;

: draw-square ( -- )
	\ An orange square centred at (60, 0), at z = 0.
	\ It is made of two triangles.
	240 180 50 rgb vertex-color
	-20.0e -80.0e 0.0e vertex
	140.0e -80.0e 0.0e vertex
	140.0e 80.0e 0.0e vertex
	triangle
	-20.0e -80.0e 0.0e vertex
	140.0e 80.0e 0.0e vertex
	-20.0e 80.0e 0.0e vertex
	triangle
;

: appiterate
	begin-frame
		20 30 40 rgb clear
		begin-geometry
			draw-triangle
			draw-square
		end-geometry
	end-frame

	SDL-APP-CONTINUE
;
