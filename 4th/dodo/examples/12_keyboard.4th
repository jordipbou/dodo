\ Move a triangle with the arrow keys.

\ KEY-HELD? ( key -- flag ) returns true while the key
\ is held. The host updates key state from OS events;
\ the script just polls it once per frame. Key
\ constants use USB HID usage codes: KEY-LEFT,
\ KEY-RIGHT, KEY-UP, KEY-DOWN, and so on.
\
\ Close the window or press ESC to quit.

fvariable player-x
fvariable player-y
fvariable dt
0.0e player-x f!
0.0e player-y f!
0.0e dt f!

: draw-player ( -- )
	0 255 0 rgb vertex-color
	player-x f@ 50.0e f- player-y f@ 50.0e f- 0.0e vertex
	player-x f@ 50.0e f+ player-y f@ 50.0e f- 0.0e vertex
	player-x f@ player-y f@ 50.0e f+ 0.0e vertex
	triangle
;

: move-player ( -- )
	\ 200 pixels per second while an arrow key is held.
	KEY-LEFT key-held? if
		player-x f@ dt f@ 200.0e f* f- player-x f!
	then
	KEY-RIGHT key-held? if
		player-x f@ dt f@ 200.0e f* f+ player-x f!
	then
	KEY-DOWN key-held? if
		player-y f@ dt f@ 200.0e f* f- player-y f!
	then
	KEY-UP key-held? if
		player-y f@ dt f@ 200.0e f* f+ player-y f!
	then
;

: appiterate
	\ ESC returns SDL-APP-SUCCESS to end the app.
	KEY-ESCAPE key-held? if SDL-APP-SUCCESS exit then

	delta dt f!
	move-player

	begin-frame
		20 30 40 rgb clear
		begin-geometry
			draw-player
		end-geometry
	end-frame

	SDL-APP-CONTINUE
;
