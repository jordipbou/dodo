\ DODO graphics smoke test: colours, rasters, blits, geometry, cameras,
\ viewports, transforms, clipping, depth and lighting.

\ Raster geometry uses the display renderer's target texture capability.
64 48 display-size!

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-GRAPHICS-"
	failed @ 0= if ." OK" else ." FAILED" then cr
;

fvariable fx fvariable fy fvariable fz
: fapprox ( F: a b -- flag ) f- fabs 0.0001e f< ;
: check-f ( F: a b -- ) fapprox check ;
: take3 ( F: x y z -- ) fz f! fy f! fx f! ;

variable er variable eg variable eb
variable ar variable ag variable ab
: expect-rgb ( r g b -- ) eb ! eg ! er ! ;
: rgb->vars ( color -- ) color>rgb ab ! ag ! ar ! ;
: check-px ( x y r g b -- )
	expect-rgb pixel@ rgb->vars
	ar @ er @ = check
	ag @ eg @ = check
	ab @ eb @ = check
;

variable bg-c
10 20 30 rgb bg-c !
: fill-bg ( -- ) bg-c @ clear ;

\ -- Colours ---------------------------------------------

variable c1
255 0 128 rgb c1 !
: test-colors ( -- )
	c1 @ rgb->vars
	ar @ 255 = check
	ag @ 0 = check
	ab @ 128 = check
	c1 @ transparent = 0= check
	300 -5 999 rgb rgb->vars
	ar @ 255 = check
	ag @ 0 = check
	ab @ 255 = check
	0 0 0 rgb transparent = 0= check
;
test-colors

\ -- Rasters and pixels ----------------------------------

variable r
16 16 raster-new r !
r @ check

: test-raster-basic ( -- )
	fill-bg
	15 15 10 20 30 check-px
	0 0 200 100 50 rgb pixel!
	0 0 200 100 50 check-px
	15 15 10 20 30 check-px
	-1 0 pixel@ transparent = check
	100 100 pixel@ transparent = check
	5 5 transparent pixel!
	5 5 pixel@ transparent = check
	2 3 250 250 250 rgb pixel!
	2 3 250 250 250 check-px
;
r @ begin-raster
	test-raster-basic
end-raster

: test-raster-clear ( -- )
	250 250 250 rgb clear
	0 0 250 250 250 check-px
	transparent clear
	0 0 pixel@ transparent = check
;
r @ begin-raster
	test-raster-clear
end-raster

\ -- Blit --------------------------------------------------

variable src variable dst
2 2 raster-new src !
3 3 raster-new dst !

: fill-src ( -- )
	0 0 255 0 0 rgb pixel!
	1 0 0 255 0 rgb pixel!
	0 1 0 0 255 rgb pixel!
	1 1 transparent pixel!
;
src @ begin-raster
	fill-src
end-raster

: test-blit ( -- )
	fill-bg
	src @ 0 0 2 2 1 1 0 blit
	1 1 255 0 0 check-px
	2 1 0 255 0 check-px
	1 2 0 0 255 check-px
	2 2 10 20 30 check-px
	0 0 10 20 30 check-px
;
dst @ begin-raster
	test-blit
end-raster

: test-blit-flip ( -- )
	fill-bg
	src @ 0 0 2 2 1 1 flip-h blit
	1 1 0 255 0 check-px
	2 1 255 0 0 check-px
	1 2 10 20 30 check-px
;
dst @ begin-raster
	test-blit-flip
end-raster

: test-blit-flipv ( -- )
	fill-bg
	src @ 0 0 2 2 1 1 flip-v blit
	1 1 0 0 255 check-px
	2 1 10 20 30 check-px
	1 2 255 0 0 check-px
;
dst @ begin-raster
	test-blit-flipv
end-raster

\ -- Geometry into a raster -------------------------------

variable g
64 64 raster-new g !
g @ check

\ Entering a viewport clears depth inside it. The default viewport is the
\ whole target, so this gives each geometry test a fresh depth buffer.
variable fullvp
0 0 64 64 0 viewport-new fullvp !
: clear-colour ( -- ) fill-bg ;
: prep-scene ( -- )
	fullvp @ begin-viewport
	clear-colour
	end-viewport
;

