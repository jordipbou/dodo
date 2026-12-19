#include "sloth_graphics.h"
#include <dodo_common.h>
#include <SDL3/SDL.h>
#include <math.h>
#include <stdint.h>
#include <string.h>
#include <stdlib.h>

#define DODO_CODE(w, f) sloth_code(x, w, sloth_primitive(x, &dodo_graphics_##f##_))

#define GFX_MAGIC       0x47465821
#define GFX_KIND_RASTER 1
#define GFX_KIND_CAMERA 2
#define GFX_KIND_VIEWP  3

#define GFX_TRANSPARENT 0u
#define GFX_WHITE       0xFFFFFFFFu
#define GFX_DEPTH_FAR   1.0e30f
#define GFX_PI          3.14159265358979323846

#define GFX_TARGET_NONE    0
#define GFX_TARGET_DISPLAY 1
#define GFX_TARGET_RASTER  2

#define GFX_DEFAULT_WIDTH  640
#define GFX_DEFAULT_HEIGHT 480

typedef struct GfxRaster {
	int kind;
	int magic;
	int w, h;
	uint32_t *pixels;
	float *depth;
} GfxRaster;

typedef struct GfxCamera {
	int kind;
	int magic;
	double pos[3];
	double right[3];
	double up[3];
	double forward[3];
	int perspective;
	double visible_size;
	double fovy;
	double near_z, far_z;
} GfxCamera;

typedef struct GfxViewport {
	int kind;
	int magic;
	int x, y, w, h;
	GfxCamera *camera;
} GfxViewport;

typedef struct GfxVertex {
	double pos[3];
	double nrm[3];
	uint32_t color;
} GfxVertex;

typedef struct GfxLight {
	double ambient;
	double diffuse;
	double dir[3];
} GfxLight;

typedef struct GfxState {
	/* Display (implicit singleton) */
	int display_ready;
	SDL_Window *window;
	SDL_Renderer *renderer;
	SDL_Texture *texture;
	int disp_w, disp_h;
	uint32_t *disp_pixels;
	float *disp_depth;

	/* Frame */
	int in_frame;

	/* Current target */
	int target_kind;
	GfxRaster *target_raster;

	/* Current viewport and camera */
	int vp_default;
	int vp_x, vp_y, vp_w, vp_h;
	GfxCamera *active_camera; /* 0 = default camera */

	/* Current model transform, column-major, translation 12,13,14 */
	double model[16];
	GfxLight light;

	/* Geometry context */
	int in_geometry;
	GfxVertex pending[3];
	int pending_count;
	double cur_normal[3];
	uint32_t cur_color;
} GfxState;

typedef struct GfxTarget {
	int w, h;
	uint32_t *pixels;
	float *depth;
	int is_display;
} GfxTarget;

typedef struct GfxScope {
	int target_kind;
	GfxRaster *target_raster;
	int vp_default;
	int vp_x, vp_y, vp_w, vp_h;
	GfxCamera *active_camera;
	double model[16];
	GfxLight light;
} GfxScope;

static GfxState *gfx_state(X* x) {
	return (GfxState *)sloth_user_get(x, DODO_GRAPHICS_USER_VAR);
}

/* -- Small maths helpers -------------------------------- */

static void mat_identity(double m[16]) {
	int i;
	for (i = 0; i < 16; i++) m[i] = 0.0;
	m[0] = m[5] = m[10] = m[15] = 1.0;
}

static void mat_mul(const double a[16], const double b[16], double out[16]) {
	double r[16];
	int c, row, k;
	for (c = 0; c < 4; c++) {
		for (row = 0; row < 4; row++) {
			double v = 0.0;
			for (k = 0; k < 4; k++) {
				v += a[k * 4 + row] * b[c * 4 + k];
			}
			r[c * 4 + row] = v;
		}
	}
	memcpy(out, r, sizeof(r));
}

static void mat_translate(double m[16], double x, double y, double z) {
	double t[16];
	mat_identity(t);
	t[12] = x;
	t[13] = y;
	t[14] = z;
	mat_mul(m, t, m);
}

static void mat_scale(double m[16], double x, double y, double z) {
	double t[16];
	mat_identity(t);
	t[0] = x;
	t[5] = y;
	t[10] = z;
	mat_mul(m, t, m);
}

static void mat_rotate_axis(double m[16], double angle, double ax, double ay, double az) {
	double t[16];
	double len, c, s, oc, x, y, z;
	len = sqrt(ax * ax + ay * ay + az * az);
	if (len < 1.0e-12) return;
	x = ax / len;
	y = ay / len;
	z = az / len;
	c = cos(angle);
	s = sin(angle);
	oc = 1.0 - c;
	mat_identity(t);
	t[0] = oc * x * x + c;
	t[1] = oc * x * y + s * z;
	t[2] = oc * x * z - s * y;
	t[4] = oc * x * y - s * z;
	t[5] = oc * y * y + c;
	t[6] = oc * y * z + s * x;
	t[8] = oc * x * z + s * y;
	t[9] = oc * y * z - s * x;
	t[10] = oc * z * z + c;
	mat_mul(m, t, m);
}

static void transform_point(const double m[16], const double p[3], double out[3]) {
	out[0] = m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12];
	out[1] = m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13];
	out[2] = m[2] * p[0] + m[6] * p[1] + m[10] * p[2] + m[14];
}

static int vec_normalize(double v[3]) {
	double len = sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
	if (len < 1.0e-12) return 0;
	v[0] /= len;
	v[1] /= len;
	v[2] /= len;
	return 1;
}

static void vec_cross(const double a[3], const double b[3], double out[3]) {
	out[0] = a[1] * b[2] - a[2] * b[1];
	out[1] = a[2] * b[0] - a[0] * b[2];
	out[2] = a[0] * b[1] - a[1] * b[0];
}

static double vec_dot(const double a[3], const double b[3]) {
	return a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
}

/* Inverse transpose of the upper 3x3 of m, stored row-major in nm[9]. */
static void normal_matrix(const double m[16], double nm[9]) {
	double a00 = m[0], a01 = m[4], a02 = m[8];
	double a10 = m[1], a11 = m[5], a12 = m[9];
	double a20 = m[2], a21 = m[6], a22 = m[10];
	double c00 = a11 * a22 - a12 * a21;
	double c01 = -(a10 * a22 - a12 * a20);
	double c02 = a10 * a21 - a11 * a20;
	double c10 = -(a01 * a22 - a02 * a21);
	double c11 = a00 * a22 - a02 * a20;
	double c12 = -(a00 * a21 - a01 * a20);
	double c20 = a01 * a12 - a02 * a11;
	double c21 = -(a00 * a12 - a02 * a10);
	double c22 = a00 * a11 - a01 * a10;
	double det = a00 * c00 + a01 * c01 + a02 * c02;
	if (fabs(det) < 1.0e-12) {
		nm[0] = a00; nm[1] = a01; nm[2] = a02;
		nm[3] = a10; nm[4] = a11; nm[5] = a12;
		nm[6] = a20; nm[7] = a21; nm[8] = a22;
		return;
	}
	nm[0] = c00 / det; nm[1] = c01 / det; nm[2] = c02 / det;
	nm[3] = c10 / det; nm[4] = c11 / det; nm[5] = c12 / det;
	nm[6] = c20 / det; nm[7] = c21 / det; nm[8] = c22 / det;
}

