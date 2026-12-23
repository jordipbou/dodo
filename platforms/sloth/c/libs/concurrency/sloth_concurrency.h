#ifndef SLOTH_CONCURRENCY
#define SLOTH_CONCURRENCY

#include <sloth.h>

/* DODO concurrency host words (Sloth contexts).
 *
 * A context is an independent X with its own dictionary, user
 * area, stacks and Forth bootstrap. Its handle is the cell
 * address of the X. The host words are:
 *
 * (CONTEXT-NEW)  ( -- ctx ior ) create and bootstrap a context
 * (CONTEXT-EVAL) ( c-addr u ctx -- err ) evaluate source in it
 * (CONTEXT-FREE) ( ctx -- ior ) free a context
 *
 * An uncaught THROW in the context is caught at this boundary
 * and returned as err; the caller and other contexts are not
 * affected. Contract: call after ANS Forth has been loaded. */

void dodo_bootstrap_concurrency(X* x);

#endif
