\ DODO transducers: context-free stages for streams.
\
\ A pipeline is a linked list of nodes. Fields:
\   step, done, state, next, release.
\ Feeding values into a node calls its step word:
\   step ( x1..xn state next -- )
\ A step calls tx-emit 0, 1 or more times with data and
\ next; tx-emit runs the next node. The last node is a
\ sink. On source completion tx-complete calls
\ done ( state next -- ) to flush and complete next,
\ then releases/frees each node.
\
\ A stage wraps a downstream node, so Forth composition
\ reads right to left:
\   sink ' 1+ map ' 2* map    runs 2* then 1+
\ Stages know no channel or iterator. Adapters:
\   tx-cells ( addr n width node ) feeds memory cells
\   tx-to-port ( in -- node ) sends, closes on total
\   tx-run ( out node -- ) drains a port then completes
\ Library stages: map, filter, take, scan, partition.
\ A completed pipeline is consumed (nodes freed).

require locals.4th

\ -- Node layout --
0 constant tx-step
1 constant tx-done
2 constant tx-state
3 constant tx-next
4 constant tx-release

: node-step ( node -- xt ) tx-step cells + @ ;
: node-done ( node -- xt ) tx-done cells + @ ;
: node-state ( node -- x ) tx-state cells + @ ;
: node-next ( node -- n ) tx-next cells + @ ;
: node-release ( node -- xt ) tx-release cells + @ ;

: make-node ( next step done state release -- node )
	0 {: n s d a r t :}
	5 cells allocate throw to t
	n t tx-next cells + !
	s t tx-step cells + !
	d t tx-done cells + !
	a t tx-state cells + !
	r t tx-release cells + !
	t ;

: (free-state) ( state -- )
	free throw ;

\ -- Protocol dispatch --
: tx-emit ( x1..xn node -- )
	{: n :}
	n node-state n node-next n node-step execute ;

: tx-complete ( node -- )
	{: n :}
	n if
		n node-state n node-next n node-done execute
		n node-release ?dup if
			n node-state swap execute
		then
		n free throw
	then ;

\ -- Sink: calls xt ( y1..ym -- ) for each output --
: (sink-step) ( y1..ym state next -- )
	drop execute ;

: (sink-done) ( state next -- )
	2drop ;

: sink ( xt -- node )
	{: a :}
	0 ['] (sink-step) ['] (sink-done) a 0 make-node ;

\ -- Shared completion --
: (pass-done) ( state next -- )
	swap drop tx-complete ;

\ -- map: stage state is the stack transform xt --
: (map-step) ( x1..xn state next -- )
	>r execute r> tx-emit ;

: map ( node xt -- node )
	{: n a :}
	n ['] (map-step) ['] (pass-done) a 0 make-node ;

\ -- filter: predicate leaves inputs plus a flag --
: (filter-step) ( x1..xn state next -- )
	{: s nx :}
	s @ execute if
		nx tx-emit
	else
		s cell+ @ 0 do drop loop
	then ;

\ filter state: pred, width
: filter ( node xt width -- node )
	0 {: n a w s :}
	w 0 <= if -24 throw then
	2 cells allocate throw to s
	a s !
	w s cell+ !
	n ['] (filter-step) ['] (pass-done)
	s ['] (free-state) make-node ;

\ -- take: pass at most n messages, drop the rest --
: (take-step) ( x1..xn state next -- )
	{: s nx :}
	s @ 0> if
		s @ 1- s !
		nx tx-emit
	else
		s cell+ @ 0 do drop loop
	then ;

\ take state: remaining, width
: take ( node n width -- node )
	0 {: n k w s :}
	k 0< if -24 throw then
	w 0 <= if -24 throw then
	2 cells allocate throw to s
	k s !
	w s cell+ !
	n ['] (take-step) ['] (pass-done)
	s ['] (free-state) make-node ;

\ -- scan (scalar): emits each accumulated value --
\ xt has effect ( acc x -- acc' ).
: (scan-step) ( x state next -- )
	{: s nx :}
	s @ swap
	s cell+ @ execute
	dup s !
	nx tx-emit ;

\ scan state: acc, xt
: scan ( node init xt -- node )
	0 {: n v a s :}
	2 cells allocate throw to s
	v s !
	a s cell+ !
	n ['] (scan-step) ['] (pass-done)
	s ['] (free-state) make-node ;

\ -- partition: groups n inputs into n-cell output --
\ Incomplete trailing groups are dropped at completion.
: (partition-step) ( x state next -- )
	{: s nx :}
	s 2 cells + s @ cells + !
	s @ 1+ s !
	s @ s cell+ @ = if
		s 2 cells +
		s cell+ @ 0 do dup @ swap cell+ loop
		drop
		nx tx-emit
		0 s !
	then ;

\ partition state: count, width, buffer[width]
: partition ( node n -- node )
	0 {: nd k s :}
	k 0 <= if -24 throw then
	k 2 + cells allocate throw to s
	0 s !
	k s cell+ !
	nd ['] (partition-step) ['] (pass-done)
	s ['] (free-state) make-node ;

\ -- Sequence adapter: n messages of given width --
: tx-cells ( addr n width node -- )
	{: a n w p :}
	w 0 <= if -24 throw then
	n 0> if
		n 0 do
			a i w * cells +
			w 0 do dup @ swap cell+ loop
			drop
			p tx-emit
		loop
	then
	p tx-complete ;

\ -- Channel adapters (cells channels) --
: (port-sink-step) ( y1..ym state next -- )
	drop send ;

: (port-sink-done) ( state next -- )
	drop 0 swap close ;

: tx-to-port ( in -- node )
	{: p :}
	0 ['] (port-sink-step) ['] (port-sink-done)
	p 0 make-node ;

: tx-run ( out node -- )
	{: o p :}
	begin
		o 1 select drop
		o closed? if
			-1
		else
			o recv p tx-emit
			0
		then
	until
	p tx-complete ;