static void transform_normal(const double nm[9], const double n[3], double out[3]) {
	out[0] = nm[0] * n[0] + nm[1] * n[1] + nm[2] * n[2];
	out[1] = nm[3] * n[0] + nm[4] * n[1] + nm[5] * n[2];
	out[2] = nm[6] * n[0] + nm[7] * n[1] + nm[8] * n[2];
}

/* -- Object helpers ------------------------------------- */

static int obj_valid(CELL h, int kind) {
	int *o = (int *)(uintptr_t)h;
	if (!h || !o) return 0;
	if (o[0] != kind || o[1] != GFX_MAGIC) return 0;
	return 1;
}

static GfxCamera *cam_valid(CELL h) {
	if (h && obj_valid(h, GFX_KIND_CAMERA)) return (GfxCamera *)(uintptr_t)h;
	return 0;
}

static GfxRaster *raster_valid(CELL h) {
	if (h && obj_valid(h, GFX_KIND_RASTER)) return (GfxRaster *)(uintptr_t)h;
	return 0;
}

static GfxViewport *viewp_valid(CELL h) {
	if (h && obj_valid(h, GFX_KIND_VIEWP)) return (GfxViewport *)(uintptr_t)h;
	return 0;
}

/* -- Defaults ------------------------------------------- */

static void default_light(GfxLight *l) {
	l->ambient = 1.0;
	l->diffuse = 0.0;
	l->dir[0] = 0.0;
	l->dir[1] = 1.0;
	l->dir[2] = 0.0;
}

static void default_camera(GfxCamera *c) {
	memset(c, 0, sizeof(*c));
	c->kind = GFX_KIND_CAMERA;
	c->magic = 0;
	c->pos[0] = 0.0;
	c->pos[1] = 0.0;
	c->pos[2] = 1.0;
	c->right[0] = 1.0;
	c->right[1] = 0.0;
	c->right[2] = 0.0;
	c->up[0] = 0.0;
	c->up[1] = 1.0;
	c->up[2] = 0.0;
	c->forward[0] = 0.0;
	c->forward[1] = 0.0;
	c->forward[2] = -1.0;
	c->perspective = 0;
	c->visible_size = 0.0;
	c->fovy = GFX_PI / 3.0;
	c->near_z = 0.1;
	c->far_z = 100.0;
}

static void reset_frame_state(GfxState *s) {
	s->vp_default = 1;
	s->vp_x = s->vp_y = 0;
	s->vp_w = s->vp_h = 0;
	s->active_camera = 0;
	mat_identity(s->model);
	default_light(&s->light);
	s->pending_count = 0;
	s->cur_normal[0] = 0.0;
	s->cur_normal[1] = 0.0;
	s->cur_normal[2] = 1.0;
	s->cur_color = GFX_WHITE;
	s->in_geometry = 0;
}

/* -- Target and viewport helpers ------------------------ */

static int get_target(GfxState *s, GfxTarget *t) {
	memset(t, 0, sizeof(*t));
	if (s->target_kind == GFX_TARGET_DISPLAY) {
		if (!s->display_ready || !s->disp_pixels || !s->disp_depth) return 0;
		t->w = s->disp_w;
		t->h = s->disp_h;
		t->pixels = s->disp_pixels;
		t->depth = s->disp_depth;
		t->is_display = 1;
		return 1;
	}
	if (s->target_kind == GFX_TARGET_RASTER) {
		GfxRaster *r = s->target_raster;
		if (!r || r->kind != GFX_KIND_RASTER || r->magic != GFX_MAGIC) return 0;
		if (!r->pixels) return 0;
		t->w = r->w;
		t->h = r->h;
		t->pixels = r->pixels;
		t->depth = r->depth;
		t->is_display = 0;
		return 1;
	}
	return 0;
}

/* Effective viewport rectangle, clipped to the target. */
static int get_viewport(GfxState *s, GfxTarget *t, int *vx, int *vy, int *vw, int *vh) {
	int x0, y0, x1, y1;
	if (s->vp_default) {
		x0 = 0;
		y0 = 0;
		x1 = t->w;
		y1 = t->h;
	} else {
		x0 = s->vp_x;
		y0 = s->vp_y;
		x1 = s->vp_x + s->vp_w;
		y1 = s->vp_y + s->vp_h;
	}
	if (x0 < 0) x0 = 0;
	if (y0 < 0) y0 = 0;
	if (x1 > t->w) x1 = t->w;
	if (y1 > t->h) y1 = t->h;
	if (x1 <= x0 || y1 <= y0) return 0;
	*vx = x0;
	*vy = y0;
	*vw = x1 - x0;
	*vh = y1 - y0;
	return 1;
}

static void clear_depth_rect(GfxTarget *t, int x, int y, int w, int h) {
	int x0 = x, y0 = y, x1 = x + w, y1 = y + h, row, col;
	if (!t->depth) return;
	if (x0 < 0) x0 = 0;
	if (y0 < 0) y0 = 0;
	if (x1 > t->w) x1 = t->w;
	if (y1 > t->h) y1 = t->h;
	if (x1 <= x0 || y1 <= y0) return;
	for (row = y0; row < y1; row++) {
		float *p = t->depth + (size_t)row * (size_t)t->w;
		for (col = x0; col < x1; col++) p[col] = GFX_DEPTH_FAR;
	}
}

static void clear_depth_all(GfxState *s) {
	GfxTarget t;
	if (!get_target(s, &t)) return;
	clear_depth_rect(&t, 0, 0, t.w, t.h);
}

/* -- Display -------------------------------------------- */

static int alloc_display_buffers(GfxState *s, int w, int h) {
	uint32_t *pixels;
	float *depth;
	size_t count = (size_t)w * (size_t)h;
	if (w <= 0 || h <= 0) return 0;
	if (count / (size_t)w != (size_t)h) return 0;
	pixels = (uint32_t *)malloc(count * sizeof(uint32_t));
	if (!pixels) return 0;
	depth = (float *)malloc(count * sizeof(float));
	if (!depth) {
		free(pixels);
		return 0;
	}
	memset(pixels, 0, count * sizeof(uint32_t));
	memset(depth, 0, count * sizeof(float));
	s->disp_pixels = pixels;
	s->disp_depth = depth;
	s->disp_w = w;
	s->disp_h = h;
	clear_depth_all(s);
	return 1;
}

static int create_display_texture(GfxState *s) {
	SDL_Texture *tex;
	tex = SDL_CreateTexture(s->renderer, SDL_PIXELFORMAT_ARGB8888,
	                        SDL_TEXTUREACCESS_STREAMING,
	                        s->disp_w, s->disp_h);
	if (!tex) return 0;
	SDL_SetTextureScaleMode(tex, SDL_SCALEMODE_NEAREST);
	if (s->texture) SDL_DestroyTexture(s->texture);
	s->texture = tex;
	return 1;
}

