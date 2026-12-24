require dodo/messaging.4th
\ Example 03: merge, broadcast and share operators.
\
\ Operators work on cells channels. Each creates its
\ output channel(s) of capacity 1, moves the source
\ output port to a worker and returns output port(s).
\
\ merge ( out1 ... outN n cap -- out )
\   Reads all inputs with select (oldest ready first)
\   and sends each message on out. Closes out when all
\   input has closed and drained.
\
\ broadcast ( out n cap -- out1 ... outN )
\   Copies each message to every output; sending blocks
\   while an output buffer is full (backpressure).
\
\ share ( out n cap -- out1 ... outN )
\   Sends each message to one output, round-robin.
\
\ Closing a source input port ends the worker, which
\ closes its output input ports; output ports drain and
\ report closed?.

variable in1 variable in2
variable out1 variable out2 variable out3

\ merge: two sources with 1,2 and 3 become 1,2,3
2 1 channel out1 ! in1 !
1 1 channel out2 ! in2 !
1 in1 @ send
2 in1 @ send
0 in1 @ close
3 in2 @ send
0 in2 @ close
out1 @ out2 @ 2 1 merge out3 !
." merge: "
out3 @ recv . out3 @ recv . out3 @ recv . cr

\ broadcast: one source reaches two outputs
2 1 channel out1 ! in1 !
7 in1 @ send
0 in1 @ close
out1 @ 2 1 broadcast out3 ! out2 !
." broadcast A: " out2 @ recv . cr
." broadcast B: " out3 @ recv . cr

\ share: 7 goes to the first output, 8 to the second
2 1 channel out1 ! in1 !
7 in1 @ send
8 in1 @ send
0 in1 @ close
out1 @ 2 1 share out3 ! out2 !
." share A: " out2 @ recv . cr
." share B: " out3 @ recv . cr
