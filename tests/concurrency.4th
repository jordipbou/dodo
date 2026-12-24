require dodo/messaging.4th
\ DODO threads smoke test.

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: wait-closed ( out -- )
	begin dup closed? until drop ;
: finish ( -- )
	." DODO-CONCURRENCY-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;

variable in1 variable out1
variable in2 variable out2
variable inb variable outb
variable inf variable outf
variable tid variable tid2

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


\ join rejects zero, unknown and already-joined handles
0 ' join catch -24 = check
0
s" " thread tid !
tid @ join 0= check
tid @ ' join catch -24 = check

\ close wakes a receiver blocked on an empty channel
0 1 channel out1 ! in1 !
1 1 channel out2 ! in2 !
out1 @ in2 @ 2
s" : t {: o q :} 7 q send o recv ; t"
thread tid !
out2 @ recv 7 = check
20 ms
0 in1 @ close
tid @ join -256 = check
out1 @ closed? check
out1 @ reason 0= check

\ close wakes a sender blocked on a full channel
1 1 channel out1 ! in1 !
1 1 channel out2 ! in2 !
7 in1 @ send
in1 @ in2 @ 2
s" : t {: q r :} 9 r send 8 q send ; t"
thread tid !
out2 @ recv 9 = check
20 ms
0 in1 @ close
tid @ join -256 = check
out1 @ recv 7 = check
out1 @ closed? check

\ A second receiver on a blocked port throws -258
0 1 channel out1 ! in1 !
1 1 channel out2 ! in2 !
out1 @ in2 @ 2
s" : t {: o q :} 7 q send o recv ; t"
thread tid !
out2 @ recv 7 = check
20 ms
out1 @ ' recv catch -258 = check
0 in1 @ close
tid @ join -256 = check

\ Bytes channel across threads
1 8 channel-bytes outb ! inb !
outb @ 1
s" recv-bytes swap c@ 104 = invert throw"
thread tid !
s" hello" inb @ send-bytes
tid @ join 0= check
outb @ closed? check

\ Float channel across threads
1 channel-float outf ! inf !
outf @ 1
s" recv-float 1.5e f- fabs 0.01e f< 0= throw"
thread tid !
1.5e inf @ send-float
tid @ join 0= check

\ Two workers send concurrently to one channel
1 1 channel out1 ! in1 !
in1 @ 1
s" 11 swap send" thread tid !
in1 @ 1
s" 22 swap send" thread tid2 !
out1 @ recv out1 @ recv + 33 = check
tid @ join 0= check
tid2 @ join 0= check

\ Nested thread creation and throw propagation
0 s\" 0 s\" -5 throw\" thread join throw"
thread join -5 = check

\ detach forbids join and lets worker clean up
0
s" 10 ms" thread tid !
tid @ detach
tid @ ' join catch -24 = check
30 ms

\ repeated thread create/join/free
: stress-threads ( -- )
	5 0 do
		0 s" 1 1 + 2 = invert throw" thread join 0= check
	loop ;
stress-threads

finish