static int display_create(GfxState *s, int w, int h) {
	const char *title;
	if (s->display_ready) return 1;
	if (!SDL_Init(SDL_INIT_VIDEO)) return 0;
	title = SDL_GetAppMetadataProperty(SDL_PROP_APP_METADATA_NAME_STRING);
	if (!title || !*title) title = "DODO";
	if (!SDL_CreateWindowAndRenderer(title, w, h, SDL_WINDOW_RESIZABLE,
	                                 &s->window, &s->renderer)) {
		s->window = 0;
		s->renderer = 0;
		return 0;
	}
	if (!alloc_display_buffers(s, w, h)) {
		SDL_DestroyRenderer(s->renderer);
		SDL_DestroyWindow(s->window);
		s->renderer = 0;
		s->window = 0;
		return 0;
	}
	if (!create_display_texture(s)) {
		free(s->disp_pixels);
		free(s->disp_depth);
		s->disp_pixels = 0;
		s->disp_depth = 0;
		SDL_DestroyRenderer(s->renderer);
		SDL_DestroyWindow(s->window);
		s->renderer = 0;
		s->window = 0;
		return 0;
	}
	SDL_SetRenderLogicalPresentation(s->renderer, w, h,
	                                 SDL_LOGICAL_PRESENTATION_LETTERBOX);
	s->display_ready = 1;
	return 1;
}

static int display_set_size(GfxState *s, int w, int h) {
	uint32_t *np;
	float *nd;
	size_t count;
	if (w <= 0 || h <= 0) return 0;
	if (!s->display_ready) return display_create(s, w, h);
	if (w == s->disp_w && h == s->disp_h) return 1;
	count = (size_t)w * (size_t)h;
	if (count / (size_t)w != (size_t)h) return 0;
	np = (uint32_t *)malloc(count * sizeof(uint32_t));
	if (!np) return 0;
	nd = (float *)malloc(count * sizeof(float));
	if (!nd) {
		free(np);
		return 0;
	}
	memset(np, 0, count * sizeof(uint32_t));
	memset(nd, 0, count * sizeof(float));
	free(s->disp_pixels);
	free(s->disp_depth);
	s->disp_pixels = np;
	s->disp_depth = nd;
	s->disp_w = w;
	s->disp_h = h;
	clear_depth_all(s);
	if (!create_display_texture(s)) return 0;
	SDL_SetRenderLogicalPresentation(s->renderer, w, h,
	                                 SDL_LOGICAL_PRESENTATION_LETTERBOX);
	return 1;
}

static int display_present(GfxState *s) {
	if (!s->display_ready || !s->texture || !s->renderer) return 0;
	if (!SDL_UpdateTexture(s->texture, NULL, s->disp_pixels,
	                       s->disp_w * (int)sizeof(uint32_t))) return 0;
	SDL_SetRenderDrawColor(s->renderer, 0, 0, 0, 255);
	SDL_RenderClear(s->renderer);
	if (!SDL_RenderTexture(s->renderer, s->texture, NULL, NULL)) return 0;
	if (!SDL_RenderPresent(s->renderer)) return 0;
	return 1;
}

/* -- State scoping -------------------------------------- */

static void scope_save(GfxState *s, GfxScope *sc) {
	sc->target_kind = s->target_kind;
	sc->target_raster = s->target_raster;
	sc->vp_default = s->vp_default;
	sc->vp_x = s->vp_x;
	sc->vp_y = s->vp_y;
	sc->vp_w = s->vp_w;
	sc->vp_h = s->vp_h;
	sc->active_camera = s->active_camera;
	memcpy(sc->model, s->model, sizeof(sc->model));
	sc->light = s->light;
}

static void scope_restore(GfxState *s, const GfxScope *sc) {
	s->target_kind = sc->target_kind;
	s->target_raster = sc->target_raster;
	s->vp_default = sc->vp_default;
	s->vp_x = sc->vp_x;
	s->vp_y = sc->vp_y;
	s->vp_w = sc->vp_w;
	s->vp_h = sc->vp_h;
	s->active_camera = sc->active_camera;
	memcpy(s->model, sc->model, sizeof(sc->model));
	s->light = sc->light;
}

static void run_scoped(X* x, GfxState *s, GfxScope *sc, CELL xt) {
	CELL err;
	err = sloth_catch(x, xt);
	scope_restore(s, sc);
	if (err) sloth_throw(x, err);
}

/* -- Colours -------------------------------------------- */

static void dodo_graphics_rgb_(X* x) {
	CELL r, g, b;
	if (!sloth__check_data_stack(x, 3, 1)) return;
	b = sloth_pop(x);
	g = sloth_pop(x);
	r = sloth_pop(x);
	if (r < 0) r = 0; else if (r > 255) r = 255;
	if (g < 0) g = 0; else if (g > 255) g = 255;
	if (b < 0) b = 0; else if (b > 255) b = 255;
	sloth_push(x, (CELL)(0xFF000000u | ((uint32_t)r << 16)
	                    | ((uint32_t)g << 8) | (uint32_t)b));
}

static void dodo_graphics_color_to_rgb_(X* x) {
	uint32_t c;
	if (!sloth__check_data_stack(x, 1, 3)) return;
	c = (uint32_t)sloth_pop(x);
	sloth_push(x, (CELL)((c >> 16) & 0xFFu));
	sloth_push(x, (CELL)((c >> 8) & 0xFFu));
	sloth_push(x, (CELL)(c & 0xFFu));
}

/* -- Display and frame lifecycle ------------------------ */

static void dodo_graphics_display_size_(X* x) {
	CELL w, h;
	GfxState *s = gfx_state(x);
	if (!sloth__check_data_stack(x, 2, 0)) return;
	h = sloth_pop(x);
	w = sloth_pop(x);
	if (!s || w <= 0 || h <= 0) {
		sloth_throw(x, -256);
		return;
	}
	if (!display_set_size(s, (int)w, (int)h)) {
		sloth_throw(x, -256);
		return;
	}
}

static void dodo_graphics_begin_frame_(X* x) {
	GfxState *s = gfx_state(x);
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	if (s->in_frame) {
		sloth_throw(x, -256);
		return;
	}
	if (!display_create(s, GFX_DEFAULT_WIDTH, GFX_DEFAULT_HEIGHT)) {
		sloth_throw(x, -256);
		return;
	}
	s->in_frame = 1;
	s->target_kind = GFX_TARGET_DISPLAY;
	s->target_raster = 0;
	reset_frame_state(s);
	clear_depth_all(s);
}

static void dodo_graphics_end_frame_(X* x) {
	GfxState *s = gfx_state(x);
	int ok;
	if (!s || !s->in_frame) {
		sloth_throw(x, -256);
		return;
	}
	ok = display_present(s);
	s->in_frame = 0;
	s->target_kind = GFX_TARGET_NONE;
	s->target_raster = 0;
	reset_frame_state(s);
	if (!ok) {
		sloth_throw(x, -256);
		return;
	}
}

static void dodo_graphics_clear_(X* x) {
	GfxState *s = gfx_state(x);
	GfxTarget t;
	uint32_t c;
	size_t i, n;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	c = (uint32_t)sloth_pop(x);
	if (!s || !get_target(s, &t)) {
		sloth_throw(x, -256);
		return;
	}
	if (t.is_display && c == GFX_TRANSPARENT) return;
	n = (size_t)t.w * (size_t)t.h;
	if (c == GFX_TRANSPARENT) {
		for (i = 0; i < n; i++) t.pixels[i] = GFX_TRANSPARENT;
	} else {
		for (i = 0; i < n; i++) t.pixels[i] = c;
	}
}

