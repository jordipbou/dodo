require dodo/messaging.4th
\ Example 02: take, scan and partition stages.
\
\ take ( node n width -- node ) passes at most n msgs
\ and drops later inputs (width is used to drop).
\
\ scan ( node init xt -- node ) is scalar: xt is
\ ( acc x -- acc' ); each accumulated value is emitted.
\
\ partition ( node n -- node ) groups n single-cell
\ inputs into one n-cell output. A trailing incomplete
\ group is dropped when the source completes.
\
\ Stages wrap a sink just like map/filter; tx-cells
\ feeds a memory array and completes the pipeline.
\ Completion frees the nodes and their stage state.

variable sum 0 sum !
: add ( x -- ) sum @ + sum ! ;
: sum2 ( a b -- ) + sum +! ;

create vals 1 , 2 , 3 , 4 , 5 ,

\ take two values from 1..5
0 sum !
vals 5 1 ' add sink 2 1 take tx-cells
." take sum = " sum @ . cr

\ scan + over 1,2,3 emits 1,3,6
0 sum !
vals 3 1 ' add sink 0 ' + scan tx-cells
." scan sum = " sum @ . cr

\ partition pairs from 1..5: (1,2) and (3,4); 5 dropped
0 sum !
vals 5 1 ' sum2 sink 2 partition tx-cells
." partition sum = " sum @ . cr
