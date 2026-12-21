\ Visualize the first connected joystick.

\ Joysticks are handles obtained with JOYSTICK-OPEN
\ from a live index. Each frame tries to keep one open:
\ it closes a disconnected handle and opens the first
\ live device again. Axes are bars (-1..1), buttons are
\ squares, and the first hat is four direction lights.

fvariable rx fvariable ry fvariable rw fvariable rh

: draw-rect ( F: x y w h -- ) ( color -- )
	vertex-color
	rh f! rw f! ry f! rx f!
	rx f@ ry f@ 0.0e vertex
	rx f@ rw f@ f+ ry f@ 0.0e vertex
	rx f@ rw f@ f+ ry f@ rh f@ f+ 0.0e vertex
	triangle
	rx f@ ry f@ 0.0e vertex
	rx f@ rw f@ f+ ry f@ rh f@ f+ 0.0e vertex
	rx f@ ry f@ rh f@ f+ 0.0e vertex
	triangle
;

: hat-color ( joy bit -- color )
	{: j bit :}
	j 0 joystick-hat@ bit and 0<> if
		255 220 80 rgb
	else
		70 80 90 rgb
	then
;

: draw-axes ( joy -- )
	{: j :}
	j joystick-connected? 0= if exit then
	j joystick-axis-count 4 min 0 ?do
		80 200 255 rgb
		-180.0e i 100 * s>f f+ -120.0e 60.0e
		j i joystick-axis 1.0e f+ 120.0e f*
		draw-rect
	loop
;

: draw-buttons ( joy -- )
	{: j :}
	j joystick-connected? 0= if exit then
	j joystick-button-count 8 min 0 ?do
		j i joystick-button? if
			255 220 80 rgb
		else
			70 80 90 rgb
		then
		-230.0e i 60 * s>f f+ 150.0e 36.0e 36.0e
		draw-rect
	loop
;

: draw-hat ( joy -- )
	{: j :}
	j joystick-connected? 0= if exit then
	j joystick-hat-count 0= if exit then
	j HAT-UP hat-color
	-262.0e 20.0e 24.0e 24.0e draw-rect
	j HAT-DOWN hat-color
	-262.0e -44.0e 24.0e 24.0e draw-rect
	j HAT-LEFT hat-color
	-290.0e -12.0e 24.0e 24.0e draw-rect
	j HAT-RIGHT hat-color
	-234.0e -12.0e 24.0e 24.0e draw-rect
;

: draw-joystick ( joy -- )
	{: j :}
	j draw-axes
	j draw-buttons
	j draw-hat
;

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

: appiterate
	update-joystick

	begin-frame
		20 30 40 rgb clear
		joy @ ?dup if
			begin-geometry
				draw-joystick
			end-geometry
		then
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	joy @ ?dup if joystick-close then
;
