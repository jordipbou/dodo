\ DODO threads smoke test.

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-CONCURRENCY-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;

variable in1 variable out1
variable in2 variable out2
variable tid

\ A thread bootstraps its own Forth and joins normally
10 32 2
s" + 42 = invert throw" thread
join 0= check

\ It also has channels loaded
0
s" 1 1 channel swap 7 swap send recv 7 = invert throw"
thread
join 0= check

\ An uncaught throw returns its code from join
0
s" -77 throw" thread
join -77 = check

\ Normal exit closes an output port moved to the thread
1 1 channel out1 ! in1 !
42 in1 @ send
out1 @ 1
s" drop" thread tid !
tid @ join 0= check
out1 @ closed? 0= check
out1 @ recv 42 = check
out1 @ closed? check
out1 @ reason 0= check

\ Uncaught throw closes owned outputs with its code
1 1 channel out1 ! in1 !
out1 @ 1
s" -77 throw" thread tid !
tid @ join -77 = check
out1 @ closed? check
out1 @ reason -77 = check

\ Blocking send on a full channel wakes after recv
1 1 channel out1 ! in1 !
in1 @ 1
s" : t {: q :} 7 q send 8 q send ; t"
thread tid !
out1 @ recv 7 = check
out1 @ recv 8 = check
tid @ join 0= check

\ Capacity 0 rendezvous: send and recv block and meet
0 1 channel out1 ! in1 !
out1 @ 1
s" recv 9 = invert throw" thread tid !
9 in1 @ send
tid @ join 0= check
out1 @ closed? check
out1 @ reason 0= check

\ Select waits until another thread sends
1 1 channel out1 ! in1 !
in1 @ 1
s" : t {: q :} 50 ms 7 q send ; t"
thread tid !
out1 @ 1 select 0= check
out1 @ recv 7 = check
tid @ join 0= check

\ Output port moved in a message changes owner
1 1 channel out1 ! in1 !
1 1 channel out2 ! in2 !
out1 @ 1
s" recv recv 9 = invert throw" thread tid !
out2 @ in1 @ send
9 in2 @ send
tid @ join 0= check
out1 @ closed? check
out1 @ reason 0= check
out2 @ closed? check
out2 @ reason 0= check

finish
