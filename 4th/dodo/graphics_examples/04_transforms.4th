\ Two shapes orbiting a common centre; the triangle
\ also spins on its own axis.

\ BEGIN-TRANSFORM saves the current transform on a
\ stack; END-TRANSFORM restores the saved transform.
\ Blocks nest and must be matched explicitly.
\
\ Transform blocks wrap drawing words. draw-square and
\ draw-triangle only submit vertices around (0, 0); the
\ transforms place and turn them.
\
\ Within a block, transform calls compose on the right:
\ the last one called is applied to vertices first. The
\ outer block is the parent shared by both shapes; each
\ inner block is a child that adds its own placement.

\ orbit: shared angle. spin: triangle's own angle.
\ dt: seconds since the previous frame.
\ Angles are in radians.
fvariable orbit
fvariable spin
fvariable dt
0.0e orbit f!
0.0e spin f!
0.0e dt f!

: draw-square ( -- )
	\ A 100x100 square centred on (0, 0), made of two
	\ triangles.
	240 180 50 rgb vertex-color
	-50.0e -50.0e 0.0e vertex
	50.0e -50.0e 0.0e vertex
	50.0e 50.0e 0.0e vertex
	triangle
	-50.0e -50.0e 0.0e vertex
	50.0e 50.0e 0.0e vertex
	-50.0e 50.0e 0.0e vertex
	triangle
;

: draw-triangle ( -- )
	\ A triangle centred on (0, 0).
	0 255 0 rgb vertex-color
	-60.0e -60.0e 0.0e vertex
	60.0e -60.0e 0.0e vertex
	0.0e 60.0e 0.0e vertex
	triangle
;

: appiterate
	\ Sample DELTA once per frame.
	delta dt f!

	\ 0.8 rad/s for the orbit, 2.0 rad/s for the spin.
	orbit f@ dt f@ 0.8e f* f+ orbit f!
	spin f@ dt f@ 2.0e f* f+ spin f!

	begin-frame
		20 30 40 rgb clear
		begin-geometry
			\ Outer transform: rotate the scene around
			\ the screen centre.
			begin-transform
				orbit f@ 0.0e 0.0e 1.0e rotate

				\ Square: inherits the orbit rotation,
				\ then moves 150 px alongside the orbit.
				\ end-transform restores the outer state.
				begin-transform
					150.0e 0.0e 0.0e translate
					draw-square
				end-transform

				\ Triangle: translate then rotate. The
				\ rotation runs first on the vertices
				\ (spinning about the origin), then the
				\ translation, then the outer orbit.
				begin-transform
					-150.0e 0.0e 0.0e translate
					spin f@ 0.0e 0.0e 1.0e rotate
					draw-triangle
				end-transform
			end-transform
		end-geometry
	end-frame

	SDL-APP-CONTINUE
;
