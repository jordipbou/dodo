/* Native SDL3 mechanism for the shared Forth DODO graphics model.
 * Forth owns state, colours, cameras, transforms, clipping/culling,
 * lighting and projection; this file provides SDL3 operations and a
 * preallocated SDL_RenderGeometry batch. */

#include "sloth_graphics.h"
#include <SDL3/SDL.h>
#include <stdlib.h>
#include <string.h>

typedef struct GfxSv {
	FCELL v[6]; /* sx sy z r g b */
} GfxSv;

typedef struct GfxTri {
	GfxSv v[3];
	FCELL z;
	unsigned long seq;
} GfxTri;

typedef struct GfxNative {
	SDL_Window *window;
	SDL_Renderer *renderer;
	int ready;
	int disp_w, disp_h;

	/* Current triangle batch */
	int batch_kind; /* 0 none, 1 display, 2 raster */
	uint32_t *batch_pix;
	int batch_w, batch_h;
	int clip_x, clip_y, clip_w, clip_h;
	GfxTri *tris;
	int tri_count, tri_cap;
	unsigned long tri_seq;
	SDL_Vertex *verts;
	int vert_cap;
	SDL_Texture *target_tex;
	int target_tex_w, target_tex_h;
} GfxNative;

static GfxNative *gfx_native(X* x) {
	return (GfxNative *)sloth_user_get(x, DODO_GRAPHICS_USER_VAR);
}

static int gfx_flush(GfxNative *s);

static void reset_batch(GfxNative *s) {
	s->batch_kind = 0;
	s->batch_pix = 0;
	s->batch_w = 0;
	s->batch_h = 0;
	s->clip_x = s->clip_y = s->clip_w = s->clip_h = 0;
	s->tri_count = 0;
}

static void close_display(GfxNative *s) {
	gfx_flush(s);
	if (s->target_tex) SDL_DestroyTexture(s->target_tex);
	if (s->renderer) SDL_DestroyRenderer(s->renderer);
	if (s->window) SDL_DestroyWindow(s->window);
	free(s->tris);
	free(s->verts);
	s->tris = 0;
	s->verts = 0;
	s->tri_cap = 0;
	s->vert_cap = 0;
	s->target_tex = 0;
	s->target_tex_w = s->target_tex_h = 0;
	s->renderer = 0;
	s->window = 0;
	s->ready = 0;
	reset_batch(s);
}

static int ensure_tri_cap(GfxNative *s, int need) {
	GfxTri *nt;
	int cap;
	if (need <= s->tri_cap) return 1;
	cap = s->tri_cap ? s->tri_cap * 2 : 64;
	while (cap < need) cap *= 2;
	nt = (GfxTri *)realloc(s->tris, (size_t)cap * sizeof(GfxTri));
	if (!nt) return 0;
	s->tris = nt;
	s->tri_cap = cap;
	return 1;
}

static int ensure_vert_cap(GfxNative *s, int need) {
	SDL_Vertex *nv;
	int cap;
	if (need <= s->vert_cap) return 1;
	cap = s->vert_cap ? s->vert_cap * 2 : 192;
	while (cap < need) cap *= 2;
	nv = (SDL_Vertex *)realloc(s->verts, (size_t)cap * sizeof(SDL_Vertex));
	if (!nv) return 0;
	s->verts = nv;
	s->vert_cap = cap;
	return 1;
}

static int tri_cmp(const void *pa, const void *pb) {
	const GfxTri *a = (const GfxTri *)pa;
	const GfxTri *b = (const GfxTri *)pb;
	if (a->z < b->z) return 1; /* far first */
	if (a->z > b->z) return -1;
	if (a->seq < b->seq) return -1;
	if (a->seq > b->seq) return 1;
	return 0;
}

static void set_clip(GfxNative *s, int x, int y, int w, int h) {
	SDL_Rect r;
	if (!s->renderer) return;
	if (w <= 0 || h <= 0) {
		SDL_SetRenderClipRect(s->renderer, NULL);
		return;
	}
	r.x = x;
	r.y = y;
	r.w = w;
	r.h = h;
	SDL_SetRenderClipRect(s->renderer, &r);
}

