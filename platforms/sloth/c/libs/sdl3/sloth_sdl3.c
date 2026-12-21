#include "sloth_sdl3.h"
#include <dodo_common.h>
#include <stddef.h>

#define SLOTH2SDL3_CODE(w, f) sloth_code(x, w, sloth_primitive(x, &sloth2SDL3_##f##_));

#define STR_BUF_LEN 255

/* SDL_init.h */
void sloth2SDL3_Init_(X* x) {
	CELL init_flags = sloth_pop(x);
	if (SDL_Init(init_flags)) {
		sloth_push(x, 0);
	} else {
		sloth_push(x, -256);
		printf("%s\n", SDL_GetError()); /* Debugging */
	}
}

void sloth2SDL3_WasInit_(X* x) {
	SDL_InitFlags flags = (SDL_InitFlags)sloth_pop(x);
	sloth_push(x, SDL_WasInit(flags));
}

void sloth2SDL3_SetAppMetadata_(X* x) {
	CELL appid_len = sloth_pop(x);
	char *appid_str = (char*)sloth_pop(x);
	CELL appvsn_len = sloth_pop(x);
	char *appvsn_str = (char*)sloth_pop(x);
	CELL appnm_len = sloth_pop(x);
	char *appnm_str = (char*)sloth_pop(x);

	char appid[160], appvsn[160], appnm[160];
	int i;

	if (appid_str[appid_len] != 0) {
		for (i = 0; i < appid_len; i++) appid[i] = appid_str[i];
		appid[appid_len] = 0;
		appid_str = appid;
	}
	if (appvsn_str[appvsn_len] != 0) {
		for (i = 0; i < appvsn_len; i++) appvsn[i] = appvsn_str[i];
		appvsn[appvsn_len] = 0;
		appvsn_str = appvsn;
	}
	if (appnm_str[appnm_len] != 0) {
		for (i = 0; i < appnm_len; i++) appnm[i] = appnm_str[i];
		appnm[appnm_len] = 0;
		appnm_str = appnm;
	}
	sloth_push(x, 
		SDL_SetAppMetadata(appnm_str, appvsn_str, appid_str) 
		? 0 : -256);
}

void sloth2SDL3_GetAppMetadataProperty_(X* x) {
	char *name = (char *)sloth_pop(x);
	const char *value;
	value = SDL_GetAppMetadataProperty(name);
	if (!value) {
		sloth_push(x, 0);
		sloth_push(x, 0);
	} else {
		sloth_push(x, (CELL)value);
		sloth_push(x, strlen(value));
	}
}

/* SDL_error.h */
void sloth2SDL3_GetError_(X* x) {
	const char *msg = SDL_GetError();
	sloth_push(x, (CELL)msg);
	sloth_push(x, strlen(msg));
}

/* SDL_stdinc.h */
void sloth2SDL3_Free_(X* x) {
	SDL_free((void *)sloth_pop(x));
}

/* SDL_events.h */
void sloth2SDL3_Event_type_(X* x) { /* NOOP */ }
void sloth2SDL3_Event_event_(X* x) { 
	sloth_push(x, sizeof(Uint32) + sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_timestamp_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, timestamp)
		+ sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_windowID_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, windowID)
		+ sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_which_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, which)
		+ sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_scancode_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, scancode)
		+ sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_key_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, key)
		+ sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_mod_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, mod)
		+ sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_down_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, down)
		+ sloth_pop(x));
}

void sloth2SDL3_KeyboardEvent_repeat_(X* x) {
	sloth_push(x,
		offsetof(SDL_Event, key) + offsetof(SDL_KeyboardEvent, repeat)
		+ sloth_pop(x));
}

void sloth2SDL3_JoyDeviceEvent_timestamp_(X* x) {
	sloth_push(x, 
		sizeof(SDL_EventType) + sizeof(Uint32) + sloth_pop(x));
}

void sloth2SDL3_JoyDeviceEvent_which_(X* x) {
	sloth_push(x, 
		sizeof(SDL_EventType) + sizeof(Uint32) + sizeof(Uint64) 
		+ sloth_pop(x));
}

void sloth2SDL3_JoyHatEvent_hat_(X* x) {
	sloth_push(x, 
		sizeof(SDL_EventType) + sizeof(Uint32) + sizeof(Uint64) 
		+ sizeof(SDL_JoystickID) + sloth_pop(x));
}

void sloth2SDL3_JoyHatEvent_value_(X* x) {
	sloth_push(x, 
		sizeof(SDL_EventType) + sizeof(Uint32) + sizeof(Uint64) 
		+ sizeof(SDL_JoystickID) + sizeof(Uint8) + sloth_pop(x));
}

void sloth2SDL3_JoyButtonEvent_button_(X* x) {
	sloth_push(x, 
		sizeof(SDL_EventType) + sizeof(Uint32) + sizeof(Uint64) 
		+ sizeof(SDL_JoystickID) + sloth_pop(x));
}

void sloth2SDL3_JoyButtonEvent_down_(X* x) {
	sloth_push(x, 
		sizeof(SDL_EventType) + sizeof(Uint32) + sizeof(Uint64) 
		+ sizeof(SDL_JoystickID) + sizeof(Uint8) + sloth_pop(x));
}

void sloth2SDL3_WaitEvent_(X* x) {
	SDL_Event *event = (SDL_Event *)sloth_pop(x);
	sloth_push(x, SDL_WaitEvent(event) ? 0 : -256);
}

void sloth2SDL3_PushEvent_(X* x) {
	SDL_Event *event = (SDL_Event *)sloth_pop(x);
	sloth_push(x, SDL_PushEvent(event) ? 0 : -256);
}

/* SDL_keyboard.h */
void sloth2SDL3_GetKeyboardState_(X* x) {
	int *numkeys = (int *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_GetKeyboardState(numkeys));
}

/* SDL_mouse.h */
void sloth2SDL3_GetMouseState_(X* x) {
	float *y = (float *)sloth_pop(x);
	float *xpos = (float *)sloth_pop(x);
	SDL_MouseButtonFlags buttons = SDL_GetMouseState(xpos, y);
	sloth_push(x, (CELL)buttons);
}

/* SDL_joystick.h */
void sloth2SDL3_GetJoysticks_(X* x) {
	int *count = (int *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_GetJoysticks(count));
}

void sloth2SDL3_JoystickConnected_(X* x) {
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, SDL_JoystickConnected(joystick) ? 1 : 0);
}

void sloth2SDL3_GetJoystickNameForID_(X* x) {
	SDL_JoystickID joystick = (SDL_JoystickID)sloth_pop(x);
	const char *name = SDL_GetJoystickNameForID(joystick);
	if (!name) {
		sloth_push(x, 0);
		sloth_push(x, 0);
	} else {
		sloth_push(x, (CELL)name);
		sloth_push(x, strlen(name));
	}
}

void sloth2SDL3_OpenJoystick_(X* x) {
	SDL_JoystickID id = (SDL_JoystickID)sloth_pop(x);
	sloth_push(x, (CELL)SDL_OpenJoystick(id));
}

void sloth2SDL3_GetJoystickName_(X* x) {
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	const char *name = SDL_GetJoystickName(joystick);
	if (!name) {
		sloth_push(x, 0);
		sloth_push(x, 0);
	} else {
		sloth_push(x, (CELL)name);
		sloth_push(x, strlen(name));
	}
}

void sloth2SDL3_GetJoystickID_(X* x) {
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_GetJoystickID(joystick));
}

void sloth2SDL3_GetNumJoystickAxes_(X* x) {
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, SDL_GetNumJoystickAxes(joystick));
}

void sloth2SDL3_GetNumJoystickHats_(X* x) {
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, SDL_GetNumJoystickHats(joystick));
}

void sloth2SDL3_GetNumJoystickButtons_(X* x) {
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, SDL_GetNumJoystickButtons(joystick));
}

void sloth2SDL3_GetJoystickAxis_(X* x) {
	int axis = (int)sloth_pop(x);
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, SDL_GetJoystickAxis(joystick, axis));
}

void sloth2SDL3_GetJoystickHat_(X* x) {
	int hat = (int)sloth_pop(x);
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, SDL_GetJoystickHat(joystick, hat));
}

void sloth2SDL3_GetJoystickButton_(X* x) {
	int axis = (int)sloth_pop(x);
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	sloth_push(x, SDL_GetJoystickButton(joystick, axis));
}

void sloth2SDL3_CloseJoystick_(X* x) {
	SDL_Joystick *joystick = (SDL_Joystick *)sloth_pop(x);
	SDL_CloseJoystick(joystick);
}

