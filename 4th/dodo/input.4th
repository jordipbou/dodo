\ DODO input API in shared ANS Forth.
\ Polled state; the native contract is SDL3 words.

require locals.4th

\ -- Keyboard keys (USB HID usage page 0x07) --

4 constant KEY-A
5 constant KEY-B
6 constant KEY-C
7 constant KEY-D
8 constant KEY-E
9 constant KEY-F
10 constant KEY-G
11 constant KEY-H
12 constant KEY-I
13 constant KEY-J
14 constant KEY-K
15 constant KEY-L
16 constant KEY-M
17 constant KEY-N
18 constant KEY-O
19 constant KEY-P
20 constant KEY-Q
21 constant KEY-R
22 constant KEY-S
23 constant KEY-T
24 constant KEY-U
25 constant KEY-V
26 constant KEY-W
27 constant KEY-X
28 constant KEY-Y
29 constant KEY-Z

30 constant KEY-1
31 constant KEY-2
32 constant KEY-3
33 constant KEY-4
34 constant KEY-5
35 constant KEY-6
36 constant KEY-7
37 constant KEY-8
38 constant KEY-9
39 constant KEY-0

40 constant KEY-RETURN
41 constant KEY-ESCAPE
42 constant KEY-BACKSPACE
43 constant KEY-TAB
44 constant KEY-SPACE
45 constant KEY-MINUS
46 constant KEY-EQUAL
47 constant KEY-LEFTBRACKET
48 constant KEY-RIGHTBRACKET
49 constant KEY-BACKSLASH
50 constant KEY-NONUSHASH
51 constant KEY-SEMICOLON
52 constant KEY-APOSTROPHE
53 constant KEY-GRAVE
54 constant KEY-COMMA
55 constant KEY-PERIOD
56 constant KEY-SLASH
57 constant KEY-CAPSLOCK

58 constant KEY-F1
59 constant KEY-F2
60 constant KEY-F3
61 constant KEY-F4
62 constant KEY-F5
63 constant KEY-F6
64 constant KEY-F7
65 constant KEY-F8
66 constant KEY-F9
67 constant KEY-F10
68 constant KEY-F11
69 constant KEY-F12

70 constant KEY-PRINTSCREEN
71 constant KEY-SCROLLLOCK
72 constant KEY-PAUSE
73 constant KEY-INSERT
74 constant KEY-HOME
75 constant KEY-PAGEUP
76 constant KEY-DELETE
77 constant KEY-END
78 constant KEY-PAGEDOWN

79 constant KEY-RIGHT
80 constant KEY-LEFT
81 constant KEY-DOWN
82 constant KEY-UP
83 constant KEY-NUMLOCK

224 constant KEY-LCTRL
225 constant KEY-LSHIFT
226 constant KEY-LALT
227 constant KEY-LGUI
228 constant KEY-RCTRL
229 constant KEY-RSHIFT
230 constant KEY-RALT
231 constant KEY-RGUI

: KEY-HELD? ( key -- flag )
	0 SDL-GetKeyboardState
	?dup if + c@ 0<> else drop 0 then
;

\ -- Pointer -----------------------------------

create (mouse-pos) SDL-FPoint allot
create (pointer-pos) SDL-FPoint allot
variable (pointer-buttons) 0 (pointer-buttons) !

: (POINTER-POLL) ( -- )
	(mouse-pos) SDL-FPoint.x
	(mouse-pos) SDL-FPoint.y
	SDL-GetMouseState
	(pointer-buttons) !
	display-open? @ if
		display-renderer @
		(pointer-pos) SDL-FPoint.x
		(pointer-pos) SDL-FPoint.y
		(mouse-pos) SDL-FPoint.x sf@
		(mouse-pos) SDL-FPoint.y sf@
		SDL-RenderCoordinatesFromWindow throw
	else
		(mouse-pos) SDL-FPoint.x sf@
		(pointer-pos) SDL-FPoint.x sf!
		(mouse-pos) SDL-FPoint.y sf@
		(pointer-pos) SDL-FPoint.y sf!
	then
;

: POINTER-COUNT ( -- n )
	1
;

: POINTER-ID ( index -- id )
	0= if 0 else -1 then
;

: POINTER-ACTIVE? ( id -- flag )
	0=
;

: POINTER-X ( id -- x )
	0= if
		(POINTER-POLL)
		(pointer-pos) SDL-FPoint.x sf@ f>s
	else
		0
	then
;

: POINTER-Y ( id -- y )
	0= if
		(POINTER-POLL)
		(pointer-pos) SDL-FPoint.y sf@ f>s
	else
		0
	then
;

