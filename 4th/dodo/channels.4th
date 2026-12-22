\ DODO channels and ports, layer 1 (shared ANS Forth).
\ A port is an opaque cell: cell 0 points to the shared
\ channel state; cell 1 is direction (0 send, 1 recv).
\ No tasks yet: would-block operations call
\ channel-wait, the single seam layer 2 will replace.

require locals.4th

\ -- Provisional error codes --
-256 constant err-closed
-257 constant err-bytes-too-large
-258 constant err-duplicate-recv
-259 constant err-wrong-port
-260 constant err-would-block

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

\ -- Allocation and state fields --
: new-port ( st dir -- p )
	0 {: st dir p :}
	2 cells allocate throw to p
	st p !
	dir p cell+ !
	p ;

: new-state ( kind cap width bufsize -- st )
	0 {: kind cap width bufsize st :}
	13 cells allocate throw to st
	0 st ch-head ch!
	0 st ch-tail ch!
	0 st ch-count ch!
	0 st ch-closed ch!
	0 st ch-reason ch!
	0 st ch-recv-active ch!
	0 st ch-close-stamp ch!
	kind st ch-kind ch!
	cap st ch-cap ch!
	width st ch-width ch!
	cap 0> if
		cap cells allocate throw st ch-stamps ch!
		cap cells allocate throw st ch-lens ch!
		bufsize allocate throw st ch-data ch!
	else
		0 st ch-stamps ch!
		0 st ch-lens ch!
		0 st ch-data ch!
	then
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

variable ch-seq 0 ch-seq !

: next-stamp ( -- n )
	ch-seq @ 1+ dup ch-seq ! ;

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

\ Blocking seam: layer 2 replaces this.
: channel-wait ( st -- )
	drop err-would-block throw ;

\ -- Channel creation --
: channel ( capacity width -- in out )
	0 {: cap width st :}
	cap 0< if -24 throw then
	width 0 <= if -24 throw then
	kind-cells cap width
	cap width * cells
	new-state to st
	st 0 new-port
	st 1 new-port ;

: channel-bytes ( capacity max-bytes -- in out )
	0 {: cap maxb st :}
	cap 0< if -24 throw then
	maxb 0 <= if -24 throw then
	kind-bytes cap maxb
	cap maxb *
	new-state to st
	st 0 new-port
	st 1 new-port ;

\ -- Cells channel --
: send ( x1..xn in -- )
	0 {: in st :}
	in check-in to st
	st ch-kind ch@ kind-cells <> if
		err-wrong-port throw
	then
	begin
		st ch-closed ch@ if err-closed throw then
		st ch-count ch@ st ch-cap ch@ >= if
			st channel-wait
		else
			st cells-tail
			st ch-width ch@
			store-to
			st st ch-tail ch@ put-stamp
			st bump-tail
			st bump-count
			exit
		then
	again ;

: recv ( out -- x1..xn )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-cells <> if
		err-wrong-port throw
	then
	begin
		st ch-recv-active ch@ if
			err-duplicate-recv throw
		then
		1 st ch-recv-active ch!
		st ch-count ch@ 0= if
			0 st ch-recv-active ch!
			st ch-closed ch@ if err-closed throw then
			st channel-wait
		else
			st cells-head st ch-width ch@
			load-from
			0 st ch-recv-active ch!
			st bump-head
			st dec-count
			exit
		then
	again ;

\ -- Bytes channel --
: send-bytes ( c-addr u in -- )
	0 {: caddr u in st :}
	in check-in to st
	st ch-kind ch@ kind-bytes <> if
		err-wrong-port throw
	then
	u 0< if -24 throw then
	u st ch-width ch@ > if
		err-bytes-too-large throw
	then
	begin
		st ch-closed ch@ if err-closed throw then
		st ch-count ch@ st ch-cap ch@ >= if
			st channel-wait
		else
			st bytes-tail
			caddr swap u move
			st st ch-tail ch@ u put-len
			st st ch-tail ch@ put-stamp
			st bump-tail
			st bump-count
			exit
		then
	again ;

: recv-bytes ( out -- c-addr u )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-bytes <> if
		err-wrong-port throw
	then
	begin
		st ch-recv-active ch@ if
			err-duplicate-recv throw
		then
		1 st ch-recv-active ch!
		st ch-count ch@ 0= if
			0 st ch-recv-active ch!
			st ch-closed ch@ if err-closed throw then
			st channel-wait
		else
			st bytes-head st head-len
			0 st ch-recv-active ch!
			st bump-head
			st dec-count
			exit
		then
	again ;

\ -- Close, status and select --
: close ( reason in -- )
	0 {: reason in st :}
	in check-in to st
	st ch-closed ch@ 0= if
		1 st ch-closed ch!
		reason st ch-reason ch!
		next-stamp st ch-close-stamp ch!
	then ;

: closed? ( out -- flag )
	port-state dup ch-closed ch@
	swap ch-count ch@ 0= and ;

: reason ( out -- x )
	port-state ch-reason ch@ ;

\ Short local names keep transient size small.
: select ( out1 ... outN n -- i )
	0 0 0 0 0 0 0 0
	{: n f bs bi p st sm ix rd :}
	n 1 < if -24 throw then
	n 0 do
		to p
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
	f 0= if err-would-block throw then
	bi ;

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

: channel-float ( capacity -- in out )
	0 {: cap st :}
	cap 0< if -24 throw then
	kind-float cap 1 cap floats
	new-state to st
	st 0 new-port
	st 1 new-port ;

: send-float ( in -- ) ( F: r -- )
	0 {: in st :}
	in check-in to st
	st ch-kind ch@ kind-float <> if
		err-wrong-port throw
	then
	begin
		st ch-closed ch@ if err-closed throw then
		st ch-count ch@ st ch-cap ch@ >= if
			st channel-wait
		else
			st float-tail
			f!
			st st ch-tail ch@ put-stamp
			st bump-tail
			st bump-count
			exit
		then
	again ;

: recv-float ( out -- ) ( F: -- r )
	0 {: out st :}
	out check-out to st
	st ch-kind ch@ kind-float <> if
		err-wrong-port throw
	then
	begin
		st ch-recv-active ch@ if
			err-duplicate-recv throw
		then
		1 st ch-recv-active ch!
		st ch-count ch@ 0= if
			0 st ch-recv-active ch!
			st ch-closed ch@ if err-closed throw then
			st channel-wait
		else
			st float-head
			f@
			0 st ch-recv-active ch!
			st bump-head
			st dec-count
			exit
		then
	again ;
[THEN]
