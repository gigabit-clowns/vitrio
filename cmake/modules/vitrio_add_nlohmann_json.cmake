# SPDX-License-Identifier: LGPL-2.1-or-later

include(vitrio_add_dependency)

# Adds the nlohmann/json in SOURCE_DIR to the project as
# nlohmann_json::nlohmann_json, which is header only.
#
#   vitrio_add_nlohmann_json(SOURCE_DIR <dir>)
#
# Its tests are left out, and it installs nothing of its own. Its options
# predate those that take the value of a variable of the same name, so that
# is asked for here.
function(vitrio_add_nlohmann_json)
	cmake_parse_arguments(PARSE_ARGV 0 arg "" "SOURCE_DIR" "")

	set(CMAKE_POLICY_DEFAULT_CMP0077 NEW)
	set(JSON_BuildTests OFF)
	set(JSON_Install OFF)

	vitrio_add_dependency(
		nlohmann_json
		SOURCE_DIR "${arg_SOURCE_DIR}"
		CHECK CMakeLists.txt
	)
endfunction()
