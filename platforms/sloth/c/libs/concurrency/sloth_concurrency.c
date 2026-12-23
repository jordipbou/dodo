#include "sloth_concurrency.h"

#include <file.h>
#include <memory.h>
#include <facility.h>

#define DODO_CODE(w, f) sloth_code(x, w, sloth_primitive(x, &dodo_##f##_))

static X* dodo_context_create(CELL* err) {
	X* c;

	*err = 0;
	c = sloth_create(512, SLOTH_DICTIONARY_SIZE,
	                 (size_t)SLOTH_USER_AREA_BYTES);
	if (!c) {
		*err = -59;
		return 0;
	}
	sloth_bootstrap(c);
	sloth_bootstrap_facility_word_set(c);
	sloth_bootstrap_file_word_set(c);
	sloth_bootstrap_memory_word_set(c);
	sloth_set_root_path(c, 0);
	*err = (CELL)sloth_include(c, "ans.4th");
	if (*err) {
		sloth_free(c);
		return 0;
	}
	dodo_bootstrap_concurrency(c);
	*err = (CELL)sloth_include(c, "dodo/concurrency.4th");
	if (*err) {
		sloth_free(c);
		return 0;
	}
	return c;
}

static void dodo_context_new_(X* x) {
	X* c;
	CELL err;

	if (!sloth__check_data_stack(x, 0, 2)) return;
	c = dodo_context_create(&err);
	sloth_push(x, c ? (CELL)(uCELL)c : 0);
	sloth_push(x, err);
}

static void dodo_context_eval_(X* x) {
	X* inner;
	CELL ctx, u, a, xt, err;
	CELL depth;

	if (!sloth__check_data_stack(x, 3, 1)) return;
	ctx = sloth_pop(x);
	u = sloth_pop(x);
	a = sloth_pop(x);
	if (!ctx || u < 0) {
		sloth_push(x, -24);
		return;
	}
	inner = (X*)(uCELL)ctx;
	xt = sloth_get_xt(inner,
	                  sloth_find_word(inner, "EVALUATE"));
	if (!xt) {
		sloth_push(x, -13);
		return;
	}
	depth = inner->sp;
	sloth_push(inner, a);
	sloth_push(inner, u);
	err = sloth_catch(inner, xt);
	if (err) {
		/* CATCH restores the stack with the two arguments */
		while (inner->sp > depth) sloth_pop(inner);
	}
	sloth_push(x, err);
}

static void dodo_context_free_(X* x) {
	CELL ctx;

	if (!sloth__check_data_stack(x, 1, 1)) return;
	ctx = sloth_pop(x);
	if (!ctx) {
		sloth_push(x, -24);
		return;
	}
	sloth_free((X*)(uCELL)ctx);
	sloth_push(x, 0);
}

void dodo_bootstrap_concurrency(X* x) {
	DODO_CODE("(CONTEXT-NEW)", context_new);
	DODO_CODE("(CONTEXT-EVAL)", context_eval);
	DODO_CODE("(CONTEXT-FREE)", context_free);
}
