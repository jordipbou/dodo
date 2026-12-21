#ifndef SLOTH_SDL3
#define SLOTH_SDL3

#include <sloth.h>
#include <SDL3/SDL_init.h>
#include <SDL3/SDL_error.h>
#include <SDL3/SDL_events.h>
#include <SDL3/SDL_keyboard.h>
#include <SDL3/SDL_mouse.h>
#include <SDL3/SDL_joystick.h>
#include <SDL3/SDL_audio.h>
#include <SDL3/SDL_timer.h>
#include <SDL3/SDL_render.h>
#include <SDL3/SDL_filesystem.h>
#include <SDL3/SDL_video.h>
#include <SDL3/SDL_pixels.h>
#include <SDL3/SDL_rect.h>
#include <SDL3/SDL_tray.h>
#include <SDL3/SDL_messagebox.h>
#include <SDL3/SDL_stdinc.h>
#include <SDL3/SDL_surface.h>

/* SDL_init.h */
void sloth2SDL3_Init_(X* x);
void sloth2SDL3_WasInit_(X* x);
void sloth2SDL3_SetAppMetadata_(X* x);
void sloth2SDL3_GetAppMetadataProperty_(X* x);

/* SDL_error.h */
void sloth2SDL3_GetError_(X* x);

/* SDL_stdinc.h */
void sloth2SDL3_Free_(X* x);

/* SDL_events.h */
void sloth2SDL3_WaitEvent_(X* x);
void sloth2SDL3_PushEvent_(X* x);

/* SDL_keyboard.h */
void sloth2SDL3_GetKeyboardState_(X* x);

/* SDL_mouse.h */
void sloth2SDL3_GetMouseState_(X* x);

/* SDL_joystick.h */
void sloth2SDL3_GetJoysticks_(X* x);
void sloth2SDL3_JoystickConnected_(X* x);
void sloth2SDL3_GetJoystickNameForID_(X* x);
void sloth2SDL3_OpenJoystick_(X* x);
void sloth2SDL3_GetJoystickName_(X* x);
void sloth2SDL3_GetJoystickID_(X* x);
void sloth2SDL3_GetNumJoystickAxes_(X* x);
void sloth2SDL3_GetNumJoystickHats_(X* x);
void sloth2SDL3_GetNumJoystickButtons_(X* x);
void sloth2SDL3_GetJoystickAxis_(X* x);
void sloth2SDL3_GetJoystickHat_(X* x);
void sloth2SDL3_GetJoystickButton_(X* x);
void sloth2SDL3_CloseJoystick_(X* x);

/* SDL_audio.h */
void sloth2SDL3_OpenAudioDevice_(X* x);
void sloth2SDL3_CloseAudioDevice_(X* x);
void sloth2SDL3_BindAudioStream_(X* x);
void sloth2SDL3_CreateAudioStream_(X* x);
void sloth2SDL3_PutAudioStreamData_(X* x);
void sloth2SDL3_GetAudioStreamAvailable_(X* x);
void sloth2SDL3_GetAudioStreamQueued_(X* x);
void sloth2SDL3_ResumeAudioStreamDevice_(X* x);
void sloth2SDL3_DestroyAudioStream_(X* x);
void sloth2SDL3_OpenAudioDeviceStream_(X* x);
void sloth2SDL3_LoadWAV_(X* x);

/* SDL_timer.h */
void sloth2SDL3_GetTicks_(X* x);
void sloth2SDL3_Delay_(X* x);

/* SDL_render.h */
void sloth2SDL3_CreateWindowAndRenderer_(X* x);
void sloth2SDL3_SetRenderLogicalPresentation_(X* x);
void sloth2SDL3_SetRenderScale_(X* x);
void sloth2SDL3_SetRenderDrawColor_(X* x);
void sloth2SDL3_SetRenderDrawColorFloat_(X* x);
void sloth2SDL3_RenderClear_(X* x);
void sloth2SDL3_RenderPoints_(X* x);
void sloth2SDL3_RenderLine_(X* x);
void sloth2SDL3_RenderRect_(X* x);
void sloth2SDL3_RenderFillRect_(X* x);
void sloth2SDL3_RenderFillRects_(X* x);
void sloth2SDL3_RenderGeometry_(X* x);
void sloth2SDL3_CreateTexture_(X* x);
void sloth2SDL3_DestroyTexture_(X* x);
void sloth2SDL3_UpdateTexture_(X* x);
void sloth2SDL3_SetTextureBlendMode_(X* x);
void sloth2SDL3_SetTextureScaleMode_(X* x);
void sloth2SDL3_CreateTextureFromSurface_(X* x);
void sloth2SDL3_RenderTexture_(X* x);
void sloth2SDL3_RenderCoordinatesFromWindow_(X* x);
void sloth2SDL3_SetRenderTarget_(X* x);
void sloth2SDL3_SetRenderClipRect_(X* x);
void sloth2SDL3_SetRenderDrawBlendMode_(X* x);
void sloth2SDL3_SetRenderVSync_(X* x);
void sloth2SDL3_RenderReadPixels_(X* x);
void sloth2SDL3_CreateSurface_(X* x);
void sloth2SDL3_CreateSurfaceFrom_(X* x);
void sloth2SDL3_DestroySurface_(X* x);
void sloth2SDL3_SetSurfaceColorKey_(X* x);
void sloth2SDL3_BlitSurface_(X* x);
void sloth2SDL3_FlipSurface_(X* x);
void sloth2SDL3_ConvertPixels_(X* x);
void sloth2SDL3_RenderPresent_(X* x);
void sloth2SDL3_RenderDebugText_(X* x);
void sloth2SDL3_RenderDebugTextFormati_(X* x);

/* SDL_filesystem.h */
void sloth2SDL3_GetBasePath_(X* x);

/* SDL_video.h */
void sloth2SDL3_GetWindowSize_(X* x);

/* SDL_pixels.h */

/* SDL_rect.h */

/* SDL_tray.h */
void sloth2SDL3_CreateTray_(X* x);
void sloth2SDL3_CreateTrayMenu_(X* x);
void sloth2SDL3_CreateTraySubmenu_(X* x);
void sloth2SDL3_InsertTrayEntryAt_(X* x);
void sloth2SDL3_SetTrayEntryCallback_(X* x);
void sloth2SDL3_DestroyTray_(X* x);

/* SDL_messagebox.h */
void sloth2SDL3_ShowSimpleMessageBox_(X* x);

/* SDL_stdinc.h */
void sloth2SDL3_malloc_(X* x);
void sloth2SDL3_free_(X* x);
void sloth2SDL3_asprintfs_(X* x);
void sloth2SDL3_rand_(X* x);
void sloth2SDL3_randf_(X* x);
void sloth2SDL3_fabsf_(X* x);
void sloth2SDL3_sin_(X* x);
void sloth2SDL3_memset4_(X* x);

void sloth_bootstrap_SDL3(X* x);

#endif
