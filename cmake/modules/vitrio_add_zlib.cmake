# SPDX-License-Identifier: LGPL-2.1-or-later

include(vitrio_add_dependency)

# Builds the zlib in SOURCE_DIR with the project, static, as ZLIB::ZLIB.
#
#   vitrio_add_zlib(SOURCE_DIR <dir>)
#
# libtiff looks zlib up with a find_package of its own, which
# OVERRIDE_FIND_PACKAGE answers with this build. That arrived in CMake 3.24.
# Built static, zlib names its library ZLIB::ZLIBSTATIC rather than the
# ZLIB::ZLIB libtiff links.
function(vitrio_add_zlib)
	cmake_parse_arguments(PARSE_ARGV 0 arg "" "SOURCE_DIR" "")

	if(CMAKE_VERSION VERSION_LESS 3.24)
		message(
			FATAL_ERROR
			"Building zlib needs CMake 3.24. Turn VITRIO_USE_SYSTEM_ZLIB on or "
			"use a newer CMake."
		)
	endif()

	set(ZLIB_BUILD_SHARED OFF)
	set(ZLIB_BUILD_TESTING OFF)
	set(ZLIB_INSTALL OFF)
	set(CMAKE_POSITION_INDEPENDENT_CODE ON)

	vitrio_add_dependency(
		ZLIB
		SOURCE_DIR "${arg_SOURCE_DIR}"
		CHECK CMakeLists.txt
		OVERRIDE_FIND_PACKAGE
	)

	add_library(ZLIB::ZLIB ALIAS zlibstatic)
endfunction()
