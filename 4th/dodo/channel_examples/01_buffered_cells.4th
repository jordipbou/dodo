require dodo/messaging.4th
\ Example 01: buffered cells channel.
\
\ A channel is created with a capacity and a width in
\ cells: ( capacity width -- in out ).
\   capacity 2: two messages can wait in the buffer;
\     a third send would block until one is received.
\   width 1: each message is one cell (a number).
\ The input port is the send end; the output port is
\ the receive end. Keep in1, give out1 to the user.

variable in1 variable out1

\ Create the channel: out1 is receive, in1 is send.
2 1 channel out1 ! in1 !

\ send copies the value into the channel's buffer.
\ Neither send blocks: capacity is 2 and two messages
\ are sent.
10 in1 @ send
20 in1 @ send

\ close takes a reason cell and the input port. 0 means
\ normal completion. Buffered messages are delivered
\ before the channel counts as closed.
0 in1 @ close

\ recv takes messages in arrival order.
out1 @ recv . cr
out1 @ recv . cr

\ closed? is true only after the buffer is drained.
out1 @ closed? . cr

\ reason reports the cell passed to close (0 here).
out1 @ reason . cr
