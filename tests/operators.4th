require dodo/messaging.4th
\ DODO channel operators smoke test.

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: wait-closed ( out -- )
	begin dup closed? until drop ;
: finish ( -- )
	." DODO-OPERATORS-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;

variable in1 variable out1
variable in2 variable out2
variable in3 variable out3
variable inb variable outb
variable bu variable bc
variable inf variable outf variable fo
fvariable fgot
: feq ( F: a b -- flag ) f- fabs 0.0001e f< ;

\ merge two preloaded, closed sources
2 1 channel out1 ! in1 !
1 1 channel out2 ! in2 !
10 in1 @ send
20 in1 @ send
0 in1 @ close
30 in2 @ send
0 in2 @ close
out1 @ out2 @ 2 2 merge out3 !
out3 @ recv 10 = check
out3 @ recv 20 = check
out3 @ recv 30 = check
out3 @ wait-closed
out3 @ reason 0= check

\ broadcast copies each message to both outputs
3 1 channel out1 ! in1 !
10 in1 @ send
20 in1 @ send
0 in1 @ close
out1 @ 2 1 broadcast out3 ! out2 !
out2 @ recv 10 = check
out3 @ recv 10 = check
out2 @ recv 20 = check
out3 @ recv 20 = check
out2 @ wait-closed
out3 @ wait-closed

\ share round-robins messages over the outputs
3 1 channel out1 ! in1 !
10 in1 @ send
20 in1 @ send
0 in1 @ close
out1 @ 2 1 share out3 ! out2 !
out2 @ recv 10 = check
out3 @ recv 20 = check
out2 @ wait-closed
out3 @ wait-closed

\ broadcasts bytes messages to two outputs
2 4 channel-bytes outb ! inb !
s" ab" inb @ send-bytes
s" cd" inb @ send-bytes
0 inb @ close
outb @ 2 1 broadcast out3 ! out2 !
out2 @ recv-bytes bc ! bu !
bc @ 2 = check
bu @ c@ 97 = check
out3 @ recv-bytes bc ! bu !
bc @ 2 = check
bu @ c@ 97 = check
out2 @ recv-bytes bc ! bu !
bc @ 2 = check
bu @ c@ 99 = check
out3 @ recv-bytes bc ! bu !
bc @ 2 = check
bu @ c@ 99 = check
out2 @ wait-closed
out3 @ wait-closed

\ merge float channel into one output
2 channel-float outf ! inf !
1.5e inf @ send-float
2.5e inf @ send-float
0 inf @ close
outf @ 1 1 merge fo !
fo @ recv-float fgot f!
fgot f@ 1.5e feq check
fo @ recv-float fgot f!
fgot f@ 2.5e feq check
fo @ wait-closed

\ share float channel round-robin
2 channel-float outf ! inf !
1.5e inf @ send-float
2.5e inf @ send-float
0 inf @ close
outf @ 2 1 share out3 ! out2 !
out2 @ recv-float fgot f!
fgot f@ 1.5e feq check
out3 @ recv-float fgot f!
fgot f@ 2.5e feq check
out2 @ wait-closed
out3 @ wait-closed

\ worker error closes all output input ports
2 1 channel out1 ! in1 !
7 in1 @ send
0 in1 @ close
out1 @ 2 0 broadcast out3 ! out2 !
0 out2 @ close
out3 @ wait-closed
out3 @ reason -256 = check

finish
