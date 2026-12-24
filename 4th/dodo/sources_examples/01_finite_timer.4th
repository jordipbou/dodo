require dodo/messaging.4th
\ Example 01: finite timer and cancelling it.
\
\ timer ( interval-ms count capacity -- out ) starts a
\ detached worker sending cells 1..count every interval
\ ms, then closing normally. Finite: no source remains
\ after count ticks.
\
\ Closing the output port cancels the timer: its timed
\ wait wakes or its blocked send gets err-closed. A
\ dropped port without close is undetectable; close it
\ explicitly to stop early.

variable out

\ Three ticks 20 ms apart, output capacity 1.
20 3 1 timer out !
." ticks: " out @ recv . out @ recv . out @ recv . cr
." after ticks closed? " out @ closed? . cr

\ A long timer cancelled after 30 ms.
1000 5 1 timer out !
30 ms
0 out @ close
." cancelled? " out @ closed? . cr