static void dodo_graphics_pixel_store_(X* x) {
	GfxState *s = gfx_state(x);
	GfxTarget t;
	CELL px, py, col;
	if (!sloth__check_data_stack(x, 3, 0)) return;
	col = sloth_pop(x);
	py = sloth_pop(x);
	px = sloth_pop(x);
	if (!s || !get_target(s, &t)) {
		sloth_throw(x, -256);
		return;
	}
	if (px < 0 || py < 0 || px >= t.w || py >= t.h) return;
	if (t.is_display && (uint32_t)col == GFX_TRANSPARENT) return;
	t.pixels[(size_t)py * (size_t)t.w + (size_t)px] = (uint32_t)col;
}

static void dodo_graphics_pixel_fetch_(X* x) {
	GfxState *s = gfx_state(x);
	GfxTarget t;
	CELL px, py;
	uint32_t c;
	if (!sloth__check_data_stack(x, 2, 1)) return;
	py = sloth_pop(x);
	px = sloth_pop(x);
	if (!s || !get_target(s, &t)) {
		sloth_throw(x, -256);
		return;
	}
	if (px < 0 || py < 0 || px >= t.w || py >= t.h) {
		sloth_push(x, (CELL)GFX_TRANSPARENT);
		return;
	}
	c = t.pixels[(size_t)py * (size_t)t.w + (size_t)px];
	sloth_push(x, (CELL)c);
}

static void dodo_graphics_blit_(X* x) {
	GfxState *s = gfx_state(x);
	GfxTarget dst;
	CELL flags, dy, dx, sh, sw, sy, sx, srch;
	GfxRaster *src;
	int fy, fx;
	uint32_t f;
	if (!sloth__check_data_stack(x, 8, 0)) return;
	flags = sloth_pop(x);
	dy = sloth_pop(x);
	dx = sloth_pop(x);
	sh = sloth_pop(x);
	sw = sloth_pop(x);
	sy = sloth_pop(x);
	sx = sloth_pop(x);
	srch = sloth_pop(x);
	if (!s || !get_target(s, &dst)) {
		sloth_throw(x, -256);
		return;
	}
	src = raster_valid(srch);
	if (!src) {
		sloth_throw(x, -256);
		return;
	}
	if (s->target_kind == GFX_TARGET_RASTER && src == s->target_raster) return;
	f = (uint32_t)flags;
	if (f & ~3u) return;
	if (sw <= 0 || sh <= 0) return;
	for (fy = 0; fy < (int)sh; fy++) {
		int syi = (int)sy + ((f & 2u) ? (int)(sh - 1 - fy) : fy);
		int dyi = (int)dy + fy;
		if (syi < 0 || syi >= src->h || dyi < 0 || dyi >= dst.h) continue;
		for (fx = 0; fx < (int)sw; fx++) {
			int sxi = (int)sx + ((f & 1u) ? (int)(sw - 1 - fx) : fx);
			int dxi = (int)dx + fx;
			uint32_t c;
			if (sxi < 0 || sxi >= src->w || dxi < 0 || dxi >= dst.w) continue;
			c = src->pixels[(size_t)syi * (size_t)src->w + (size_t)sxi];
			if (c == GFX_TRANSPARENT) continue;
			dst.pixels[(size_t)dyi * (size_t)dst.w + (size_t)dxi] = c;
		}
	}
}

/* -- Rasters -------------------------------------------- */

static void dodo_graphics_raster_new_(X* x) {
	CELL w, h;
	GfxRaster *r;
	uint32_t *pixels;
	float *depth;
	size_t count, i;
	if (!sloth__check_data_stack(x, 2, 1)) return;
	h = sloth_pop(x);
	w = sloth_pop(x);
	if (w <= 0 || h <= 0) {
		sloth_push(x, 0);
		return;
	}
	count = (size_t)w * (size_t)h;
	if (count / (size_t)w != (size_t)h) {
		sloth_push(x, 0);
		return;
	}
	r = (GfxRaster *)malloc(sizeof(GfxRaster));
	if (!r) {
		sloth_push(x, 0);
		return;
	}
	pixels = (uint32_t *)calloc(count, sizeof(uint32_t));
	depth = (float *)malloc(count * sizeof(float));
	if (!pixels || !depth) {
		free(pixels);
		free(depth);
		free(r);
		sloth_push(x, 0);
		return;
	}
	for (i = 0; i < count; i++) depth[i] = GFX_DEPTH_FAR;
	r->kind = GFX_KIND_RASTER;
	r->magic = GFX_MAGIC;
	r->w = (int)w;
	r->h = (int)h;
	r->pixels = pixels;
	r->depth = depth;
	sloth_push(x, (CELL)(uintptr_t)r);
}

static void dodo_graphics_destroy_(X* x) {
	CELL h;
	int *o;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	h = sloth_pop(x);
	if (!h) return;
	o = (int *)(uintptr_t)h;
	if (o[1] != GFX_MAGIC) return;
	if (o[0] == GFX_KIND_RASTER) {
		GfxRaster *r = (GfxRaster *)o;
		free(r->pixels);
		free(r->depth);
		r->magic = 0;
		free(r);
	} else if (o[0] == GFX_KIND_CAMERA || o[0] == GFX_KIND_VIEWP) {
		o[1] = 0;
		free(o);
	}
}

static void dodo_graphics_with_raster_(X* x) {
	GfxState *s = gfx_state(x);
	GfxScope sc;
	GfxRaster *r;
	CELL xt, h;
	if (!sloth__check_data_stack(x, 2, 0)) return;
	xt = sloth_pop(x);
	h = sloth_pop(x);
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	r = raster_valid(h);
	if (!r) {
		sloth_throw(x, -256);
		return;
	}
	scope_save(s, &sc);
	s->target_kind = GFX_TARGET_RASTER;
	s->target_raster = r;
	run_scoped(x, s, &sc, xt);
}

/* -- Cameras -------------------------------------------- */

static void dodo_graphics_camera_new_(X* x) {
	GfxCamera *c = (GfxCamera *)malloc(sizeof(GfxCamera));
	if (!c) {
		sloth_push(x, 0);
		return;
	}
	default_camera(c);
	c->magic = GFX_MAGIC;
	sloth_push(x, (CELL)(uintptr_t)c);
}

static GfxCamera *pop_camera(X* x) {
	CELL h = sloth_pop(x);
	return cam_valid(h);
}

static void dodo_graphics_camera_position_(X* x) {
	GfxCamera *c;
	double z, y, xx;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 3, 0)) return;
	z = sloth_f_pop(x);
	y = sloth_f_pop(x);
	xx = sloth_f_pop(x);
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	c->pos[0] = xx;
	c->pos[1] = y;
	c->pos[2] = z;
}

static void dodo_graphics_look_at_(X* x) {
	GfxCamera *c;
	double z, y, xx;
	double f[3], r[3], u[3], upw[3];
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 3, 0)) return;
	z = sloth_f_pop(x);
	y = sloth_f_pop(x);
	xx = sloth_f_pop(x);
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	f[0] = xx - c->pos[0];
	f[1] = y - c->pos[1];
	f[2] = z - c->pos[2];
	if (!vec_normalize(f)) return;
	upw[0] = 0.0;
	upw[1] = 1.0;
	upw[2] = 0.0;
	vec_cross(f, upw, r);
	if (!vec_normalize(r)) return;
	vec_cross(r, f, u);
	if (!vec_normalize(u)) return;
	memcpy(c->forward, f, sizeof(f));
	memcpy(c->right, r, sizeof(r));
	memcpy(c->up, u, sizeof(u));
}