static int gfx_flush(GfxNative *s) {
	int i, j, ok = 1;
	if (!s || s->batch_kind == 0) return 1;
	if (s->tri_count > 0) {
		if (!s->ready || !s->renderer) {
			reset_batch(s);
			return 0;
		}
		qsort(s->tris, (size_t)s->tri_count, sizeof(GfxTri), tri_cmp);
		if (!ensure_vert_cap(s, s->tri_count * 3)) {
			reset_batch(s);
			return 0;
		}
		for (i = 0; i < s->tri_count; i++) {
			GfxTri *t = &s->tris[i];
			for (j = 0; j < 3; j++) {
				SDL_Vertex *v = &s->verts[i * 3 + j];
				v->position.x = (float)t->v[j].v[0];
				v->position.y = (float)t->v[j].v[1];
				v->color.r = (float)t->v[j].v[3];
				v->color.g = (float)t->v[j].v[4];
				v->color.b = (float)t->v[j].v[5];
				v->color.a = 1.0f;
				v->tex_coord.x = 0.0f;
				v->tex_coord.y = 0.0f;
			}
		}
		if (s->batch_kind == 1) {
			SDL_SetRenderTarget(s->renderer, NULL);
			SDL_SetRenderDrawBlendMode(s->renderer, SDL_BLENDMODE_NONE);
			set_clip(s, s->clip_x, s->clip_y, s->clip_w, s->clip_h);
			ok = SDL_RenderGeometry(s->renderer, NULL, s->verts,
			                        s->tri_count * 3, NULL, 0);
			SDL_SetRenderClipRect(s->renderer, NULL);
		} else if (s->batch_kind == 2) {
			SDL_Texture *tex = s->target_tex;
			if (!tex || s->target_tex_w != s->batch_w
			    || s->target_tex_h != s->batch_h) {
				if (tex) SDL_DestroyTexture(tex);
				tex = SDL_CreateTexture(s->renderer,
				                        SDL_PIXELFORMAT_ARGB8888,
				                        SDL_TEXTUREACCESS_TARGET,
				                        s->batch_w, s->batch_h);
				s->target_tex = tex;
				s->target_tex_w = s->batch_w;
				s->target_tex_h = s->batch_h;
			}
			if (!tex) {
				ok = 0;
			} else {
				SDL_SetRenderTarget(s->renderer, NULL);
				if (!SDL_UpdateTexture(tex, NULL, s->batch_pix,
				                       s->batch_w * (int)sizeof(Uint32))) {
					ok = 0;
				} else if (!SDL_SetRenderTarget(s->renderer, tex)) {
					ok = 0;
				} else {
					SDL_Rect rr;
					SDL_Surface *surf;
					SDL_SetRenderDrawBlendMode(s->renderer,
					                           SDL_BLENDMODE_NONE);
					rr.x = s->clip_x;
					rr.y = s->clip_y;
					rr.w = s->clip_w;
					rr.h = s->clip_h;
					if (s->clip_w > 0 && s->clip_h > 0)
						SDL_SetRenderClipRect(s->renderer, &rr);
					else
						SDL_SetRenderClipRect(s->renderer, NULL);
					if (!SDL_RenderGeometry(s->renderer, NULL,
					                        s->verts,
					                        s->tri_count * 3,
					                        NULL, 0)) ok = 0;
					SDL_SetRenderClipRect(s->renderer, NULL);
					surf = SDL_RenderReadPixels(s->renderer, NULL);
					if (!surf) {
						ok = 0;
					} else {
						if (!SDL_ConvertPixels(
						        surf->w, surf->h, surf->format,
						        surf->pixels, surf->pitch,
						        SDL_PIXELFORMAT_ARGB8888,
						        s->batch_pix, s->batch_w * 4))
							ok = 0;
						SDL_DestroySurface(surf);
					}
					SDL_SetRenderTarget(s->renderer, NULL);
				}
			}
		}
	}
	reset_batch(s);
	return ok;
}