: tri-body ( color -- )
	vertex-color
	-10.0e -10.0e 0.0e vertex
	10.0e -10.0e 0.0e vertex
	10.0e 10.0e 0.0e vertex
	triangle
;

: draw-tri ( -- )
	begin-geometry
	250 40 40 rgb tri-body
	end-geometry
;

: test-tri ( -- )
	prep-scene
	draw-tri
	36 36 250 40 40 check-px
	20 20 10 20 30 check-px
	32 20 10 20 30 check-px
;
g @ begin-raster
	test-tri
end-raster

: draw-backface ( -- )
	begin-geometry
	250 40 40 rgb vertex-color
	-10.0e -10.0e 0.0e vertex
	10.0e 10.0e 0.0e vertex
	10.0e -10.0e 0.0e vertex
	triangle
	end-geometry
;

: test-backface ( -- )
	prep-scene
	draw-backface
	36 36 10 20 30 check-px
;
g @ begin-raster
	test-backface
end-raster

: draw-far-first ( -- )
	begin-geometry
	200 0 0 rgb vertex-color
	-10.0e -10.0e -5.0e vertex
	10.0e -10.0e -5.0e vertex
	10.0e 10.0e -5.0e vertex
	triangle
	0 200 0 rgb vertex-color
	-10.0e -10.0e 0.0e vertex
	10.0e -10.0e 0.0e vertex
	10.0e 10.0e 0.0e vertex
	triangle
	end-geometry
;

: draw-near-first ( -- )
	begin-geometry
	0 200 0 rgb vertex-color
	-10.0e -10.0e 0.0e vertex
	10.0e -10.0e 0.0e vertex
	10.0e 10.0e 0.0e vertex
	triangle
	200 0 0 rgb vertex-color
	-10.0e -10.0e -5.0e vertex
	10.0e -10.0e -5.0e vertex
	10.0e 10.0e -5.0e vertex
	triangle
	end-geometry
;

: test-depth-1 ( -- )
	prep-scene draw-far-first
	36 36 0 200 0 check-px
;
: test-depth-2 ( -- )
	prep-scene draw-near-first
	36 36 0 200 0 check-px
;
g @ begin-raster
	test-depth-1
end-raster
g @ begin-raster
	test-depth-2
end-raster

: draw-clipped-near ( -- )
	begin-geometry
	0 255 255 rgb vertex-color
	-10.0e -10.0e -1.0e vertex
	10.0e -10.0e -1.0e vertex
	0.0e 10.0e 1.5e vertex
	triangle
	end-geometry
;

: draw-clipped-far ( -- )
	begin-geometry
	0 255 255 rgb vertex-color
	-10.0e -10.0e -1000.0e vertex
	10.0e -10.0e -1000.0e vertex
	10.0e 10.0e -1000.0e vertex
	triangle
	end-geometry
;

: test-clip-near ( -- )
	prep-scene draw-clipped-near
	32 32 0 255 255 check-px
;
: test-clip-far ( -- )
	prep-scene draw-clipped-far
	36 36 10 20 30 check-px
;
g @ begin-raster
	test-clip-near
end-raster
g @ begin-raster
	test-clip-far
end-raster

: draw-lit ( -- )
	begin-geometry
	250 100 50 rgb tri-body
	end-geometry
;

: test-light ( -- )
	prep-scene
	0.0e 1.0e 0.0e 0.0e 1.0e light!
	draw-lit
	36 36 250 100 50 check-px
	prep-scene
	0.0e 1.0e 0.0e 0.0e -1.0e light!
	draw-lit
	36 36 0 0 0 check-px
	prep-scene
	0.5e 0.0e 0.0e 1.0e 0.0e light!
	draw-lit
	36 36 125 50 25 check-px
	1.0e 0.0e 0.0e 1.0e 0.0e light!
;
g @ begin-raster
	test-light
end-raster

: draw-smooth ( -- )
	begin-geometry
	255 0 0 rgb vertex-color
	-10.0e -10.0e 0.0e vertex
	0 255 0 rgb vertex-color
	10.0e -10.0e 0.0e vertex
	0 0 255 rgb vertex-color
	10.0e 10.0e 0.0e vertex
	smooth-triangle
	end-geometry
;

