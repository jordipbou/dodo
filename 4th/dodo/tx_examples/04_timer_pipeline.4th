require dodo/messaging.4th
\ Example 04: timer, channel and transducers.
\
\ A finite timer sends ticks 1..4 every 20 ms. tx-run
\ drains timer output through a filter/map pipeline:
\ even ticks 2,4 map by 2* to 4,8 into channel two.
\ When the timer closes, the pipeline completes
\ and closes the destination channel. Timer capacity 2;
\ result capacity 2 fits the two transformed messages.

: even? ( x -- x flag ) dup 2 mod 0= ;


variable ticks
variable in2 variable out2

20 4 2 timer ticks !
2 1 channel out2 ! in2 !
ticks @
in2 @ tx-to-port ' 2* map ' even? 1 filter
tx-run
." mapped: " out2 @ recv . out2 @ recv . cr
." closed? " out2 @ closed? . cr