/* SDL_audio.h */
void sloth2SDL3_OpenAudioDevice_(X* x) {
	SDL_AudioSpec *spec = (SDL_AudioSpec *)sloth_pop(x);
	SDL_AudioDeviceID devid = (SDL_AudioDeviceID)sloth_pop(x);
	SDL_AudioDeviceID res = SDL_OpenAudioDevice(devid, spec);
	if (res == 0) {
		sloth_push(x, -256);
	} else {
		sloth_push(x, res);
		sloth_push(x, 0);
	}
}

void sloth2SDL3_CloseAudioDevice_(X* x) {
	SDL_AudioDeviceID devid = (SDL_AudioDeviceID)sloth_pop(x);
	SDL_CloseAudioDevice(devid);
}

void sloth2SDL3_BindAudioStream_(X* x) {
	SDL_AudioStream *stream = (SDL_AudioStream *)sloth_pop(x);
	SDL_AudioDeviceID devid = (SDL_AudioDeviceID)sloth_pop(x);
	sloth_push(x,
		SDL_BindAudioStream(devid, stream)
		? 0 : -256);
}

void sloth2SDL3_CreateAudioStream_(X* x) {
	SDL_AudioSpec *dst_spec = (SDL_AudioSpec *)sloth_pop(x);
	SDL_AudioSpec *src_spec = (SDL_AudioSpec *)sloth_pop(x);
	SDL_AudioStream *stream = SDL_CreateAudioStream(src_spec, dst_spec);
	if (!stream) {
		sloth_push(x, -256);
	} else {
		sloth_push(x, (CELL)stream);
		sloth_push(x, 0);
	}
}

void sloth2SDL3_PutAudioStreamData_(X* x) {
	int len = (int)sloth_pop(x);
	const void *buf = (void *)sloth_pop(x);
	SDL_AudioStream *stream = (SDL_AudioStream *)sloth_pop(x);
	sloth_push(x,
		SDL_PutAudioStreamData(stream, buf, len)
		? 0 : -256);
}

void sloth2SDL3_GetAudioStreamAvailable_(X* x) {
	SDL_AudioStream *stream = (SDL_AudioStream *)sloth_pop(x);
	int nbytes = SDL_GetAudioStreamAvailable(stream);
	if (nbytes == -1) {
		sloth_push(x, -256);
	} else {
		sloth_push(x, nbytes);
		sloth_push(x, 0);
	}
}

void sloth2SDL3_GetAudioStreamQueued_(X* x) {
	SDL_AudioStream *stream = (SDL_AudioStream *)sloth_pop(x);
	int nbytes = SDL_GetAudioStreamQueued(stream);
	if (nbytes == -1) {
		sloth_push(x, -256);
	} else {
		sloth_push(x, nbytes);
		sloth_push(x, 0);
	}
}

void sloth2SDL3_ResumeAudioStreamDevice_(X* x) {
	SDL_AudioStream *stream = (SDL_AudioStream *)sloth_pop(x);
	sloth_push(x,
		SDL_ResumeAudioStreamDevice(stream)
		? 0 : -256);
}

void sloth2SDL3_DestroyAudioStream_(X* x) {
	SDL_AudioStream *stream = (SDL_AudioStream *)sloth_pop(x);
	SDL_DestroyAudioStream(stream);
}

void sloth2SDL3_OpenAudioDeviceStream_(X* x) {
	void *userdata = (void *)sloth_pop(x);
	SDL_AudioStreamCallback callback = (SDL_AudioStreamCallback)sloth_pop(x);
	SDL_AudioSpec *spec = (SDL_AudioSpec *)sloth_pop(x);
	SDL_AudioDeviceID devid = (SDL_AudioDeviceID)sloth_pop(x);
	SDL_AudioStream *stream;
	stream = SDL_OpenAudioDeviceStream(devid, spec, callback, userdata);
	if (stream) {
		sloth_push(x, (CELL)stream);
		sloth_push(x, 0);
	} else {
		sloth_push(x, -256);
	}
}

void sloth2SDL3_LoadWAV_(X* x) {
	SDL_AudioSpec *spec = (SDL_AudioSpec *)sloth_pop(x);
	CELL path_len = sloth_pop(x);
	char *path = (char *)sloth_pop(x);
	char path_tmp[STR_BUF_LEN];
	Uint8 *audio_buf;
	Uint32 audio_len;
	if (path[path_len] != 0) {
		int i;
		for (i = 0; i < path_len; i++) path_tmp[i] = path[i];
		path_tmp[path_len] = 0;
		path = path_tmp;
	}
	if (SDL_LoadWAV(path, spec, &audio_buf, &audio_len)) {
		sloth_push(x, (CELL)audio_buf);
		sloth_push(x, audio_len);
		sloth_push(x, 0);
	} else {
		sloth_push(x, -256);
	}
}

/* SDL_timer.h */
void sloth2SDL3_GetTicks_(X* x) {
	sloth_push(x, SDL_GetTicks());
}

void sloth2SDL3_Delay_(X* x) {
	SDL_Delay((Uint32)sloth_pop(x));
}

/* SDL_render.h */
void sloth2SDL3_CreateWindowAndRenderer_(X* x) {
	int res;
	SDL_WindowFlags window_flags = (SDL_WindowFlags)sloth_pop(x);
	CELL height = sloth_pop(x);
	CELL width = sloth_pop(x);
	CELL title_len = sloth_pop(x);
	char *title_str = (char *)sloth_pop(x);
	char title[80];
	SDL_Window *window;
	SDL_Renderer *renderer;
	if (title_str[title_len] != 0) {
		int i;
		for (i = 0; i < title_len; i++) {
			title[i] = title_str[i];
		}
		title[title_len] = 0;
		title_str = title;
	}
	if (SDL_CreateWindowAndRenderer(title_str, width, height, window_flags, &window, &renderer)) {
		sloth_push(x, (CELL)window);
		sloth_push(x, (CELL)renderer);
		sloth_push(x, 0);
	} else {
		sloth_push(x, -256);
		printf("%s\n", SDL_GetError()); /* Debugging */
	}
}

void sloth2SDL3_SetRenderLogicalPresentation_(X* x) {
	CELL mode = sloth_pop(x);
	int h = (int)sloth_pop(x);
	int w = (int)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, 
		SDL_SetRenderLogicalPresentation(renderer, w, h, mode) 
		? 0 : -256);
}

void sloth2SDL3_SetRenderScale_(X* x) {
	float scaleY = (float)sloth_f_pop(x);
	float scaleX = (float)sloth_f_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_SetRenderScale(renderer, scaleY, scaleX)
		? 0 : -256);
}

void sloth2SDL3_SetRenderDrawColor_(X* x) {
	Uint8 a = (Uint8)sloth_pop(x);
	Uint8 b = (Uint8)sloth_pop(x);
	Uint8 g = (Uint8)sloth_pop(x);
	Uint8 r = (Uint8)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, 
		SDL_SetRenderDrawColor(renderer, r, g, b, a)
		? 0 : -256);	
}

void sloth2SDL3_SetRenderDrawColorFloat_(X* x) {
	FCELL a = sloth_f_pop(x);
	FCELL b = sloth_f_pop(x);
	FCELL g = sloth_f_pop(x);
	FCELL r = sloth_f_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, 
		SDL_SetRenderDrawColorFloat(renderer, r, g, b, a)
		? 0 : -256);	
}

void sloth2SDL3_RenderClear_(X* x) {
	sloth_push(x, 
		SDL_RenderClear((SDL_Renderer *)sloth_pop(x))
		? 0 : -256);
}

void sloth2SDL3_RenderPoints_(X* x) {
	int count = (int)sloth_pop(x);
	SDL_FPoint *points = (SDL_FPoint *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_RenderPoints(renderer, points, count)
		? 0 : -256);
}

void sloth2SDL3_RenderLine_(X* x) {
	float y2 = (float)sloth_f_pop(x);
	float x2 = (float)sloth_f_pop(x);
	float y1 = (float)sloth_f_pop(x);
	float x1 = (float)sloth_f_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_RenderLine(renderer, x1, y1, x2, y2)
		? 0 : -256);
}

void sloth2SDL3_RenderRect_(X* x) {
	SDL_FRect *rect = (SDL_FRect *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_RenderRect(renderer, rect)
		? 0 : -256);
}

void sloth2SDL3_RenderFillRect_(X* x) {
	SDL_FRect *rect = (SDL_FRect *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_RenderFillRect(renderer, rect)
		? 0 : -256);
}

