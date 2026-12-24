require dodo/messaging.4th
\ Example 04: select blocks until a port is ready.
\
\ select takes output ports and a count:
\ ( out1 ... outN n -- i ). It returns the 0-based
\ of the port with the oldest pending message, or waits
\ when none has a message or close event.
\
\ A worker sleeps 50 ms then sends 7. The main thread
\ waits in select until that send broadcasts a wakeup;
\ then it receives the message.
\
\ MS is the FACILITY millisecond delay and is available
\ because the worker bootstraps a full Forth.

variable in1 variable out1 variable tid

1 1 channel out1 ! in1 !

in1 @ 1
s" : t {: q :} 50 ms 7 q send ; t"
thread tid !

out1 @ 1 select ." ready index " . cr
out1 @ recv ." received " . cr
tid @ join ." join returned " . cr