: POINTER-BUTTON? ( id button -- flag )
	{: id button :}
	id 0<> if 0 exit then
	button 0< button 4 > or if 0 exit then
	(POINTER-POLL)
	1 button lshift (pointer-buttons) @ and 0<>
;

\ -- Joysticks ---------------------------------

0 constant HAT-CENTERED
1 constant HAT-UP
2 constant HAT-RIGHT
4 constant HAT-DOWN
8 constant HAT-LEFT

BEGIN-STRUCTURE joystick
	FIELD: j-kind
	FIELD: j-sdl
END-STRUCTURE

4 constant JOYSTICK-KIND

variable (joy-count) 0 (joy-count) !
variable (joystick-ready?) 0 (joystick-ready?) !

: (ENSURE-JOYSTICK) ( -- )
	(joystick-ready?) @ 0= if
		SDL-INIT-JOYSTICK SDL-Init throw
		-1 (joystick-ready?) !
	then
;

: JOYSTICK-VALID? ( joy -- flag )
	?dup if @ JOYSTICK-KIND = else 0 then
;

: (MAKE-JOYSTICK) ( sdl -- handle )
	{: sdl :}
	joystick ALLOCATE throw
	JOYSTICK-KIND over j-kind !
	sdl over j-sdl !
;

: JOYSTICK-COUNT ( -- n )
	(ENSURE-JOYSTICK)
	0 (joy-count) !
	(joy-count) SDL-GetJoysticks
	?dup if SDL-Free then
	(joy-count) @
;

: JOYSTICK-NAME ( index -- c-addr u )
	{: idx :}
	(ENSURE-JOYSTICK)
	0 (joy-count) !
	(joy-count) SDL-GetJoysticks
	?dup 0= if 0 0 exit then
	idx 0< idx (joy-count) @ >= or if
		SDL-Free 0 0 exit
	then
	dup idx 4 * + l@
	swap SDL-Free
	SDL-GetJoystickNameForID
;

: JOYSTICK-OPEN ( index -- joystick )
	{: idx :}
	(ENSURE-JOYSTICK)
	0 (joy-count) !
	(joy-count) SDL-GetJoysticks
	?dup 0= if 0 exit then
	idx 0< idx (joy-count) @ >= or if
		SDL-Free 0 exit
	then
	dup idx 4 * + l@
	swap SDL-Free
	SDL-OpenJoystick
	?dup 0= if 0 exit then
	(MAKE-JOYSTICK)
;

: JOYSTICK-CLOSE ( joy -- )
	dup JOYSTICK-VALID? 0= if drop exit then
	dup j-sdl @ ?dup if SDL-CloseJoystick then
	0 over j-kind !
	free drop
;

: JOYSTICK-CONNECTED? ( joy -- flag )
	dup JOYSTICK-VALID? 0= if drop 0 exit then
	j-sdl @ SDL-JoystickConnected 0<>
;

: JOYSTICK-AXIS-COUNT ( joy -- n )
	dup JOYSTICK-CONNECTED? 0= if drop 0 exit then
	j-sdl @ SDL-GetNumJoystickAxes
;

: JOYSTICK-BUTTON-COUNT ( joy -- n )
	dup JOYSTICK-CONNECTED? 0= if drop 0 exit then
	j-sdl @ SDL-GetNumJoystickButtons
;

: JOYSTICK-HAT-COUNT ( joy -- n )
	dup JOYSTICK-CONNECTED? 0= if drop 0 exit then
	j-sdl @ SDL-GetNumJoystickHats
;

: JOYSTICK-AXIS ( joy axis -- ) ( F: -- value )
	{: j axis :}
	j JOYSTICK-CONNECTED? 0= if 0.0e exit then
	axis 0< axis j JOYSTICK-AXIS-COUNT >= or if
		0.0e exit
	then
	j j-sdl @ axis SDL-GetJoystickAxis
	s>f 32767.0e f/ -1.0e fmax 1.0e fmin
;

: JOYSTICK-BUTTON? ( joy button -- flag )
	{: j button :}
	j JOYSTICK-CONNECTED? 0= if 0 exit then
	button 0< button j JOYSTICK-BUTTON-COUNT >= or if
		0 exit
	then
	j j-sdl @ button SDL-GetJoystickButton 0<>
;

: JOYSTICK-HAT@ ( joy hat -- direction )
	{: j hat :}
	j JOYSTICK-CONNECTED? 0= if HAT-CENTERED exit then
	hat 0< hat j JOYSTICK-HAT-COUNT >= or if
		HAT-CENTERED exit
	then
	j j-sdl @ hat SDL-GetJoystickHat
;
