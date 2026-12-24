require dodo/messaging.4th
\ DODO channels smoke test (layer 1).

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-CHANNELS-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;
: noev ( i flag -- ) 0= check 0= check ;
: wait-closed ( out -- )
	begin dup closed? until drop ;
: found0 ( i flag -- ) check 0= check ;

variable in1 variable out1
variable in2 variable out2
variable in3 variable out3
variable incopy
variable inb variable outb
variable bu variable bc
variable inf variable outf
variable ina variable outa
variable inb2
variable tid

: got= ( x flag expected -- )
	>r 0= if -1 throw then r> = check ;
: got-byte ( caddr u flag -- )
	0= if -1 throw then
	dup 2 = check
	swap c@ 97 = check
	drop ;
[DEFINED] try-recv-float [IF]
: fcheck ( flag -- ) ( F: r -- )
	0= if -1 throw then
	1.5e f- fabs 0.0001e f< check ;
[THEN]

\ Cells channel: close buffered, drain, send closed
2 1 channel out1 ! in1 !
10 in1 @ send
20 in1 @ send
7 in1 @ close
out1 @ closed? 0= check
out1 @ reason 7 = check
out1 @ recv 10 = check
out1 @ recv 20 = check
out1 @ closed? check
out1 @ reason 7 = check
99 in1 @ ' send catch err-closed = check

\ Multi-cell width stack order
1 3 channel out2 ! in2 !
11 22 33 in2 @ send
out2 @ recv 33 = check
22 = check
11 = check

\ Close through an input-port copy
1 1 channel out3 ! in3 !
in3 @ incopy !
0 incopy @ close
out3 @ closed? check
5 in3 @ ' send catch err-closed = check

\ Bytes channel: copy, borrowed receive, oversized send
2 4 channel-bytes outb ! inb !
s" abcd" inb @ send-bytes
s" xy" inb @ send-bytes
outb @ recv-bytes bc ! bu !
bc @ 4 = check
bu @ c@ 97 = check
bu @ 3 + c@ char d = check
outb @ recv-bytes bc ! bu !
bc @ 2 = check
bu @ c@ char x = check
bu @ 1 + c@ char y = check
s" abcde" inb @ ' send-bytes catch
err-bytes-too-large = check

\ Select: oldest pending, close after drain, omit
2 1 channel out1 ! in1 !
2 4 channel-bytes outb ! inb !
5 in1 @ send
s" hi" inb @ send-bytes
out1 @ outb @ 2 select 0 = check
out1 @ recv 5 = check
out1 @ outb @ 2 select 1 = check
outb @ recv-bytes bc ! bu !
bc @ 2 = check
6 in1 @ send
7 in1 @ send
9 in1 @ close
out1 @ outb @ 2 select 0 = check
out1 @ recv 6 = check
out1 @ outb @ 2 select 0 = check
out1 @ recv 7 = check
out1 @ outb @ 2 select 0 = check
out1 @ closed? check
out1 @ reason 9 = check
0 inb @ close
out1 @ outb @ 2 select 0 = check
outb @ 1 select 0 = check
outb @ closed? check
outb @ reason 0 = check

\ Float channel when the capability exists
[DEFINED] channel-float [IF]
2 channel-float outf ! inf !
1.5e inf @ send-float
outf @ recv-float
1.5e f- fabs 0.0001e f< check
1.5e inf @ try-send-float check
outf @ try-recv-float fcheck
[THEN]

\ Port handle travels in a cells message
1 1 channel outa ! ina !
1 1 channel outb ! inb !
inb @ ina @ send
outa @ recv inb2 !
42 inb2 @ send
outb @ recv 42 = check

\ Freeing a channel from either end
2 1 channel channel-free drop
2 1 channel swap channel-free drop

\ Closing the output port cancels the channel
1 1 channel out1 ! in1 !
0 out1 @ close
out1 @ closed? check
5 in1 @ ' send catch err-closed = check

\ try-send, try-recv and bytes/float variants
1 1 channel out1 ! in1 !
out1 @ try-recv 0= check
10 in1 @ try-send check
20 in1 @ try-send 0= check
out1 @ try-recv 10 got=
try-send check
out1 @ try-recv 20 got=
0 in1 @ close
out1 @ try-recv 0= check

2 4 channel-bytes outb ! inb !
s" ab" inb @ try-send-bytes check
outb @ try-recv-bytes got-byte

\ poll and select-timeout
1 1 channel out1 ! in1 !
out1 @ 1 poll noev
0 in1 @ close
out1 @ 1 poll found0
out1 @ 1 10 select-timeout found0
1 1 channel out1 ! in1 !
in1 @ 1
s" : t {: q :} 20 ms 7 q send ; t" thread tid !
out1 @ 1 200 select-timeout found0
out1 @ recv 7 = check
tid @ join 0= check

\ Invalid sizes and wrong port direction
2 0 ' channel catch -24 = check
2 0 ' channel-bytes catch -24 = check
0 outb @ ' send catch err-wrong-port = check

\ repeated create/send/recv/close/free
: stress-channels ( -- )
	50 0 do
		2 1 channel out1 ! in1 !
		42 in1 @ send
		out1 @ recv 42 = check
		0 in1 @ close
		out1 @ channel-free
	loop ;
stress-channels

finish
