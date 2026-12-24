require dodo/messaging.4th
\ Example 01: transducers over a sequence and channel.
\
\ Build a pipeline around a sink node. Stages wrap the
\ downstream node and run right to left:
\   sink ' add ' 1+ map ' even? 1 filter
\ feeds each value through filter, map and sink.
\ Filter takes ( node pred width -- node ); pred leaves
\ the input values plus a flag: ( x -- x flag ).
\
\ tx-cells ( addr n width node -- ) feeds n messages of
\ width cells from memory, then completes the pipeline.
\ Completion calls each stage's done word to flush.
\
\ tx-to-port makes a sink sending to a channel input
\ port, closing it on completion. tx-run drains a
\ source output port through a pipeline, then ends.
\
\ (1..6 filtered even => 2,4,6; mapped 1+ => 3,5,7)
\ has sum 15.

variable sum 0 sum !
: add ( x -- ) sum @ + sum ! ;
: even? ( x -- x flag ) dup 2 mod 0= ;
create six 1 , 2 , 3 , 4 , 5 , 6 ,

0 sum !
six 6 1 ' add sink ' 1+ map ' even? 1 filter tx-cells
." sequence sum = " sum @ . cr

\ The same pipeline over channels.
variable in1 variable out1
variable in2 variable out2
6 1 channel out1 ! in1 !
3 1 channel out2 ! in2 !
1 in1 @ send
2 in1 @ send
3 in1 @ send
4 in1 @ send
5 in1 @ send
6 in1 @ send
0 in1 @ close
out1 @
in2 @ tx-to-port ' 1+ map ' even? 1 filter
tx-run
out2 @ recv ." channel: " . cr
out2 @ recv . cr
out2 @ recv . cr
out2 @ closed? ." closed? " . cr
