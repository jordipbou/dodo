\ DODO concurrency contexts smoke test.

variable failed 0 failed !
: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-CONCURRENCY-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;

variable c1 variable c2

context-new c1 !
context-new c2 !
c1 @ 0<> check
c2 @ 0<> check
c1 @ c2 @ <> check

\ Helper inside each context: throw unless true
s" : need0 0= if -1 throw then ;"
c1 @ context-eval 0= check
s" : need0 0= if -1 throw then ;"
c2 @ context-eval 0= check

\ Loops and locals work in each context
s" : s 0 10 0 do i + loop ;"
c1 @ context-eval 0= check
s" s 45 = need0"
c1 @ context-eval 0= check
s" : f {: a :} a 1+ ;"
c2 @ context-eval 0= check
s" 4 f 5 = need0"
c2 @ context-eval 0= check

\ Definitions and dictionaries are isolated
s" variable x 7 x ! : getx x @ ;"
c1 @ context-eval 0= check
s" getx"
c2 @ context-eval -13 = check
s" getx 7 = need0"
c1 @ context-eval 0= check
s" : getx 99 ; getx 99 = need0"
c2 @ context-eval 0= check

\ Uncaught throw returns its code; both stay usable
s" -123 throw"
c1 @ context-eval -123 = check
s" 1 2 + 3 = need0"
c1 @ context-eval 0= check
s" 4 f 5 = need0"
c2 @ context-eval 0= check

\ Caught throw inside the context returns no error
s" : b -77 throw ;"
c1 @ context-eval 0= check
s" ' b catch -77 = need0"
c1 @ context-eval 0= check

\ Outer CATCH stays intact across a context throw
: inner-throw ( -- n )
	s" -5 throw" c1 @ context-eval ;
: outer-probe ( -- n )
	inner-throw drop
	-66 throw ;
inner-throw -5 = check
' outer-probe catch -66 = check

\ A context itself can create and use another context
s" variable c3"
c1 @ context-eval 0= check
s" : mk3 context-new c3 ! ;"
c1 @ context-eval 0= check
s" mk3"
c1 @ context-eval 0= check
s" c3 @ need0"
c1 @ context-eval 0= check
s\" : b3 s\" -9 throw\" c3 @ context-eval ;"
c1 @ context-eval 0= check
s" b3 -9 = need0"
c1 @ context-eval 0= check

\ Nested CATCH inside c1 sees b3's returned error
s" : t3 ['] b3 catch 2drop -8 throw ;"
c1 @ context-eval 0= check
s" ' t3 catch -8 = need0"
c1 @ context-eval 0= check

s" c3 @ context-free"
c1 @ context-eval 0= check
s" 1 2 + 3 = need0"
c1 @ context-eval 0= check
s" 4 f 5 = need0"
c2 @ context-eval 0= check

c1 @ context-free
c2 @ context-free

finish
