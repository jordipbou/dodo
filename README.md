# DODO

DODO offers functionality for working with video, audio, midi, files, input, database, and inter-process communication in top of ANS Forth.

DODO is built in two layers, a set of words that acts as the interface to the underlying system and has to be implemented separately for each Forth platform and a cross-platform layer built on top of it that works the same across all platforms.

## Scope

* System (shell, file access)
* Audio
* Video
* MIDI
* Input (keyboard, mouse, touch, game controllers)
* Concurrency (threads, processes and machines) and communication (channels, ports and reactive programming)
* Database (SQLite)

## Target Forths

The primary target platform is [[https://github.com/jordipbou/sloth][SLOTH]] (both C and Java implementations) but it's also planned to work on compatibility with other ANS Forths like GForth, MPEForth, or SwiftForth.

## Built on ANS Forth

DODO sits on top of ANS Forth and must never be loaded without it. Every DODO library is initialized only after the ANS Forth system (Sloth `ans.4th`) is up: its bootstrap functions rely on ANS words (for example `+FIELD`). This is a hard contract for all DODO libraries, not a convention.

DODO is Forth-first at the model level: API words, state, maths and policy live in `4th/dodo/*.4th` and are shared unchanged by every host. The native contract is the underlying host SDK's own words, not a DODO-specific native layer: for SDL3, `4th/dodo/graphics.4th` calls the `SDL-...` words in `platforms/sloth/c/libs/sdl3/` directly (SDL3 functions, types and constants only; no graphics-specific library or `(GFX-...)` helpers). A port on another Forth reuses the shared Forth by providing the same SDL3 words over the SDK library. Hot paths use SDL3's batch/GPU calls rather than Forth pixel loops; flat/Gouraud triangles go through `SDL-RenderGeometry`/Raw, and true GPU depth/3D/VR uses an SDL_gpu vocabulary.

## Layout

- `platforms/sloth/c/` — Sloth C platform (`dodo.c`, `CMakeLists.txt`).
  - `dodo_common.h` — header-only base shared by the libraries: exposes the host C `int` type (`INTS`, `INT@`, `INT!`, `INTALIGNED`, `INTFIELD:`). Not a linkable library.
  - `libs/sdl3/` — SDL3-backed video, rendering, audio and input (the native SDL3 word vocabulary).
  - `libs/sdl3_net/` — SDL_net 3 TCP stream sockets (the native `NET-...` SDK word vocabulary).
  - `libs/geninput/` — input generation from code (keyboard)
  - `libs/system/` — host shell and directory access.
  - `libs/concurrency/` — OS threads with independent Forth VMs.
- `4th/dodo/` — cross-platform Forth layer (`graphics.4th`, `time.4th`, `input.4th`, `net.4th`, `channels.4th`, `concurrency.4th`, `tx.4th`, `operators.4th`, `sources.4th`, `media.4th`, `sqlite.4th`, `examples/`, `channel_examples/`, `thread_examples/`, `tx_examples/`, `sources_examples/`, `media_examples/`, `sdl3_examples/`).
- Concurrency/messaging is opt-in: programs that need threads, channels, transducers, operators or timers load it with `require dodo/messaging.4th`. Without that line none of those words or flock of threads is loaded; only the C concurrency library and its loader primitive remain in the host binary.
- `tests/` — Forth smoke tests (`graphics.4th`, `display.4th`, `input.4th`, `net.4th`, `channels.4th`, `concurrency.4th`, `tx.4th`, `operators.4th`, `sources.4th`).

### System (v1)

Registered by `dodo_bootstrap_system`, called from `dodo.c` after ANS Forth
is loaded. There are no `4th/dodo/system.4th` helpers: the four words below
are primitives.

- `SYSTEM ( c-addr u -- n )` — runs the command through the host shell
  (`/bin/sh -c` on POSIX, `cmd /C` on Windows) and returns its exit status
  `n`; `-1` means the command could not be spawned. Not ANS (ANS `SYSTEM`
  returns nothing), so it lives in DODO, not Sloth.
- `OPEN-DIR ( c-addr u -- dirid ior )`,
  `READ-DIR ( c-addr u1 dirid -- u2 flag ior )`,
  `CLOSE-DIR ( dirid -- ior )` — directory counterparts of the ANS file
  words. They never throw: `ior` is `0` or `-37` (file/directory I/O error).
  `READ-DIR` uses `READ-LINE` semantics: `flag` is true when an entry was
  delivered even if it was longer than `u1` and the remainder was discarded;
  at end of directory `u2 = 0`, `flag = false`, `ior = 0`.

`dirid` is the address of a heap iterator struct cast to `CELL`, the same
opaque-pointer convention the ANS file words use for their `FILE*` fileid
(`file.c`). Nothing in the API exposes the layout, so a formal opaque handle
type can be introduced later without breaking code that treats a dirid as an
opaque cell.

There is no fixed path, command or entry buffer. Counted strings are copied
into a heap buffer of exactly `len + 1` bytes, and the directory listing is
allocated by SDL3, so long names are neither truncated nor able to overflow
(as Sloth's `char buf[512]` can). `READ-DIR` writes at most `u1` bytes into
the caller's buffer and discards any remainder.

On constrained hosts with no shell or filesystem (a JavaScript-engine
smartwatch, for example) the per-platform implementation of these words is
responsible for reporting the missing capability: return `-1` from `SYSTEM`
and `-37` from the directory words. Verified for now; a capability query is
a follow-up.

## Network (v1)

An optional `network` capability; TCP stream sockets only, and the words exist
only on hosts that link it. The native contract is the host SDK's own vocabulary
(SDL_net functions as `NET-...` words directly). The shared layer in
`4th/dodo/net.4th` defines DODO's words; none is an ANS Forth word:
`NET-LISTEN ( port -- listener ior )`,
`NET-ACCEPT ( listener -- stream ior )`,
`NET-CONNECT ( c-addr u port -- stream ior )`,
`NET-READ ( stream buf n -- got ior )`,
`NET-WRITE ( stream buf n -- put ior )`,
`NET-CLOSE ( stream -- ior )`,
`NET-LISTENER-CLOSE ( listener -- ior )`.
Handles are opaque cells; every word returns `ior` 0 on success and -1 on
failure. `NET-ACCEPT` and `NET-READ` are non-blocking (0 with ior 0 means
nothing pending/available); `NET-CONNECT` resolves and connects with a 5000 ms
wait. No poll word is needed.

## Dependencies

`platforms/sloth/c/CMakeLists.txt` pulls **Sloth** and **cpnbi** via `FetchContent`. 

## Build

```sh
cmake -B build -G "Ninja Multi-Config" -S platforms/sloth/c
cmake --build build
```

## Status

Early stage.

## FAQ

**Why the name DODO?**
Because DODO is fearless. It trusts you. It will let you do anything you please with your system.

