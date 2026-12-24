#include "sloth_concurrency.h"

#include <file.h>
#include <memory.h>
#include <facility.h>

#include <stdlib.h>
#include <string.h>

#include <SDL3/SDL_thread.h>
#include <SDL3/SDL_mutex.h>
#include <SDL3/SDL_timer.h>

typedef struct dodo_thread {
	SDL_Thread* thread;
	char* source;
	CELL source_len;
	CELL* args;
	CELL argc;
	CELL err;
	CELL detached;
	CELL done;
} dodo_thread;

typedef struct dodo_port {
	CELL handle;
	CELL owner;
} dodo_port;

static SDL_Mutex* dodo_lock;
static SDL_Condition* dodo_cond;
static CELL dodo_seq;
static SDL_TLSID dodo_tls;
static dodo_port* dodo_ports;
static size_t dodo_nports;
static size_t dodo_ports_cap;
static dodo_thread** dodo_threads;
static size_t dodo_nthreads;
static size_t dodo_threads_cap;

static void dodo_ensure_sync(void) {
	if (!dodo_lock) dodo_lock = SDL_CreateMutex();
	if (!dodo_cond) dodo_cond = SDL_CreateCondition();
}

static CELL dodo_self(void) {
	return (CELL)(uCELL)SDL_GetTLS(&dodo_tls);
}

static long dodo_thread_find(CELL h) {
	size_t i;
	for (i = 0; i < dodo_nthreads; i++) {
		if ((CELL)(uCELL)dodo_threads[i] == h) return (long)i;
	}
	return -1;
}

static int dodo_thread_add(dodo_thread* t) {
	dodo_thread** p;
	size_t cap;
	if (dodo_nthreads == dodo_threads_cap) {
		cap = dodo_threads_cap ? dodo_threads_cap * 2 : 8;
		p = (dodo_thread**)realloc(dodo_threads,
		                           cap * sizeof(dodo_thread*));
		if (!p) return -1;
		dodo_threads = p;
		dodo_threads_cap = cap;
	}
	dodo_threads[dodo_nthreads++] = t;
	return 0;
}

static void dodo_thread_remove_idx(size_t i) {
	dodo_nthreads--;
	dodo_threads[i] = dodo_threads[dodo_nthreads];
}

static long dodo_port_find(CELL h) {
	size_t i;
	for (i = 0; i < dodo_nports; i++) {
		if (dodo_ports[i].handle == h) return (long)i;
	}
	return -1;
}

static int dodo_port_add(CELL h) {
	dodo_port* p;
	size_t cap;
	if (dodo_port_find(h) >= 0) return 0;
	if (dodo_nports == dodo_ports_cap) {
		cap = dodo_ports_cap ? dodo_ports_cap * 2 : 16;
		p = (dodo_port*)realloc(dodo_ports,
		                         cap * sizeof(dodo_port));
		if (!p) return -1;
		dodo_ports = p;
		dodo_ports_cap = cap;
	}
	dodo_ports[dodo_nports].handle = h;
	dodo_ports[dodo_nports].owner = dodo_self();
	dodo_nports++;
	return 0;
}

static void dodo_transfer_args(CELL* args, CELL n,
                               CELL from, CELL to) {
	CELL i;
	long idx;
	for (i = 0; i < n; i++) {
		idx = dodo_port_find(args[i]);
		if (idx >= 0 && dodo_ports[idx].owner == from) {
			dodo_ports[idx].owner = to;
		}
	}
}

static CELL dodo_thread_bootstrap(X* x) {
	CELL err;

	sloth_bootstrap(x);
	sloth_bootstrap_facility_word_set(x);
	sloth_bootstrap_file_word_set(x);
	sloth_bootstrap_memory_word_set(x);
	sloth_set_root_path(x, 0);
	err = (CELL)sloth_include(x, "ans.4th");
	if (err) return err;
	dodo_bootstrap_concurrency(x);
	err = (CELL)sloth_include(x, "dodo/channels.4th");
	if (err) return err;
	err = (CELL)sloth_include(x, "dodo/concurrency.4th");
	if (err) return err;
	err = (CELL)sloth_include(x, "dodo/tx.4th");
	if (err) return err;
	err = (CELL)sloth_include(x, "dodo/operators.4th");
	if (err) return err;
	return (CELL)sloth_include(x, "dodo/sources.4th");
}

