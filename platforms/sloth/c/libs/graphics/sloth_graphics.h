#ifndef SLOTH_GRAPHICS
#define SLOTH_GRAPHICS

#include <sloth.h>

/* DODO graphics native SDL3 backend.
 *
 * The DODO graphics model (colours, Raster, display/frame state, cameras,
 * viewports, transforms, clipping/culling, lighting and projection) lives
 * in shared Forth: 4th/dodo/graphics.4th. This native library supplies the
 * host mechanisms and composite SDL3 operations:
 *
 *   (GFX-OPEN)         ( w h -- ior )       open/resize display window+renderer
 *   (GFX-PRESENT)      ( -- ior )           flush batches and present
 *   (GFX-CLEAR)        ( color -- ior )     SDL_Renderer clear
 *   (GFX-FILL)         ( addr count word -- )  fill 32-bit ARGB pixels
 *   (GFX-BLIT-MEM)     ( srcpix srcw srch dstpix dstw dsth
 *                        sx sy sw sh dx dy flags -- ior )  Raster -> Raster
 *   (GFX-BLIT-DISPLAY) ( srcpix srcw srch sx sy sw sh dx dy flags -- ior )
 *   (GFX-BATCH-TARGET) ( kind pixaddr w h vx vy vw vh -- ior )
 *   (GFX-TRI)          ( sv1 sv2 sv3 -- ior )  queue one screen-space triangle
 *   (GFX-FLUSH)        ( -- ior )           sort triangles far-to-near and submit
 *                                           one SDL_RenderGeometry batch
 *   (GFX-CLOSE)        ( -- )               destroy native display state
 *
 * Display geometry draws directly through SDL_Renderer. Raster geometry
 * uses a render-target texture and readback (render-to-raster capability);
 * it requires the display renderer. Triangles are depth-ordered (painter's
 * sort); intersecting per-pixel depth belongs to a future SDL_gpu backend.
 *
 * dodo_bootstrap_graphics reserves DODO_GRAPHICS_USER_VAR in the user
 * area, registers the native words and includes dodo/graphics.4th.
 * DODO_GRAPHICS_USER_AREA_SIZE must be allocated by the host.
 */

#define DODO_GRAPHICS_USER_VAR      (SLOTH_USER_AREA_BYTES + 6 * sCELL)
#define DODO_GRAPHICS_USER_AREA_SIZE (DODO_GRAPHICS_USER_VAR + sCELL)

void dodo_bootstrap_graphics(X* x);
void dodo_graphics_shutdown(X* x);

#endif
