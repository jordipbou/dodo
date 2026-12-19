cmake_minimum_required(VERSION 3.16...3.30)
project(SLOTH-GRAPHICS LANGUAGES C)

add_library(sloth_graphics_lib STATIC sloth_graphics.c)
target_include_directories(sloth_graphics_lib PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
)
target_link_libraries(sloth_graphics_lib PUBLIC
  sloth_lib
  dodo_common
  sloth_sdl3_lib
)
