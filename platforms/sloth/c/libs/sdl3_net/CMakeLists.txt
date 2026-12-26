cmake_minimum_required(VERSION 3.16...3.30)
project(SLOTH-SDL3-NET LANGUAGES C)

include(FetchContent)

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(SDLNET_SAMPLES OFF CACHE BOOL "" FORCE)
set(SDLNET_INSTALL OFF CACHE BOOL "" FORCE)
set(SDLNET_TESTS OFF CACHE BOOL "" FORCE)
set(SDLNET_STUB_ONLY OFF CACHE BOOL "" FORCE)

FetchContent_Declare(
  sdl3_net
  GIT_REPOSITORY https://github.com/libsdl-org/SDL_net
  GIT_TAG 1a84a2a6b9663572f77e2eb5348d42845bac0053
  EXCLUDE_FROM_ALL
)
FetchContent_MakeAvailable(sdl3_net)

add_library(sloth_sdl3_net_lib STATIC sloth_sdl3_net.c)
target_include_directories(sloth_sdl3_net_lib PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
)
find_package(Threads REQUIRED)
target_link_libraries(sloth_sdl3_net_lib PUBLIC
  sloth_lib
  sloth_sdl3_lib
  SDL3_net-static
  Threads::Threads
)
