\ DODO graphics API in shared ANS Forth.
\ The native contract is the SDL3 word set directly (SDL-...); this shared
\ Forth library owns the DODO API, state, maths, clipping/culling/lighting,
\ projection and triangle batching. Raster pixel loops are avoided in favour
\ of SDL3 calls; no DODO-specific native layer exists.

require locals.4th

\ -- Colours ---------------------------------------------

-1 constant TRANSPARENT
0 constant NO-FLIP
1 constant FLIP-H
2 constant FLIP-V
255 24 lshift constant OPAQUE-WORD

: CLAMP8 ( n -- 0..255 )
	dup 0< if drop 0 else dup 255 > if drop 255 then then
;

: RGB ( r g b -- color )
	{: r g b :}
	r CLAMP8 g CLAMP8 b CLAMP8
	swap 8 lshift or swap 16 lshift or
;

: COLOR>RGB ( color -- r g b )
	dup 16 rshift 255 and
	swap dup 8 rshift 255 and swap 255 and
;

: PACK-COLOR ( color -- word )
	dup -1 = if drop 0 else OPAQUE-WORD or then
;

: UNPACK-COLOR ( word -- color )
	dup 0= if drop -1 else 16777215 and then
;

\ -- Data structures -------------------------------------

BEGIN-STRUCTURE raster
	FIELD: r-kind
	FIELD: r-w
	FIELD: r-h
	FIELD: r-pix
END-STRUCTURE

BEGIN-STRUCTURE camera
	FIELD: c-kind
	FFIELD: c-px
	FFIELD: c-py
	FFIELD: c-pz
	FFIELD: c-rx
	FFIELD: c-ry
	FFIELD: c-rz
	FFIELD: c-ux
	FFIELD: c-uy
	FFIELD: c-uz
	FFIELD: c-fx
	FFIELD: c-fy
	FFIELD: c-fz
	FIELD: c-persp
	FFIELD: c-visible
	FFIELD: c-fovy
	FFIELD: c-near
	FFIELD: c-far
END-STRUCTURE

BEGIN-STRUCTURE viewport
	FIELD: v-kind
	FIELD: v-x
	FIELD: v-y
	FIELD: v-w
	FIELD: v-h
	FIELD: v-camera
END-STRUCTURE

BEGIN-STRUCTURE vertex
	FFIELD: vt-x
	FFIELD: vt-y
	FFIELD: vt-z
	FFIELD: vt-nx
	FFIELD: vt-ny
	FFIELD: vt-nz
	FIELD: vt-color
END-STRUCTURE

BEGIN-STRUCTURE pvert
	FFIELD: p-x
	FFIELD: p-y
	FFIELD: p-z
	FFIELD: p-r
	FFIELD: p-g
	FFIELD: p-b
END-STRUCTURE

BEGIN-STRUCTURE svert
	FFIELD: s-sx
	FFIELD: s-sy
	FFIELD: s-z
	FFIELD: s-r
	FFIELD: s-g
	FFIELD: s-b
END-STRUCTURE

3 svert * constant gtri-verts
gtri-verts constant gtri-zoff
gtri-verts 1 floats + constant gtri-size
create gtri-tmp gtri-size allot

BEGIN-STRUCTURE light
	FFIELD: li-ambient
	FFIELD: li-diffuse
	FFIELD: li-dirx
	FFIELD: li-diry
	FFIELD: li-dirz
END-STRUCTURE

BEGIN-STRUCTURE scope
	FIELD: sc-kind
	FIELD: sc-raster
	FIELD: sc-vp-def
	FIELD: sc-vp-x
	FIELD: sc-vp-y
	FIELD: sc-vp-w
	FIELD: sc-vp-h
	FIELD: sc-camera
	FALIGNED 16 FLOATS +FIELD sc-model
	FALIGNED light +FIELD sc-light
	FIELD: sc-scope-kind
END-STRUCTURE

\ -- State -----------------------------------------------

variable display-open?  0 display-open? !
variable display-window 0 display-window !
variable display-renderer 0 display-renderer !
variable display-w
variable display-h
variable frame?        0 frame? !

variable batch-kind 0 batch-kind !
variable batch-pix 0 batch-pix !
variable batch-w 0 batch-w !
variable batch-h 0 batch-h !
variable batch-clip-x 0 batch-clip-x !
variable batch-clip-y 0 batch-clip-y !
variable batch-clip-w 0 batch-clip-w !
variable batch-clip-h 0 batch-clip-h !
variable tris 0 tris !
variable tris-cap 0 tris-cap !
variable tris-new 0 tris-new !
variable tri-count 0 tri-count !
variable verts-buf 0 verts-buf !
variable verts-cap 0 verts-cap !
variable batch-verts 0 batch-verts !
variable batch-nverts 0 batch-nverts !
variable batch-tex 0 batch-tex !
variable batch-surface 0 batch-surface !
variable blit-src-surf 0 blit-src-surf !
variable blit-tmp-surf 0 blit-tmp-surf !
variable blit-dst-surf 0 blit-dst-surf !
variable blit-tex 0 blit-tex !
variable sort-i variable sort-j variable sort-k
create rect-src SDL-Rect allot
create rect-dst SDL-Rect allot
create frect-dst SDL-FRect allot
create clip-rect SDL-Rect allot

variable target-kind   0 target-kind !
variable target-raster 0 target-raster !

variable vp-default? 1 vp-default? !
variable vp-x 0 vp-x !
variable vp-y 0 vp-y !
variable vp-w 0 vp-w !
variable vp-h 0 vp-h !
variable active-camera 0 active-camera !

variable tgt-w
variable tgt-h
variable tgt-pix

variable cur-vx
variable cur-vy
variable cur-vw
variable cur-vh

variable cl-x0
variable cl-y0
variable cl-x1
variable cl-y1

variable in-geometry? 0 in-geometry? !
variable pending-count 0 pending-count !
create pending 3 vertex * allot
fvariable cur-nx
fvariable cur-ny
fvariable cur-nz
variable cur-color

create model 16 floats allot
create mat-op 16 floats allot
create mat-scratch 16 floats allot
create mat-a 16 floats allot
create mat-b 16 floats allot
create mat-c 16 floats allot
create mat-out 16 floats allot
create mat-nm 9 floats allot

create cur-light light allot
create (default-camera) camera allot
create current-cam camera allot

create poly-a pvert 8 * allot
create poly-b pvert 8 * allot
create scr-verts svert 8 * allot
create tri-wp 9 floats allot
create tri-col 9 floats allot
create tri-nrm 3 floats allot
variable tri-smooth?

variable scope-depth 0 scope-depth !
create scope-pool scope 64 * allot

variable clip-keep? 0 clip-keep? !
fvariable clip-plane
variable clip-out 0 clip-out !
variable clip-pin 0 clip-pin !
variable clip-cin 0 clip-cin !

\ Scratch floats
fvariable t0 fvariable t1 fvariable t2 fvariable t3
fvariable t4 fvariable t5 fvariable t6 fvariable t7
fvariable t8 fvariable t9 fvariable t10 fvariable t11
fvariable t12 fvariable t13 fvariable t14 fvariable t15
fvariable vx fvariable vy fvariable vz
fvariable vn-len variable vn-a
fvariable lc-factor fvariable lc-r fvariable lc-g fvariable lc-b
fvariable ct
variable mm-c variable mm-r

