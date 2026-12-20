\ DODO time API in shared ANS Forth.
\ Time values are float seconds; the clock is monotonic
\ (not wall-clock time).

variable time-last 0 time-last !
variable time-ready? 0 time-ready? !

: NOW ( -- ) ( F: -- seconds )
	SDL-GetTicks s>f 1000.0e f/
;

: DELTA ( -- ) ( F: -- seconds )
	SDL-GetTicks
	time-ready? @ 0= if
		time-last ! -1 time-ready? ! 0.0e
	else
		dup time-last @ - s>f 1000.0e f/
		time-last !
	then
;
