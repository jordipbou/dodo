#ifndef SLOTH_GRAPHICS
#define SLOTH_GRAPHICS

#include <sloth.h>

/* DODO graphics words.
 *
 * The display is an implicit singleton on targets that have one. It is
 * created on first display use (DISPLAY-SIZE!, BEGIN-FRAME). Rasters work
 * without a display. Colours are opaque cells built by RGB; TRANSPARENT is
 * the one reserved colour RGB never returns.
 *
 * Handles are opaque cells for objects allocated by RASTER-NEW, CAMERA-NEW
 * and VIEWPORT-NEW and freed by DESTROY. 0 is never a valid handle.
 *
 * DODO_GRAPHICS_USER_VAR is the per-VM user-area cell that holds the
 * graphics state pointer. Hosts that call dodo_bootstrap_graphics must
 * allocate at least DODO_GRAPHICS_USER_AREA_SIZE bytes of user area.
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
