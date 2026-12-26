\ DODO network smoke test.

variable failed 0 failed !
variable srv 0 srv !
variable cli 0 cli !
variable acc 0 acc !
variable got 0 got !
create buf 64 allot

: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-NET-"
	failed @ 0= if ." OK" else ." FAILED" then cr
;

variable accept-stream 0 accept-stream !
: accept-wait ( listener -- stream )
	200 0 do
		dup NET-ACCEPT
		dup 0<> if
			2drop drop 0 unloop exit
		then
		drop
		?dup if
			accept-stream !
			unloop accept-stream @ exit
		then
		10 ms
	loop
	drop 0
;

variable nread 0 nread !
: read-wait ( stream -- n )
	{: s :}
	200 0 do
		s buf 64 NET-READ
		dup 0<> if
			2drop 0 unloop exit
		then
		drop
		?dup if
			nread !
			unloop nread @ exit
		then
		10 ms
	loop
	0
;

: net-open ( -- )
	39271 NET-LISTEN
	dup 0= check
	swap srv !
	0= check
;

: net-connect ( -- )
	s" 127.0.0.1" 39271 NET-CONNECT
	swap cli !
	0= check
	cli @ 0<> check
;

: net-accept ( -- )
	srv @ accept-wait
	dup acc !
	0<> check
;

: net-client-send ( -- )
	cli @ s" hello" NET-WRITE
	swap 5 = check
	0= check
;

: net-server-read ( -- )
	acc @ read-wait got !
	got @ 5 = check
	buf c@ 104 = check
	buf 1+ c@ 101 = check
;

: net-server-send ( -- )
	acc @ s" world" NET-WRITE
	swap 5 = check
	0= check
;

: net-client-read ( -- )
	cli @ read-wait got !
	got @ 5 = check
	buf c@ 119 = check
	buf 4 + c@ 100 = check
;

: net-close-all ( -- )
	cli @ NET-CLOSE 0= check
	acc @ NET-CLOSE 0= check
	srv @ NET-LISTENER-CLOSE 0= check
	0 NET-CLOSE 0<> check
;

: net-run ( -- )
	net-open
	net-connect
	net-accept
	net-client-send
	net-server-read
	net-server-send
	net-client-read
	net-close-all
;

net-run
finish