void sloth2SDL3_RenderFillRects_(X* x) {
	int count = (int)sloth_pop(x);
	SDL_FRect *rects = (SDL_FRect *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_RenderFillRects(renderer, rects, count)
		? 0 : -256);
}

void sloth2SDL3_RenderGeometry_(X* x) {
	int num_indices = (int)sloth_pop(x);
	const int *indices = (const int *)sloth_pop(x);
	int num_vertices = (int)sloth_pop(x);
	const SDL_Vertex *vertices = (const SDL_Vertex *)sloth_pop(x);
	SDL_Texture *texture = (SDL_Texture *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_RenderGeometry(renderer, texture, vertices,
			num_vertices, indices, num_indices)
		? 0 : -256);
}

void sloth2SDL3_CreateTexture_(X* x) {
	int h = (int)sloth_pop(x);
	int w = (int)sloth_pop(x);
	SDL_TextureAccess access = (SDL_TextureAccess)sloth_pop(x);
	SDL_PixelFormat format = (SDL_PixelFormat)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_CreateTexture(renderer, format, access, w, h));
}

void sloth2SDL3_DestroyTexture_(X* x) {
	SDL_DestroyTexture((SDL_Texture *)sloth_pop(x));
}

void sloth2SDL3_UpdateTexture_(X* x) {
	int pitch = (int)sloth_pop(x);
	const void *pixels = (const void *)sloth_pop(x);
	const SDL_Rect *rect = (const SDL_Rect *)sloth_pop(x);
	SDL_Texture *texture = (SDL_Texture *)sloth_pop(x);
	sloth_push(x, SDL_UpdateTexture(texture, rect, pixels, pitch) ? 0 : -256);
}

void sloth2SDL3_SetTextureBlendMode_(X* x) {
	SDL_BlendMode mode = (SDL_BlendMode)sloth_pop(x);
	SDL_Texture *texture = (SDL_Texture *)sloth_pop(x);
	sloth_push(x, SDL_SetTextureBlendMode(texture, mode) ? 0 : -256);
}

void sloth2SDL3_SetTextureScaleMode_(X* x) {
	SDL_ScaleMode mode = (SDL_ScaleMode)sloth_pop(x);
	SDL_Texture *texture = (SDL_Texture *)sloth_pop(x);
	sloth_push(x, SDL_SetTextureScaleMode(texture, mode) ? 0 : -256);
}

void sloth2SDL3_CreateTextureFromSurface_(X* x) {
	SDL_Surface *surface = (SDL_Surface *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_CreateTextureFromSurface(renderer, surface));
}

void sloth2SDL3_RenderTexture_(X* x) {
	const SDL_FRect *dstrect = (const SDL_FRect *)sloth_pop(x);
	const SDL_FRect *srcrect = (const SDL_FRect *)sloth_pop(x);
	SDL_Texture *texture = (SDL_Texture *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, SDL_RenderTexture(renderer, texture, srcrect, dstrect)
		? 0 : -256);
}

void sloth2SDL3_SetRenderTarget_(X* x) {
	SDL_Texture *texture = (SDL_Texture *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, SDL_SetRenderTarget(renderer, texture) ? 0 : -256);
}

void sloth2SDL3_SetRenderClipRect_(X* x) {
	const SDL_Rect *rect = (const SDL_Rect *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, SDL_SetRenderClipRect(renderer, rect) ? 0 : -256);
}

void sloth2SDL3_SetRenderDrawBlendMode_(X* x) {
	SDL_BlendMode mode = (SDL_BlendMode)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, SDL_SetRenderDrawBlendMode(renderer, mode) ? 0 : -256);
}

void sloth2SDL3_SetRenderVSync_(X* x) {
	int vsync = (int)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, SDL_SetRenderVSync(renderer, vsync) ? 0 : -256);
}

void sloth2SDL3_RenderReadPixels_(X* x) {
	const SDL_Rect *rect = (const SDL_Rect *)sloth_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_RenderReadPixels(renderer, rect));
}

void sloth2SDL3_RenderPresent_(X* x) {
	sloth_push(x,
		SDL_RenderPresent((SDL_Renderer *)sloth_pop(x))
		? 0 : -256);
}

void sloth2SDL3_RenderDebugText_(X* x) {
	CELL str_len = sloth_pop(x);
	char *str = (char *)sloth_pop(x);
	float fy = sloth_f_pop(x);
	float fx = sloth_f_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	char text[STR_BUF_LEN];
	if (str[str_len] != 0) {
		int i;
		for (i = 0; i < str_len; i++) text[i] = str[i];
		text[str_len] = 0;
		str = text;
	}
	sloth_push(x,
		SDL_RenderDebugText(renderer, fx, fy, str)
		? 0 : -256);
}

void sloth2SDL3_RenderCoordinatesFromWindow_(X* x) {
	float *y = (float *)sloth_pop(x);
	float *xout = (float *)sloth_pop(x);
	float wy = (float)sloth_f_pop(x);
	float wx = (float)sloth_f_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	sloth_push(x,
		SDL_RenderCoordinatesFromWindow(renderer, wx, wy, xout, y)
		? 0 : -256);
}

void sloth2SDL3_RenderDebugTextFormati_(X* x) {
	CELL arg1 = sloth_pop(x);	
	CELL fmt_len = sloth_pop(x);
	char *fmt_str = (char *)sloth_pop(x);
	float dy = (float)sloth_f_pop(x);
	float dx = (float)sloth_f_pop(x);
	SDL_Renderer *renderer = (SDL_Renderer *)sloth_pop(x);
	char fmt[STR_BUF_LEN];
	if (fmt_str[fmt_len] != 0) {
		int i;
		for (i = 0; i < fmt_len; i++) fmt[i] = fmt_str[i];
		fmt[fmt_len] = 0;
		fmt_str = fmt;
	}
	sloth_push(x,
		SDL_RenderDebugTextFormat(renderer, dx, dy, fmt_str, arg1)
		? 0 : -256);
}

void sloth2SDL3_CreateSurface_(X* x) {
	SDL_PixelFormat format = (SDL_PixelFormat)sloth_pop(x);
	int h = (int)sloth_pop(x);
	int w = (int)sloth_pop(x);
	sloth_push(x, (CELL)SDL_CreateSurface(w, h, format));
}

void sloth2SDL3_CreateSurfaceFrom_(X* x) {
	int pitch = (int)sloth_pop(x);
	void *pixels = (void *)sloth_pop(x);
	SDL_PixelFormat format = (SDL_PixelFormat)sloth_pop(x);
	int h = (int)sloth_pop(x);
	int w = (int)sloth_pop(x);
	sloth_push(x, (CELL)SDL_CreateSurfaceFrom(w, h, format, pixels, pitch));
}

void sloth2SDL3_DestroySurface_(X* x) {
	SDL_DestroySurface((SDL_Surface *)sloth_pop(x));
}

void sloth2SDL3_SetSurfaceColorKey_(X* x) {
	Uint32 key = (Uint32)sloth_pop(x);
	bool enabled = sloth_pop(x) != 0;
	SDL_Surface *surface = (SDL_Surface *)sloth_pop(x);
	sloth_push(x, SDL_SetSurfaceColorKey(surface, enabled, key) ? 0 : -256);
}

void sloth2SDL3_BlitSurface_(X* x) {
	const SDL_Rect *dstrect = (const SDL_Rect *)sloth_pop(x);
	SDL_Surface *dst = (SDL_Surface *)sloth_pop(x);
	const SDL_Rect *srcrect = (const SDL_Rect *)sloth_pop(x);
	SDL_Surface *src = (SDL_Surface *)sloth_pop(x);
	sloth_push(x, SDL_BlitSurface(src, srcrect, dst, dstrect) ? 0 : -256);
}

void sloth2SDL3_FlipSurface_(X* x) {
	SDL_FlipMode flip = (SDL_FlipMode)sloth_pop(x);
	SDL_Surface *surface = (SDL_Surface *)sloth_pop(x);
	sloth_push(x, SDL_FlipSurface(surface, flip) ? 0 : -256);
}

void sloth2SDL3_ConvertPixels_(X* x) {
	int dstpitch = (int)sloth_pop(x);
	void *dst = (void *)sloth_pop(x);
	SDL_PixelFormat dstfmt = (SDL_PixelFormat)sloth_pop(x);
	int srcpitch = (int)sloth_pop(x);
	const void *src = (const void *)sloth_pop(x);
	SDL_PixelFormat srcfmt = (SDL_PixelFormat)sloth_pop(x);
	int h = (int)sloth_pop(x);
	int w = (int)sloth_pop(x);
	sloth_push(x, SDL_ConvertPixels(w, h, srcfmt, src, srcpitch,
	                               dstfmt, dst, dstpitch) ? 0 : -256);
}