3.14159265358979323846e fconstant PI

: VEC-NORMALIZE ( addr -- flag )
	vn-a !
	vn-a @ f@ fdup f*
	vn-a @ 1 floats + f@ fdup f* f+
	vn-a @ 2 floats + f@ fdup f* f+ fsqrt
	fdup 1.0e-12 f<
	if fdrop 0 exit then
	vn-len f!
	vn-a @ f@ vn-len f@ f/ vn-a @ f!
	vn-a @ 1 floats + f@ vn-len f@ f/ vn-a @ 1 floats + f!
	vn-a @ 2 floats + f@ vn-len f@ f/ vn-a @ 2 floats + f!
	-1
;

: VEC3-COPY ( src dst -- )
	{: s d :}
	s f@ d f!
	s 1 floats + f@ d 1 floats + f!
	s 2 floats + f@ d 2 floats + f!
;

: VEC3-NEGATE ( addr -- )
	{: a :}
	a f@ fnegate a f!
	a 1 floats + f@ fnegate a 1 floats + f!
	a 2 floats + f@ fnegate a 2 floats + f!
;

: MAT-ZERO ( addr -- )
	{: a :}
	16 0 do 0.0e a i floats + f! loop
;

: MAT-IDENTITY ( addr -- )
	{: a :}
	a MAT-ZERO
	1.0e a f!
	1.0e a 5 floats + f!
	1.0e a 10 floats + f!
	1.0e a 15 floats + f!
;

: MAT-MUL ( a b out -- )
	{: a b out :}
	4 0 do
		i mm-c !
		4 0 do
			i mm-r !
			0.0e
			4 0 do
				a i 4 * mm-r @ + floats + f@
				b mm-c @ 4 * i + floats + f@
				f* f+
			loop
			mat-scratch mm-c @ 4 * mm-r @ + floats + f!
		loop
	loop
	mat-scratch out 16 floats move
;

: MAT-TRANSFORM-POINT ( m src dst -- )
	{: m s d :}
	m f@ s f@ f*
	m 4 floats + f@ s 1 floats + f@ f* f+
	m 8 floats + f@ s 2 floats + f@ f* f+
	m 12 floats + f@ f+ t0 f!
	m 1 floats + f@ s f@ f*
	m 5 floats + f@ s 1 floats + f@ f* f+
	m 9 floats + f@ s 2 floats + f@ f* f+
	m 13 floats + f@ f+ t1 f!
	m 2 floats + f@ s f@ f*
	m 6 floats + f@ s 1 floats + f@ f* f+
	m 10 floats + f@ s 2 floats + f@ f* f+
	m 14 floats + f@ f+ t2 f!
	t0 f@ d f!
	t1 f@ d 1 floats + f!
	t2 f@ d 2 floats + f!
;

: NORMAL-MATRIX ( m -- )
	\ inverse transpose of the upper 3x3, row-major, in mat-nm
	{: m :}
	m f@ t0 f!            \ a00
	m 4 floats + f@ t1 f! \ a01
	m 8 floats + f@ t2 f! \ a02
	m 1 floats + f@ t3 f! \ a10
	m 5 floats + f@ t4 f! \ a11
	m 9 floats + f@ t5 f! \ a12
	m 2 floats + f@ t6 f! \ a20
	m 6 floats + f@ t7 f! \ a21
	m 10 floats + f@ t8 f! \ a22
	\ c00 = a11*a22 - a12*a21
	t4 f@ t8 f@ f* t5 f@ t7 f@ f* f- mat-nm f!
	\ c01 = -(a10*a22 - a12*a20)
	t3 f@ t8 f@ f* t5 f@ t6 f@ f* f- fnegate mat-nm 1 floats + f!
	\ c02 = a10*a21 - a11*a20
	t3 f@ t7 f@ f* t4 f@ t6 f@ f* f- mat-nm 2 floats + f!
	\ c10 = -(a01*a22 - a02*a21)
	t1 f@ t8 f@ f* t2 f@ t7 f@ f* f- fnegate mat-nm 3 floats + f!
	\ c11 = a00*a22 - a02*a20
	t0 f@ t8 f@ f* t2 f@ t6 f@ f* f- mat-nm 4 floats + f!
	\ c12 = -(a00*a21 - a01*a20)
	t0 f@ t7 f@ f* t1 f@ t6 f@ f* f- fnegate mat-nm 5 floats + f!
	\ c20 = a01*a12 - a02*a11
	t1 f@ t5 f@ f* t2 f@ t4 f@ f* f- mat-nm 6 floats + f!
	\ c21 = -(a00*a12 - a02*a10)
	t0 f@ t5 f@ f* t2 f@ t3 f@ f* f- fnegate mat-nm 7 floats + f!
	\ c22 = a00*a11 - a01*a10
	t0 f@ t4 f@ f* t1 f@ t3 f@ f* f- mat-nm 8 floats + f!
	\ det = a00*c00 + a01*c01 + a02*c02
	m f@ mat-nm f@ f*
	m 4 floats + f@ mat-nm 1 floats + f@ f*
	f+ m 8 floats + f@ mat-nm 2 floats + f@ f* f+ t9 f!
	t9 f@ fabs 1.0e-12 f< if
		\ fall back to the upper 3x3
		m f@ mat-nm f!
		m 4 floats + f@ mat-nm 1 floats + f!
		m 8 floats + f@ mat-nm 2 floats + f!
		m 1 floats + f@ mat-nm 3 floats + f!
		m 5 floats + f@ mat-nm 4 floats + f!
		m 9 floats + f@ mat-nm 5 floats + f!
		m 2 floats + f@ mat-nm 6 floats + f!
		m 6 floats + f@ mat-nm 7 floats + f!
		m 10 floats + f@ mat-nm 8 floats + f!
	else
		9 0 do mat-nm i floats + f@ t9 f@ f/ mat-nm i floats + f! loop
	then
;

: TRANSFORM-NORMAL ( nm src dst -- )
	{: nm s d :}
	nm f@ s f@ f* nm 1 floats + f@ s 1 floats + f@ f* f+
	nm 2 floats + f@ s 2 floats + f@ f* f+ t0 f!
	nm 3 floats + f@ s f@ f* nm 4 floats + f@ s 1 floats + f@ f* f+
	nm 5 floats + f@ s 2 floats + f@ f* f+ t1 f!
	nm 6 floats + f@ s f@ f* nm 7 floats + f@ s 1 floats + f@ f* f+
	nm 8 floats + f@ s 2 floats + f@ f* f+ t2 f!
	t0 f@ d f!
	t1 f@ d 1 floats + f!
	t2 f@ d 2 floats + f!
;

\ -- Display, targets and frames -------------------------

: TRY-ALLOC ( n -- addr|0 )
	allocate if drop 0 then
;

: VALID-OBJ? ( handle kind -- flag )
	{: h k :}
	h 0<> if h @ k = else 0 then
