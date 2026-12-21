\ Reuse one saved transform for several copies.

\ TRANSFORM-SAVE ( addr -- ) copies the current model
\ matrix (16 floats, column-major) into addr.
\ TRANSFORM-MUL ( addr -- ) multiplies that saved
\ matrix into the current model transform on the right.
\
\ A saved transform is a value read when used. Here
\ a local rotation + scale is saved once and reused for
\ every copy: translate each copy into place, multiply
\ in the saved local transform, then draw.

create local-xf 16 floats allot

: save-local ( -- )
	begin-transform
		\ Each call multiplies on the right:
		\ model = model * op.
		1.5e 1.5e 1.0e scale
		0.5e 0.0e 0.0e 1.0e rotate
		\ Saved transform = S * R: vertices are
		\ rotated first, then scaled.
		local-xf transform-save
	end-transform
;

save-local

: draw-triangle ( -- )
	0 255 0 rgb vertex-color
	-30.0e -20.0e 0.0e vertex
	30.0e -20.0e 0.0e vertex
	0.0e 30.0e 0.0e vertex
	triangle
;

: appiterate
	begin-frame
		20 30 40 rgb clear
		begin-geometry
			\ draw 5 copies of the triangle
			\ each one traslated by 120 units
			\ from the previous one
			5 0 do
				begin-transform
					\ Current model starts as T.
					-240 i 120 * + s>f 0.0e 0.0e translate
					\ TRANSFORM-MUL: 
					\ current = current * saved = T * S * R.
					\ Vertices: rotate, scale, then translate
					local-xf transform-mul
					draw-triangle
				end-transform
			loop
		end-geometry
	end-frame

	SDL-APP-CONTINUE
;
