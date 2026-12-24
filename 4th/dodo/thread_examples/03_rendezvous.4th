require dodo/messaging.4th
\ Example 03: capacity 0 is a rendezvous.
\
\ With capacity 0 there is no buffer: send and recv
\ must meet. The worker owns an output port and blocks
\ in recv. The main thread's send blocks until the
\ receiver takes the value; both then continue.
\
\ The output port was moved to the worker as a start
\ argument. When the worker exits normally it closes
\ its owned output port with reason 0.
\
\ The main thread keeps out1 only as an observation
\ handle; after join it checks closed? and reason.

variable in1 variable out1 variable tid

0 1 channel out1 ! in1 !

out1 @ 1
s" recv 9 = invert throw" thread tid !

9 in1 @ send
." send returned after recv" cr
tid @ join ." join returned " . cr
out1 @ closed? ." closed? " . cr
out1 @ reason ." reason " . cr