;

: LOAD-TARGET ( -- )
	target-kind @ 0= if -256 throw then
	target-kind @ 1 = if
		display-open? @ 0= if -256 throw then
		display-w @ tgt-w !
		display-h @ tgt-h !
		0 tgt-pix !
	else
		target-kind @ 2 = if
			target-raster @ dup 1 VALID-OBJ? 0= if drop -256 throw then
			dup r-w @ tgt-w !
			dup r-h @ tgt-h !
			r-pix @ tgt-pix !
		else
			-256 throw
		then
	then
;

: GET-ACTIVE-CAMERA ( -- cam )
	active-camera @ ?dup if
		dup 2 VALID-OBJ? 0= if -256 throw then
	else
		(default-camera)
	then
;

: LOAD-ACTIVE-CAMERA ( -- )
	GET-ACTIVE-CAMERA current-cam camera move
;

: CAMERA-VALID? ( cam -- flag )
	2 VALID-OBJ?
;

: CAMERA-DEFAULT ( cam -- )
	{: cam :}
	2 cam c-kind !
	0.0e cam c-px f!
	0.0e cam c-py f!
	1.0e cam c-pz f!
	1.0e cam c-rx f!
	0.0e cam c-ry f!
	0.0e cam c-rz f!
	0.0e cam c-ux f!
	1.0e cam c-uy f!
	0.0e cam c-uz f!
	0.0e cam c-fx f!
	0.0e cam c-fy f!
	-1.0e cam c-fz f!
	0 cam c-persp !
	0.0e cam c-visible f!
	PI 3.0e f/ cam c-fovy f!
	0.1e cam c-near f!
	100.0e cam c-far f!
;

: RESET-LIGHT ( -- )
	1.0e cur-light li-ambient f!
	0.0e cur-light li-diffuse f!
	0.0e cur-light li-dirx f!
	1.0e cur-light li-diry f!
	0.0e cur-light li-dirz f!
;

: RESET-FRAME-STATE ( -- )
	1 vp-default? !
	0 vp-x !
	0 vp-y !
	0 vp-w !
	0 vp-h !
	0 active-camera !
	0 scope-depth !
	model MAT-IDENTITY
	RESET-LIGHT
	0 in-geometry? !
	0 pending-count !
	0.0e cur-nx f!
	0.0e cur-ny f!
	1.0e cur-nz f!
	16777215 cur-color !
;

\ -- Triangle batch ----------------------------------------

: GTRI-AT ( idx -- addr )
	gtri-size * tris @ +
;

: GTRI-Z@ ( idx -- ) ( F: -- z )
	GTRI-AT gtri-zoff + f@
;

: ENSURE-TRIS ( -- )
	tri-count @ 1+ tris-cap @ > if
		tris-cap @ 0= if 64 else tris-cap @ 2* then
		tris-new !
		tris @ 0<> if
			tris @ tris-new @ gtri-size * RESIZE THROW
		else
			tris-new @ gtri-size * ALLOCATE THROW
		then
		tris !
		tris-new @ tris-cap !
	then
;

: STORE-GTRI ( a b c rec -- )
	{: a b c rec :}
	a rec svert move
	b rec svert + svert move
	c rec 2 svert * + svert move
	a s-z f@ b s-z f@ f+ c s-z f@ f+ 3.0e f/
	rec gtri-zoff + f!
;

: BATCH-ADD-TRIANGLE ( a b c -- )
	ENSURE-TRIS
	tri-count @ GTRI-AT STORE-GTRI
	tri-count @ 1+ tri-count !
;

: GTRI-SWAP ( i j -- )
	{: i j :}
	i GTRI-AT gtri-tmp gtri-size move
	j GTRI-AT i GTRI-AT gtri-size move
	gtri-tmp j GTRI-AT gtri-size move
;

: BATCH-SORT ( -- )
	tri-count @ 1 < if exit then
	tri-count @ 1- 0 ?do
		i sort-i !
		sort-i @ sort-k !
		tri-count @ sort-i @ 1+ ?do
			sort-k @ GTRI-Z@ i GTRI-Z@ f<
			if i sort-k ! then
		loop
		sort-i @ sort-k @ <> if
			sort-i @ sort-k @ GTRI-SWAP
		then
	loop
;

: ENSURE-VERTS ( bytes -- addr )
	{: n :}
	n verts-cap @ > if
		verts-buf @ 0<> if
			verts-buf @ n RESIZE THROW
		else
			n ALLOCATE THROW
		then
		verts-buf !
		n verts-cap !
	then
	verts-buf @
;

: BUILD-SDL-VERTEX ( sv-addr vtx-addr -- )
	{: sv vt :}
	sv s-sx f@ vt SDL-Vertex.x SF!
	sv s-sy f@ vt SDL-Vertex.y SF!
	sv s-r f@ vt SDL-Vertex.r SF!
	sv s-g f@ vt SDL-Vertex.g SF!
	sv s-b f@ vt SDL-Vertex.b SF!
	1.0e vt SDL-Vertex.a SF!
	0.0e vt SDL-Vertex.u SF!
	0.0e vt SDL-Vertex.v SF!
;

: BUILD-ONE-GTRI ( base rec -- )
	{: base rec :}
	rec base BUILD-SDL-VERTEX
	rec svert + base SDL-Vertex + BUILD-SDL-VERTEX
	rec 2 svert * + base 2 SDL-Vertex * + BUILD-SDL-VERTEX
;

: BUILD-VERTS-INTO ( base -- )
	{: base :}
	tri-count @ 0 ?do
		base i 3 * SDL-Vertex * + i GTRI-AT BUILD-ONE-GTRI
	loop
;

: BUILD-VERTS ( -- addr nverts )
	tri-count @ 3 * SDL-Vertex * ENSURE-VERTS
	dup BUILD-VERTS-INTO
	tri-count @ 3 *
;

: SET-BATCH-CLIP ( -- )
	batch-clip-w @ 0 > if
		batch-clip-x @ clip-rect SDL-Rect.x INT!
		batch-clip-y @ clip-rect SDL-Rect.y INT!
		batch-clip-w @ clip-rect SDL-Rect.w INT!
		batch-clip-h @ clip-rect SDL-Rect.h INT!
		display-renderer @ clip-rect SDL-SetRenderClipRect throw
	else
		display-renderer @ 0 SDL-SetRenderClipRect throw
	then
;

