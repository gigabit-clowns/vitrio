# SPDX-License-Identifier: LGPL-2.1-or-later

# Declared here rather than beside the other toggles, because these two
# dependencies exist only while the tests are built.
cmake_dependent_option(
	VITRIO_USE_SYSTEM_CATCH2
	"Find an installed Catch2 rather than building it"
	OFF
	"NOT VITRIO_USE_SYSTEM_DEPENDENCIES"
	ON
)
cmake_dependent_option(
	VITRIO_USE_SYSTEM_TROMPELOEIL
	"Find an installed trompeloeil rather than building it"
	OFF
	"NOT VITRIO_USE_SYSTEM_DEPENDENCIES"
	ON
)

if(VITRIO_USE_SYSTEM_CATCH2)
	find_package(Catch2 3 REQUIRED CONFIG)
else()
	include(vitrio_add_catch2)
	vitrio_add_catch2(SOURCE_DIR ${PROJECT_SOURCE_DIR}/third_party/catch2)
endif()

if(VITRIO_USE_SYSTEM_TROMPELOEIL)
	find_package(trompeloeil REQUIRED CONFIG)
else()
	include(vitrio_add_trompeloeil)
	vitrio_add_trompeloeil(
		SOURCE_DIR ${PROJECT_SOURCE_DIR}/third_party/trompeloeil
	)
endif()

include(Catch)

# Registers the cases of a test executable with CTest, either one by one or
# as a single test that runs them all. The single test is what a run under a
# slow tool wants, since it starts the executable once.
#
# Catch2 lists the cases through CMake's JSON support, which CMake 3.18 does
# not have, so there the single test is the only choice.
function(vitrio_register_tests TARGET LABEL)
	if(VITRIO_REGISTER_TESTS_PER_BINARY OR CMAKE_VERSION VERSION_LESS 3.19)
		add_test(NAME ${TARGET} COMMAND ${TARGET})
		set_tests_properties(
			${TARGET}
			PROPERTIES
				TIMEOUT 3600
				LABELS ${LABEL}
		)
	else()
		catch_discover_tests(${TARGET} PROPERTIES LABELS ${LABEL})
	endif()
endfunction()

add_subdirectory(assets)
add_subdirectory(unitary)
add_subdirectory(integration)

if(VITRIO_BUILD_PYTHON)
	add_subdirectory(python)
endif()

if(VITRIO_INSTALL)
	add_subdirectory(install)
endif()
