/* Thin SDL3 display backing for the Forth graphics layer. All API,
 * state, raster, camera, clipping and triangle logic lives in
 * 4th/dodo/graphics.4th; this file only opens/presents/closes the
 * display capability. */

#include "sloth_graphics.h"
#include <SDL3/SDL.h>
#include <stdlib.h>

typedef struct GfxNative {
	SDL_Window *window;
	SDL_Renderer *renderer;
	SDL_Texture *texture;
	int w, h;
	int ready;
} GfxNative;

static GfxNative *gfx_native(X* x) {
	return (GfxNative *)sloth_user_get(x, DODO_GRAPHICS_USER_VAR);
}

static SDL_Texture *make_texture(SDL_Renderer *renderer, int w, int h) {
	SDL_Texture *tex;
	tex = SDL_CreateTexture(renderer, SDL_PIXELFORMAT_ARGB8888,
	                        SDL_TEXTUREACCESS_STREAMING, w, h);
	if (!tex) return 0;
	SDL_SetTextureScaleMode(tex, SDL_SCALEMODE_NEAREST);
	return tex;
}

static void close_display(GfxNative *s) {
	if (s->texture) SDL_DestroyTexture(s->texture);
	if (s->renderer) SDL_DestroyRenderer(s->renderer);
	if (s->window) SDL_DestroyWindow(s->window);
	s->texture = 0;
	s->renderer = 0;
	s->window = 0;
	s->w = 0;
	s->h = 0;
	s->ready = 0;
}

/* (GFX-OPEN) ( w h -- ior ) */
static void dodo_gfx_open_(X* x) {
	GfxNative *s = gfx_native(x);
	CELL w, h;
	const char *title;
	SDL_Texture *tex;

	if (!sloth__check_data_stack(x, 2, 1)) return;
	h = sloth_pop(x);
	w = sloth_pop(x);
	if (!s || w <= 0 || h <= 0) {
		sloth_push(x, -256);
		return;
	}
	if (s->ready && s->w == (int)w && s->h == (int)h) {
		sloth_push(x, 0);
		return;
	}
	if (s->ready) {
		tex = make_texture(s->renderer, (int)w, (int)h);
		if (!tex) {
			sloth_push(x, -256);
			return;
		}
		if (s->texture) SDL_DestroyTexture(s->texture);
		s->texture = tex;
		s->w = (int)w;
		s->h = (int)h;
		SDL_SetRenderLogicalPresentation(s->renderer, (int)w, (int)h,
		                                 SDL_LOGICAL_PRESENTATION_LETTERBOX);
		sloth_push(x, 0);
		return;
	}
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
	tex = make_texture(s->renderer, (int)w, (int)h);
	if (!tex) {
		close_display(s);
		sloth_push(x, -256);
		return;
	}
	s->texture = tex;
	s->w = (int)w;
	s->h = (int)h;
	SDL_SetRenderLogicalPresentation(s->renderer, (int)w, (int)h,
	                                 SDL_LOGICAL_PRESENTATION_LETTERBOX);
	s->ready = 1;
	sloth_push(x, 0);
}

/* (GFX-PRESENT) ( addr -- ior ) */
static void dodo_gfx_present_(X* x) {
	GfxNative *s = gfx_native(x);
	CELL addr;

	if (!sloth__check_data_stack(x, 1, 1)) return;
	addr = sloth_pop(x);
	if (!s || !s->ready || !addr) {
		sloth_push(x, -256);
		return;
	}
	if (!SDL_UpdateTexture(s->texture, NULL, (const void *)(uCELL)addr,
	                       s->w * (int)sizeof(Uint32))) {
		sloth_push(x, -256);
		return;
	}
	SDL_SetRenderDrawColor(s->renderer, 0, 0, 0, 255);
	SDL_RenderClear(s->renderer);
	if (!SDL_RenderTexture(s->renderer, s->texture, NULL, NULL)
	    || !SDL_RenderPresent(s->renderer)) {
		sloth_push(x, -256);
		return;
	}
	sloth_push(x, 0);
}

/* (GFX-CLOSE) ( -- ) */
static void dodo_gfx_close_(X* x) {
	GfxNative *s = gfx_native(x);
	if (s) close_display(s);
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
