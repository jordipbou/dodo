\ DODO channels and ports, layer 1 (shared ANS Forth).
\ A port is an opaque cell: cell 0 points to the shared
\ channel state; cell 1 is direction (0 send, 1 recv).
\ Host lock/wait words make blocking operations safe
\ across threads; without them it stays single-thread.

require locals.4th

\ -- Provisional error codes --
-256 constant err-closed
-257 constant err-bytes-too-large
-258 constant err-duplicate-recv
-259 constant err-wrong-port
-260 constant err-would-block
-24 constant err-invalid
-59 constant err-alloc

\ -- Host sync fallbacks (single-thread hosts) --
[DEFINED] (CHANNEL-LOCK) [ELSE]
: (CHANNEL-LOCK) ;
: (CHANNEL-UNLOCK) ;
: (CHANNEL-BROADCAST) ;
[THEN]

[DEFINED] (CHANNEL-NEXT-STAMP) [ELSE]
variable ch-seq 0 ch-seq !
: (CHANNEL-NEXT-STAMP)
	ch-seq @ 1+ dup ch-seq ! ;
[THEN]

[DEFINED] (CHANNEL-WAIT-TIMEOUT) [ELSE]
: (CHANNEL-NOW) 0 ;
: (CHANNEL-WAIT-TIMEOUT) drop 0 ;
[THEN]

[DEFINED] (PORT-REGISTER) [ELSE]
: (PORT-REGISTER) drop ;
: (PORT-UNREGISTER) drop ;
: (PORTS-RELEASE) drop ;
: (PORTS-ADOPT) drop ;
: (POP-OWNED) 0 0 ;
[THEN]

\ -- Kinds and state layout --
0 constant kind-cells
1 constant kind-bytes
2 constant kind-float

0 constant ch-kind
1 constant ch-cap
2 constant ch-width
3 constant ch-head
4 constant ch-tail
5 constant ch-count
6 constant ch-closed
7 constant ch-reason
8 constant ch-recv-active
9 constant ch-data
10 constant ch-stamps
11 constant ch-lens
12 constant ch-close-stamp
13 constant ch-in
14 constant ch-out
15 constant ch-held

: ch@ ( st idx -- x ) cells + @ ;
: ch! ( x st idx -- ) cells + ! ;

: port-state ( p -- st ) @ ;
: port-dir ( p -- d ) cell+ @ ;
: check-in ( p -- st )
	dup port-dir 0<> if err-wrong-port throw then
	port-state ;
: check-out ( p -- st )
	dup port-dir 1 <> if err-wrong-port throw then
	port-state ;
: check-port ( p -- st )
	dup port-dir dup 0<> swap 1 <> and if
		err-wrong-port throw
	then
	port-state ;

\ -- Allocation and state fields --
: new-port ( st dir -- p )
	0 {: st dir p :}
	2 cells allocate throw to p
	st p !
	dir p cell+ !
	p ;

: cap-slots ( cap -- n )
	dup 0> if else drop 1 then ;

: new-state ( kind cap width bufsize -- st )
	0 {: kind cap width bufsize st :}
	16 cells allocate throw to st
	0 st ch-head ch!
	0 st ch-tail ch!
	0 st ch-count ch!
	0 st ch-closed ch!
	0 st ch-reason ch!
	0 st ch-recv-active ch!
	0 st ch-close-stamp ch!
	0 st ch-held ch!
	kind st ch-kind ch!
	cap st ch-cap ch!
	width st ch-width ch!
	cap cap-slots cells allocate throw st ch-stamps ch!
	cap cap-slots cells allocate throw st ch-lens ch!
	bufsize allocate throw st ch-data ch!
	st ;

