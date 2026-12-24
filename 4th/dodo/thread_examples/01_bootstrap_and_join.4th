require dodo/messaging.4th
\ Example 01: a thread with copied arguments.
\
\ thread ( i*x n c-addr u -- tid ) creates an OS
\ thread. The top n cells and source string are copied;
\ the new thread bootstraps its own Forth (ans.4th,
\ channels.4th, concurrency.4th) and runs EVALUATE on
\ the source with those copied cells on its stack.
\
\ Here 10 and 32 are copied. The source adds them,
\ checks the result is 42 and throws -1 if not.
\ join waits for the thread and returns 0 on normal
\ exit, or the uncaught throw code if it threw.
\
\ `= invert throw` throws 0 (no-op) when equal: invert
\ turns true (-1) into 0 and false into -1.

10 32 2
s" + 42 = invert throw" thread
." created a thread" cr
join ." join returned " . cr
