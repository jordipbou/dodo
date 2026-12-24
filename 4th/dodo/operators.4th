\ DODO channel operators: merge, broadcast and share.
\
\ Each operator creates channel(s) same width as its
\ cells input, spawns a worker thread and returns
\ port(s). Output capacity is 1; blocking sends give
\ backpressure.
\
\ merge ( out1 ... outN n -- out )
\   Receives from N same-width output ports (select)
\   and sends each message to out; closes out when all
\   inputs close.
\
\ broadcast ( out n -- out1 ... outN )
\   Copies each message to N outputs; sender blocks on
\   each output, so the slowest subscriber wins.
\
\ share ( out n -- out1 ... outN )
\   Sends each message to one output, round-robin.
\
\ Workers are fixed words loaded in every thread; no
\ user xt crosses threads. Input ports and the moved
\ source output port are copied start arguments.
\
\ Per-thread worker scratch (one worker per thread).
variable w-a variable w-n variable w-s
variable w-o variable w-b variable w-w

: cell-out-width ( p -- w )
	check-out dup ch-kind ch@ kind-cells <> if
		err-wrong-port throw
	then
	ch-width ch@ ;

\ -- Worker scratch: pop n ports into array --
: (worker-ins) ( in1..inN n -- )
	w-n !
	w-n @ cells allocate throw w-a !
	w-n @ 0 do
		w-a @ w-n @ 1- i - cells + !
	loop ;

\ -- merge worker --
: merge-loop ( a n o -- )
	0 0 0 {: a n o m j p :}
	n to m
	begin
		m 0>
	while
		m 0 do a i cells + @ loop
		m select to j
		a j cells + @ to p
		p closed? if
			a m 1- cells + @ a j cells + !
			m 1- to m
		else
			p recv o send
		then
	repeat
	0 o close
	a free throw ;

: merge-worker ( o1 out1..outN n -- )
	(worker-ins)
	w-o !
	w-a @ w-n @ w-o @ merge-loop ;

\ -- broadcast worker --
: broadcast-loop ( a n src buf w -- )
	{: a n src buf w :}
	begin
		src 1 select drop
		src closed? if
			n 0 do a i cells + @ 0 swap close loop
			-1
		else
			src recv
			buf w store-to
			n 0 do
				buf w load-from
				a i cells + @ send
			loop
			0
		then
	until
	buf free throw
	a free throw ;

: broadcast-worker ( o1 out1..outN n -- )
	(worker-ins)
	w-s !
	w-s @ cell-out-width w-w !
	w-w @ cells allocate throw w-b !
	w-a @ w-n @ w-s @ w-b @ w-w @ broadcast-loop ;

\ -- share worker --
: share-loop ( a n src -- )
	0 {: a n src k :}
	begin
		src 1 select drop
		src closed? if
			n 0 do a i cells + @ 0 swap close loop
			-1
		else
			src recv
			a k cells + @ send
			k 1+ n mod to k
			0
		then
	until
	a free throw ;

: share-worker ( o1 out1..outN n -- )
	(worker-ins)
	w-s !
	w-a @ w-n @ w-s @ share-loop ;

\ -- Operators in the caller thread --
: merge ( out1 ... outN n -- out )
	0 0 0 0 {: n a w oi oo :}
	n 1 < if -24 throw then
	n cells allocate throw to a
	n 0 do
		a n 1- i - cells + !
	loop
	a @ cell-out-width to w
	n 1 do
		a i cells + @ cell-out-width w <> if
			-259 throw
		then
	loop
	1 w channel to oo to oi
	oi
	n 0 do a i cells + @ loop
	n
	n 2 +
	s" merge-worker" thread drop
	a free throw
	oo ;

: broadcast ( out n -- out1 ... outN )
	0 0 0 {: s n ia oa w :}
	n 1 < if -24 throw then
	s cell-out-width to w
	n cells allocate throw to ia
	n cells allocate throw to oa
	n 0 do
		1 w channel
		oa i cells + !
		ia i cells + !
	loop
	s
	n 0 do ia i cells + @ loop
	n
	n 2 +
	s" broadcast-worker" thread drop
	ia free throw
	n 0 do oa i cells + @ loop
	oa free throw ;

: share ( out n -- out1 ... outN )
	0 0 0 {: s n ia oa w :}
	n 1 < if -24 throw then
	s cell-out-width to w
	n cells allocate throw to ia
	n cells allocate throw to oa
	n 0 do
		1 w channel
		oa i cells + !
		ia i cells + !
	loop
	s
	n 0 do ia i cells + @ loop
	n
	n 2 +
	s" share-worker" thread drop
	ia free throw
	n 0 do oa i cells + @ loop
	oa free throw ;