static void dodo_thread_cleanup(X* inner, CELL reason) {
	CELL xt;
	xt = sloth_get_xt(inner, sloth_find_word(inner, "close-owned"));
	if (!xt) return;
	sloth_push(inner, reason);
	(void)sloth_catch(inner, xt);
}

static int SDLCALL dodo_thread_worker(void* data) {
	dodo_thread* t = (dodo_thread*)data;
	X* inner;
	CELL err;
	CELL xt;
	CELL i;

	SDL_SetTLS(&dodo_tls, t, 0);
	inner = sloth_create(512, SLOTH_DICTIONARY_SIZE,
	                     (size_t)SLOTH_USER_AREA_BYTES);
	if (!inner) {
		t->err = -59;
		return 0;
	}
	err = dodo_thread_bootstrap(inner);
	if (!err) {
		for (i = 0; i < t->argc; i++) {
			sloth_push(inner, t->args[i]);
		}
		xt = sloth_get_xt(inner,
		                  sloth_find_word(inner, "EVALUATE"));
		if (!xt) {
			err = -13;
		} else {
			sloth_push(inner, (CELL)(uCELL)t->source);
			sloth_push(inner, t->source_len);
			err = sloth_catch(inner, xt);
		}
		t->err = err;
		dodo_thread_cleanup(inner, err);
	} else {
		t->err = err;
	}
	sloth_free(inner);
	SDL_SetTLS(&dodo_tls, 0, 0);
	dodo_ensure_sync();
	SDL_LockMutex(dodo_lock);
	if (t->detached) {
		free(t->args);
		free(t->source);
		SDL_UnlockMutex(dodo_lock);
		free(t);
	} else {
		t->done = 1;
		SDL_UnlockMutex(dodo_lock);
	}
	return 0;
}

static void dodo_thread_new_(X* x) {
	dodo_thread* t;
	CELL n, a, u, i;
	CELL owner;
	long idx;

	if (!sloth__check_data_stack(x, 3, 1)) return;
	u = sloth_pop(x);
	a = sloth_pop(x);
	n = sloth_pop(x);
	if (n < 0 || n > x->sp || u < 0) sloth_throw(x, -24);
	t = (dodo_thread*)calloc(1, sizeof(dodo_thread));
	if (!t) sloth_throw(x, -59);
	t->argc = n;
	t->source_len = u;
	t->source = (char*)malloc((size_t)u + 1);
	if (n) t->args = (CELL*)malloc((size_t)n * sizeof(CELL));
	if (!t->source || (n && !t->args)) {
		free(t->source);
		free(t->args);
		free(t);
		sloth_throw(x, -59);
	}
	memcpy(t->source, (void*)(uCELL)a, (size_t)u);
	t->source[u] = 0;
	for (i = n - 1; i >= 0; i--) {
		t->args[i] = sloth_pop(x);
	}
	dodo_ensure_sync();
	owner = dodo_self();
	SDL_LockMutex(dodo_lock);
	dodo_transfer_args(t->args, n, owner, (CELL)(uCELL)t);
	if (dodo_thread_add(t) != 0) {
		dodo_transfer_args(t->args, n, (CELL)(uCELL)t,
		                   owner);
		SDL_UnlockMutex(dodo_lock);
		free(t->source);
		free(t->args);
		free(t);
		sloth_throw(x, -59);
	}
	SDL_UnlockMutex(dodo_lock);
	t->thread = SDL_CreateThread(dodo_thread_worker,
	                             "dodo-thread", t);
	if (!t->thread) {
		SDL_LockMutex(dodo_lock);
		dodo_transfer_args(t->args, n, (CELL)(uCELL)t,
		                   owner);
		idx = dodo_thread_find((CELL)(uCELL)t);
		if (idx >= 0) dodo_thread_remove_idx((size_t)idx);
		SDL_UnlockMutex(dodo_lock);
		free(t->source);
		free(t->args);
		free(t);
		sloth_throw(x, -59);
	}
	sloth_push(x, (CELL)(uCELL)t);
	sloth_push(x, 0);
}