: FLUSH-BATCH ( -- )
	batch-kind @ 0= if exit then
	tri-count @ 0 > if
		BATCH-SORT
		BUILD-VERTS batch-nverts ! batch-verts !
		batch-kind @ 1 = if
			display-renderer @ 0 SDL-SetRenderTarget throw
			display-renderer @ SDL-BLENDMODE-NONE SDL-SetRenderDrawBlendMode throw
			SET-BATCH-CLIP
			display-renderer @ 0 batch-verts @ batch-nverts @ 0 0
			SDL-RenderGeometry throw
			display-renderer @ 0 SDL-SetRenderClipRect throw
		else
			display-renderer @ SDL-PIXELFORMAT-ARGB8888 SDL-TEXTUREACCESS-TARGET
			batch-w @ batch-h @ SDL-CreateTexture
			?dup 0= if -256 throw then batch-tex !
			batch-tex @ 0 batch-pix @ batch-w @ 4 * SDL-UpdateTexture throw
			display-renderer @ batch-tex @ SDL-SetRenderTarget throw
			display-renderer @ SDL-BLENDMODE-NONE SDL-SetRenderDrawBlendMode throw
			SET-BATCH-CLIP
			display-renderer @ 0 batch-verts @ batch-nverts @ 0 0
			SDL-RenderGeometry throw
			display-renderer @ 0 SDL-SetRenderClipRect throw
			display-renderer @ 0 SDL-RenderReadPixels
			?dup 0= if -256 throw then batch-surface !
			batch-surface @ SDL-Surface.w INT@
			batch-surface @ SDL-Surface.h INT@
			batch-surface @ SDL-Surface.format INT@
			batch-surface @ SDL-Surface.pixels @
			batch-surface @ SDL-Surface.pitch INT@
			SDL-PIXELFORMAT-ARGB8888
			batch-pix @
			batch-w @ 4 *
			SDL-ConvertPixels throw
			batch-surface @ SDL-DestroySurface
			display-renderer @ 0 SDL-SetRenderTarget throw
			batch-tex @ SDL-DestroyTexture
		then
	then
	0 tri-count !
	0 batch-kind !
	0 batch-pix !
	0 batch-clip-w !
	0 batch-clip-h !
;

: SET-BATCH-TARGET ( kind pix w h vx vy vw vh -- )
	{: kind pix w h vx vy vw vh :}
	display-open? @ 0= if -256 throw then
	kind 1 <> kind 2 <> and if -256 throw then
	w 0 <= h 0 <= or if -256 throw then
	kind 2 = pix 0= and if -256 throw then
	batch-kind @ kind = batch-pix @ pix = and
	batch-w @ w = and batch-h @ h = and
	batch-clip-x @ vx = and batch-clip-y @ vy = and
	batch-clip-w @ vw = and batch-clip-h @ vh = and
	if
	else
		batch-kind @ 0<> if FLUSH-BATCH then
		kind batch-kind !
		pix batch-pix !
		w batch-w !
		h batch-h !
		vx batch-clip-x !
		vy batch-clip-y !
		vw batch-clip-w !
		vh batch-clip-h !
		0 tri-count !
	then
;

\ -- SDL3 display and frame lifecycle ---------------------

: APP-TITLE ( -- c-addr u )
	SDL-PROP-APP-METADATA-NAME-STRING SDL-GetAppMetadataProperty
	dup 0= if 2drop s" DODO" then
;

: DISPLAY-SIZE! ( w h -- )
	{: w h :}
	w 0 <= h 0 <= or if -256 throw then
	display-open? @ if
		display-renderer @ w h SDL-LOGICAL-PRESENTATION-LETTERBOX
		SDL-SetRenderLogicalPresentation throw
	else
		SDL-INIT-VIDEO SDL-Init throw
		APP-TITLE
		w h SDL-WINDOW-RESIZABLE SDL-CreateWindowAndRenderer throw
		display-renderer !
		display-window !
		display-renderer @ 1 SDL-SetRenderVSync drop
		display-renderer @ w h SDL-LOGICAL-PRESENTATION-LETTERBOX
		SDL-SetRenderLogicalPresentation throw
		-1 display-open? !
	then
	w display-w !
	h display-h !
;

: BEGIN-FRAME ( -- )
	frame? @ if -256 throw then
	display-open? @ 0= if 640 480 DISPLAY-SIZE! then
	-1 frame? !
	1 target-kind !
	0 target-raster !
	RESET-FRAME-STATE
;

: END-FRAME ( -- )
	frame? @ 0= if -256 throw then
	LOAD-TARGET
	FLUSH-BATCH
	display-renderer @ SDL-RenderPresent throw
	0 frame? !
	0 target-kind !
	0 target-raster !
	RESET-FRAME-STATE
;

: CLEAR ( color -- )
	{: color :}
	LOAD-TARGET
	target-kind @ 1 = if
		color -1 = if
		else
			FLUSH-BATCH
			display-renderer @ 0 SDL-SetRenderTarget throw
			display-renderer @ 0 SDL-SetRenderClipRect throw
			display-renderer @ SDL-BLENDMODE-NONE SDL-SetRenderDrawBlendMode throw
			display-renderer @ color COLOR>RGB 255 SDL-SetRenderDrawColor throw
			display-renderer @ SDL-RenderClear throw
		then
	else
		FLUSH-BATCH
		tgt-pix @ color PACK-COLOR tgt-w @ tgt-h @ * SDL-memset4 drop
	then
;

: PIXEL! ( x y color -- )
	{: x y color :}
	LOAD-TARGET
	target-kind @ 1 = if -256 throw then
	x 0< y 0< or x tgt-w @ >= or y tgt-h @ >= or
	if
	else
		color PACK-COLOR tgt-pix @ y tgt-w @ * x + 4 * + l!
	then
;

: PIXEL@ ( x y -- color )
	{: x y :}
	LOAD-TARGET
	target-kind @ 1 = if -256 throw then
	x 0< y 0< or x tgt-w @ >= or y tgt-h @ >= or
	if TRANSPARENT
	else tgt-pix @ y tgt-w @ * x + 4 * + l@ UNPACK-COLOR
	then
;

: SET-RECT ( x y w h rect -- )
	{: x y w h r :}
	x r SDL-Rect.x INT!
	y r SDL-Rect.y INT!
	w r SDL-Rect.w INT!
	h r SDL-Rect.h INT!
;

: MAKE-RASTER-SURFACE ( pix w h -- surface )
	{: pix w h :}
	w h SDL-PIXELFORMAT-ARGB8888 pix w 4 * SDL-CreateSurfaceFrom
	?dup 0= if -256 throw then
;

: FLIP-MODE ( flags -- sdlflip )
	{: f :}
	0
	f 1 and if SDL-FLIP-HORIZONTAL or then
	f 2 and if SDL-FLIP-VERTICAL or then
;

: MAKE-BLIT-SURFACE ( src sx sy sw sh flags -- surface )
	{: src sx sy sw sh flags :}
	src r-pix @ src r-w @ src r-h @ MAKE-RASTER-SURFACE blit-src-surf !
	blit-src-surf @ 1 0 SDL-SetSurfaceColorKey throw
	sw sh SDL-PIXELFORMAT-ARGB8888 SDL-CreateSurface
	?dup 0= if -256 throw then blit-tmp-surf !
	sx sy sw sh rect-src SET-RECT
	blit-src-surf @ rect-src blit-tmp-surf @ 0 SDL-BlendSurface throw
	blit-tmp-surf @ 1 0 SDL-SetSurfaceColorKey throw
	flags FLIP-MODE ?dup if
		blit-tmp-surf @ swap SDL-FlipSurface throw
	then
	blit-src-surf @ SDL-DestroySurface
	blit-tmp-surf @
;

variable cam-op

