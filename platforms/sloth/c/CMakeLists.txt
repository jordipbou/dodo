cmake_minimum_required(VERSION 3.16...3.30)
project(dodo LANGUAGES C)
if(WIN32)
	add_compile_definitions(
		_CRT_SECURE_NO_WARNINGS
		_CRT_NONSTDC_NO_DEPRECATE
	)
	if(CMAKE_SIZEOF_VOID_P EQUAL 8)
		add_compile_definitions(_AMD64_)
	else()
		add_compile_definitions(_X86_)
	endif()
	set(CMAKE_MSVC_RUNTIME_LIBRARY
		"MultiThreaded$<$<CONFIG:Debug>:Debug>"
		CACHE STRING "" FORCE)
	add_compile_definitions(_MT)
endif()

include(FetchContent)
FetchContent_Declare(
	sloth
	GIT_REPOSITORY https://github.com/jordipbou/sloth
	GIT_TAG f3988254c84a3992d00f4c8fab6722f945d16212
	SOURCE_SUBDIR platforms/c
	EXCLUDE_FROM_ALL
)
FetchContent_Declare(
	cpnbi
	GIT_REPOSITORY https://github.com/jordipbou/cpnbi
	GIT_TAG 2d232dfb5a18214e091e4f740604a19c696c9efe
	EXCLUDE_FROM_ALL
)
FetchContent_MakeAvailable(cpnbi)   # → cpnbi_lib
FetchContent_MakeAvailable(sloth)   # → sloth_lib

# Header-only shared base for DODO libraries (dodo_common.h).
add_library(dodo_common INTERFACE)
target_include_directories(dodo_common INTERFACE ${CMAKE_CURRENT_SOURCE_DIR})

add_subdirectory(libs/sdl3)         # → sloth_sdl3_lib (sistema o vendido)
add_subdirectory(libs/geninput)     # → sloth_geninput_lib
add_subdirectory(libs/system)       # → sloth_system_lib
add_subdirectory(libs/concurrency)  # → sloth_concurrency_lib
add_subdirectory(libs/sdl3_net)     # → sloth_sdl3_net_lib

# file(COPY ${sloth_SOURCE_DIR}/4th/ DESTINATION ${CMAKE_CURRENT_BINARY_DIR}/4th)

add_executable(dodo dodo.c)
target_link_libraries(dodo
	sloth_lib
	cpnbi_lib
	sloth_sdl3_lib
	sloth_geninput_lib
	sloth_system_lib
	sloth_concurrency_lib
	sloth_sdl3_net_lib
)
target_compile_definitions(dodo PRIVATE
	ROOT_PATH=""
	SLOTH_DICTIONARY_SIZE=${SLOTH_DICTIONARY_SIZE})
add_custom_command(TARGET dodo POST_BUILD
	COMMAND ${CMAKE_COMMAND} -E copy_directory
	  ${sloth_SOURCE_DIR}/4th
		$<TARGET_FILE_DIR:dodo>/4th
	COMMAND ${CMAKE_COMMAND} -E copy_directory
	  ${CMAKE_CURRENT_SOURCE_DIR}/../../../4th
		$<TARGET_FILE_DIR:dodo>/4th
	COMMENT "Copying 4th/ next to the dodo executable"
)

if(CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
	enable_testing()
	add_test(NAME dodo_graphics
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/graphics.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_graphics PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-GRAPHICS-OK")

	add_test(NAME dodo_display
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/display.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_display PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-DISPLAY-OK")

	add_test(NAME dodo_input
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/input.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_input PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-INPUT-OK")

	add_test(NAME dodo_channels
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/channels.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_channels PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-CHANNELS-OK")

	add_test(NAME dodo_concurrency
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/concurrency.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_concurrency PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-CONCURRENCY-OK")

	add_test(NAME dodo_tx
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/tx.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_tx PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-TX-OK")

	add_test(NAME dodo_operators
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/operators.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_operators PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-OPERATORS-OK")

	add_test(NAME dodo_sources
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/sources.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_sources PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-SOURCES-OK")

	add_test(NAME dodo_net
		COMMAND $<TARGET_FILE:dodo>
			${CMAKE_CURRENT_SOURCE_DIR}/../../../tests/net.4th
		WORKING_DIRECTORY $<TARGET_FILE_DIR:dodo>)
	set_tests_properties(dodo_net PROPERTIES
		ENVIRONMENT "SDL_VIDEODRIVER=dummy;SDL_RENDER_DRIVER=software"
		PASS_REGULAR_EXPRESSION "DODO-NET-OK")
endif()