: test-smooth ( -- )
	prep-scene
	draw-smooth
	24 40 pixel@ rgb->vars
	ar @ ag @ > check
	ar @ ab @ > check
;
g @ begin-raster
	test-smooth
end-raster

\ -- Transforms -------------------------------------------

: draw-shifted ( -- )
	begin-geometry
	12.0e 0.0e 0.0e translate
	250 40 40 rgb tri-body
	end-geometry
;

: test-translate-scope ( -- )
	prep-scene
	begin-transform draw-shifted end-transform
	40 36 250 40 40 check-px
	32 32 10 20 30 check-px
	\ The scope restored the identity transform.
	draw-tri
	36 36 250 40 40 check-px
;
g @ begin-raster
	test-translate-scope
end-raster

create xf 16 floats allot

: save-shift ( -- )
	12.0e 0.0e 0.0e translate
	xf transform-save
;
: draw-shifted-like ( -- )
	begin-geometry
	250 40 40 rgb tri-body
	end-geometry
;
: mul-shift ( -- )
	xf transform-mul
	draw-shifted-like
;
: test-transform-save ( -- )
	prep-scene
	begin-transform save-shift end-transform
	begin-transform mul-shift end-transform
	40 36 250 40 40 check-px
	32 32 10 20 30 check-px
;
g @ begin-raster
	test-transform-save
end-raster

\ -- Cameras ----------------------------------------------

variable cam
camera-new cam !
cam @ 0= 0= check

: test-camera-basis ( -- )
	cam @ camera-forward take3
	fx f@ 0.0e check-f
	fy f@ 0.0e check-f
	fz f@ -1.0e check-f
	cam @ camera-right take3
	fx f@ 1.0e check-f
	fy f@ 0.0e check-f
	fz f@ 0.0e check-f
	cam @ camera-up take3
	fx f@ 0.0e check-f
	fy f@ 1.0e check-f
	fz f@ 0.0e check-f
;
test-camera-basis

: draw-ortho-small ( -- )
	begin-geometry
	100 200 50 rgb tri-body
	end-geometry
;

: test-camera-config ( -- )
	cam @ 0.0e 0.0e 10.0e camera-position!
	cam @ 0.0e 0.0e 0.0e look-at
	cam @ camera-forward take3
	fx f@ 0.0e check-f
	fy f@ 0.0e check-f
	fz f@ -1.0e check-f
	cam @ 160.0e camera-ortho
	cam @ 0.1e 100.0e camera-clip
	prep-scene
	cam @ begin-camera
	draw-ortho-small
	end-camera
	\ 160 world units across 64 px: the triangle is about 8 px wide.
	33 33 100 200 50 check-px
	38 36 10 20 30 check-px
	\ end-camera restores the default camera (1 unit = 1 pixel).
	draw-ortho-small
	38 36 100 200 50 check-px
;
g @ begin-raster
	test-camera-config
end-raster

: draw-persp ( -- )
	begin-geometry
	120 180 220 rgb tri-body
	end-geometry
;

: test-camera-persp ( -- )
	cam @ 0.0e 0.0e 4.0e camera-position!
	cam @ 0.0e 0.0e 0.0e look-at
	cam @ 0.9e camera-perspective
	cam @ 0.1e 100.0e camera-clip
	prep-scene
	cam @ begin-camera
	draw-persp
	end-camera
	\ The triangle covers the origin at z=0, 4 units in front.
	34 34 120 180 220 check-px
;
g @ begin-raster
	test-camera-persp
end-raster

\ -- Viewports --------------------------------------------

variable vp
0 0 32 32 0 viewport-new vp !
vp @ 0= 0= check

: draw-big ( -- )
	begin-geometry
	200 100 250 rgb vertex-color
	-100.0e -100.0e 0.0e vertex
	100.0e -100.0e 0.0e vertex
	100.0e 100.0e 0.0e vertex
	triangle
	end-geometry
;

: test-viewport ( -- )
	prep-scene
	vp @ begin-viewport
	draw-big
	end-viewport
	16 16 200 100 250 check-px
	40 40 10 20 30 check-px
;
g @ begin-raster
	test-viewport
end-raster

fullvp @ destroy
vp @ destroy
cam @ destroy
g @ destroy
r @ destroy
src @ destroy
dst @ destroy

finish