static void dodo_gfx_open_(X* x) {
	GfxNative *s = gfx_native(x);
	CELL w, h;
	const char *title;
	if (!sloth__check_data_stack(x, 2, 1)) return;
	h = sloth_pop(x);
	w = sloth_pop(x);
	if (!s || w <= 0 || h <= 0) {
		sloth_push(x, -256);
		return;
	}
	if (!s->ready) {
		if (!SDL_Init(SDL_INIT_VIDEO)) {
			sloth_push(x, -256);
			return;
		}
		title = SDL_GetAppMetadataProperty(SDL_PROP_APP_METADATA_NAME_STRING);
		if (!title || !*title) title = "DODO";
		if (!SDL_CreateWindowAndRenderer(title, (int)w, (int)h,
		                                 SDL_WINDOW_RESIZABLE,
		                                 &s->window, &s->renderer)) {
			s->window = 0;
			s->renderer = 0;
			sloth_push(x, -256);
			return;
		}
		s->ready = 1;
	}
	s->disp_w = (int)w;
	s->disp_h = (int)h;
	SDL_SetRenderLogicalPresentation(s->renderer, (int)w, (int)h,
	                                 SDL_LOGICAL_PRESENTATION_LETTERBOX);
	sloth_push(x, 0);
}

static void dodo_gfx_present_(X* x) {
	GfxNative *s = gfx_native(x);
	int ok;
	if (!sloth__check_data_stack(x, 0, 1)) return;
	if (!s || !s->ready || !s->renderer) {
		sloth_push(x, -256);
		return;
	}
	ok = gfx_flush(s);
	if (!ok || !SDL_RenderPresent(s->renderer)) {
		sloth_push(x, -256);
		return;
	}
	sloth_push(x, 0);
}

static void dodo_gfx_close_(X* x) {
	GfxNative *s = gfx_native(x);
	if (s) close_display(s);
}

static void dodo_gfx_clear_(X* x) {
	GfxNative *s = gfx_native(x);
	CELL color;
	uint32_t c;
	if (!sloth__check_data_stack(x, 1, 1)) return;
	color = sloth_pop(x);
	if (!s || !s->ready || !s->renderer || color == -1) {
		sloth_push(x, (color == -1 && s && s->ready) ? 0 : -256);
		return;
	}
	if (!gfx_flush(s)) {
		sloth_push(x, -256);
		return;
	}
	c = (uint32_t)color;
	SDL_SetRenderTarget(s->renderer, NULL);
	SDL_SetRenderClipRect(s->renderer, NULL);
	SDL_SetRenderDrawBlendMode(s->renderer, SDL_BLENDMODE_NONE);
	SDL_SetRenderDrawColor(s->renderer,
	                       (Uint8)((c >> 16) & 0xFF),
	                       (Uint8)((c >> 8) & 0xFF),
	                       (Uint8)(c & 0xFF), 255);
	sloth_push(x, SDL_RenderClear(s->renderer) ? 0 : -256);
}

static void dodo_gfx_fill_(X* x) {
	CELL word, count, addr;
	uint32_t *p;
	size_t i;
	if (!sloth__check_data_stack(x, 3, 0)) return;
	word = sloth_pop(x);
	count = sloth_pop(x);
	addr = sloth_pop(x);
	if (!addr || count <= 0) return;
	p = (uint32_t *)(uCELL)addr;
	for (i = 0; i < (size_t)count; i++) p[i] = (uint32_t)word;
}

static void dodo_gfx_blit_mem_(X* x) {
	CELL flags, dy, dx, sh, sw, sy, sx;
	CELL dsth, dstw, dstpix, srch, srcw, srcpix;
	uint32_t *src, *dst;
	int fy, fx;
	if (!sloth__check_data_stack(x, 13, 1)) return;
	flags = sloth_pop(x);
	dy = sloth_pop(x);
	dx = sloth_pop(x);
	sh = sloth_pop(x);
	sw = sloth_pop(x);
	sy = sloth_pop(x);
	sx = sloth_pop(x);
	dsth = sloth_pop(x);
	dstw = sloth_pop(x);
	dstpix = sloth_pop(x);
	srch = sloth_pop(x);
	srcw = sloth_pop(x);
	srcpix = sloth_pop(x);
	if (!srcpix || !dstpix || sw <= 0 || sh <= 0
	    || ((uint32_t)flags & ~3u)) {
		sloth_push(x, 0);
		return;
	}
	src = (uint32_t *)(uCELL)srcpix;
	dst = (uint32_t *)(uCELL)dstpix;
	for (fy = 0; fy < (int)sh; fy++) {
		int syi = (int)sy + (((uint32_t)flags & 2u)
		                     ? (int)(sh - 1 - fy) : fy);
		int dyi = (int)dy + fy;
		if (syi < 0 || syi >= (int)srch || dyi < 0 || dyi >= (int)dsth)
			continue;
		for (fx = 0; fx < (int)sw; fx++) {
			int sxi = (int)sx + (((uint32_t)flags & 1u)
			                     ? (int)(sw - 1 - fx) : fx);
			int dxi = (int)dx + fx;
			uint32_t c;
			if (sxi < 0 || sxi >= (int)srcw || dxi < 0
			    || dxi >= (int)dstw) continue;
			c = src[(size_t)syi * (size_t)srcw + (size_t)sxi];
			if (c != 0) dst[(size_t)dyi * (size_t)dstw + (size_t)dxi] = c;
		}
	}
	sloth_push(x, 0);
}

