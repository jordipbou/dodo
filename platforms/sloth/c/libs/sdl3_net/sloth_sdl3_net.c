#include "sloth_sdl3_net.h"

#include <SDL3_net/SDL_net.h>
#include <SDL3/SDL_stdinc.h>
#include <string.h>

#define SLOTH2SDL3NET_CODE(w, f) \
	sloth_code(x, w, sloth_primitive(x, &sloth2SDL3net_##f##_));

/* NET_Init ( -- flag ) */
static void sloth2SDL3net_Init_(X* x) {
	if (!sloth__check_data_stack(x, 0, 1)) return;
	sloth_push(x, NET_Init() ? 1 : 0);
}

/* NET_ResolveHostname ( c-addr u -- addr ) */
static void sloth2SDL3net_ResolveHostname_(X* x) {
	CELL len, a;
	char* buf;
	NET_Address* addr;

	if (!sloth__check_data_stack(x, 2, 1)) return;
	len = sloth_pop(x);
	a = sloth_pop(x);
	if (len < 0) len = 0;
	buf = (char*)SDL_malloc((size_t)len + 1);
	if (!buf) {
		sloth_push(x, 0);
		return;
	}
	memcpy(buf, (char*)(uCELL)a, (size_t)len);
	buf[len] = 0;
	addr = NET_ResolveHostname(buf);
	SDL_free(buf);
	sloth_push(x, (CELL)(uCELL)addr);
}

/* NET_WaitUntilResolved ( addr timeout -- status ) */
static void sloth2SDL3net_WaitUntilResolved_(X* x) {
	CELL timeout, a;

	if (!sloth__check_data_stack(x, 2, 1)) return;
	timeout = sloth_pop(x);
	a = sloth_pop(x);
	sloth_push(x, (CELL)NET_WaitUntilResolved(
	                   (NET_Address*)(uCELL)a,
	                   (Sint32)timeout));
}

/* NET_UnrefAddress ( addr -- ) */
static void sloth2SDL3net_UnrefAddress_(X* x) {
	CELL a;

	if (!sloth__check_data_stack(x, 1, 0)) return;
	a = sloth_pop(x);
	NET_UnrefAddress((NET_Address*)(uCELL)a);
}

/* NET_CreateServer ( addr port props -- server ) */
static void sloth2SDL3net_CreateServer_(X* x) {
	CELL props, port, a;
	NET_Server* srv;

	if (!sloth__check_data_stack(x, 3, 1)) return;
	props = sloth_pop(x);
	port = sloth_pop(x);
	a = sloth_pop(x);
	(void)props;
	srv = NET_CreateServer((NET_Address*)(uCELL)a,
	                       (Uint16)port, 0);
	sloth_push(x, (CELL)(uCELL)srv);
}

/* NET_AcceptClient ( server -- stream ok ) */
static void sloth2SDL3net_AcceptClient_(X* x) {
	CELL srv;
	NET_StreamSocket* stream = 0;
	bool ok;

	if (!sloth__check_data_stack(x, 1, 2)) return;
	srv = sloth_pop(x);
	ok = NET_AcceptClient((NET_Server*)(uCELL)srv,
	                      &stream);
	sloth_push(x, (CELL)(uCELL)stream);
	sloth_push(x, ok ? 1 : 0);
}

/* NET_DestroyServer ( server -- ) */
static void sloth2SDL3net_DestroyServer_(X* x) {
	CELL srv;

	if (!sloth__check_data_stack(x, 1, 0)) return;
	srv = sloth_pop(x);
	NET_DestroyServer((NET_Server*)(uCELL)srv);
}

/* NET_CreateClient ( addr port props -- stream ) */
static void sloth2SDL3net_CreateClient_(X* x) {
	CELL props, port, a;
	NET_StreamSocket* stream;

	if (!sloth__check_data_stack(x, 3, 1)) return;
	props = sloth_pop(x);
	port = sloth_pop(x);
	a = sloth_pop(x);
	(void)props;
	stream = NET_CreateClient((NET_Address*)(uCELL)a,
	                          (Uint16)port, 0);
	sloth_push(x, (CELL)(uCELL)stream);
}

/* NET_WaitUntilConnected ( stream timeout -- status ) */
static void sloth2SDL3net_WaitUntilConnected_(X* x) {
	CELL timeout, stream;

	if (!sloth__check_data_stack(x, 2, 1)) return;
	timeout = sloth_pop(x);
	stream = sloth_pop(x);
	sloth_push(x,
	           (CELL)NET_WaitUntilConnected(
	               (NET_StreamSocket*)(uCELL)stream,
	               (Sint32)timeout));
}

/* NET_ReadFromStreamSocket ( stream buf n -- got ) */
static void sloth2SDL3net_ReadFromStreamSocket_(X* x) {
	CELL n, buf, stream;

	if (!sloth__check_data_stack(x, 3, 1)) return;
	n = sloth_pop(x);
	buf = sloth_pop(x);
	stream = sloth_pop(x);
	sloth_push(x,
	           (CELL)NET_ReadFromStreamSocket(
	               (NET_StreamSocket*)(uCELL)stream,
	               (void*)(uCELL)buf, (int)n));
}

/* NET_WriteToStreamSocket ( stream buf n -- ok ) */
static void sloth2SDL3net_WriteToStreamSocket_(X* x) {
	CELL n, buf, stream;
	bool ok;

	if (!sloth__check_data_stack(x, 3, 1)) return;
	n = sloth_pop(x);
	buf = sloth_pop(x);
	stream = sloth_pop(x);
	ok = NET_WriteToStreamSocket(
	    (NET_StreamSocket*)(uCELL)stream,
	    (const void*)(uCELL)buf, (int)n);
	sloth_push(x, ok ? 1 : 0);
}

/* NET_DestroyStreamSocket ( stream -- ) */
static void sloth2SDL3net_DestroyStreamSocket_(X* x) {
	CELL stream;

	if (!sloth__check_data_stack(x, 1, 0)) return;
	stream = sloth_pop(x);
	NET_DestroyStreamSocket(
	    (NET_StreamSocket*)(uCELL)stream);
}

void sloth_bootstrap_SDL3_net(X* x) {
	SLOTH2SDL3NET_CODE("NET-Init", Init);
	SLOTH2SDL3NET_CODE("NET-ResolveHostname",
	                   ResolveHostname);
	SLOTH2SDL3NET_CODE("NET-WaitUntilResolved",
	                   WaitUntilResolved);
	SLOTH2SDL3NET_CODE("NET-UnrefAddress", UnrefAddress);
	SLOTH2SDL3NET_CODE("NET-CreateServer", CreateServer);
	SLOTH2SDL3NET_CODE("NET-AcceptClient", AcceptClient);
	SLOTH2SDL3NET_CODE("NET-DestroyServer",
	                   DestroyServer);
	SLOTH2SDL3NET_CODE("NET-CreateClient", CreateClient);
	SLOTH2SDL3NET_CODE("NET-WaitUntilConnected",
	                   WaitUntilConnected);
	SLOTH2SDL3NET_CODE("NET-ReadFromStreamSocket",
	                   ReadFromStreamSocket);
	SLOTH2SDL3NET_CODE("NET-WriteToStreamSocket",
	                   WriteToStreamSocket);
	SLOTH2SDL3NET_CODE("NET-DestroyStreamSocket",
	                   DestroyStreamSocket);
}
