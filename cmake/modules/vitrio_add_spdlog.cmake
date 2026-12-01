# SPDX-License-Identifier: LGPL-2.1-or-later

include(vitrio_add_dependency)

# Adds the spdlog in SOURCE_DIR to the project, where vitrio uses
# spdlog::spdlog_header_only.
#
#   vitrio_add_spdlog(SOURCE_DIR <dir>)
#
# Added below another project, spdlog installs nothing of its own.
function(vitrio_add_spdlog)
	cmake_parse_arguments(PARSE_ARGV 0 arg "" "SOURCE_DIR" "")

	vitrio_add_dependency(
		spdlog
		SOURCE_DIR "${arg_SOURCE_DIR}"
		CHECK CMakeLists.txt
	)
endfunction()
