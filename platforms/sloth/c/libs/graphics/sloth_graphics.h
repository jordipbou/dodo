#ifndef SLOTH_GRAPHICS
#define SLOTH_GRAPHICS

#include <sloth.h>

/* DODO graphics.
 *
 * The DODO graphics API is Forth-first: its words, state and geometry
 * live in 4th/dodo/graphics.4th and are shared by every DODO host. This
 * native library only binds the host display capability that ANS Forth
 * cannot provide: it opens the SDL3 window/renderer/texture, presents a
 * Forth-owned ARGB8888 pixel buffer and closes it again.
 *
 * Native primitives registered by dodo_bootstrap_graphics:
 *   (GFX-OPEN)    ( w h -- ior )  open or resize the display
 *   (GFX-PRESENT) ( addr -- ior ) present w*h ARGB8888 pixels at addr
 *   (GFX-CLOSE)   ( -- )          destroy the display
 *
 * dodo_bootstrap_graphics reserves DODO_GRAPHICS_USER_VAR in the user
 * area (for the native display state), registers the primitives and
 * includes dodo/graphics.4th. Hosts that call it must allocate at least
 * DODO_GRAPHICS_USER_AREA_SIZE bytes of user area and must call
 * dodo_graphics_shutdown before freeing the VM.
 *
 * Contract -- MUST be called only after ANS Forth (ans.4th) has been
 * loaded. The guard is the dictionary, so the call is idempotent and
 * per-VM, exactly like dodo_bootstrap_common.
 */

#define DODO_GRAPHICS_USER_VAR      (SLOTH_USER_AREA_BYTES + 6 * sCELL)
#define DODO_GRAPHICS_USER_AREA_SIZE (DODO_GRAPHICS_USER_VAR + sCELL)

void dodo_bootstrap_graphics(X* x);
void dodo_graphics_shutdown(X* x);

#endif
