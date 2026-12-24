require dodo/messaging.4th
\ Example 04: float channel.
\
\ Floats live on the separate ANS float stack, so they
\ get their own channel kind. send-float and recv-float
\ use the float stack and exist only where the float
\ capability exists. Doubles need no kind: they are two
\ cells on the data stack, so a width-2 cells channel
\ carries them.

variable inf variable outf

2 channel-float outf ! inf !
1.5e inf @ send-float

\ recv-float leaves r on the float stack; compute
\ |r - 1.5| < 0.0001 and print the flag (-1 is true).
outf @ recv-float
1.5e f- fabs 0.0001e f< . cr