static void dodo_graphics_camera_pose_(X* x) {
	GfxCamera *c;
	CELL addr;
	double m[16];
	double t[3];
	if (!sloth__check_data_stack(x, 2, 0)) return;
	addr = sloth_pop(x);
	c = pop_camera(x);
	if (!c || !addr) {
		sloth_throw(x, -256);
		return;
	}
	memcpy(m, (void *)(uintptr_t)addr, sizeof(m));
	t[0] = m[0]; t[1] = m[1]; t[2] = m[2];
	if (!vec_normalize(t)) {
		sloth_throw(x, -256);
		return;
	}
	memcpy(c->right, t, sizeof(t));
	t[0] = m[4]; t[1] = m[5]; t[2] = m[6];
	if (!vec_normalize(t)) {
		sloth_throw(x, -256);
		return;
	}
	memcpy(c->up, t, sizeof(t));
	t[0] = -m[8]; t[1] = -m[9]; t[2] = -m[10];
	if (!vec_normalize(t)) {
		sloth_throw(x, -256);
		return;
	}
	memcpy(c->forward, t, sizeof(t));
	c->pos[0] = m[12];
	c->pos[1] = m[13];
	c->pos[2] = m[14];
}

static void dodo_graphics_camera_euler_(X* x) {
	GfxCamera *c;
	double roll, pitch, yaw;
	double ry[16], rx[16], rz[16], r[16], t[16];
	double cy, sy, cp, sp, cr, sr;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 3, 0)) return;
	roll = sloth_f_pop(x);
	pitch = sloth_f_pop(x);
	yaw = sloth_f_pop(x);
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	cy = cos(yaw); sy = sin(yaw);
	cp = cos(pitch); sp = sin(pitch);
	cr = cos(roll); sr = sin(roll);
	/* Ry */
	mat_identity(ry);
	ry[0] = cy; ry[8] = sy;
	ry[2] = -sy; ry[10] = cy;
	/* Rx */
	mat_identity(rx);
	rx[5] = cp; rx[9] = -sp;
	rx[6] = sp; rx[10] = cp;
	/* Rz */
	mat_identity(rz);
	rz[0] = cr; rz[4] = -sr;
	rz[1] = sr; rz[5] = cr;
	mat_mul(ry, rx, t);
	mat_mul(t, rz, r);
	c->right[0] = r[0]; c->right[1] = r[1]; c->right[2] = r[2];
	c->up[0] = r[4]; c->up[1] = r[5]; c->up[2] = r[6];
	c->forward[0] = -r[8]; c->forward[1] = -r[9]; c->forward[2] = -r[10];
	vec_normalize(c->right);
	vec_normalize(c->up);
	vec_normalize(c->forward);
}

static void dodo_graphics_camera_ortho_(X* x) {
	GfxCamera *c;
	double size;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 1, 0)) return;
	size = sloth_f_pop(x);
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	c->perspective = 0;
	c->visible_size = size;
}

static void dodo_graphics_camera_perspective_(X* x) {
	GfxCamera *c;
	double fovy;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 1, 0)) return;
	fovy = sloth_f_pop(x);
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	c->perspective = 1;
	c->fovy = fovy;
}

static void dodo_graphics_camera_clip_(X* x) {
	GfxCamera *c;
	double near_z, far_z;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 2, 0)) return;
	far_z = sloth_f_pop(x);
	near_z = sloth_f_pop(x);
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	c->near_z = near_z;
	c->far_z = far_z;
}

static void push_vec3(X* x, const double v[3]) {
	sloth_f_push(x, v[0]);
	sloth_f_push(x, v[1]);
	sloth_f_push(x, v[2]);
}

static void dodo_graphics_camera_forward_(X* x) {
	GfxCamera *c;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 0, 3)) return;
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	push_vec3(x, c->forward);
}

static void dodo_graphics_camera_right_(X* x) {
	GfxCamera *c;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 0, 3)) return;
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	push_vec3(x, c->right);
}

static void dodo_graphics_camera_up_(X* x) {
	GfxCamera *c;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	if (!sloth__check_float_stack(x, 0, 3)) return;
	c = pop_camera(x);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	push_vec3(x, c->up);
}

/* -- Viewports ------------------------------------------ */

static void dodo_graphics_viewport_new_(X* x) {
	CELL camh, h, w, y, xx;
	GfxViewport *v;
	GfxCamera *cam = 0;
	if (!sloth__check_data_stack(x, 5, 1)) return;
	camh = sloth_pop(x);
	h = sloth_pop(x);
	w = sloth_pop(x);
	y = sloth_pop(x);
	xx = sloth_pop(x);
	if (camh) {
		cam = cam_valid(camh);
		if (!cam) {
			sloth_push(x, 0);
			return;
		}
	}
	v = (GfxViewport *)malloc(sizeof(GfxViewport));
	if (!v) {
		sloth_push(x, 0);
		return;
	}
	v->kind = GFX_KIND_VIEWP;
	v->magic = GFX_MAGIC;
	v->x = (int)xx;
	v->y = (int)y;
	v->w = (int)w;
	v->h = (int)h;
	v->camera = cam;
	sloth_push(x, (CELL)(uintptr_t)v);
}

static void dodo_graphics_with_viewport_(X* x) {
	GfxState *s = gfx_state(x);
	GfxScope sc;
	GfxViewport *v;
	GfxTarget t;
	CELL xt, h;
	if (!sloth__check_data_stack(x, 2, 0)) return;
	xt = sloth_pop(x);
	h = sloth_pop(x);
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	v = viewp_valid(h);
	if (!v || !get_target(s, &t)) {
		sloth_throw(x, -256);
		return;
	}
	scope_save(s, &sc);
	s->vp_default = 0;
	s->vp_x = v->x;
	s->vp_y = v->y;
	s->vp_w = v->w;
	s->vp_h = v->h;
	s->active_camera = v->camera;
	clear_depth_rect(&t, v->x, v->y, v->w, v->h);
	run_scoped(x, s, &sc, xt);
}

static void dodo_graphics_with_camera_(X* x) {
	GfxState *s = gfx_state(x);
	GfxScope sc;
	GfxCamera *c;
	CELL xt, h;
	if (!sloth__check_data_stack(x, 2, 0)) return;
	xt = sloth_pop(x);
	h = sloth_pop(x);
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	c = cam_valid(h);
	if (!c) {
		sloth_throw(x, -256);
		return;
	}
	scope_save(s, &sc);
	s->active_camera = c;
	run_scoped(x, s, &sc, xt);
}

/* -- Transforms ----------------------------------------- */

static void dodo_graphics_with_transform_(X* x) {
	GfxState *s = gfx_state(x);
	GfxScope sc;
	CELL xt;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	xt = sloth_pop(x);
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	scope_save(s, &sc);
	run_scoped(x, s, &sc, xt);
}

static void dodo_graphics_translate_(X* x) {
	GfxState *s = gfx_state(x);
	double z, y, xx;
	if (!sloth__check_data_stack(x, 0, 0)) return;
	if (!sloth__check_float_stack(x, 3, 0)) return;
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	z = sloth_f_pop(x);
	y = sloth_f_pop(x);
	xx = sloth_f_pop(x);
	mat_translate(s->model, xx, y, z);
}

