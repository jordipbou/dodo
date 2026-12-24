require dodo/messaging.4th
\ Example 03: bytes channel, borrowed receive.
\
\ send-bytes copies caller bytes into the channel.
\ recv-bytes returns ( c-addr u ) pointing into the
\ channel slot: the address is borrowed and valid only
\ until the next recv on that port. Copy the data if
\ you need to keep it. Here type consumes it at once.
\
\ A message is bounded by the channel's max-bytes; an
\ oversized send throws, shown below with catch.

variable inb variable outb

\ Capacity 2 messages, max-bytes 8.
2 8 channel-bytes outb ! inb !
s" hello" inb @ send-bytes
outb @ recv-bytes type cr

\ catch returns the throw code: -257 = too large.
s" too-long-message" inb @ ' send-bytes catch . cr