: BLIT ( src sx sy sw sh dx dy flags -- )
	{: src sx sy sw sh dx dy flags :}
	src 1 VALID-OBJ? 0= if -256 throw then
	LOAD-TARGET
	target-kind @ 2 = target-raster @ src = and
	flags 3 invert and 0<> or
	sw 0 <= or sh 0 <= or
	if
	else
		FLUSH-BATCH
		src sx sy sw sh flags MAKE-BLIT-SURFACE blit-tmp-surf !
		target-kind @ 1 = if
			display-renderer @ blit-tmp-surf @ SDL-CreateTextureFromSurface
			?dup 0= if -256 throw then blit-tex !
			blit-tex @ SDL-BLENDMODE-BLEND SDL-SetTextureBlendMode throw
			blit-tex @ SDL-SCALEMODE-NEAREST SDL-SetTextureScaleMode throw
			dx s>f frect-dst SDL-FRect.x SF!
			dy s>f frect-dst SDL-FRect.y SF!
			sw s>f frect-dst SDL-FRect.w SF!
			sh s>f frect-dst SDL-FRect.h SF!
			display-renderer @ 0 SDL-SetRenderTarget throw
			display-renderer @ 0 SDL-SetRenderClipRect throw
			display-renderer @ blit-tex @ 0 frect-dst SDL-RenderTexture throw
			blit-tex @ SDL-DestroyTexture
			blit-tmp-surf @ SDL-DestroySurface
		else
			tgt-pix @ tgt-w @ tgt-h @ MAKE-RASTER-SURFACE blit-dst-surf !
			dx dy sw sh rect-dst SET-RECT
			blit-tmp-surf @ 0 blit-dst-surf @ rect-dst SDL-BlendSurface throw
			blit-tmp-surf @ SDL-DestroySurface
			blit-dst-surf @ SDL-DestroySurface
		then
	then
;

\ -- Rasters and object lifetimes -------------------------

variable nr
variable np
variable rn-w
variable rn-h

: RASTER-NEW ( w h -- raster )
	rn-h ! rn-w !
	rn-w @ 0 <= rn-h @ 0 <= or if 0 exit then
	raster TRY-ALLOC ?dup 0= if 0 exit then nr !
	rn-w @ rn-h @ * 4 * TRY-ALLOC ?dup 0= if
		nr @ free drop 0 nr ! 0 exit
	then np !
	1 nr @ r-kind !
	rn-w @ nr @ r-w !
	rn-h @ nr @ r-h !
	np @ nr @ r-pix !
	np @ 0 rn-w @ rn-h @ * SDL-memset4 drop
	nr @
;

: DESTROY ( handle -- )
	{: h :}
	h 0<> if
		h @ 1 = if
			h r-pix @ ?dup if free drop then
			0 h !
			h free drop
		else
			h @ 2 = h @ 3 = or if
				0 h !
				h free drop
			then
		then
	then
;

: CAMERA-NEW ( -- camera )
	camera TRY-ALLOC ?dup 0= if 0 exit then
	dup CAMERA-DEFAULT
;

\ -- Views, scopes and state save/restore ------------------

1 constant SCOPE-RASTER
2 constant SCOPE-VIEWPORT
3 constant SCOPE-CAMERA
4 constant SCOPE-TRANSFORM

: PUSH-SCOPE ( kind -- )
	scope-depth @ 64 >= if -256 throw then
	scope-depth @ scope * scope-pool +
	swap
	{: slot kind :}
	kind slot sc-scope-kind !
	scope-depth @ 1+ scope-depth !
	target-kind @ slot sc-kind !
	target-raster @ slot sc-raster !
	vp-default? @ slot sc-vp-def !
	vp-x @ slot sc-vp-x !
	vp-y @ slot sc-vp-y !
	vp-w @ slot sc-vp-w !
	vp-h @ slot sc-vp-h !
	active-camera @ slot sc-camera !
	model slot sc-model 16 floats move
	cur-light slot sc-light light move
;

: POP-SCOPE ( kind -- )
	scope-depth @ 0= if -256 throw then
	scope-depth @ 1- scope * scope-pool + {: slot :}
	slot sc-scope-kind @ <> if -256 throw then
	slot sc-kind @ target-kind !
	slot sc-raster @ target-raster !
	slot sc-vp-def @ vp-default? !
	slot sc-vp-x @ vp-x !
	slot sc-vp-y @ vp-y !
	slot sc-vp-w @ vp-w !
	slot sc-vp-h @ vp-h !
	slot sc-camera @ active-camera !
	slot sc-model model 16 floats move
	slot sc-light cur-light light move
	scope-depth @ 1- scope-depth !
;

: COMPUTE-VIEWPORT ( -- flag )
	vp-default? @ if
		0 cur-vx ! 0 cur-vy !
		tgt-w @ cur-vw ! tgt-h @ cur-vh !
		-1
	else
		vp-x @ cl-x0 ! vp-y @ cl-y0 !
		vp-x @ vp-w @ + cl-x1 !
		vp-y @ vp-h @ + cl-y1 !
		cl-x0 @ 0 max cl-x0 !
		cl-y0 @ 0 max cl-y0 !
		cl-x1 @ tgt-w @ min cl-x1 !
		cl-y1 @ tgt-h @ min cl-y1 !
		cl-x1 @ cl-x0 @ <= cl-y1 @ cl-y0 @ <= or if 0 exit then
		cl-x0 @ cur-vx ! cl-y0 @ cur-vy !
		cl-x1 @ cl-x0 @ - cur-vw !
		cl-y1 @ cl-y0 @ - cur-vh !
		-1
	then
;

: BEGIN-RASTER ( raster -- )
	{: r :}
	r 1 VALID-OBJ? 0= if -256 throw then
	SCOPE-RASTER PUSH-SCOPE
	2 target-kind !
	r target-raster !
;

: END-RASTER ( -- )
	SCOPE-RASTER POP-SCOPE
;

: VIEWPORT-NEW ( x y w h camera -- viewport )
	{: x y w h cam :}
	cam 0<> if cam 2 VALID-OBJ? 0= if -256 throw then then
	viewport TRY-ALLOC ?dup 0= if 0 exit then
	3 over v-kind !
	x over v-x !
	y over v-y !
	w over v-w !
	h over v-h !
	cam over v-camera !
;

: BEGIN-VIEWPORT ( viewport -- )
	{: vp :}
	vp 3 VALID-OBJ? 0= if -256 throw then
	vp v-camera @ ?dup if 2 VALID-OBJ? 0= if -256 throw then then
	LOAD-TARGET
	SCOPE-VIEWPORT PUSH-SCOPE
	0 vp-default? !
	vp v-x @ vp-x !
	vp v-y @ vp-y !
	vp v-w @ vp-w !
	vp v-h @ vp-h !
	vp v-camera @ active-camera !
;

: END-VIEWPORT ( -- )
	SCOPE-VIEWPORT POP-SCOPE
;

: BEGIN-CAMERA ( camera -- )
	{: cam :}
	cam 2 VALID-OBJ? 0= if -256 throw then
	SCOPE-CAMERA PUSH-SCOPE
	cam active-camera !