/* SDL_filesystem.h */
void sloth2SDL3_GetBasePath_(X* x) {
	const char *base_path = SDL_GetBasePath();
	if (base_path == 0) {
		sloth_push(x, -256);
	} else {
		sloth_push(x, (CELL)base_path);
		sloth_push(x, strlen(base_path));
		sloth_push(x, 0);
	}
}

/* SDL_video.h */
void sloth2SDL3_GetWindowSize_(X* x) {
	int w, h;
	SDL_Window *window = (SDL_Window *)sloth_pop(x);
	if (SDL_GetWindowSize(window, &w, &h)) {
		sloth_push(x, w);
		sloth_push(x, h);
		sloth_push(x, 0);
	} else {
		sloth_push(x, -256);
	}
}

/* SDL_tray.h */
void sloth2SDL3_CreateTray_(X* x) {
	CELL tooltip_len = sloth_pop(x);
	char *tooltip_str = (char *)sloth_pop(x);
	char tooltip[STR_BUF_LEN];
	SDL_Surface *icon = (SDL_Surface *)sloth_pop(x);
	if (tooltip_str[tooltip_len] != 0) {
		int i;
		for (i = 0; i < tooltip_len; i++) tooltip[i] = tooltip_str[i];
		tooltip[tooltip_len] = 0;
		tooltip_str = tooltip;
	}
	sloth_push(x, (CELL)SDL_CreateTray(icon, tooltip_str));
}

void sloth2SDL3_CreateTrayMenu_(X* x) {
	SDL_Tray *tray = (SDL_Tray *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_CreateTrayMenu(tray));
}

void sloth2SDL3_CreateTraySubmenu_(X* x) {
	SDL_TrayEntry *entry = (SDL_TrayEntry *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_CreateTraySubmenu(entry));
}

void sloth2SDL3_InsertTrayEntryAt_(X* x) {
	SDL_TrayEntryFlags flags = (SDL_TrayEntryFlags)sloth_pop(x);
	CELL label_len = sloth_pop(x);
	char *label_str = (char *)sloth_pop(x);
	char label[STR_BUF_LEN];
	int pos = (int)sloth_pop(x);
	SDL_TrayMenu *menu = (SDL_TrayMenu *)sloth_pop(x);
	if (label_len == 0) {
		label_str = 0;
	} else if (label_str[label_len] != 0) {
		int i;
		for (i = 0; i < label_len; i++) label[i] = label_str[i];
		label[label_len] = 0;
		label_str = label;
	}
	sloth_push(x, 
		(CELL)SDL_InsertTrayEntryAt(menu, pos, label_str, flags));
}

void sloth2SDL3__tray_callback(void *data, SDL_TrayEntry *entry) {
	/* Its expected to have CTX in userdata address and */
	/* XT in userdata cell+ address */
	X *x = *((X **)data);
	CELL xt = *(((CELL*)data) + 1);
	sloth_push(x, (CELL)entry);
	sloth_eval(x, xt);
}

void sloth2SDL3_SetTrayEntryCallback_(X* x) {
	void *userdata = (void *)sloth_pop(x);
	SDL_TrayEntry *entry = (SDL_TrayEntry *)sloth_pop(x);
	SDL_SetTrayEntryCallback(
		entry, 
		&sloth2SDL3__tray_callback,
		userdata);
}

void sloth2SDL3_DestroyTray_(X* x) {
	SDL_Tray *tray = (SDL_Tray *)sloth_pop(x);
	SDL_DestroyTray(tray);
}

/* SDL_messagebox.h */
void sloth2SDL3_ShowSimpleMessageBox_(X* x) {
	SDL_Window *window = (SDL_Window *)sloth_pop(x);
	CELL message_len = sloth_pop(x);
	char *message_str = (char *)sloth_pop(x);
	char message[255];
	CELL title_len = sloth_pop(x);
	char *title_str = (char *)sloth_pop(x);
	char title[255];
	SDL_MessageBoxFlags flags = (SDL_MessageBoxFlags)sloth_pop(x);
	if (message_str[message_len] != 0) {
		int i;
		for (i = 0; i < message_len; i++) message[i] = message_str[i];
		message[message_len] = 0;
		message_str = message;
	}
	if (title_str[title_len] != 0) {
		int i;
		for (i = 0; i < title_len; i++) title[i] = title_str[i];
		title[title_len] = 0;
		title_str = title;
	}
	sloth_push(x,
		SDL_ShowSimpleMessageBox(flags, title_str, message_str, window)
		? 0 : -256);
}

/* SDL_stdinc.h */
void sloth2SDL3_malloc_(X* x) {
	size_t size = (size_t)sloth_pop(x);
	void *ptr = SDL_malloc(size);
	if (ptr) {
		sloth_push(x, (CELL)ptr);
		sloth_push(x, 0);
	} else {
		sloth_push(x, -256);
	}
}

void sloth2SDL3_free_(X* x) {
	void *mem = (void *)sloth_pop(x);
	SDL_free(mem);
}

void sloth2SDL3_asprintfs_(X* x) {
	CELL str_len = sloth_pop(x);
	char *str = (char *)sloth_pop(x);
	CELL fmt_len = sloth_pop(x);
	char *fmt = (char *)sloth_pop(x);
	char str_temp[STR_BUF_LEN], fmt_temp[STR_BUF_LEN];
	char *strp;
	int nbytes;
	if (str[str_len] != 0) {
		int i;
		for (i = 0; i < str_len; i++) str_temp[i] = str[i];
		str_temp[str_len] = 0;
		str = str_temp;
	}
	if (fmt[fmt_len] != 0) {
		int i;
		for (i = 0; i < fmt_len; i++) fmt_temp[i] = fmt[i];
		fmt_temp[fmt_len] = 0;
		fmt = fmt_temp;
	}
	nbytes = SDL_asprintf(&strp, fmt, str);
	if (nbytes < 0) {
		sloth_push(x, -256);	
	} else {
		sloth_push(x, (CELL)strp);
		sloth_push(x, nbytes);
		sloth_push(x, 0);
	}
}

void sloth2SDL3_rand_(X* x) {
	Sint32 n = (Sint32)sloth_pop(x);
	sloth_push(x, SDL_rand(n));
}

void sloth2SDL3_randf_(X* x) {
	sloth_f_push(x, SDL_randf());
}

void sloth2SDL3_fabsf_(X* x) {
	float mag = (float)sloth_f_pop(x);
	sloth_f_push(x, SDL_fabsf(mag));
}

void sloth2SDL3_memset4_(X* x) {
	size_t dwords = (size_t)sloth_pop(x);
	Uint32 val = (Uint32)sloth_pop(x);
	void *dst = (void *)sloth_pop(x);
	sloth_push(x, (CELL)SDL_memset4(dst, val, dwords));
}

void sloth2SDL3_sin_(X* x) {
	FCELL rad = sloth_f_pop(x);
	sloth_f_push(x, SDL_sin(rad));
}

/* ----------------------------------------------------- */

void sloth_constant(X* x, CELL v, char* n) {
	char s[] = "CONSTANT ..........::::::::::..........::::::::::";
	int i;
	sloth_push(x, v);
	for (i = 0; i < strlen(n); i++) {
		s[9+i] = n[i];
	}
	s[9+strlen(n)] = 0;
	sloth_evaluate(x, s);
}

void sloth_f_constant(X* x, FCELL v, char* n) {
	char s[] = "FCONSTANT ..........::::::::::..........::::::::::";
	int i;
	sloth_f_push(x, v);
	for (i = 0; i < strlen(n); i++) {
		s[10+i] = n[i];
	}
	s[10+strlen(n)] = 0;
	sloth_evaluate(x, s);
}

