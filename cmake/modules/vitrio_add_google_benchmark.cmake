# SPDX-License-Identifier: LGPL-2.1-or-later

include(vitrio_add_dependency)

# Builds the Google Benchmark in SOURCE_DIR with the project, as
# benchmark::benchmark.
#
#   vitrio_add_google_benchmark(SOURCE_DIR <dir>)
#
# Only its library is wanted, so its tests, its install rules and its warnings
# as errors are turned off.
function(vitrio_add_google_benchmark)
	cmake_parse_arguments(PARSE_ARGV 0 arg "" "SOURCE_DIR" "")

	set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)
	set(BUILD_SHARED_LIBS OFF)
	set(BENCHMARK_ENABLE_TESTING OFF)
	set(BENCHMARK_ENABLE_GTEST_TESTS OFF)
	set(BENCHMARK_ENABLE_INSTALL OFF)
	set(BENCHMARK_INSTALL_DOCS OFF)
	set(BENCHMARK_ENABLE_WERROR OFF)

	vitrio_add_dependency(
		benchmark
		SOURCE_DIR "${arg_SOURCE_DIR}"
		CHECK CMakeLists.txt
	)
endfunction()
