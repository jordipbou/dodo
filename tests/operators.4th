\ DODO channel operators smoke test.

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-OPERATORS-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;

variable in1 variable out1
variable in2 variable out2
variable in3 variable out3

\ merge two preloaded, closed sources
2 1 channel out1 ! in1 !
1 1 channel out2 ! in2 !
10 in1 @ send
20 in1 @ send
0 in1 @ close
30 in2 @ send
0 in2 @ close
out1 @ out2 @ 2 merge out3 !
out3 @ recv 10 = check
out3 @ recv 20 = check
out3 @ recv 30 = check
begin out3 @ closed? until
out3 @ reason 0= check

\ broadcast copies each message to both outputs
3 1 channel out1 ! in1 !
10 in1 @ send
20 in1 @ send
0 in1 @ close
out1 @ 2 broadcast out3 ! out2 !
out2 @ recv 10 = check
out3 @ recv 10 = check
out2 @ recv 20 = check
out3 @ recv 20 = check
begin out2 @ closed? until
begin out3 @ closed? until

\ share round-robins messages over the outputs
3 1 channel out1 ! in1 !
10 in1 @ send
20 in1 @ send
0 in1 @ close
out1 @ 2 share out3 ! out2 !
out2 @ recv 10 = check
out3 @ recv 20 = check
begin out2 @ closed? until
begin out3 @ closed? until

finish
