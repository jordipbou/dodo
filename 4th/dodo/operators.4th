\ DODO channel operators: merge, broadcast and share.
\
\ Each operator creates output channel(s) same kind and
\ width as its input, spawns a worker thread and
\ returns output port(s); capacity is an argument.
\ Blocking worker sends give backpressure.
\
\ merge ( out1 ... outN n cap -- out )
\ broadcast ( out n cap -- out1 ... outN )
\ share ( out n cap -- out1 ... outN )
\
\ merge reads all inputs with select (oldest ready),
\ sends to one output and closes it when all close.
\ broadcast copies every message to every output; share
\ round-robins. Covers cells, bytes and float channels
\ (no mixed kinds).
\
\ Workers are fixed words in every thread; no user xt
\ crosses threads. Input ports and the moved source
\ output port are copied start arguments; workers are
\ detached.

\ Per-thread worker scratch (one worker per thread).
variable w-a variable w-n variable w-s
variable w-o variable w-b variable w-w
variable w-p variable w-l

: (register-ports) ( a n -- )
	{: a n :}
	(CHANNEL-LOCK)
	n 0 do a i cells + @ (PORT-REGISTER) loop
	(CHANNEL-UNLOCK) ;

: (register-port) ( p -- )
	(CHANNEL-LOCK) (PORT-REGISTER) (CHANNEL-UNLOCK) ;

: (out-shape) ( p -- kind w )
	check-out dup ch-kind ch@ swap ch-width ch@ ;

: (make-out) ( cap w kind -- in out )
	{: c w k :}
	k kind-cells = if
		c w channel
	else
		k kind-bytes = if
			c w channel-bytes
		else
			k kind-float = if
				c channel-float
			else
				-259 throw
			then
		then
	then ;

\ -- Worker scratch: pop n ports into array --
: (worker-ins) ( in1..inN n -- )
	w-n !
	w-n @ cells allocate throw w-a !
	w-n @ 0 do
		w-a @ w-n @ 1- i - cells + !
	loop ;

\ -- merge worker (generic rx/sx xt pairs) --
: merge-loop ( a n o rx sx -- )
	0 0 0 {: a n o rx sx m j p :}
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
			p rx execute
			o sx execute
		then
	repeat
	0 o close
	a free throw ;

: merge-worker ( o1 out1..outN n -- )
	(worker-ins) w-o !
	w-a @ w-n @ w-o @ ['] recv ['] send merge-loop ;

: merge-bytes-worker ( o1 out1..outN n -- )
	(worker-ins) w-o !
	w-a @ w-n @ w-o @
	['] recv-bytes ['] send-bytes merge-loop ;

: merge-float-worker ( o1 out1..outN n -- )
	(worker-ins) w-o !
	w-a @ w-n @ w-o @
	['] recv-float ['] send-float merge-loop ;

\ -- broadcast workers --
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
	(worker-ins) w-s !
	w-s @ (out-shape) swap drop w-w !
	w-w @ cells allocate throw w-b !
	w-a @ w-n @ w-s @ w-b @ w-w @ broadcast-loop ;

: broadcast-bytes-loop ( a n src -- )
	{: a n src :}
	begin
		src 1 select drop
		src closed? if
			n 0 do a i cells + @ 0 swap close loop
			-1
		else
			src recv-bytes w-l ! w-p !
			n 0 do
				w-p @ w-l @ a i cells + @ send-bytes
			loop
			0
		then
	until
	a free throw ;

: broadcast-bytes-worker ( o1 out1..outN n -- )
	(worker-ins) w-s !
	w-a @ w-n @ w-s @ broadcast-bytes-loop ;

: broadcast-float-loop ( a n src -- )
	{: a n src :}
	begin
		src 1 select drop
		src closed? if
			n 0 do a i cells + @ 0 swap close loop
			-1
		else
			src recv-float
			n 0 do
				i n 1- < if fdup then
				a i cells + @ send-float
			loop
			0
		then
	until
	a free throw ;

: broadcast-float-worker ( o1 out1..outN n -- )
	(worker-ins) w-s !
	w-a @ w-n @ w-s @ broadcast-float-loop ;

\ -- share workers --
: share-loop ( a n src rx sx -- )
	0 {: a n src rx sx k :}
	begin
		src 1 select drop
		src closed? if
			n 0 do a i cells + @ 0 swap close loop
			-1
		else
			src rx execute
			a k cells + @ sx execute
			k 1+ n mod to k
			0
		then
	until
	a free throw ;

: share-worker ( o1 out1..outN n -- )
	(worker-ins) w-s !
	w-a @ w-n @ w-s @ ['] recv ['] send share-loop ;

: share-bytes-worker ( o1 out1..outN n -- )
	(worker-ins) w-s !
	w-a @ w-n @ w-s @
	['] recv-bytes ['] send-bytes share-loop ;

: share-float-worker ( o1 out1..outN n -- )
	(worker-ins) w-s !
	w-a @ w-n @ w-s @
	['] recv-float ['] send-float share-loop ;

\ -- Operators in the caller thread --
: merge ( out1 ... outN n cap -- out )
	0 0 0 0 0 {: n cap a k w oi oo :}
	n 1 < if err-invalid throw then
	cap 0< if err-invalid throw then
	n cells allocate throw to a
	n 0 do
		a n 1- i - cells + !
	loop
	a @ (out-shape) to w to k
	n 1 > if
		n 1 do
			a i cells + @ (out-shape)
			w <> if drop -259 throw then
			k <> if -259 throw then
		loop
	then
	cap w k (make-out) to oo to oi
	oi (register-port)
	oi
	n 0 do a i cells + @ loop
	n
	n 2 +
	k kind-cells = if
		s" merge-worker"
	else
		k kind-bytes = if
			s" merge-bytes-worker"
		else
			s" merge-float-worker"
		then
	then
	thread detach
	a free throw
	oo ;

: broadcast ( out n cap -- out1 ... outN )
	0 0 0 0 {: s n cap ia oa k w :}
	n 1 < if err-invalid throw then
	cap 0< if err-invalid throw then
	s (out-shape) to w to k
	n cells allocate throw to ia
	n cells allocate throw to oa
	n 0 do
		cap w k (make-out)
		oa i cells + !
		ia i cells + !
	loop
	ia n (register-ports)
	s
	n 0 do ia i cells + @ loop
	n
	n 2 +
	k kind-cells = if
		s" broadcast-worker"
	else
		k kind-bytes = if
			s" broadcast-bytes-worker"
		else
			s" broadcast-float-worker"
		then
	then
	thread detach
	ia free throw
	n 0 do oa i cells + @ loop
	oa free throw ;

: share ( out n cap -- out1 ... outN )
	0 0 0 0 {: s n cap ia oa k w :}
	n 1 < if err-invalid throw then
	cap 0< if err-invalid throw then
	s (out-shape) to w to k
	n cells allocate throw to ia
	n cells allocate throw to oa
	n 0 do
		cap w k (make-out)
		oa i cells + !
		ia i cells + !
	loop
	ia n (register-ports)
	s
	n 0 do ia i cells + @ loop
	n
	n 2 +
	k kind-cells = if
		s" share-worker"
	else
		k kind-bytes = if
			s" share-bytes-worker"
		else
			s" share-float-worker"
		then
	then
	thread detach
	ia free throw
	n 0 do oa i cells + @ loop
	oa free throw ;
