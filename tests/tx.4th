require dodo/messaging.4th
\ DODO transducers smoke test.

variable failed 0 failed !
variable sum 0 sum !
variable result 0 result !
: check ( flag -- ) 0= if 1 failed +! then ;
: finish ( -- )
	." DODO-TX-"
	failed @ 0= if ." OK" else ." FAILED" then
	cr
;
: add ( x -- ) sum @ + sum ! ;
: diff ( a b -- ) - result ! ;
: sum2 ( a b -- ) + sum +! ;
: even? ( x -- x flag ) dup 2 mod 0= ;
: big? ( a b -- a b flag ) 2dup + 5 > ;

create arr 3 , 4 , 5 ,
0 sum !
arr 3 1 ' add sink ' 1+ map tx-cells
sum @ 15 = check

create one 3 ,
0 sum !
one 1 1 ' add sink ' 1+ map ' 2* map tx-cells
sum @ 7 = check

create pair 2 , 3 ,
pair 1 2 ' diff sink ' swap map tx-cells
result @ 1 = check

create nums 1 , 2 , 3 , 4 ,
0 sum !
nums 4 1 ' add sink ' even? 1 filter tx-cells
sum @ 6 = check

create pairs 1 , 2 , 4 , 5 ,
0 sum !
pairs 2 2 ' sum2 sink ' big? 2 filter tx-cells
sum @ 9 = check

0 sum !
arr 0 1 ' add sink tx-cells
sum @ 0= check

variable in1 variable out1
variable in2 variable out2
4 1 channel out1 ! in1 !
4 1 channel out2 ! in2 !
10 in1 @ send
11 in1 @ send
12 in1 @ send
13 in1 @ send
0 in1 @ close
out1 @
in2 @ tx-to-port ' 1+ map ' even? 1 filter
tx-run
out2 @ recv 11 = check
out2 @ recv 13 = check
out2 @ closed? check
out2 @ reason 0= check

\ Library stages: take, scan, partition
create six 1 , 2 , 3 , 4 , 5 , 6 ,
0 sum !
six 6 1 ' add sink 2 1 take tx-cells
sum @ 3 = check

create seq 1 , 2 , 3 ,
0 sum !
seq 3 1 ' add sink 0 ' + scan tx-cells
sum @ 10 = check

create five 1 , 2 , 3 , 4 , 5 ,
0 sum !
five 5 1 ' sum2 sink 2 partition tx-cells
sum @ 10 = check

finish
