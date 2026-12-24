\ DODO threads (OS threads with independent Forth VMs).

: thread ( i*x n c-addr u -- tid )
	(THREAD-NEW) throw ;

: join ( tid -- err )
	(THREAD-JOIN) throw ;

: detach ( tid -- )
	(THREAD-DETACH) throw ;

: close-owned ( reason -- )
	>r (CHANNEL-LOCK)
	begin (POP-OWNED) while
		r@ (close-output)
	repeat drop
	(CHANNEL-UNLOCK) r> drop ;
