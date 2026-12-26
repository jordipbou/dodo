\ DODO network API in shared ANS Forth.
\ TCP streams over host SDK NET-... words.

require locals.4th

NET-Init drop

: NET-LISTEN ( port -- listener ior )
	{: port | srv :}
	0 port 0 NET-CreateServer to srv
	srv 0= if 0 -1 else srv 0 then
;

: NET-ACCEPT ( listener -- stream ior )
	{: srv | stream ok :}
	srv 0= if 0 -1 exit then
	srv NET-AcceptClient to ok to stream
	ok 0= if 0 -1 exit then
	stream 0
;

: NET-CONNECT ( c-addr u port -- stream ior )
	{: a len port | addr s :}
	a len NET-ResolveHostname to addr
	addr 0= if 0 -1 exit then
	addr 5000 NET-WaitUntilResolved
	1 <> if
		addr NET-UnrefAddress
		0 -1 exit
	then
	addr port 0 NET-CreateClient to s
	addr NET-UnrefAddress
	s 0= if 0 -1 exit then
	s 5000 NET-WaitUntilConnected
	1 <> if
		s NET-DestroyStreamSocket
		0 -1 exit
	then
	s 0
;

: NET-READ ( stream buf n -- got ior )
	{: s buf n | got :}
	s 0= if 0 -1 exit then
	n 0< if 0 -1 exit then
	s buf n NET-ReadFromStreamSocket
	to got
	got 0< if 0 -1 else got 0 then
;

: NET-WRITE ( stream buf n -- put ior )
	{: s buf n :}
	s 0= if 0 -1 exit then
	n 0< if 0 -1 exit then
	s buf n NET-WriteToStreamSocket
	0= if 0 -1 else n 0 then
;

: NET-CLOSE ( stream -- ior )
	dup 0= if drop -1 exit then
	NET-DestroyStreamSocket 0
;

: NET-LISTENER-CLOSE ( listener -- ior )
	dup 0= if drop -1 exit then
	NET-DestroyServer 0
;
