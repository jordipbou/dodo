#ifndef SLOTH_CONCURRENCY
#define SLOTH_CONCURRENCY

#include <sloth.h>

/* DODO concurrency host words (OS threads).
 *
 * (THREAD-NEW)  ( i*x n c-addr u -- tid ior )
 *   copies n cells and the source string, starts an OS thread
 *   with its own X/Forth (ans.4th, concurrency.4th, channels.4th)
 *   and runs EVALUATE on the copied cells and source.
 * (THREAD-JOIN) ( tid -- err ior )
 *   checks the live thread handle, removes it, waits, and
 *   returns 0 ior with the uncaught throw code (0 normal),
 *   or -24 ior for an invalid/already-joined handle.
 *
 * Contract: call after ANS Forth has been loaded. */

void dodo_bootstrap_concurrency(X* x);

#endif