static void dodo_gfx_blit_display_(X* x) {
	GfxNative *s = gfx_native(x);
	CELL flags, dy, dx, sh, sw, sy, sx;
	CELL srch, srcw, srcpix;
	uint32_t *src, *buf;
	int fy, fx;
	SDL_Texture *tex;
	SDL_FRect dstrect;
	if (!sloth__check_data_stack(x, 10, 1)) return;
	flags = sloth_pop(x);
	dy = sloth_pop(x);
	dx = sloth_pop(x);
	sh = sloth_pop(x);
	sw = sloth_pop(x);
	sy = sloth_pop(x);
	sx = sloth_pop(x);
	srch = sloth_pop(x);
	srcw = sloth_pop(x);
	srcpix = sloth_pop(x);
	if (!s || !s->ready || !s->renderer || !srcpix || sw <= 0 || sh <= 0
	    || ((uint32_t)flags & ~3u)) {
		sloth_push(x, -256);
		return;
	}
	if (!gfx_flush(s)) {
		sloth_push(x, -256);
		return;
	}
	src = (uint32_t *)(uCELL)srcpix;
	buf = (uint32_t *)calloc((size_t)sw * (size_t)sh, sizeof(uint32_t));
	if (!buf) {
		sloth_push(x, -256);
		return;
	}
	for (fy = 0; fy < (int)sh; fy++) {
		int syi = (int)sy + (((uint32_t)flags & 2u)
		                     ? (int)(sh - 1 - fy) : fy);
		if (syi < 0 || syi >= (int)srch) continue;
		for (fx = 0; fx < (int)sw; fx++) {
			int sxi = (int)sx + (((uint32_t)flags & 1u)
			                     ? (int)(sw - 1 - fx) : fx);
			if (sxi < 0 || sxi >= (int)srcw) continue;
			buf[(size_t)fy * (size_t)sw + (size_t)fx] =
				src[(size_t)syi * (size_t)srcw + (size_t)sxi];
		}
	}
	tex = SDL_CreateTexture(s->renderer, SDL_PIXELFORMAT_ARGB8888,
	                        SDL_TEXTUREACCESS_STREAMING, (int)sw, (int)sh);
	if (!tex) {
		free(buf);
		sloth_push(x, -256);
		return;
	}
	SDL_SetTextureScaleMode(tex, SDL_SCALEMODE_NEAREST);
	SDL_SetTextureBlendMode(tex, SDL_BLENDMODE_BLEND);
	if (!SDL_UpdateTexture(tex, NULL, buf, (int)sw * 4)) {
		SDL_DestroyTexture(tex);
		free(buf);
		sloth_push(x, -256);
		return;
	}
	SDL_SetRenderTarget(s->renderer, NULL);
	SDL_SetRenderClipRect(s->renderer, NULL);
	dstrect.x = (float)dx;
	dstrect.y = (float)dy;
	dstrect.w = (float)sw;
	dstrect.h = (float)sh;
	if (!SDL_RenderTexture(s->renderer, tex, NULL, &dstrect)) {
		SDL_DestroyTexture(tex);
		free(buf);
		sloth_push(x, -256);
		return;
	}
	SDL_DestroyTexture(tex);
	free(buf);
	sloth_push(x, 0);
}

