require dodo/messaging.4th
\ Example 05: a thread owns and closes output ports.
\
\ A thread owns output ports created in it and output
\ ports moved to it by start arguments or messages.
\ On normal exit it closes them with reason 0; on an
\ uncaught throw it closes them with the throw code.
\
\ First, out1 is moved to a worker that drops its arg
\ and exits normally: out1 closes with reason 0. A
\ buffered message is still delivered before closed?
\ turns true. The main thread keeps the cell only to
\ observe it; the worker is the owner.
\
\ Second, another out1 is moved to a worker that throws
\ -77: join returns -77; out1 closes with reason -77.

variable in1 variable out1 variable tid

1 1 channel out1 ! in1 !
42 in1 @ send
out1 @ 1
s" drop" thread tid !
tid @ join ." normal join " . cr
out1 @ closed? ." before drain " . cr
out1 @ recv ." drained " . cr
out1 @ closed? ." after drain " . cr
out1 @ reason ." reason " . cr

1 1 channel out1 ! in1 !
out1 @ 1
s" -77 throw" thread tid !
tid @ join ." thrown join " . cr
out1 @ closed? ." closed after throw " . cr
out1 @ reason ." throw reason " . cr