void sloth_bootstrap_SDL3(X* x) {
	dodo_bootstrap_common(x);

	/* SDL_init.h */
	sloth_constant(x, SDL_APP_CONTINUE, "SDL-APP-CONTINUE");
	sloth_constant(x, SDL_APP_FAILURE, "SDL-APP-FAILURE");
	sloth_constant(x, SDL_APP_SUCCESS, "SDL-APP-SUCCESS");

	sloth_constant(x, SDL_INIT_AUDIO, "SDL-INIT-AUDIO");
	sloth_constant(x, SDL_INIT_VIDEO, "SDL-INIT-VIDEO");
	sloth_constant(x, SDL_INIT_JOYSTICK, "SDL-INIT-JOYSTICK");
	sloth_constant(x, SDL_INIT_HAPTIC, "SDL-INIT-HAPTIC");
	sloth_constant(x, SDL_INIT_GAMEPAD, "SDL-INIT-GAMEPAD");
	sloth_constant(x, SDL_INIT_EVENTS, "SDL-INIT-EVENTS");
	sloth_constant(x, SDL_INIT_SENSOR, "SDL-INIT-SENSOR");
	sloth_constant(x, SDL_INIT_CAMERA, "SDL-INIT-CAMERA");

	sloth_constant(x, (CELL)SDL_PROP_APP_METADATA_NAME_STRING, "SDL-PROP-APP-METADATA-NAME-STRING");

	SLOTH2SDL3_CODE("SDL-Init", Init);
	SLOTH2SDL3_CODE("SDL-WasInit", WasInit);
	SLOTH2SDL3_CODE("SDL-SetAppMetadata", SetAppMetadata);
	SLOTH2SDL3_CODE("SDL-GetAppMetadataProperty", GetAppMetadataProperty);

	/* SDL_error.h */
	SLOTH2SDL3_CODE("SDL-GetError", GetError);

	/* SDL_events.h */
	sloth_constant(x, SDL_EVENT_QUIT, "SDL-EVENT-QUIT");

	sloth_constant(x, SDL_EVENT_KEY_DOWN, "SDL-EVENT-KEY-DOWN");
	sloth_constant(x, SDL_EVENT_KEY_UP, "SDL-EVENT-KEY-UP");

	sloth_constant(x, SDL_EVENT_JOYSTICK_ADDED, "SDL-EVENT-JOYSTICK-ADDED");
	sloth_constant(x, SDL_EVENT_JOYSTICK_REMOVED, "SDL-EVENT-JOYSTICK-REMOVED");
	sloth_constant(x, SDL_EVENT_JOYSTICK_UPDATE_COMPLETE, "SDL-EVENT-JOYSTICK-UPDATE-COMPLETE");
	sloth_constant(x, SDL_EVENT_JOYSTICK_AXIS_MOTION, "SDL-EVENT-JOYSTICK-AXIS-MOTION");
	sloth_constant(x, SDL_EVENT_JOYSTICK_BALL_MOTION, "SDL-EVENT-JOYSTICK-BALL-MOTION");
	sloth_constant(x, SDL_EVENT_JOYSTICK_HAT_MOTION, "SDL-EVENT-JOYSTICK-HAT-MOTION");
	sloth_constant(x, SDL_EVENT_JOYSTICK_BATTERY_UPDATED, "SDL-EVENT-JOYSTICK-BATTERY-UPDATED");
	sloth_constant(x, SDL_EVENT_JOYSTICK_BUTTON_DOWN, "SDL-EVENT-JOYSTICK-BUTTON-DOWN");
	sloth_constant(x, SDL_EVENT_JOYSTICK_BUTTON_UP, "SDL-EVENT-JOYSTICK-BUTTON-UP");

	sloth_constant(x, sizeof(SDL_Event), "SDL-Event"); 
	SLOTH2SDL3_CODE("SDL-Event.type", Event_type);
	SLOTH2SDL3_CODE("SDL-Event.event", Event_event);

	sloth_constant(x, sizeof(SDL_KeyboardEvent), "SDL-KeyboardEvent");
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.type", Event_type);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.timestamp", KeyboardEvent_timestamp);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.windowID", KeyboardEvent_windowID);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.which", KeyboardEvent_which);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.scancode", KeyboardEvent_scancode);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.key", KeyboardEvent_key);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.mod", KeyboardEvent_mod);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.down", KeyboardEvent_down);
	SLOTH2SDL3_CODE("SDL-KeyboardEvent.repeat", KeyboardEvent_repeat);

	sloth_constant(x, sizeof(SDL_JoyDeviceEvent), "SDL-JoyDeviceEvent");
	SLOTH2SDL3_CODE("SDL-JoyDeviceEvent.type", Event_type);
	SLOTH2SDL3_CODE("SDL-JoyDeviceEvent.timestamp", JoyDeviceEvent_timestamp);
	SLOTH2SDL3_CODE("SDL-JoyDeviceEvent.which", JoyDeviceEvent_which);

	SLOTH2SDL3_CODE("SDL-WaitEvent", WaitEvent);
	SLOTH2SDL3_CODE("SDL-PushEvent", PushEvent);

	sloth_constant(x, sizeof(SDL_JoyHatEvent), "SDL-JoyHatEvent");
	SLOTH2SDL3_CODE("SDL-JoyHatEvent.type", Event_type);
	SLOTH2SDL3_CODE("SDL-JoyHatEvent.timestamp", JoyDeviceEvent_timestamp);
	SLOTH2SDL3_CODE("SDL-JoyHatEvent.which", JoyDeviceEvent_which);
	SLOTH2SDL3_CODE("SDL-JoyHatEvent.hat", JoyHatEvent_hat);
	SLOTH2SDL3_CODE("SDL-JoyHatEvent.value", JoyHatEvent_value);

	sloth_constant(x, sizeof(SDL_JoyButtonEvent), "SDL-JoyButtonEvent");
	SLOTH2SDL3_CODE("SDL-JoyButtonEvent.type", Event_type);
	SLOTH2SDL3_CODE("SDL-JoyButtonEvent.timestamp", JoyDeviceEvent_timestamp);
	SLOTH2SDL3_CODE("SDL-JoyButtonEvent.which", JoyDeviceEvent_which);
	SLOTH2SDL3_CODE("SDL-JoyButtonEvent.button", JoyButtonEvent_button);
	SLOTH2SDL3_CODE("SDL-JoyButtonEvent.down", JoyButtonEvent_down);

	/* SDL_keyboard.h */
	sloth_constant(x, SDL_SCANCODE_A, "SDL-SCANCODE-A");
	sloth_constant(x, SDL_SCANCODE_B, "SDL-SCANCODE-B");
	sloth_constant(x, SDL_SCANCODE_C, "SDL-SCANCODE-C");
	sloth_constant(x, SDL_SCANCODE_D, "SDL-SCANCODE-D");
	sloth_constant(x, SDL_SCANCODE_E, "SDL-SCANCODE-E");
	sloth_constant(x, SDL_SCANCODE_F, "SDL-SCANCODE-F");
	sloth_constant(x, SDL_SCANCODE_G, "SDL-SCANCODE-G");
	sloth_constant(x, SDL_SCANCODE_H, "SDL-SCANCODE-H");
	sloth_constant(x, SDL_SCANCODE_I, "SDL-SCANCODE-I");
	sloth_constant(x, SDL_SCANCODE_J, "SDL-SCANCODE-J");
	sloth_constant(x, SDL_SCANCODE_K, "SDL-SCANCODE-K");
	sloth_constant(x, SDL_SCANCODE_L, "SDL-SCANCODE-L");
	sloth_constant(x, SDL_SCANCODE_M, "SDL-SCANCODE-M");
	sloth_constant(x, SDL_SCANCODE_N, "SDL-SCANCODE-N");
	sloth_constant(x, SDL_SCANCODE_O, "SDL-SCANCODE-O");
	sloth_constant(x, SDL_SCANCODE_P, "SDL-SCANCODE-P");
	sloth_constant(x, SDL_SCANCODE_Q, "SDL-SCANCODE-Q");
	sloth_constant(x, SDL_SCANCODE_R, "SDL-SCANCODE-R");
	sloth_constant(x, SDL_SCANCODE_S, "SDL-SCANCODE-S");
	sloth_constant(x, SDL_SCANCODE_T, "SDL-SCANCODE-T");
	sloth_constant(x, SDL_SCANCODE_U, "SDL-SCANCODE-U");
	sloth_constant(x, SDL_SCANCODE_V, "SDL-SCANCODE-V");
	sloth_constant(x, SDL_SCANCODE_W, "SDL-SCANCODE-W");
	sloth_constant(x, SDL_SCANCODE_X, "SDL-SCANCODE-X");
	sloth_constant(x, SDL_SCANCODE_Y, "SDL-SCANCODE-Y");
	sloth_constant(x, SDL_SCANCODE_Z, "SDL-SCANCODE-Z");

	sloth_constant(x, SDL_SCANCODE_1, "SDL-SCANCODE-1");
	sloth_constant(x, SDL_SCANCODE_2, "SDL-SCANCODE-2");
	sloth_constant(x, SDL_SCANCODE_3, "SDL-SCANCODE-3");
	sloth_constant(x, SDL_SCANCODE_4, "SDL-SCANCODE-4");
	sloth_constant(x, SDL_SCANCODE_5, "SDL-SCANCODE-5");
	sloth_constant(x, SDL_SCANCODE_6, "SDL-SCANCODE-6");
	sloth_constant(x, SDL_SCANCODE_7, "SDL-SCANCODE-7");
	sloth_constant(x, SDL_SCANCODE_8, "SDL-SCANCODE-8");
	sloth_constant(x, SDL_SCANCODE_9, "SDL-SCANCODE-9");
	sloth_constant(x, SDL_SCANCODE_0, "SDL-SCANCODE-0");

	sloth_constant(x, SDL_SCANCODE_RETURN, "SDL-SCANCODE-RETURN");
	sloth_constant(x, SDL_SCANCODE_ESCAPE, "SDL-SCANCODE-ESCAPE");
	sloth_constant(x, SDL_SCANCODE_BACKSPACE, "SDL-SCANCODE-BACKSPACE");
	sloth_constant(x, SDL_SCANCODE_TAB, "SDL-SCANCODE-TAB");
	sloth_constant(x, SDL_SCANCODE_SPACE, "SDL-SCANCODE-SPACE");

	sloth_constant(x, SDL_SCANCODE_MINUS, "SDL-SCANCODE-MINUS");
	sloth_constant(x, SDL_SCANCODE_EQUALS, "SDL-SCANCODE-EQUALS");
	sloth_constant(x, SDL_SCANCODE_LEFTBRACKET, "SDL-SCANCODE-LEFTBRACKET");
	sloth_constant(x, SDL_SCANCODE_RIGHTBRACKET, "SDL-SCANCODE-RIGHTBRACKET");
	sloth_constant(x, SDL_SCANCODE_BACKSLASH, "SDL-SCANCODE-BACKSLASH");
	sloth_constant(x, SDL_SCANCODE_NONUSHASH, "SDL-SCANCODE-NONUSHASH");
	sloth_constant(x, SDL_SCANCODE_SEMICOLON, "SDL-SCANCODE-SEMICOLON");
	sloth_constant(x, SDL_SCANCODE_APOSTROPHE, "SDL-SCANCODE-APOSTROPHE");
	sloth_constant(x, SDL_SCANCODE_GRAVE, "SDL-SCANCODE-GRAVE");
	sloth_constant(x, SDL_SCANCODE_COMMA, "SDL-SCANCODE-COMMA");
	sloth_constant(x, SDL_SCANCODE_PERIOD, "SDL-SCANCODE-PERIOD");
	sloth_constant(x, SDL_SCANCODE_SLASH, "SDL-SCANCODE-SLASH");

	sloth_constant(x, SDL_SCANCODE_CAPSLOCK, "SDL-SCANCODE-CAPSLOCK");

	sloth_constant(x, SDL_SCANCODE_F1, "SDL-SCANCODE-F1");
	sloth_constant(x, SDL_SCANCODE_F2, "SDL-SCANCODE-F2");
	sloth_constant(x, SDL_SCANCODE_F3, "SDL-SCANCODE-F3");
	sloth_constant(x, SDL_SCANCODE_F4, "SDL-SCANCODE-F4");
	sloth_constant(x, SDL_SCANCODE_F5, "SDL-SCANCODE-F5");
	sloth_constant(x, SDL_SCANCODE_F6, "SDL-SCANCODE-F6");
	sloth_constant(x, SDL_SCANCODE_F7, "SDL-SCANCODE-F7");
	sloth_constant(x, SDL_SCANCODE_F8, "SDL-SCANCODE-F8");
	sloth_constant(x, SDL_SCANCODE_F9, "SDL-SCANCODE-F9");
	sloth_constant(x, SDL_SCANCODE_F10, "SDL-SCANCODE-F10");
	sloth_constant(x, SDL_SCANCODE_F11, "SDL-SCANCODE-F11");
	sloth_constant(x, SDL_SCANCODE_F12, "SDL-SCANCODE-F12");

	sloth_constant(x, SDL_SCANCODE_PRINTSCREEN, "SDL-SCANCODE-PRINTSCREEN");
	sloth_constant(x, SDL_SCANCODE_SCROLLLOCK, "SDL-SCANCODE-SCROLLLOCK");
	sloth_constant(x, SDL_SCANCODE_PAUSE, "SDL-SCANCODE-PAUSE");
	sloth_constant(x, SDL_SCANCODE_INSERT, "SDL-SCANCODE-INSERT");

	sloth_constant(x, SDL_SCANCODE_HOME, "SDL-SCANCODE-HOME");
	sloth_constant(x, SDL_SCANCODE_PAGEUP, "SDL-SCANCODE-PAGEUP");
	sloth_constant(x, SDL_SCANCODE_DELETE, "SDL-SCANCODE-DELETE");
	sloth_constant(x, SDL_SCANCODE_END, "SDL-SCANCODE-END");
	sloth_constant(x, SDL_SCANCODE_PAGEDOWN, "SDL-SCANCODE-PAGEDOWN");
	sloth_constant(x, SDL_SCANCODE_RIGHT, "SDL-SCANCODE-RIGHT");
	sloth_constant(x, SDL_SCANCODE_LEFT, "SDL-SCANCODE-LEFT");
	sloth_constant(x, SDL_SCANCODE_DOWN, "SDL-SCANCODE-DOWN");
	sloth_constant(x, SDL_SCANCODE_UP, "SDL-SCANCODE-UP");

	sloth_constant(x, SDL_SCANCODE_NUMLOCKCLEAR, "SDL-SCANCODE-NUMLOCKCLEAR");

	sloth_constant(x, SDL_SCANCODE_KP_DIVIDE, "SDL-SCANCODE-KP-DIVIDE");
	sloth_constant(x, SDL_SCANCODE_KP_MULTIPLY, "SDL-SCANCODE-KP-MULTIPLY");
	sloth_constant(x, SDL_SCANCODE_KP_MINUS, "SDL-SCANCODE-KP-MINUS");
	sloth_constant(x, SDL_SCANCODE_KP_PLUS, "SDL-SCANCODE-KP-PLUS");
	sloth_constant(x, SDL_SCANCODE_KP_ENTER, "SDL-SCANCODE-KP-ENTER");
	sloth_constant(x, SDL_SCANCODE_KP_1, "SDL-SCANCODE-KP-1");
	sloth_constant(x, SDL_SCANCODE_KP_2, "SDL-SCANCODE-KP-2");
	sloth_constant(x, SDL_SCANCODE_KP_3, "SDL-SCANCODE-KP-3");
	sloth_constant(x, SDL_SCANCODE_KP_4, "SDL-SCANCODE-KP-4");
	sloth_constant(x, SDL_SCANCODE_KP_5, "SDL-SCANCODE-KP-5");
	sloth_constant(x, SDL_SCANCODE_KP_6, "SDL-SCANCODE-KP-6");
	sloth_constant(x, SDL_SCANCODE_KP_7, "SDL-SCANCODE-KP-7");
	sloth_constant(x, SDL_SCANCODE_KP_8, "SDL-SCANCODE-KP-8");
	sloth_constant(x, SDL_SCANCODE_KP_9, "SDL-SCANCODE-KP-9");
	sloth_constant(x, SDL_SCANCODE_KP_0, "SDL-SCANCODE-KP-0");
	sloth_constant(x, SDL_SCANCODE_KP_PERIOD, "SDL-SCANCODE-KP-PERIOD");

	sloth_constant(x, SDL_SCANCODE_NONUSBACKSLASH, "SDL-SCANCODE-NONUSBACKSLASH");
	sloth_constant(x, SDL_SCANCODE_APPLICATION, "SDL-SCANCODE-APPLICATION");

	/* There are more "strange" scancodes defined that I */
	/* will not copy here right now. */

	sloth_constant(x, SDL_SCANCODE_LCTRL, "SDL-SCANCODE-LCTRL");
	sloth_constant(x, SDL_SCANCODE_LSHIFT, "SDL-SCANCODE-LSHIFT");
	sloth_constant(x, SDL_SCANCODE_LALT, "SDL-SCANCODE-LALT");
	sloth_constant(x, SDL_SCANCODE_LGUI, "SDL-SCANCODE-LGUI");
	sloth_constant(x, SDL_SCANCODE_RCTRL, "SDL-SCANCODE-RCTRL");
	sloth_constant(x, SDL_SCANCODE_RSHIFT, "SDL-SCANCODE-RSHIFT");
	sloth_constant(x, SDL_SCANCODE_RALT, "SDL-SCANCODE-RALT");
	sloth_constant(x, SDL_SCANCODE_RGUI, "SDL-SCANCODE-RGUI");

	/* SDL_joystick.h */
	sloth_constant(x, SDL_HAT_CENTERED, "SDL-HAT-CENTERED");
	sloth_constant(x, SDL_HAT_UP, "SDL-HAT-UP");
	sloth_constant(x, SDL_HAT_RIGHT, "SDL-HAT-RIGHT");
	sloth_constant(x, SDL_HAT_DOWN, "SDL-HAT-DOWN");
	sloth_constant(x, SDL_HAT_LEFT, "SDL-HAT-LEFT");
	sloth_constant(x, SDL_HAT_RIGHTUP, "SDL-HAT-RIGHTUP");
	sloth_constant(x, SDL_HAT_RIGHTDOWN, "SDL-HAT-RIGHTDOWN");
	sloth_constant(x, SDL_HAT_LEFTUP, "SDL-HAT-LEFTUP");
	sloth_constant(x, SDL_HAT_LEFTDOWN, "SDL-HAT-LEFTDOWN");

	SLOTH2SDL3_CODE("SDL-GetJoystickNameForID", GetJoystickNameForID);
	SLOTH2SDL3_CODE("SDL-OpenJoystick", OpenJoystick);
	SLOTH2SDL3_CODE("SDL-GetJoystickName", GetJoystickName);
	SLOTH2SDL3_CODE("SDL-GetJoystickID", GetJoystickID);
	SLOTH2SDL3_CODE("SDL-GetNumJoystickAxes", GetNumJoystickAxes);
	SLOTH2SDL3_CODE("SDL-GetNumJoystickHats", GetNumJoystickHats);
	SLOTH2SDL3_CODE("SDL-GetNumJoystickButtons", GetNumJoystickButtons);
	SLOTH2SDL3_CODE("SDL-GetJoystickAxis", GetJoystickAxis);
	SLOTH2SDL3_CODE("SDL-GetJoystickHat", GetJoystickHat);
	SLOTH2SDL3_CODE("SDL-GetJoystickButton", GetJoystickButton);
	SLOTH2SDL3_CODE("SDL-CloseJoystick", CloseJoystick);

	/* SDL_audio.h */
	sloth_evaluate(x, 
		"BEGIN-STRUCTURE SDL-AudioSpec "
		"  INTFIELD: SDL-AudioSpec.format "
		"  INTFIELD: SDL-AudioSpec.channels "
		"  INTFIELD: SDL-AudioSpec.freq "
		"END-STRUCTURE ");

	sloth_constant(x, SDL_AUDIO_UNKNOWN, "SDL-AUDIO-UNKNOWN");
	sloth_constant(x, SDL_AUDIO_U8, "SDL-AUDIO-U8");
	sloth_constant(x, SDL_AUDIO_S16LE, "SDL-AUDIO-S16LE");
	sloth_constant(x, SDL_AUDIO_F32, "SDL-AUDIO-F32");

	sloth_constant(x, SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, "SDL-AUDIO-DEVICE-DEFAULT-PLAYBACK");

	SLOTH2SDL3_CODE("SDL-OpenAudioDevice", OpenAudioDevice);
	SLOTH2SDL3_CODE("SDL-CloseAudioDevice", CloseAudioDevice);
	SLOTH2SDL3_CODE("SDL-BindAudioStream", BindAudioStream);
	SLOTH2SDL3_CODE("SDL-CreateAudioStream", CreateAudioStream);
	SLOTH2SDL3_CODE("SDL-PutAudioStreamData", PutAudioStreamData);
	SLOTH2SDL3_CODE("SDL-GetAudioStreamAvailable", GetAudioStreamAvailable);
	SLOTH2SDL3_CODE("SDL-GetAudioStreamQueued", GetAudioStreamQueued);
	SLOTH2SDL3_CODE("SDL-ResumeAudioStreamDevice", ResumeAudioStreamDevice);
	SLOTH2SDL3_CODE("SDL-DestroyAudioStream", DestroyAudioStream);
	SLOTH2SDL3_CODE("SDL-OpenAudioDeviceStream", OpenAudioDeviceStream);
	SLOTH2SDL3_CODE("SDL-LoadWAV", LoadWAV);

	/* SDL_timer.h */
	SLOTH2SDL3_CODE("SDL-GetTicks", GetTicks);
	SLOTH2SDL3_CODE("SDL-Delay", Delay);

	/* SDL_render.h */
	sloth_constant(x, SDL_LOGICAL_PRESENTATION_DISABLED, "SDL-LOGICAL-PRESENTATION-DISABLED");
	sloth_constant(x, SDL_LOGICAL_PRESENTATION_STRETCH, "SDL-LOGICAL-PRESENTATION-STRETCH");
	sloth_constant(x, SDL_LOGICAL_PRESENTATION_LETTERBOX, "SDL-LOGICAL-PRESENTATION-LETTERBOX");
	sloth_constant(x, SDL_LOGICAL_PRESENTATION_OVERSCAN, "SDL-LOGICAL-PRESENTATION-OVERSCAN");
	sloth_constant(x, SDL_LOGICAL_PRESENTATION_INTEGER_SCALE, "SDL-LOGICAL-PRESENTATION-INTEGER-SCALE");

	sloth_constant(x, SDL_DEBUG_TEXT_FONT_CHARACTER_SIZE, "SDL-DEBUG-TEXT-FONT-CHARACTER-SIZE");

	SLOTH2SDL3_CODE("SDL-CreateWindowAndRenderer", CreateWindowAndRenderer);
	SLOTH2SDL3_CODE("SDL-SetRenderLogicalPresentation", SetRenderLogicalPresentation);
	SLOTH2SDL3_CODE("SDL-SetRenderScale", SetRenderScale);
	SLOTH2SDL3_CODE("SDL-SetRenderDrawColor", SetRenderDrawColor);
	SLOTH2SDL3_CODE("SDL-SetRenderDrawColorFloat", SetRenderDrawColorFloat);
	SLOTH2SDL3_CODE("SDL-RenderClear", RenderClear);
	SLOTH2SDL3_CODE("SDL-RenderPoints", RenderPoints);
	SLOTH2SDL3_CODE("SDL-RenderLine", RenderLine);
	SLOTH2SDL3_CODE("SDL-RenderRect", RenderRect);
	SLOTH2SDL3_CODE("SDL-RenderFillRect", RenderFillRect);
	SLOTH2SDL3_CODE("SDL-RenderFillRects", RenderFillRects);
	sloth_constant(x, SDL_PIXELFORMAT_ARGB8888, "SDL-PIXELFORMAT-ARGB8888");
	sloth_constant(x, SDL_TEXTUREACCESS_STREAMING, "SDL-TEXTUREACCESS-STREAMING");
	sloth_constant(x, SDL_TEXTUREACCESS_TARGET, "SDL-TEXTUREACCESS-TARGET");
	sloth_constant(x, SDL_SCALEMODE_NEAREST, "SDL-SCALEMODE-NEAREST");
	sloth_constant(x, SDL_BLENDMODE_NONE, "SDL-BLENDMODE-NONE");
	sloth_constant(x, SDL_BLENDMODE_BLEND, "SDL-BLENDMODE-BLEND");
	sloth_constant(x, SDL_FLIP_HORIZONTAL, "SDL-FLIP-HORIZONTAL");
	sloth_constant(x, SDL_FLIP_VERTICAL, "SDL-FLIP-VERTICAL");

	sloth_evaluate(x,
		"BEGIN-STRUCTURE SDL-Rect "
		"  INTFIELD: SDL-Rect.x "
		"  INTFIELD: SDL-Rect.y "
		"  INTFIELD: SDL-Rect.w "
		"  INTFIELD: SDL-Rect.h "
		"END-STRUCTURE "
		"BEGIN-STRUCTURE SDL-Surface "
		"  INTFIELD: SDL-Surface.flags "
		"  INTFIELD: SDL-Surface.format "
		"  INTFIELD: SDL-Surface.w "
		"  INTFIELD: SDL-Surface.h "
		"  INTFIELD: SDL-Surface.pitch "
		"  FIELD: SDL-Surface.pixels "
		"END-STRUCTURE ");

	SLOTH2SDL3_CODE("SDL-RenderGeometry", RenderGeometry);

	SLOTH2SDL3_CODE("SDL-CreateTexture", CreateTexture);
	SLOTH2SDL3_CODE("SDL-DestroyTexture", DestroyTexture);
	SLOTH2SDL3_CODE("SDL-UpdateTexture", UpdateTexture);
	SLOTH2SDL3_CODE("SDL-SetTextureBlendMode", SetTextureBlendMode);
	SLOTH2SDL3_CODE("SDL-SetTextureScaleMode", SetTextureScaleMode);
	SLOTH2SDL3_CODE("SDL-CreateTextureFromSurface", CreateTextureFromSurface);
	SLOTH2SDL3_CODE("SDL-RenderTexture", RenderTexture);
	SLOTH2SDL3_CODE("SDL-SetRenderTarget", SetRenderTarget);
	SLOTH2SDL3_CODE("SDL-SetRenderClipRect", SetRenderClipRect);
	SLOTH2SDL3_CODE("SDL-SetRenderDrawBlendMode", SetRenderDrawBlendMode);
	SLOTH2SDL3_CODE("SDL-SetRenderVSync", SetRenderVSync);
	SLOTH2SDL3_CODE("SDL-RenderReadPixels", RenderReadPixels);
	SLOTH2SDL3_CODE("SDL-CreateSurface", CreateSurface);
	SLOTH2SDL3_CODE("SDL-CreateSurfaceFrom", CreateSurfaceFrom);
	SLOTH2SDL3_CODE("SDL-DestroySurface", DestroySurface);
	SLOTH2SDL3_CODE("SDL-SetSurfaceColorKey", SetSurfaceColorKey);
	SLOTH2SDL3_CODE("SDL-BlendSurface", BlitSurface);
	SLOTH2SDL3_CODE("SDL-FlipSurface", FlipSurface);
	SLOTH2SDL3_CODE("SDL-ConvertPixels", ConvertPixels);
	SLOTH2SDL3_CODE("SDL-RenderPresent", RenderPresent);
	SLOTH2SDL3_CODE("SDL-RenderDebugText", RenderDebugText);
	SLOTH2SDL3_CODE("SDL-RenderDebugTextFormati", RenderDebugTextFormati);

	/* SDL_filesystem.h */
	SLOTH2SDL3_CODE("SDL-GetBasePath", GetBasePath);

	SLOTH2SDL3_CODE("SDL-Free", Free);
	SLOTH2SDL3_CODE("SDL-GetKeyboardState", GetKeyboardState);
	SLOTH2SDL3_CODE("SDL-GetMouseState", GetMouseState);
	SLOTH2SDL3_CODE("SDL-GetJoysticks", GetJoysticks);
	SLOTH2SDL3_CODE("SDL-JoystickConnected", JoystickConnected);
	SLOTH2SDL3_CODE("SDL-RenderCoordinatesFromWindow",
		RenderCoordinatesFromWindow);

	/* SDL_video.h */
	sloth_constant(x, SDL_WINDOW_FULLSCREEN, "SDL-WINDOW-FULLSCREEN");
	sloth_constant(x, SDL_WINDOW_OPENGL, "SDL-WINDOW-OPENGL");
	sloth_constant(x, SDL_WINDOW_OCCLUDED, "SDL-WINDOW-OCCLUDED");
	sloth_constant(x, SDL_WINDOW_HIDDEN, "SDL-WINDOW-HIDDEN");
	sloth_constant(x, SDL_WINDOW_BORDERLESS, "SDL-WINDOW-BORDERLESS");
	sloth_constant(x, SDL_WINDOW_RESIZABLE, "SDL-WINDOW-RESIZABLE");

	SLOTH2SDL3_CODE("SDL-GetWindowSize", GetWindowSize);

	/* SDL_pixels.h */
	sloth_evaluate(x,
		"BEGIN-STRUCTURE SDL-Color "
		"  CFIELD: SDL-Color.r "
		"  CFIELD: SDL-Color.g "
		"  CFIELD: SDL-Color.b "
		"  CFIELD: SDL-Color.a "
		"END-STRUCTURE");

	sloth_constant(x, SDL_ALPHA_OPAQUE, "SDL-ALPHA-OPAQUE");
	sloth_f_constant(x, SDL_ALPHA_OPAQUE_FLOAT, "SDL-ALPHA-OPAQUE-FLOAT");

	/* SDL_tray.h */
	sloth_constant(x, SDL_TRAYENTRY_BUTTON, "SDL-TRAYENTRY-BUTTON");
	sloth_constant(x, SDL_TRAYENTRY_CHECKBOX, "SDL-TRAYENTRY-CHECKBOX");
	sloth_constant(x, SDL_TRAYENTRY_SUBMENU, "SDL-TRAYENTRY-SUBMENU");
	sloth_constant(x, SDL_TRAYENTRY_DISABLED, "SDL-TRAYENTRY-DISABLED");
	sloth_constant(x, SDL_TRAYENTRY_CHECKED, "SDL-TRAYENTRY-CHECKED");

	SLOTH2SDL3_CODE("SDL-CreateTray", CreateTray);
	SLOTH2SDL3_CODE("SDL-CreateTrayMenu", CreateTrayMenu);
	SLOTH2SDL3_CODE("SDL-CreateTraySubmenu", CreateTraySubmenu);
	SLOTH2SDL3_CODE("SDL-InsertTrayEntryAt", InsertTrayEntryAt);
	SLOTH2SDL3_CODE("SDL-SetTrayEntryCallback", SetTrayEntryCallback);
	SLOTH2SDL3_CODE("SDL-DestroyTray", DestroyTray);

	/* SDL_messagebox.h */
	sloth_constant(x, SDL_MESSAGEBOX_ERROR, "SDL-MESSAGEBOX-ERROR");
	sloth_constant(x, SDL_MESSAGEBOX_WARNING, "SDL-MESSAGEBOX-WARNING");
	sloth_constant(x, SDL_MESSAGEBOX_INFORMATION, "SDL-MESSAGEBOX-INFORMATION");
	sloth_constant(x, SDL_MESSAGEBOX_BUTTONS_LEFT_TO_RIGHT, "SDL-MESSAGEBOX-BUTTONS-LEFT-TO-RIGHT");
	sloth_constant(x, SDL_MESSAGEBOX_BUTTONS_RIGHT_TO_LEFT, "SDL-MESSAGEBOX-BUTTONS-RIGHT-TO-LEFT");

	SLOTH2SDL3_CODE("SDL-ShowSimpleMessageBox", ShowSimpleMessageBox);

	/* SDL_rect.h */
	sloth_evaluate(x,
		"BEGIN-STRUCTURE SDL-FRect "
		"  SFFIELD: SDL-FRect.x "
		"  SFFIELD: SDL-FRect.y "
		"  SFFIELD: SDL-FRect.w "
		"  SFFIELD: SDL-FRect.h "
		"END-STRUCTURE");

	sloth_evaluate(x,
		"BEGIN-STRUCTURE SDL-FPoint "
		" SFFIELD: SDL-FPoint.x "
		" SFFIELD: SDL-FPoint.y "
		"END-STRUCTURE");

	sloth_evaluate(x,
		"BEGIN-STRUCTURE SDL-FColor "
		"  SFFIELD: SDL-FColor.r "
		"  SFFIELD: SDL-FColor.g "
		"  SFFIELD: SDL-FColor.b "
		"  SFFIELD: SDL-FColor.a "
		"END-STRUCTURE");

	sloth_evaluate(x,
		"BEGIN-STRUCTURE SDL-Vertex "
		"  SFFIELD: SDL-Vertex.x "
		"  SFFIELD: SDL-Vertex.y "
		"  SFFIELD: SDL-Vertex.r "
		"  SFFIELD: SDL-Vertex.g "
		"  SFFIELD: SDL-Vertex.b "
		"  SFFIELD: SDL-Vertex.a "
		"  SFFIELD: SDL-Vertex.u "
		"  SFFIELD: SDL-Vertex.v "
		"END-STRUCTURE");

	/* SDL_stdinc.h */
	sloth_f_constant(x, SDL_PI_D, "SDL-PI-D");

	SLOTH2SDL3_CODE("SDL-malloc", malloc);
	SLOTH2SDL3_CODE("SDL-free", free);
	SLOTH2SDL3_CODE("SDL-asprintfs", asprintfs);
	SLOTH2SDL3_CODE("SDL-rand", rand);
	SLOTH2SDL3_CODE("SDL-randf", randf)
	SLOTH2SDL3_CODE("SDL-fabsf", fabsf);
	SLOTH2SDL3_CODE("SDL-sin", sin);
	SLOTH2SDL3_CODE("SDL-memset4", memset4);
}
