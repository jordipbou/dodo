require dodo/messaging.4th
\ Example 02: a worker thread sends through a channel.
\
\ channel creates an input (send) port and an output
\ (recv) port. Input ports can be copied, so the main
\ thread keeps in1 and passes a copy to the worker.
\
\ The worker sends 7 then 8 on its copied port. The
\ channel has capacity 1, so the second send blocks
\ until the main thread receives the first message.
\ The second recv frees the slot and wakes that send.
\
\ The word t takes its port as local q. Main recv
\ thread blocks while empty; join waits for the worker.

variable in1 variable out1 variable tid

1 1 channel out1 ! in1 !

in1 @ 1
s" : t {: q :} 7 q send 8 q send ; t"
thread tid !

out1 @ recv ." first: " . cr
out1 @ recv ." second: " . cr
tid @ join ." join returned " . cr
