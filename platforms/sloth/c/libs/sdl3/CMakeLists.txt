cmake_minimum_required(VERSION 3.16...3.30)
project(SLOTH-SDL3 LANGUAGES C)

include(FetchContent)

set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON CACHE BOOL "" FORCE)
FetchContent_Declare(
  SDL3
  GIT_REPOSITORY https://github.com/libsdl-org/SDL.git
  GIT_TAG 4efb4a0d95e8187a77f2574d197e6843e483c5bf
  EXCLUDE_FROM_ALL
)
FetchContent_MakeAvailable(SDL3)

add_library(sloth_sdl3_lib STATIC sloth_sdl3.c)
target_include_directories(sloth_sdl3_lib PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
)
find_package(Threads REQUIRED)
if(NOT TARGET SDL3-static)
  message(FATAL_ERROR "Static SDL3 target is not available")
endif()
target_link_libraries(sloth_sdl3_lib PUBLIC sloth_lib dodo_common SDL3-static Threads::Threads)
