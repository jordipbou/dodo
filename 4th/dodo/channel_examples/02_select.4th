require dodo/messaging.4th
\ Example 02: select across channel kinds.
\
\ channel-bytes takes ( capacity max-bytes -- in out ):
\ capacity 2 messages, each up to 4 bytes.
\
\ select takes the output ports and their count:
\ ( out1 ... outN n -- i ). It returns the 0-based
\ index of the port whose oldest pending message is
\ oldest across all ports; then recv from that port
\ with its typed word.
\ A close is an event once that port's buffer drains,
\ and a closed port stays ready until omitted.

variable ci variable co
variable bi variable bo

\ Cells channel: capacity 2, width 1.
2 1 channel co ! ci !
2 4 channel-bytes bo ! bi !

5 ci @ send
s" hi" bi @ send-bytes

\ ci's 5 is older than bi's "hi": index 0.
co @ bo @ 2 select . cr
co @ recv . cr

\ Only "hi" is left, on index 1.
co @ bo @ 2 select . cr
bo @ recv-bytes type cr