static void dodo_graphics_scale_(X* x) {
	GfxState *s = gfx_state(x);
	double z, y, xx;
	if (!sloth__check_data_stack(x, 0, 0)) return;
	if (!sloth__check_float_stack(x, 3, 0)) return;
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	z = sloth_f_pop(x);
	y = sloth_f_pop(x);
	xx = sloth_f_pop(x);
	mat_scale(s->model, xx, y, z);
}

static void dodo_graphics_rotate_(X* x) {
	GfxState *s = gfx_state(x);
	double az, ay, ax, angle;
	if (!sloth__check_data_stack(x, 0, 0)) return;
	if (!sloth__check_float_stack(x, 4, 0)) return;
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	az = sloth_f_pop(x);
	ay = sloth_f_pop(x);
	ax = sloth_f_pop(x);
	angle = sloth_f_pop(x);
	mat_rotate_axis(s->model, angle, ax, ay, az);
}

static void dodo_graphics_transform_save_(X* x) {
	GfxState *s = gfx_state(x);
	CELL addr;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	addr = sloth_pop(x);
	if (!s || !addr) {
		sloth_throw(x, -256);
		return;
	}
	memcpy((void *)(uintptr_t)addr, s->model, sizeof(s->model));
}

static void dodo_graphics_transform_mul_(X* x) {
	GfxState *s = gfx_state(x);
	CELL addr;
	double t[16];
	if (!sloth__check_data_stack(x, 1, 0)) return;
	addr = sloth_pop(x);
	if (!s || !addr) {
		sloth_throw(x, -256);
		return;
	}
	memcpy(t, (void *)(uintptr_t)addr, sizeof(t));
	mat_mul(s->model, t, s->model);
}

/* -- Lights --------------------------------------------- */

static void dodo_graphics_light_(X* x) {
	GfxState *s = gfx_state(x);
	double lz, ly, lx, diffuse, ambient;
	if (!sloth__check_data_stack(x, 0, 0)) return;
	if (!sloth__check_float_stack(x, 5, 0)) return;
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	lz = sloth_f_pop(x);
	ly = sloth_f_pop(x);
	lx = sloth_f_pop(x);
	diffuse = sloth_f_pop(x);
	ambient = sloth_f_pop(x);
	s->light.ambient = ambient;
	s->light.diffuse = diffuse;
	s->light.dir[0] = lx;
	s->light.dir[1] = ly;
	s->light.dir[2] = lz;
	if (!vec_normalize(s->light.dir)) {
		s->light.dir[0] = 0.0;
		s->light.dir[1] = 1.0;
		s->light.dir[2] = 0.0;
	}
}

/* -- Geometry ------------------------------------------- */

static void dodo_graphics_begin_geometry_(X* x) {
	GfxState *s = gfx_state(x);
	GfxTarget t;
	if (!s || s->in_geometry || !get_target(s, &t)) {
		sloth_throw(x, -256);
		return;
	}
	s->in_geometry = 1;
	s->pending_count = 0;
}

static void dodo_graphics_end_geometry_(X* x) {
	GfxState *s = gfx_state(x);
	if (!s || !s->in_geometry) {
		sloth_throw(x, -256);
		return;
	}
	s->in_geometry = 0;
	s->pending_count = 0;
}

static void dodo_graphics_vn_(X* x) {
	GfxState *s = gfx_state(x);
	double z, y, xx;
	if (!sloth__check_data_stack(x, 0, 0)) return;
	if (!sloth__check_float_stack(x, 3, 0)) return;
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	z = sloth_f_pop(x);
	y = sloth_f_pop(x);
	xx = sloth_f_pop(x);
	s->cur_normal[0] = xx;
	s->cur_normal[1] = y;
	s->cur_normal[2] = z;
}

static void dodo_graphics_vc_(X* x) {
	GfxState *s = gfx_state(x);
	CELL c;
	if (!sloth__check_data_stack(x, 1, 0)) return;
	c = sloth_pop(x);
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	s->cur_color = (uint32_t)c;
}

static void dodo_graphics_v_(X* x) {
	GfxState *s = gfx_state(x);
	double z, y, xx;
	GfxVertex *v;
	if (!sloth__check_data_stack(x, 0, 0)) return;
	if (!sloth__check_float_stack(x, 3, 0)) return;
	if (!s) {
		sloth_throw(x, -256);
		return;
	}
	z = sloth_f_pop(x);
	y = sloth_f_pop(x);
	xx = sloth_f_pop(x);
	if (s->pending_count >= 3) return;
	v = &s->pending[s->pending_count++];
	v->pos[0] = xx;
	v->pos[1] = y;
	v->pos[2] = z;
	v->nrm[0] = s->cur_normal[0];
	v->nrm[1] = s->cur_normal[1];
	v->nrm[2] = s->cur_normal[2];
	v->color = s->cur_color;
}

typedef struct PolyVert {
	double x, y, z;
	double r, g, b;
} PolyVert;

static void light_color(const GfxLight *l, const double n[3], uint32_t color,
                        double out[3]) {
	double d, f;
	if (color == GFX_TRANSPARENT) {
		out[0] = out[1] = out[2] = 0.0;
		return;
	}
	d = vec_dot(n, l->dir);
	if (d < 0.0) d = 0.0;
	f = l->ambient + l->diffuse * d;
	out[0] = (((color >> 16) & 0xFFu) / 255.0) * f;
	out[1] = (((color >> 8) & 0xFFu) / 255.0) * f;
	out[2] = ((color & 0xFFu) / 255.0) * f;
	if (out[0] < 0.0) out[0] = 0.0;
	if (out[1] < 0.0) out[1] = 0.0;
	if (out[2] < 0.0) out[2] = 0.0;
	if (out[0] > 1.0) out[0] = 1.0;
	if (out[1] > 1.0) out[1] = 1.0;
	if (out[2] > 1.0) out[2] = 1.0;
}

/* Clip a polygon against z >= near or z <= far. */
static int clip_poly(const PolyVert *in, int n, PolyVert *out,
                     double plane, int keep_greater) {
	int i, on = 0;
	for (i = 0; i < n; i++) {
		const PolyVert *cur = &in[i];
		const PolyVert *prv = &in[(i + n - 1) % n];
		int cin = keep_greater ? (cur->z >= plane) : (cur->z <= plane);
		int pin = keep_greater ? (prv->z >= plane) : (prv->z <= plane);
		if (cin) {
			if (!pin) {
				double t = (plane - prv->z) / (cur->z - prv->z);
				PolyVert *o = &out[on++];
				o->x = prv->x + t * (cur->x - prv->x);
				o->y = prv->y + t * (cur->y - prv->y);
				o->z = plane;
				o->r = prv->r + t * (cur->r - prv->r);
				o->g = prv->g + t * (cur->g - prv->g);
				o->b = prv->b + t * (cur->b - prv->b);
			}
			out[on++] = *cur;
		} else if (pin) {
			double t = (plane - prv->z) / (cur->z - prv->z);
			PolyVert *o = &out[on++];
			o->x = prv->x + t * (cur->x - prv->x);
			o->y = prv->y + t * (cur->y - prv->y);
			o->z = plane;
			o->r = prv->r + t * (cur->r - prv->r);
			o->g = prv->g + t * (cur->g - prv->g);
			o->b = prv->b + t * (cur->b - prv->b);
		}
	}
	return on;
}