static void dodo_thread_join_(X* x) {
	dodo_thread* t;
	CELL handle, err;
	long idx;

	if (!sloth__check_data_stack(x, 1, 2)) return;
	handle = sloth_pop(x);
	dodo_ensure_sync();
	SDL_LockMutex(dodo_lock);
	idx = dodo_thread_find(handle);
	if (idx < 0) {
		SDL_UnlockMutex(dodo_lock);
		sloth_push(x, 0);
		sloth_push(x, -24);
		return;
	}
	t = dodo_threads[idx];
	dodo_thread_remove_idx((size_t)idx);
	SDL_UnlockMutex(dodo_lock);
	SDL_WaitThread(t->thread, 0);
	err = t->err;
	free(t->args);
	free(t->source);
	free(t);
	sloth_push(x, err);
	sloth_push(x, 0);
}

static void dodo_thread_detach_(X* x) {
	CELL handle, done;
	dodo_thread* t;
	long idx;

	if (!sloth__check_data_stack(x, 1, 1)) return;
	handle = sloth_pop(x);
	dodo_ensure_sync();
	SDL_LockMutex(dodo_lock);
	idx = dodo_thread_find(handle);
	if (idx < 0) {
		SDL_UnlockMutex(dodo_lock);
		sloth_push(x, -24);
		return;
	}
	t = dodo_threads[idx];
	dodo_thread_remove_idx((size_t)idx);
	done = t->done;
	if (!done) t->detached = 1;
	SDL_UnlockMutex(dodo_lock);
	if (done) {
		free(t->args);
		free(t->source);
		free(t);
	}
	sloth_push(x, 0);
}

static void dodo_thread_self_(X* x) {
	if (!sloth__check_data_stack(x, 0, 1)) return;
	sloth_push(x, dodo_self());
}

static void dodo_chan_lock_(X* x) {
	(void)x;
	dodo_ensure_sync();
	SDL_LockMutex(dodo_lock);
}

static void dodo_chan_unlock_(X* x) {
	(void)x;
	if (dodo_lock) SDL_UnlockMutex(dodo_lock);
}

static void dodo_chan_wait_(X* x) {
	(void)x;
	if (dodo_cond && dodo_lock) {
		SDL_WaitCondition(dodo_cond, dodo_lock);
	}
}

static void dodo_chan_broadcast_(X* x) {
	(void)x;
	if (dodo_cond) SDL_BroadcastCondition(dodo_cond);
}

static void dodo_chan_next_stamp_(X* x) {
	if (!sloth__check_data_stack(x, 0, 1)) return;
	dodo_seq++;
	sloth_push(x, dodo_seq);
}

static void dodo_chan_now_(X* x) {
	if (!sloth__check_data_stack(x, 0, 1)) return;
	sloth_push(x, (CELL)(uCELL)SDL_GetTicks());
}

static void dodo_chan_wait_timeout_(X* x) {
	CELL ms;
	Sint32 t;
	bool ok;
	if (!sloth__check_data_stack(x, 1, 1)) return;
	ms = sloth_pop(x);
	t = ms < 0 ? 0 : (Sint32)ms;
	ok = false;
	if (dodo_cond && dodo_lock) {
		ok = SDL_WaitConditionTimeout(dodo_cond, dodo_lock, t);
	}
	sloth_push(x, ok ? -1 : 0);
}

static void dodo_port_register_(X* x) {
	CELL h;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	h = sloth_pop(x);
	if (dodo_port_add(h) != 0) sloth_throw(x, -59);
}