;

: END-CAMERA ( -- )
	SCOPE-CAMERA POP-SCOPE
;

: BEGIN-TRANSFORM ( -- )
	SCOPE-TRANSFORM PUSH-SCOPE
;

: END-TRANSFORM ( -- )
	SCOPE-TRANSFORM POP-SCOPE
;

\ -- Camera words ----------------------------------------

: CAMERA-POSITION! ( cam -- ) ( F: x y z -- )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	t2 f! t1 f! t0 f!
	t0 f@ cam c-px f!
	t1 f@ cam c-py f!
	t2 f@ cam c-pz f!
;

: LOOK-AT ( cam -- ) ( F: tx ty tz -- )
	cam-op !
	cam-op @ CAMERA-VALID? 0= if -256 throw then
	t2 f! t1 f! t0 f!
	t0 f@ cam-op @ c-px f@ f- t3 f!
	t1 f@ cam-op @ c-py f@ f- t4 f!
	t2 f@ cam-op @ c-pz f@ f- t5 f!
	t3 f@ fdup f* t4 f@ fdup f* f+ t5 f@ fdup f* f+ fsqrt t6 f!
	t6 f@ 1.0e-12 f< if exit then
	t3 f@ t6 f@ f/ t3 f!
	t4 f@ t6 f@ f/ t4 f!
	t5 f@ t6 f@ f/ t5 f!
	t5 f@ fnegate t7 f!
	0.0e t8 f!
	t3 f@ t9 f!
	t7 f@ fdup f* t8 f@ fdup f* f+ t9 f@ fdup f* f+ fsqrt t6 f!
	t6 f@ 1.0e-12 f< if exit then
	t7 f@ t6 f@ f/ t7 f!
	t8 f@ t6 f@ f/ t8 f!
	t9 f@ t6 f@ f/ t9 f!
	t8 f@ t5 f@ f* t9 f@ t4 f@ f* f- t10 f!
	t9 f@ t3 f@ f* t7 f@ t5 f@ f* f- t11 f!
	t7 f@ t4 f@ f* t8 f@ t3 f@ f* f- t12 f!
	t3 f@ cam-op @ c-fx f! t4 f@ cam-op @ c-fy f! t5 f@ cam-op @ c-fz f!
	t7 f@ cam-op @ c-rx f! t8 f@ cam-op @ c-ry f! t9 f@ cam-op @ c-rz f!
	t10 f@ cam-op @ c-ux f! t11 f@ cam-op @ c-uy f! t12 f@ cam-op @ c-uz f!
;

: CAMERA-POSE! ( cam transform-addr -- )
	{: cam addr :}
	cam CAMERA-VALID? 0= if -256 throw then
	addr 0= if -256 throw then
	addr 12 floats + cam c-px 3 floats move
	addr cam c-rx 3 floats move
	cam c-rx VEC-NORMALIZE 0= if -256 throw then
	addr 4 floats + cam c-ux 3 floats move
	cam c-ux VEC-NORMALIZE 0= if -256 throw then
	addr 8 floats + cam c-fx 3 floats move
	cam c-fx VEC-NORMALIZE 0= if -256 throw then
	cam c-fx VEC3-NEGATE
;

: CAMERA-EULER! ( cam -- ) ( F: yaw pitch roll -- )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	t2 f! t1 f! t0 f!
	mat-a MAT-ZERO
	mat-b MAT-ZERO
	mat-c MAT-ZERO
	1.0e mat-a 5 floats + f!
	1.0e mat-a 15 floats + f!
	1.0e mat-b f!
	1.0e mat-b 15 floats + f!
	1.0e mat-c 10 floats + f!
	1.0e mat-c 15 floats + f!
	t0 f@ fcos t3 f!
	t0 f@ fsin t4 f!
	t1 f@ fcos t5 f!
	t1 f@ fsin t6 f!
	t2 f@ fcos t7 f!
	t2 f@ fsin t8 f!
	t3 f@ mat-a f!
	t3 f@ mat-a 10 floats + f!
	t4 f@ fnegate mat-a 2 floats + f!
	t4 f@ mat-a 8 floats + f!
	t5 f@ mat-b 5 floats + f!
	t5 f@ mat-b 10 floats + f!
	t6 f@ mat-b 6 floats + f!
	t6 f@ fnegate mat-b 9 floats + f!
	t7 f@ mat-c f!
	t7 f@ mat-c 5 floats + f!
	t8 f@ mat-c 1 floats + f!
	t8 f@ fnegate mat-c 4 floats + f!
	mat-a mat-b mat-op MAT-MUL
	mat-op mat-c mat-out MAT-MUL
	mat-out cam c-rx 3 floats move
	mat-out 4 floats + cam c-ux 3 floats move
	mat-out 8 floats + cam c-fx 3 floats move
	cam c-fx VEC3-NEGATE
	cam c-rx VEC-NORMALIZE drop
	cam c-ux VEC-NORMALIZE drop
	cam c-fx VEC-NORMALIZE drop
;

: CAMERA-ORTHO ( cam -- ) ( F: visible-size -- )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	t0 f! 0 cam c-persp ! t0 f@ cam c-visible f!
;

: CAMERA-PERSPECTIVE ( cam -- ) ( F: fovy -- )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	t0 f! 1 cam c-persp ! t0 f@ cam c-fovy f!
;

: CAMERA-CLIP ( cam -- ) ( F: near far -- )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	t1 f! t0 f!
	t0 f@ cam c-near f!
	t1 f@ cam c-far f!
;

: CAMERA-FORWARD ( cam -- ) ( F: -- x y z )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	cam c-fx f@ cam c-fy f@ cam c-fz f@
;

: CAMERA-RIGHT ( cam -- ) ( F: -- x y z )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	cam c-rx f@ cam c-ry f@ cam c-rz f@
;

: CAMERA-UP ( cam -- ) ( F: -- x y z )
	{: cam :}
	cam CAMERA-VALID? 0= if -256 throw then
	cam c-ux f@ cam c-uy f@ cam c-uz f@
;

: LIGHT! ( F: ambient diffuse lx ly lz -- )
	cur-light li-dirz f!
	cur-light li-diry f!
	cur-light li-dirx f!
	cur-light li-diffuse f!
	cur-light li-ambient f!
	cur-light li-dirx VEC-NORMALIZE 0= if
		0.0e cur-light li-dirx f!
		1.0e cur-light li-diry f!
		0.0e cur-light li-dirz f!
	then
;

\ -- Transforms ------------------------------------------

: TRANSLATE ( F: x y z -- )
	mat-op MAT-IDENTITY
	mat-op 14 floats + f!
	mat-op 13 floats + f!
	mat-op 12 floats + f!
	model mat-op model MAT-MUL
;

: SCALE ( F: sx sy sz -- )
	mat-op MAT-IDENTITY
	mat-op 10 floats + f!
	mat-op 5 floats + f!
	mat-op 0 floats + f!
	model mat-op model MAT-MUL
;

