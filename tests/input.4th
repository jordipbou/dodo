\ DODO input smoke test.

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-INPUT-"
	failed @ 0= if ." OK" else ." FAILED" then cr
;

KEY-A 4 = check
KEY-Z 29 = check
KEY-ESCAPE 41 = check
KEY-LEFT 80 = check
KEY-UP 82 = check
KEY-LSHIFT 225 = check
KEY-A key-held? 0= check

HAT-CENTERED 0 = check
HAT-UP 1 = check
HAT-RIGHT 2 = check
HAT-DOWN 4 = check
HAT-LEFT 8 = check

-1 joystick-open 0= check
-1 joystick-name nip 0= check
joystick-count 0 >= check

pointer-count 1 = check
0 pointer-id 0= check
0 pointer-active? check
1 pointer-active? 0= check
0 pointer-x drop
0 pointer-y drop
0 0 pointer-button? 0= check

finish