\ -- Ring helpers --
: ring-next ( i cap -- i' )
	{: i cap :}
	i 1+ cap >= if 0 else i 1+ then ;

: cells-slot ( st idx -- addr )
	{: st idx :}
	st ch-data ch@ idx st ch-width ch@ * cells + ;

: bytes-slot ( st idx -- addr )
	{: st idx :}
	st ch-data ch@ idx st ch-width ch@ * + ;

: store-to ( x1..xn addr w -- )
	{: a w :}
	w 0 do
		a w 1- i - cells +
		!
	loop ;

: load-from ( addr w -- x1..xn )
	{: a w :}
	w 0 do a i cells + @ loop ;

: next-stamp ( -- n )
	(CHANNEL-NEXT-STAMP) ;

: put-stamp ( st slot -- )
	{: st slot :}
	next-stamp
	st ch-stamps ch@ slot cells +
	! ;

: put-len ( st slot len -- )
	{: st slot len :}
	len st ch-lens ch@ slot cells + ! ;

: bump-tail ( st -- )
	{: st :}
	st ch-tail ch@ st ch-cap ch@ ring-next
	st ch-tail ch! ;

: bump-head ( st -- )
	{: st :}
	st ch-head ch@ st ch-cap ch@ ring-next
	st ch-head ch! ;

: bump-count ( st -- )
	{: st :}
	st ch-count ch@ 1+ st ch-count ch! ;

: dec-count ( st -- )
	{: st :}
	st ch-count ch@ 1- st ch-count ch! ;

: cells-head ( st -- addr )
	{: st :}
	st st ch-head ch@ cells-slot ;

: bytes-head ( st -- addr )
	{: st :}
	st st ch-head ch@ bytes-slot ;

: head-len ( st -- u )
	{: st :}
	st ch-lens ch@ st ch-head ch@ cells + @ ;

: head-stamp ( st -- n )
	{: st :}
	st ch-stamps ch@ st ch-head ch@ cells + @ ;

: cells-tail ( st -- addr )
	{: st :}
	st st ch-tail ch@ cells-slot ;

: bytes-tail ( st -- addr )
	{: st :}
	st st ch-tail ch@ bytes-slot ;

\ Blocking wait: releases the channel lock and waits.
[DEFINED] (CHANNEL-WAIT) [IF]
: channel-wait ( x -- )
	drop (CHANNEL-WAIT) ;
[ELSE]
: channel-wait ( x -- )
	drop err-would-block throw ;
[THEN]

\ Run an operation with the lock held; unlock on
\ both normal return and throw.
: locked ( i*x xt -- j*x )
	(CHANNEL-LOCK)
	CATCH DUP IF
		(CHANNEL-UNLOCK) THROW
	ELSE
		DROP (CHANNEL-UNLOCK)
	THEN ;

\ -- Channel creation --
: (channel) ( capacity width -- in out )
	0 {: cap width st :}
	cap 0< if err-invalid throw then
	width 0 <= if err-invalid throw then
	kind-cells cap width
	cap cap-slots width * cells
	new-state to st
	st 0 new-port dup st ch-in ch!
	st 1 new-port dup st ch-out ch!
	dup (PORT-REGISTER) ;

: channel ( capacity width -- in out )
	['] (channel) locked ;

: (channel-bytes) ( capacity max-bytes -- in out )
	0 {: cap maxb st :}
	cap 0< if err-invalid throw then
	maxb 0 <= if err-invalid throw then
	kind-bytes cap maxb
	cap cap-slots maxb *
	new-state to st
	st 0 new-port dup st ch-in ch!
	st 1 new-port dup st ch-out ch!
	dup (PORT-REGISTER) ;

: channel-bytes ( capacity max-bytes -- in out )
	['] (channel-bytes) locked ;

\ Wait until the receiver drains a rendezvous message.
: send-wait ( st -- )
	{: st :}
	begin
		st ch-count ch@ 0= if
			-1
		else
			st ch-closed ch@ if err-closed throw then
			st channel-wait
			0
		then
	until ;

\ -- Cells channel --
: (send) ( x1..xn in -- )
	0 {: in st :}
	in check-in to st
	st ch-kind ch@ kind-cells <> if
		err-wrong-port throw
	then
	st ch-cap ch@ 0= if
		begin
			st ch-closed ch@ if err-closed throw then
			st ch-count ch@ 0= if
				st cells-tail
				st ch-width ch@
				store-to
				st st ch-tail ch@ put-stamp
				st bump-tail
				st bump-count
				(CHANNEL-BROADCAST)
				st send-wait
				-1
			else
				st channel-wait
				0
			then
		until
	else
		begin
			st ch-closed ch@ if err-closed throw then
			st ch-count ch@ st ch-cap ch@ >= if
				st channel-wait
				0
			else
				st ch-width ch@ (PORTS-RELEASE)
				st cells-tail
				st ch-width ch@
				store-to
				st st ch-tail ch@ put-stamp
				st bump-tail
				st bump-count
				(CHANNEL-BROADCAST)
				-1
			then
		until
	then ;

: send ( x1..xn in -- )
	['] (send) locked ;

: (try-send) ( x1..xn in -- in 0 | -1 )
	0 {: in st :}
	in check-in to st
	st ch-kind ch@ kind-cells <> if
		err-wrong-port throw
	then
	st ch-closed ch@ if err-closed throw then
	st ch-cap ch@ 0> if
		st ch-count ch@ st ch-cap ch@ < if
			st ch-width ch@ (PORTS-RELEASE)
			st cells-tail st ch-width ch@ store-to
			st st ch-tail ch@ put-stamp
			st bump-tail st bump-count
			(CHANNEL-BROADCAST)
			-1
		else
			in 0
		then
	else
		in 0
	then ;

: try-send ( x1..xn in -- in 0 | -1 )
	['] (try-send) locked ;

: (recv) ( out -- x1..xn )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-cells <> if
		err-wrong-port throw
	then
	st ch-recv-active ch@ if
		err-duplicate-recv throw
	then
	1 st ch-recv-active ch!
	begin
		st ch-count ch@ 0= if
			st ch-closed ch@ if
				0 st ch-recv-active ch!
				err-closed throw
			then
			st channel-wait
			0
		else
			st cells-head st ch-width ch@
			load-from
			st ch-width ch@ (PORTS-ADOPT)
			0 st ch-recv-active ch!
			st bump-head
			st dec-count
			(CHANNEL-BROADCAST)
			-1
		then
	until ;

: recv ( out -- x1..xn )
	['] (recv) locked ;

: (try-recv) ( out -- x1..xn flag )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-cells <> if
		err-wrong-port throw
	then
	st ch-recv-active ch@ if
		err-duplicate-recv throw
	then
	st ch-count ch@ 0> if
		1 st ch-recv-active ch!
		st cells-head st ch-width ch@ load-from
		st ch-width ch@ (PORTS-ADOPT)
		0 st ch-recv-active ch!
		st bump-head st dec-count
		(CHANNEL-BROADCAST)
		-1
	else
		0
	then ;

: try-recv ( out -- x1..xn flag )
	['] (try-recv) locked ;

\ -- Bytes channel --
: bytes-occupied ( st -- n )
	dup ch-count ch@ swap ch-held ch@ + ;

: (send-bytes) ( c-addr u in -- )
	0 {: caddr u in st :}
	in check-in to st
	st ch-kind ch@ kind-bytes <> if
		err-wrong-port throw
	then
	u 0< if err-invalid throw then
	u st ch-width ch@ > if
		err-bytes-too-large throw
	then
	st ch-cap ch@ 0= if
		begin
			st ch-closed ch@ if err-closed throw then
			st ch-count ch@ 0= st ch-held ch@ 0= and if
				st bytes-tail
				caddr swap u move
				st st ch-tail ch@ u put-len
				st st ch-tail ch@ put-stamp
				st bump-tail
				st bump-count
				(CHANNEL-BROADCAST)
				st send-wait
				-1
			else
				st channel-wait
				0
			then
		until
	else
		begin
			st ch-closed ch@ if err-closed throw then
			st bytes-occupied st ch-cap ch@ >= if
				st channel-wait
				0
			else
				st bytes-tail
				caddr swap u move
				st st ch-tail ch@ u put-len
				st st ch-tail ch@ put-stamp
				st bump-tail
				st bump-count
				(CHANNEL-BROADCAST)
				-1
			then
		until
	then ;

: send-bytes ( c-addr u in -- )
	['] (send-bytes) locked ;

: (try-send-bytes) ( c-addr u in -- in 0 | -1 )
	0 {: caddr u in st :}
	in check-in to st
	st ch-kind ch@ kind-bytes <> if
		err-wrong-port throw
	then
	u 0< if err-invalid throw then
	u st ch-width ch@ > if
		err-bytes-too-large throw
	then
	st ch-closed ch@ if err-closed throw then
	st ch-cap ch@ 0> if
		st bytes-occupied st ch-cap ch@ < if
			st bytes-tail caddr swap u move
			st st ch-tail ch@ u put-len
			st st ch-tail ch@ put-stamp
			st bump-tail st bump-count
			(CHANNEL-BROADCAST)
			-1
		else
			caddr u in 0
		then
	else
		caddr u in 0
	then ;

: try-send-bytes ( c-addr u in -- in 0 | -1 )
	['] (try-send-bytes) locked ;

: (recv-bytes) ( out -- c-addr u )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-bytes <> if
		err-wrong-port throw
	then
	st ch-recv-active ch@ if
		err-duplicate-recv throw
	then
	1 st ch-recv-active ch!
	st ch-held ch@ if
		0 st ch-held ch!
		(CHANNEL-BROADCAST)
	then
	begin
		st ch-count ch@ 0= if
			st ch-closed ch@ if
				0 st ch-recv-active ch!
				err-closed throw
			then
			st channel-wait
			0
		else
			st bytes-head st head-len
			1 st ch-held ch!
			0 st ch-recv-active ch!
			st bump-head st dec-count
			(CHANNEL-BROADCAST)
			-1
		then
	until ;

: recv-bytes ( out -- c-addr u )
	['] (recv-bytes) locked ;



: (try-recv-bytes) ( out -- c-addr u flag )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-bytes <> if
		err-wrong-port throw
	then
	st ch-recv-active ch@ if
		err-duplicate-recv throw
	then
	st ch-held ch@ if
		0 st ch-held ch!
		(CHANNEL-BROADCAST)
	then
	st ch-count ch@ 0> if
		1 st ch-recv-active ch!
		st bytes-head st head-len
		1 st ch-held ch!
		0 st ch-recv-active ch!
		st bump-head st dec-count
		(CHANNEL-BROADCAST)
		-1
	else
		0
	then ;

: try-recv-bytes ( out -- c-addr u flag )
	['] (try-recv-bytes) locked ;

\ -- Close, status and select --
: (set-closed) ( reason st -- )
	{: reason st :}
	st ch-closed ch@ 0= if
		1 st ch-closed ch!
		reason st ch-reason ch!
		next-stamp st ch-close-stamp ch!
		(CHANNEL-BROADCAST)
	then ;

: (close) ( reason port -- )
	check-port (set-closed) ;

: (close-output) ( out reason -- )
	swap check-out (set-closed) ;

: close ( reason in -- )
	['] (close) locked ;

: (channel-free) ( p -- )
	port-state 0 0 {: st in out :}
	st ch-in ch@ to in
	st ch-out ch@ to out
	out (PORT-UNREGISTER)
	st ch-data ch@ free throw
	st ch-stamps ch@ free throw
	st ch-lens ch@ free throw
	in free throw
	out free throw
	st free throw ;

: channel-free ( p -- )
	['] (channel-free) locked ;

: closed? ( out -- flag )
	port-state dup ch-closed ch@
	swap ch-count ch@ 0= and ;

: reason ( out -- x )
	port-state ch-reason ch@ ;

\ Short local names keep transient size small.
: (select-scan)
	\ ( out1 ... outN n -- out1 ... outN i flag )
	0 0 0 0 0 0 0
	{: n f bs bi p st sm rd :}
	n 1 < if err-invalid throw then
	n 0 do
		i pick to p
		p port-dir 1 <> if err-wrong-port throw then
		p port-state to st
		0 to rd
		st ch-count ch@ 0> if
			st head-stamp to sm
			-1 to rd
		else
			st ch-closed ch@ if
				st ch-close-stamp ch@ to sm
				-1 to rd
			then
		then
		rd if
			f 0= if
				-1 to f
				sm to bs
				n 1- i - to bi
			else
				sm bs < if
					sm to bs
					n 1- i - to bi
				then
			then
		then
	loop
	f if
		bi -1
	else
		0 0
	then ;

: (select) ( out1 ... outN n -- i )
	{: n :}
	begin
		n (select-scan)
		if
			>r
			n 0 do drop loop
			r>
			-1
		else
			drop
			0 channel-wait
			0
		then
	until ;

: select ( out1 ... outN n -- i )
	['] (select) locked ;

: (select-timeout) ( out1...outN n ms -- i flag )
	0 0 0 {: n ms dl ri ok :}
	(CHANNEL-NOW) ms + to dl
	begin
		n (select-scan)
		if
			to ri
			-1 to ok
			-1
		else
			drop
			(CHANNEL-NOW) dl >= if
				-1
			else
				dl (CHANNEL-NOW) - (CHANNEL-WAIT-TIMEOUT)
				if 0 else -1 then
			then
		then
	until
	n 0 do drop loop
	ri ok ;

: select-timeout ( out1...outN n ms -- i flag )
	['] (select-timeout) locked ;

: poll ( out1 ... outN n -- i flag )
	0 select-timeout ;

\ -- Float channel, only with the float capability --
[DEFINED] F@ [IF]
: float-slot ( st idx -- addr )
	{: st idx :}
	st ch-data ch@ idx floats + ;

: float-head ( st -- addr )
	{: st :}
	st st ch-head ch@ float-slot ;

: float-tail ( st -- addr )
	{: st :}
	st st ch-tail ch@ float-slot ;

: (channel-float) ( capacity -- in out )
	0 {: cap st :}
	cap 0< if err-invalid throw then
	kind-float cap 1 cap cap-slots floats
	new-state to st
	st 0 new-port dup st ch-in ch!
	st 1 new-port dup st ch-out ch!
	dup (PORT-REGISTER) ;

: channel-float ( capacity -- in out )
	['] (channel-float) locked ;

: (send-float) ( in -- ) ( F: r -- )
	0 {: in st :}
	in check-in to st
	st ch-kind ch@ kind-float <> if
		err-wrong-port throw
	then
	st ch-cap ch@ 0= if
		begin
			st ch-closed ch@ if err-closed throw then
			st ch-count ch@ 0= if
				st float-tail
				f!
				st st ch-tail ch@ put-stamp
				st bump-tail
				st bump-count
				(CHANNEL-BROADCAST)
				st send-wait
				-1
			else
				st channel-wait
				0
			then
		until
	else
		begin
			st ch-closed ch@ if err-closed throw then
			st ch-count ch@ st ch-cap ch@ >= if
				st channel-wait
				0
			else
				st float-tail
				f!
				st st ch-tail ch@ put-stamp
				st bump-tail
				st bump-count
				(CHANNEL-BROADCAST)
				-1
			then
		until
	then ;

: send-float ( in -- ) ( F: r -- )
	['] (send-float) locked ;

: (recv-float) ( out -- ) ( F: -- r )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-float <> if
		err-wrong-port throw
	then
	st ch-recv-active ch@ if
		err-duplicate-recv throw
	then
	1 st ch-recv-active ch!
	begin
		st ch-count ch@ 0= if
			st ch-closed ch@ if
				0 st ch-recv-active ch!
				err-closed throw
			then
			st channel-wait
			0
		else
			st float-head
			f@
			0 st ch-recv-active ch!
			st bump-head
			st dec-count
			(CHANNEL-BROADCAST)
			-1
		then
	until ;

: recv-float ( out -- ) ( F: -- r )
	['] (recv-float) locked ;

: (try-send-float) ( in -- in 0 | -1 ) ( F: r -- )
	0 {: in st :}
	in check-in to st
	st ch-kind ch@ kind-float <> if
		err-wrong-port throw
	then
	st ch-closed ch@ if err-closed throw then
	st ch-cap ch@ 0> if
		st ch-count ch@ st ch-cap ch@ < if
			st float-tail
			f!
			st st ch-tail ch@ put-stamp
			st bump-tail st bump-count
			(CHANNEL-BROADCAST)
			-1
		else
			in 0
		then
	else
		in 0
	then ;

: try-send-float ( in -- in 0 | -1 ) ( F: r -- )
	['] (try-send-float) locked ;

: (try-recv-float) ( out -- flag ) ( F: -- r )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-float <> if
		err-wrong-port throw
	then
	st ch-recv-active ch@ if
		err-duplicate-recv throw
	then
	st ch-count ch@ 0> if
		1 st ch-recv-active ch!
		st float-head
		f@
		0 st ch-recv-active ch!
		st bump-head st dec-count
		(CHANNEL-BROADCAST)
		-1
	else
		0
	then ;

: try-recv-float ( out -- flag ) ( F: -- r )
	['] (try-recv-float) locked ;
[THEN]