static void dodo_ports_release_(X* x) {
	CELL n, cur, h;
	CELL i;
	long idx;
	if (!sloth__check_data_stack(x, 1, 1)) return;
	n = sloth_pop(x);
	if (n < 0 || n > x->sp) sloth_throw(x, -24);
	cur = dodo_self();
	for (i = 0; i < n; i++) {
		h = x->s[x->sp - 1 - i];
		idx = dodo_port_find(h);
		if (idx >= 0 && dodo_ports[idx].owner == cur) {
			dodo_ports[idx].owner = 0;
		}
	}
}

static void dodo_ports_adopt_(X* x) {
	CELL n, cur, h;
	CELL i;
	long idx;
	if (!sloth__check_data_stack(x, 1, 1)) return;
	n = sloth_pop(x);
	if (n < 0 || n > x->sp) sloth_throw(x, -24);
	cur = dodo_self();
	for (i = 0; i < n; i++) {
		h = x->s[x->sp - 1 - i];
		idx = dodo_port_find(h);
		if (idx >= 0 && dodo_ports[idx].owner == 0) {
			dodo_ports[idx].owner = cur;
		}
	}
}

static void dodo_port_unregister_(X* x) {
	CELL h;
	long idx;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	h = sloth_pop(x);
	idx = dodo_port_find(h);
	if (idx >= 0) {
		dodo_nports--;
		dodo_ports[idx] = dodo_ports[dodo_nports];
	}
}

static void dodo_pop_owned_(X* x) {
	CELL cur, h;
	size_t i;
	long idx;
	if (!sloth__check_data_stack(x, 0, 2)) return;
	cur = dodo_self();
	idx = -1;
	if (cur) {
		for (i = 0; i < dodo_nports; i++) {
			if (dodo_ports[i].owner == cur) {
				idx = (long)i;
				break;
			}
		}
	}
	if (idx < 0) {
		sloth_push(x, 0);
		sloth_push(x, 0);
		return;
	}
	h = dodo_ports[idx].handle;
	dodo_nports--;
	dodo_ports[idx] = dodo_ports[dodo_nports];
	sloth_push(x, h);
	sloth_push(x, -1);
}

void dodo_bootstrap_concurrency(X* x) {
	dodo_ensure_sync();
	sloth_code(x, "(THREAD-NEW)",
	           sloth_primitive(x, &dodo_thread_new_));
	sloth_code(x, "(THREAD-JOIN)",
	           sloth_primitive(x, &dodo_thread_join_));
	sloth_code(x, "(THREAD-DETACH)",
	           sloth_primitive(x, &dodo_thread_detach_));
	sloth_code(x, "(THREAD-SELF)",
	           sloth_primitive(x, &dodo_thread_self_));
	sloth_code(x, "(CHANNEL-LOCK)",
	           sloth_primitive(x, &dodo_chan_lock_));
	sloth_code(x, "(CHANNEL-UNLOCK)",
	           sloth_primitive(x, &dodo_chan_unlock_));
	sloth_code(x, "(CHANNEL-WAIT)",
	           sloth_primitive(x, &dodo_chan_wait_));
	sloth_code(x, "(CHANNEL-BROADCAST)",
	           sloth_primitive(x, &dodo_chan_broadcast_));
	sloth_code(x, "(CHANNEL-NEXT-STAMP)",
	           sloth_primitive(x, &dodo_chan_next_stamp_));
	sloth_code(x, "(CHANNEL-NOW)",
	           sloth_primitive(x, &dodo_chan_now_));
	sloth_code(x, "(CHANNEL-WAIT-TIMEOUT)",
	           sloth_primitive(x, &dodo_chan_wait_timeout_));
	sloth_code(x, "(PORT-REGISTER)",
	           sloth_primitive(x, &dodo_port_register_));
	sloth_code(x, "(PORT-UNREGISTER)",
	           sloth_primitive(x, &dodo_port_unregister_));
	sloth_code(x, "(PORTS-RELEASE)",
	           sloth_primitive(x, &dodo_ports_release_));
	sloth_code(x, "(PORTS-ADOPT)",
	           sloth_primitive(x, &dodo_ports_adopt_));
	sloth_code(x, "(POP-OWNED)",
	           sloth_primitive(x, &dodo_pop_owned_));
}