static void dodo_gfx_batch_target_(X* x) {
	GfxNative *s = gfx_native(x);
	CELL vh, vw, vy, vx, h, w, pix, kind;
	if (!sloth__check_data_stack(x, 8, 1)) return;
	vh = sloth_pop(x);
	vw = sloth_pop(x);
	vy = sloth_pop(x);
	vx = sloth_pop(x);
	h = sloth_pop(x);
	w = sloth_pop(x);
	pix = sloth_pop(x);
	kind = sloth_pop(x);
	if (!s || !s->ready || !s->renderer || (kind != 1 && kind != 2)
	    || w <= 0 || h <= 0 || (kind == 2 && !pix)
	    || vw < 0 || vh < 0) {
		sloth_push(x, -256);
		return;
	}
	if (s->batch_kind != 0
	    && s->batch_kind == (int)kind
	    && s->batch_pix == (uint32_t *)(uCELL)pix
	    && s->batch_w == (int)w && s->batch_h == (int)h
	    && s->clip_x == (int)vx && s->clip_y == (int)vy
	    && s->clip_w == (int)vw && s->clip_h == (int)vh) {
		sloth_push(x, 0);
		return;
	}
	if (s->batch_kind != 0) {
		if (!gfx_flush(s)) {
			sloth_push(x, -256);
			return;
		}
	}
	s->batch_kind = (int)kind;
	s->batch_pix = (uint32_t *)(uCELL)pix;
	s->batch_w = (int)w;
	s->batch_h = (int)h;
	s->clip_x = (int)vx;
	s->clip_y = (int)vy;
	s->clip_w = (int)vw;
	s->clip_h = (int)vh;
	s->tri_count = 0;
	sloth_push(x, 0);
}

static void dodo_gfx_tri_(X* x) {
	GfxNative *s = gfx_native(x);
	CELL ca, cb, cc;
	GfxSv *a, *b, *c;
	GfxTri *t;
	if (!sloth__check_data_stack(x, 3, 1)) return;
	cc = sloth_pop(x);
	cb = sloth_pop(x);
	ca = sloth_pop(x);
	if (!s || s->batch_kind == 0 || !ca || !cb || !cc) {
		sloth_push(x, -256);
		return;
	}
	if (!ensure_tri_cap(s, s->tri_count + 1)) {
		sloth_push(x, -256);
		return;
	}
	a = (GfxSv *)(uCELL)ca;
	b = (GfxSv *)(uCELL)cb;
	c = (GfxSv *)(uCELL)cc;
	t = &s->tris[s->tri_count];
	t->v[0] = *a;
	t->v[1] = *b;
	t->v[2] = *c;
	t->z = (a->v[2] + b->v[2] + c->v[2]) / 3.0;
	t->seq = s->tri_seq++;
	s->tri_count++;
	sloth_push(x, 0);
}

static void dodo_gfx_flush_(X* x) {
	GfxNative *s = gfx_native(x);
	if (!sloth__check_data_stack(x, 0, 1)) return;
	sloth_push(x, gfx_flush(s) ? 0 : -256);
}

void dodo_bootstrap_graphics(X* x) {
	GfxNative *s;
	CELL err;
	if (sloth_find_word(x, "BEGIN-FRAME")) return;
	s = (GfxNative *)calloc(1, sizeof(GfxNative));
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	sloth_user_set(x, DODO_GRAPHICS_USER_VAR, (CELL)(uCELL)s);
	sloth_code(x, "(GFX-OPEN)", sloth_primitive(x, &dodo_gfx_open_));
	sloth_code(x, "(GFX-PRESENT)", sloth_primitive(x, &dodo_gfx_present_));
	sloth_code(x, "(GFX-CLEAR)", sloth_primitive(x, &dodo_gfx_clear_));
	sloth_code(x, "(GFX-FILL)", sloth_primitive(x, &dodo_gfx_fill_));
	sloth_code(x, "(GFX-BLIT-MEM)", sloth_primitive(x, &dodo_gfx_blit_mem_));
	sloth_code(x, "(GFX-BLIT-DISPLAY)", sloth_primitive(x, &dodo_gfx_blit_display_));
	sloth_code(x, "(GFX-BATCH-TARGET)", sloth_primitive(x, &dodo_gfx_batch_target_));
	sloth_code(x, "(GFX-TRI)", sloth_primitive(x, &dodo_gfx_tri_));
	sloth_code(x, "(GFX-FLUSH)", sloth_primitive(x, &dodo_gfx_flush_));
	sloth_code(x, "(GFX-CLOSE)", sloth_primitive(x, &dodo_gfx_close_));
	err = sloth_include(x, "dodo/graphics.4th");
	if (err) sloth_throw(x, err);
}

void dodo_graphics_shutdown(X* x) {
	GfxNative *s;
	if (!x) return;
	s = gfx_native(x);
	if (!s) return;
	close_display(s);
	free(s);
	sloth_user_set(x, DODO_GRAPHICS_USER_VAR, 0);
}