: ROTATE ( F: angle ax ay az -- )
	t3 f! t2 f! t1 f! t0 f!
	t1 f@ fdup f* t2 f@ fdup f* f+ t3 f@ fdup f* f+ fsqrt t4 f!
	t4 f@ 1.0e-12 f< if exit then
	t1 f@ t4 f@ f/ t1 f!
	t2 f@ t4 f@ f/ t2 f!
	t3 f@ t4 f@ f/ t3 f!
	t0 f@ fcos t5 f!
	t0 f@ fsin t6 f!
	1.0e t5 f@ f- t7 f!
	mat-op MAT-IDENTITY
	t7 f@ t1 f@ f* t1 f@ f* t5 f@ f+ mat-op f!
	t7 f@ t1 f@ f* t2 f@ f* t6 f@ t3 f@ f* f+ mat-op 1 floats + f!
	t7 f@ t1 f@ f* t3 f@ f* t6 f@ t2 f@ f* f- mat-op 2 floats + f!
	t7 f@ t1 f@ f* t2 f@ f* t6 f@ t3 f@ f* f- mat-op 4 floats + f!
	t7 f@ t2 f@ f* t2 f@ f* t5 f@ f+ mat-op 5 floats + f!
	t7 f@ t2 f@ f* t3 f@ f* t6 f@ t1 f@ f* f+ mat-op 6 floats + f!
	t7 f@ t1 f@ f* t3 f@ f* t6 f@ t2 f@ f* f+ mat-op 8 floats + f!
	t7 f@ t2 f@ f* t3 f@ f* t6 f@ t1 f@ f* f- mat-op 9 floats + f!
	t7 f@ t3 f@ f* t3 f@ f* t5 f@ f+ mat-op 10 floats + f!
	model mat-op model MAT-MUL
;

: TRANSFORM-SAVE ( addr -- )
	dup 0= if -256 throw then
	model swap 16 floats move
;

: TRANSFORM-MUL ( addr -- )
	dup 0= if -256 throw then
	mat-op 16 floats move
	model mat-op model MAT-MUL
;

\ -- Geometry --------------------------------------------

variable proj-persp? 0 proj-persp? !
fvariable proj-f
fvariable proj-aspect
fvariable proj-half-w
fvariable proj-half-h
variable clip-n 0 clip-n !

: VERTEX-AT ( i -- addr )
	vertex * pending +
;

: PVERT-AT ( base i -- addr )
	pvert * +
;

: SV-AT ( i -- addr )
	svert * scr-verts +
;

: VN ( F: nx ny nz -- )
	cur-nz f! cur-ny f! cur-nx f!
;

: VERTEX-COLOR ( color -- )
	cur-color !
;

: V-STORE ( addr -- )
	{: a :}
	vx f@ a vt-x f!
	vy f@ a vt-y f!
	vz f@ a vt-z f!
	cur-nx f@ a vt-nx f!
	cur-ny f@ a vt-ny f!
	cur-nz f@ a vt-nz f!
	cur-color @ a vt-color !
;

: VERTEX ( F: x y z -- )
	vz f! vy f! vx f!
	pending-count @ 3 >= if exit then
	pending-count @ VERTEX-AT V-STORE
	pending-count @ 1+ pending-count !
;

: LIT-COLOR ( naddr color dst -- )
	{: n color dst :}
	color -1 = if
		0.0e dst f!
		0.0e dst 1 floats + f!
		0.0e dst 2 floats + f!
	else
		n f@ cur-light li-dirx f@ f*
		n 1 floats + f@ cur-light li-diry f@ f* f+
		n 2 floats + f@ cur-light li-dirz f@ f* f+
		0.0e fmax
		cur-light li-diffuse f@ f*
		cur-light li-ambient f@ f+
		lc-factor f!
		color COLOR>RGB
		s>f 255.0e f/ lc-factor f@ f* 0.0e fmax 1.0e fmin lc-b f!
		s>f 255.0e f/ lc-factor f@ f* 0.0e fmax 1.0e fmin lc-g f!
		s>f 255.0e f/ lc-factor f@ f* 0.0e fmax 1.0e fmin lc-r f!
		lc-r f@ dst f!
		lc-g f@ dst 1 floats + f!
		lc-b f@ dst 2 floats + f!
	then
;

: WORLD-NORMAL ( -- flag )
	tri-wp 3 floats + f@ tri-wp f@ f- t0 f!
	tri-wp 4 floats + f@ tri-wp 1 floats + f@ f- t1 f!
	tri-wp 5 floats + f@ tri-wp 2 floats + f@ f- t2 f!
	tri-wp 6 floats + f@ tri-wp f@ f- t3 f!
	tri-wp 7 floats + f@ tri-wp 1 floats + f@ f- t4 f!
	tri-wp 8 floats + f@ tri-wp 2 floats + f@ f- t5 f!
	t1 f@ t5 f@ f* t2 f@ t4 f@ f* f- tri-nrm f!
	t2 f@ t3 f@ f* t0 f@ t5 f@ f* f- tri-nrm 1 floats + f!
	t0 f@ t4 f@ f* t1 f@ t3 f@ f* f- tri-nrm 2 floats + f!
	tri-nrm VEC-NORMALIZE
;

: PVERT-COPY ( src dst -- )
	pvert move
;

: PVERT-INTERSECT ( prev cur dst -- )
	{: prev cur dst :}
	clip-plane f@ prev p-z f@ f-
	cur p-z f@ prev p-z f@ f-
	f/ ct f!
	prev p-x f@ ct f@ cur p-x f@ prev p-x f@ f- f* f+ dst p-x f!
	prev p-y f@ ct f@ cur p-y f@ prev p-y f@ f- f* f+ dst p-y f!
	clip-plane f@ dst p-z f!
	prev p-r f@ ct f@ cur p-r f@ prev p-r f@ f- f* f+ dst p-r f!
	prev p-g f@ ct f@ cur p-g f@ prev p-g f@ f- f* f+ dst p-g f!
	prev p-b f@ ct f@ cur p-b f@ prev p-b f@ f- f* f+ dst p-b f!
;

: PVERT-IN? ( addr -- flag )
	p-z f@ clip-plane f@
	clip-keep? @ if f< 0= else fswap f< 0= then
;

: CLIP-EDGE ( prev cur dst -- )
	{: prev cur dst :}
	prev PVERT-IN? clip-pin !
	cur PVERT-IN? clip-cin !
	clip-cin @ if
		clip-pin @ 0= if
			prev cur dst clip-out @ PVERT-AT PVERT-INTERSECT
			clip-out @ 1+ clip-out !
		then
		cur dst clip-out @ PVERT-AT PVERT-COPY
		clip-out @ 1+ clip-out !
	else
		clip-pin @ if
			prev cur dst clip-out @ PVERT-AT PVERT-INTERSECT
			clip-out @ 1+ clip-out !
		then
	then
;

: CLIP-POLY ( src n dst keep? -- m ) ( F: plane -- )
	{: src n dst keep :}
	clip-plane f!
	keep clip-keep? !
	0 clip-out !
	n 0 ?do
		src i 1- n + n mod pvert * +
		src i pvert * +
		dst
		CLIP-EDGE
	loop
	clip-out @
;

