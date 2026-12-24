require dodo/messaging.4th
\ DODO timer source smoke test.

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: wait-closed ( out -- )
	begin dup closed? until drop ;
: finish ( -- )
	." DODO-SOURCES-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;
variable out

\ one-shot timer sends tick 1 and closes normally
10 1 1 timer out !
out @ recv 1 = check
out @ wait-closed
out @ reason 0= check

\ periodic timer sends 1,2,3 then closes
10 3 2 timer out !
out @ recv 1 = check
out @ recv 2 = check
out @ recv 3 = check
out @ wait-closed
out @ reason 0= check

\ closing the output cancels the timer
1000 5 1 timer out !
0 out @ close
out @ closed? check
out @ reason 0= check

\ closing output after a tick stops later ticks
100 3 1 timer out !
out @ recv 1 = check
0 out @ close
out @ closed? check
out @ reason 0= check
30 ms

finish
