\ A reticle that follows the mouse pointer.

\ Primary pointer ID 0 is polled in logical pixels with
\ the origin at the top-left: POINTER-X and POINTER-Y.
\ While pointer button 0 is held (left mouse), an
\ orange dot is drawn at the reticle centre.
\ POINTER-BUTTON? uses 0-based buttons.

variable reticle
32 32 raster-new reticle !
variable dot
12 12 raster-new dot !

: paint-reticle ( -- )
	reticle @ begin-raster
		transparent clear
		\ Horizontal bar: x 4..27, y 14..17.
		28 4 do
			18 14 do
				i j 80 220 255 rgb pixel!
			loop
		loop
		\ Vertical bar: x 14..17, y 4..27.
		18 14 do
			28 4 do
				i j 80 220 255 rgb pixel!
			loop
		loop
	end-raster
;

: paint-dot ( -- )
	dot @ begin-raster
		255 220 80 rgb clear
	end-raster
;

paint-reticle
paint-dot

: appiterate
	begin-frame
		20 30 40 rgb clear
		0 pointer-active? if
			reticle @ 0 0 32 32
			0 pointer-x 16 - 0 pointer-y 16 -
			no-flip blit
			0 0 pointer-button? if
				dot @ 0 0 12 12
				0 pointer-x 6 - 0 pointer-y 6 -
				no-flip blit
			then
		then
	end-frame

	SDL-APP-CONTINUE
;

: appquit ( -- )
	reticle @ destroy
	dot @ destroy
;
