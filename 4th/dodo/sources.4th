\ DODO finite timer source.
\
\ timer ( interval-ms count capacity -- out )
\ Creates a cells channel of the given capacity, starts
\ a detached worker and returns its output port. The
\ worker waits interval ms, then sends ticks 1..count
\ as single cells, one per interval; then closes
\ normally (reason 0).
\
\ Stop: closing the output port closes the channel; the
\ worker's timed wait wakes and ends, or a blocked send
\ gets err-closed. A dropped port cannot be detected;
\ close explicitly. Finite timers only; combine with
\ take, transducers and select.

: (timer-wait) ( q iv -- closed? )
	0 {: q iv dl :}
	(CHANNEL-NOW) iv + to dl
	(CHANNEL-LOCK)
	begin
		q port-state ch-closed ch@ if
			1
		else
			(CHANNEL-NOW) dl >= if
				1
			else
				dl (CHANNEL-NOW) - (CHANNEL-WAIT-TIMEOUT) drop
				0
			then
		then
	until
	(CHANNEL-UNLOCK)
	q port-state ch-closed ch@ ;

: timer-worker ( q iv n -- )
	1 {: q iv n k :}
	begin
		k n <=
	while
		q iv (timer-wait) if
			n 1+ to k
		else
			k q send
			k 1+ to k
		then
	repeat
	0 q close ;

: timer ( interval count capacity -- out )
	0 0 {: iv n cap in out :}
	iv 0 > 0= if err-invalid throw then
	n 0 > 0= if err-invalid throw then
	cap 0< if err-invalid throw then
	cap 1 channel to out to in
	(CHANNEL-LOCK) in (PORT-REGISTER) (CHANNEL-UNLOCK)
	in iv n
	3
	s" timer-worker" thread detach
	out ;