: SETUP-PROJECTION ( -- flag )
	0.0e current-cam c-near f@ f< 0= if 0 exit then
	current-cam c-near f@ current-cam c-far f@ f< 0= if 0 exit then
	current-cam c-persp @ if
		0.0e current-cam c-fovy f@ f< 0= if 0 exit then
		current-cam c-fovy f@ PI f< 0= if 0 exit then
		current-cam c-fovy f@ 2.0e f/ t0 f!
		t0 f@ fsin t0 f@ fcos f/
		1.0e fswap f/ proj-f f!
		cur-vw @ s>f cur-vh @ s>f f/ proj-aspect f!
		-1 proj-persp? !
		-1
	else
		0 proj-persp? !
		0.0e current-cam c-visible f@ f<
		if current-cam c-visible f@
		else cur-vh @ s>f
		then
		2.0e f/ proj-half-h f!
		cur-vw @ s>f cur-vh @ s>f f/ proj-aspect f!
		proj-half-h f@ proj-aspect f@ f* proj-half-w f!
		-1
	then
;

: PROJECT-VERT ( pa sa -- )
	{: pa sa :}
	proj-persp? @ if
		pa p-x f@ proj-f f@ f*
		pa p-z f@ proj-aspect f@ f* f/ sa s-sx f!
		pa p-y f@ proj-f f@ f*
		pa p-z f@ f/ sa s-sy f!
	else
		pa p-x f@ proj-half-w f@ f/ sa s-sx f!
		pa p-y f@ proj-half-h f@ f/ sa s-sy f!
	then
	pa p-z f@ sa s-z f!
	pa p-r f@ sa s-r f!
	pa p-g f@ sa s-g f!
	pa p-b f@ sa s-b f!
;

: POLY-AREA ( n -- ) ( F: -- area )
	{: n :}
	0.0e
	n 0 ?do
		i SV-AT s-sx f@
		i 1+ n mod SV-AT s-sy f@ f* f+
		i 1+ n mod SV-AT s-sx f@
		i SV-AT s-sy f@ f* f-
	loop
;

: SCREEN-X ( F: nx -- sx )
	1.0e f+ 0.5e f* cur-vw @ s>f f* cur-vx @ s>f f+
;

: SCREEN-Y ( F: ny -- sy )
	1.0e fswap f- 0.5e f* cur-vh @ s>f f* cur-vy @ s>f f+
;

: TO-SCREEN ( n -- )
	{: n :}
	n 0 ?do
		i SV-AT dup s-sx f@ SCREEN-X dup s-sx f!
		dup s-sy f@ SCREEN-Y dup s-sy f!
		drop
	loop
;

: MAKE-CAMERA-PVERT ( i -- )
	{: i :}
	tri-wp i 3 * floats + f@ current-cam c-px f@ f- t0 f!
	tri-wp i 3 * floats + 1 floats + f@ current-cam c-py f@ f- t1 f!
	tri-wp i 3 * floats + 2 floats + f@ current-cam c-pz f@ f- t2 f!
	current-cam c-rx f@ t0 f@ f*
	current-cam c-ry f@ t1 f@ f* f+
	current-cam c-rz f@ t2 f@ f* f+ t3 f!
	current-cam c-ux f@ t0 f@ f*
	current-cam c-uy f@ t1 f@ f* f+
	current-cam c-uz f@ t2 f@ f* f+ t4 f!
	current-cam c-fx f@ t0 f@ f*
	current-cam c-fy f@ t1 f@ f* f+
	current-cam c-fz f@ t2 f@ f* f+ t5 f!
	tri-col i 3 * floats + f@ t6 f!
	tri-col i 3 * floats + 1 floats + f@ t7 f!
	tri-col i 3 * floats + 2 floats + f@ t8 f!
	poly-a i pvert * +
	dup p-x t3 f@ f!
	dup p-y t4 f@ f!
	dup p-z t5 f@ f!
	dup p-r t6 f@ f!
	dup p-g t7 f@ f!
	p-b t8 f@ f!
;

: DRAW-TRIANGLE ( smooth? -- )
	tri-smooth? !
	LOAD-TARGET
	LOAD-ACTIVE-CAMERA
	COMPUTE-VIEWPORT 0= if exit then
	SETUP-PROJECTION 0= if exit then
	3 0 ?do
		i VERTEX-AT vt-color @ TRANSPARENT = if unloop exit then
	loop
	3 0 ?do
		model i VERTEX-AT vt-x
		tri-wp i 3 * floats +
		MAT-TRANSFORM-POINT
	loop
	tri-smooth? @ if
		model NORMAL-MATRIX
		3 0 ?do
			mat-nm i VERTEX-AT vt-nx tri-nrm TRANSFORM-NORMAL
			tri-nrm VEC-NORMALIZE 0= if
				0.0e tri-nrm f!
				0.0e tri-nrm 1 floats + f!
				1.0e tri-nrm 2 floats + f!
			then
			tri-nrm i VERTEX-AT vt-color @
			tri-col i 3 * floats + LIT-COLOR
		loop
	else
		WORLD-NORMAL 0= if exit then
		tri-nrm pending vt-color @ tri-col LIT-COLOR
		tri-col tri-col 3 floats + VEC3-COPY
		tri-col tri-col 6 floats + VEC3-COPY
	then
	3 0 ?do i MAKE-CAMERA-PVERT loop
	current-cam c-near f@ poly-a 3 poly-b -1 CLIP-POLY clip-n !
	clip-n @ 3 < if exit then
	current-cam c-far f@ poly-b clip-n @ poly-a 0 CLIP-POLY clip-n !
	clip-n @ 3 < if exit then
	clip-n @ 0 ?do
		poly-a i pvert * + i SV-AT PROJECT-VERT
	loop
	clip-n @ POLY-AREA 0.000000000001e f< if exit then
	clip-n @ TO-SCREEN
	clip-n @ 3 < if exit then
	target-kind @ tgt-pix @ tgt-w @ tgt-h @
	cur-vx @ cur-vy @ cur-vw @ cur-vh @ SET-BATCH-TARGET
	clip-n @ 1- 1 ?do
		0 SV-AT i SV-AT i 1+ SV-AT BATCH-ADD-TRIANGLE
	loop
;

: BEGIN-GEOMETRY ( -- )
	in-geometry? @ if -256 throw then
	LOAD-TARGET
	-1 in-geometry? !
	0 pending-count !
;

: END-GEOMETRY ( -- )
	in-geometry? @ 0= if -256 throw then
	0 in-geometry? !
	0 pending-count !
	FLUSH-BATCH
;

: TRIANGLE ( -- )
	in-geometry? @ 0= if -256 throw then
	pending-count @ 3 <> if 0 pending-count ! exit then
	0 DRAW-TRIANGLE
	0 pending-count !
;

: SMOOTH-TRIANGLE ( -- )
	in-geometry? @ 0= if -256 throw then
	pending-count @ 3 <> if 0 pending-count ! exit then
	-1 DRAW-TRIANGLE
	0 pending-count !
;

\ -- Initialization --------------------------------------

(default-camera) CAMERA-DEFAULT
RESET-FRAME-STATE
