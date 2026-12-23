cmake_minimum_required(VERSION 3.16...3.30)
project(SLOTH-CONCURRENCY LANGUAGES C)

add_library(sloth_concurrency_lib STATIC sloth_concurrency.c)
target_include_directories(sloth_concurrency_lib PUBLIC
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}>
)
target_link_libraries(sloth_concurrency_lib PUBLIC
  sloth_lib
  sloth_sdl3_lib
)
target_compile_definitions(sloth_concurrency_lib PRIVATE
  SLOTH_DICTIONARY_SIZE=${SLOTH_DICTIONARY_SIZE}
)
