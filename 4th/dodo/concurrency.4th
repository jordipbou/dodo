\ DODO concurrency contexts (Sloth host layer).
\ Host words live in libs/concurrency.
\ A context is an independent full Forth with its own
\ dictionary, user area and stacks; handle is a cell.

: context-new ( -- ctx )
	(CONTEXT-NEW) throw ;

: context-eval ( c-addr u ctx -- err )
	(CONTEXT-EVAL) ;

: context-free ( ctx -- )
	(CONTEXT-FREE) throw ;