typedef struct ScreenVert {
	double sx, sy, z;
	double r, g, b;
} ScreenVert;

static uint32_t pack_rgb(double r, double g, double b) {
	int ir, ig, ib;
	if (r < 0.0) r = 0.0; else if (r > 1.0) r = 1.0;
	if (g < 0.0) g = 0.0; else if (g > 1.0) g = 1.0;
	if (b < 0.0) b = 0.0; else if (b > 1.0) b = 1.0;
	ir = (int)(r * 255.0 + 0.5);
	ig = (int)(g * 255.0 + 0.5);
	ib = (int)(b * 255.0 + 0.5);
	if (ir > 255) ir = 255;
	if (ig > 255) ig = 255;
	if (ib > 255) ib = 255;
	return 0xFF000000u | ((uint32_t)ir << 16) | ((uint32_t)ig << 8)
	       | (uint32_t)ib;
}

static void rasterize_tri(GfxTarget *t, int vx, int vy, int vw, int vh,
                          int perspective, const ScreenVert *a,
                          const ScreenVert *b, const ScreenVert *c) {
	double minx, maxx, miny, maxy;
	double denom;
	int x0, x1, y0, y1, py, px;
	minx = a->sx; if (b->sx < minx) minx = b->sx; if (c->sx < minx) minx = c->sx;
	maxx = a->sx; if (b->sx > maxx) maxx = b->sx; if (c->sx > maxx) maxx = c->sx;
	miny = a->sy; if (b->sy < miny) miny = b->sy; if (c->sy < miny) miny = c->sy;
	maxy = a->sy; if (b->sy > maxy) maxy = b->sy; if (c->sy > maxy) maxy = c->sy;
	denom = (b->sx - a->sx) * (c->sy - a->sy)
	        - (c->sx - a->sx) * (b->sy - a->sy);
	if (fabs(denom) < 1.0e-12) return;
	x0 = (int)floor(minx) - 1;
	x1 = (int)ceil(maxx) + 1;
	y0 = (int)floor(miny) - 1;
	y1 = (int)ceil(maxy) + 1;
	if (x0 < vx) x0 = vx;
	if (y0 < vy) y0 = vy;
	if (x1 >= vx + vw) x1 = vx + vw - 1;
	if (y1 >= vy + vh) y1 = vy + vh - 1;
	if (x0 < 0) x0 = 0;
	if (y0 < 0) y0 = 0;
	if (x1 >= t->w) x1 = t->w - 1;
	if (y1 >= t->h) y1 = t->h - 1;
	if (x0 > x1 || y0 > y1) return;
	for (py = y0; py <= y1; py++) {
		double pcy = (double)py + 0.5;
		for (px = x0; px <= x1; px++) {
			double pcx = (double)px + 0.5;
			double ea, eb, ec, la, lb, lc, z, cr, cg, cb;
			uint32_t col;
			size_t idx;
			ea = (b->sx - pcx) * (c->sy - pcy)
			     - (c->sx - pcx) * (b->sy - pcy);
			eb = (c->sx - pcx) * (a->sy - pcy)
			     - (a->sx - pcx) * (c->sy - pcy);
			ec = (a->sx - pcx) * (b->sy - pcy)
			     - (b->sx - pcx) * (a->sy - pcy);
			if (denom > 0.0) {
				if (ea < 0.0 || eb < 0.0 || ec < 0.0) continue;
			} else {
				if (ea > 0.0 || eb > 0.0 || ec > 0.0) continue;
			}
			la = ea / denom;
			lb = eb / denom;
			lc = ec / denom;
			if (perspective) {
				double iz = la / a->z + lb / b->z + lc / c->z;
				if (iz <= 0.0) continue;
				z = 1.0 / iz;
				cr = (la * a->r / a->z + lb * b->r / b->z
				      + lc * c->r / c->z) / iz;
				cg = (la * a->g / a->z + lb * b->g / b->z
				      + lc * c->g / c->z) / iz;
				cb = (la * a->b / a->z + lb * b->b / b->z
				      + lc * c->b / c->z) / iz;
			} else {
				z = la * a->z + lb * b->z + lc * c->z;
				cr = la * a->r + lb * b->r + lc * c->r;
				cg = la * a->g + lb * b->g + lc * c->g;
				cb = la * a->b + lb * b->b + lc * c->b;
			}
			idx = (size_t)py * (size_t)t->w + (size_t)px;
			if (!t->depth || z >= (double)t->depth[idx]) continue;
			t->depth[idx] = (float)z;
			col = pack_rgb(cr, cg, cb);
			t->pixels[idx] = col;
		}
	}
}

static void draw_triangle(GfxState *s, int smooth) {
	GfxTarget t;
	GfxCamera cam;
	GfxVertex *vs = s->pending;
	double wp[3][3];
	double col[3][3];
	double nm[9];
	PolyVert in[8], p1[8], p2[8];
	int n, i;
	int vx, vy, vw, vh;
	double aspect, f, half_h, half_w, vh_world;
	int perspective;
	double area;
	ScreenVert sv[8];

	if (!get_target(s, &t)) return;
	if (!get_viewport(s, &t, &vx, &vy, &vw, &vh)) return;
	if (s->active_camera && s->active_camera->kind == GFX_KIND_CAMERA
	    && s->active_camera->magic == GFX_MAGIC) {
		cam = *s->active_camera;
	} else {
		default_camera(&cam);
	}
	if (cam.far_z <= cam.near_z || cam.near_z <= 0.0) return;
	perspective = cam.perspective;
	if (perspective) {
		if (cam.fovy <= 0.0 || cam.fovy >= GFX_PI) return;
		f = 1.0 / tan(cam.fovy * 0.5);
	} else {
		f = 0.0;
	}
	aspect = (double)vw / (double)vh;
	vh_world = (cam.visible_size > 0.0) ? cam.visible_size : (double)vh;
	half_h = vh_world * 0.5;
	half_w = half_h * aspect;

	normal_matrix(s->model, nm);
	for (i = 0; i < 3; i++) {
		if (vs[i].color == GFX_TRANSPARENT) return;
		transform_point(s->model, vs[i].pos, wp[i]);
	}
	if (!smooth) {
		double e1[3], e2[3], nrm[3];
		e1[0] = wp[1][0] - wp[0][0];
		e1[1] = wp[1][1] - wp[0][1];
		e1[2] = wp[1][2] - wp[0][2];
		e2[0] = wp[2][0] - wp[0][0];
		e2[1] = wp[2][1] - wp[0][1];
		e2[2] = wp[2][2] - wp[0][2];
		vec_cross(e1, e2, nrm);
		if (!vec_normalize(nrm)) return;
		light_color(&s->light, nrm, vs[0].color, col[0]);
		col[1][0] = col[2][0] = col[0][0];
		col[1][1] = col[2][1] = col[0][1];
		col[1][2] = col[2][2] = col[0][2];
	} else {
		for (i = 0; i < 3; i++) {
			double nv[3];
			transform_normal(nm, vs[i].nrm, nv);
			if (!vec_normalize(nv)) {
				nv[0] = 0.0;
				nv[1] = 0.0;
				nv[2] = 1.0;
			}
			light_color(&s->light, nv, vs[i].color, col[i]);
		}
	}

	for (i = 0; i < 3; i++) {
		double rel[3];
		rel[0] = wp[i][0] - cam.pos[0];
		rel[1] = wp[i][1] - cam.pos[1];
		rel[2] = wp[i][2] - cam.pos[2];
		in[i].x = vec_dot(cam.right, rel);
		in[i].y = vec_dot(cam.up, rel);
		in[i].z = vec_dot(cam.forward, rel);
		in[i].r = col[i][0];
		in[i].g = col[i][1];
		in[i].b = col[i][2];
	}
	n = clip_poly(in, 3, p1, cam.near_z, 1);
	if (n < 3) return;
	n = clip_poly(p1, n, p2, cam.far_z, 0);
	if (n < 3) return;

	/* Project to NDC (Y-up) and test facing. */
	for (i = 0; i < n; i++) {
		double nx, ny;
		if (perspective) {
			nx = p2[i].x * f / (p2[i].z * aspect);
			ny = p2[i].y * f / p2[i].z;
		} else {
			nx = p2[i].x / half_w;
			ny = p2[i].y / half_h;
		}
		sv[i].sx = nx;
		sv[i].sy = ny;
		sv[i].z = p2[i].z;
		sv[i].r = p2[i].r;
		sv[i].g = p2[i].g;
		sv[i].b = p2[i].b;
	}
	area = 0.0;
	for (i = 0; i < n; i++) {
		int j = (i + 1) % n;
		area += sv[i].sx * sv[j].sy - sv[j].sx * sv[i].sy;
	}
	if (area <= 1.0e-12) return;

	/* Convert projected Y-up NDC to target pixel space (Y-down). */
	for (i = 0; i < n; i++) {
		double sx = (double)vx + (sv[i].sx + 1.0) * 0.5 * (double)vw;
		double sy = (double)vy + (1.0 - sv[i].sy) * 0.5 * (double)vh;
		sv[i].sx = sx;
		sv[i].sy = sy;
	}
	for (i = 1; i + 1 < n; i++) {
		rasterize_tri(&t, vx, vy, vw, vh, perspective,
		              &sv[0], &sv[i], &sv[i + 1]);
	}
}

