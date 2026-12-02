# SPDX-License-Identifier: LGPL-2.1-or-later

include(vitrio_add_dependency)

# Builds the Boost in SOURCE_DIR with the project, static, as a Boost::
# target per library and Boost::headers.
#
#   vitrio_add_boost(SOURCE_DIR <dir> LIBRARIES <library>...)
#
# SOURCE_DIR is laid out as Boost's superproject: each library in libs/,
# Boost's CMake in tools/cmake, and the root CMakeLists.txt that builds them.
# Only LIBRARIES are built, with the ones they need in turn, which have to be
# in libs/ too. Boost::headers, which an installed Boost defines for every
# library that is only headers, holds them only when the compatibility
# targets are asked for.
function(vitrio_add_boost)
	cmake_parse_arguments(PARSE_ARGV 0 arg "" "SOURCE_DIR" "LIBRARIES")

	set(BOOST_INCLUDE_LIBRARIES ${arg_LIBRARIES})
	set(BOOST_ENABLE_COMPATIBILITY_TARGETS ON)
	set(BUILD_SHARED_LIBS OFF)
	set(CMAKE_POSITION_INDEPENDENT_CODE ON)

	vitrio_add_dependency(
		Boost
		SOURCE_DIR "${arg_SOURCE_DIR}"
		CHECK tools/cmake/include/BoostRoot.cmake
	)
endfunction()
