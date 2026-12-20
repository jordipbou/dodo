\ DODO display/frame smoke test. Run with SDL_VIDEODRIVER=dummy and
\ SDL_RENDER_DRIVER=software so it needs no real window.

64 48 display-size!

begin-frame
	10 20 30 rgb clear
	begin-geometry
	250 100 50 rgb vertex-color
	-10.0e -10.0e 0.0e vertex
	10.0e -10.0e 0.0e vertex
	10.0e 10.0e 0.0e vertex
	triangle
	end-geometry
end-frame

." DODO-DISPLAY-OK" cr