static void dodo_graphics_triangle_(X* x) {
	GfxState *s = gfx_state(x);
	if (!s || !s->in_geometry) {
		sloth_throw(x, -256);
		return;
	}
	if (s->pending_count != 3) {
		s->pending_count = 0;
		return;
	}
	draw_triangle(s, 0);
	s->pending_count = 0;
}

static void dodo_graphics_smooth_triangle_(X* x) {
	GfxState *s = gfx_state(x);
	if (!s || !s->in_geometry) {
		sloth_throw(x, -256);
		return;
	}
	if (s->pending_count != 3) {
		s->pending_count = 0;
		return;
	}
	draw_triangle(s, 1);
	s->pending_count = 0;
}

static void gfx_constant(X* x, CELL v, const char* name) {
	char s[] = "CONSTANT ..........::::::::::..........::::::::::";
	int i;
	sloth_push(x, v);
	for (i = 0; name[i] != 0; i++) s[9 + i] = name[i];
	s[9 + i] = 0;
	sloth_evaluate(x, s);
}

/* -- Bootstrap and shutdown ----------------------------- */

void dodo_bootstrap_graphics(X* x) {
	GfxState *s;
	if (sloth_find_word(x, "BEGIN-FRAME")) return;
	dodo_bootstrap_common(x);
	s = (GfxState *)calloc(1, sizeof(GfxState));
	if (!s) return;
	mat_identity(s->model);
	default_light(&s->light);
	s->vp_default = 1;
	s->pending_count = 0;
	s->cur_normal[2] = 1.0;
	s->cur_color = GFX_WHITE;
	sloth_user_set(x, DODO_GRAPHICS_USER_VAR, (CELL)s);

	gfx_constant(x, 0, "TRANSPARENT");
	gfx_constant(x, 0, "NO-FLIP");
	gfx_constant(x, 1, "FLIP-H");
	gfx_constant(x, 2, "FLIP-V");

	/* Colours */
	DODO_CODE("RGB", rgb);
	DODO_CODE("COLOR>RGB", color_to_rgb);

	/* Display and frame lifecycle */
	DODO_CODE("DISPLAY-SIZE!", display_size);
	DODO_CODE("BEGIN-FRAME", begin_frame);
	DODO_CODE("END-FRAME", end_frame);
	DODO_CODE("CLEAR", clear);
	DODO_CODE("PIXEL!", pixel_store);
	DODO_CODE("PIXEL@", pixel_fetch);
	DODO_CODE("BLIT", blit);

	/* Rasters */
	DODO_CODE("RASTER-NEW", raster_new);
	DODO_CODE("DESTROY", destroy);
	DODO_CODE("WITH-RASTER", with_raster);

	/* Cameras */
	DODO_CODE("CAMERA-NEW", camera_new);
	DODO_CODE("CAMERA-POSITION!", camera_position);
	DODO_CODE("LOOK-AT", look_at);
	DODO_CODE("CAMERA-POSE!", camera_pose);
	DODO_CODE("CAMERA-EULER!", camera_euler);
	DODO_CODE("CAMERA-ORTHO", camera_ortho);
	DODO_CODE("CAMERA-PERSPECTIVE", camera_perspective);
	DODO_CODE("CAMERA-CLIP", camera_clip);
	DODO_CODE("CAMERA-FORWARD", camera_forward);
	DODO_CODE("CAMERA-RIGHT", camera_right);
	DODO_CODE("CAMERA-UP", camera_up);
	DODO_CODE("WITH-CAMERA", with_camera);

	/* Viewports */
	DODO_CODE("VIEWPORT-NEW", viewport_new);
	DODO_CODE("WITH-VIEWPORT", with_viewport);

	/* Transforms */
	DODO_CODE("WITH-TRANSFORM", with_transform);
	DODO_CODE("TRANSLATE", translate);
	DODO_CODE("SCALE", scale);
	DODO_CODE("ROTATE", rotate);
	DODO_CODE("TRANSFORM-SAVE", transform_save);
	DODO_CODE("TRANSFORM-MUL", transform_mul);

	/* Lights */
	DODO_CODE("LIGHT!", light);

	/* Geometry */
	DODO_CODE("BEGIN-GEOMETRY", begin_geometry);
	DODO_CODE("END-GEOMETRY", end_geometry);
	DODO_CODE("VN", vn);
	DODO_CODE("VC", vc);
	DODO_CODE("V", v);
	DODO_CODE("TRIANGLE", triangle);
	DODO_CODE("SMOOTH-TRIANGLE", smooth_triangle);
}

void dodo_graphics_shutdown(X* x) {
	GfxState *s;
	if (!x) return;
	s = gfx_state(x);
	if (!s) return;
	if (s->texture) SDL_DestroyTexture(s->texture);
	if (s->renderer) SDL_DestroyRenderer(s->renderer);
	if (s->window) SDL_DestroyWindow(s->window);
	free(s->disp_pixels);
	free(s->disp_depth);
	free(s);
	sloth_user_set(x, DODO_GRAPHICS_USER_VAR, 0);
}
