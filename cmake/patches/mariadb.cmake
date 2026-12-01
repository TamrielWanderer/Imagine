# Patch the bundled MariaDB Connector/C (3.4.x) sources.
# Run by ExternalProject as: cmake -DSRC=<SOURCE_DIR> -P mariadb.cmake

# With MSVC the connector always switches itself to the static C runtime
# (/MD -> /MT). The rest of the project uses the DLL runtime unless
# USE_STATIC_RUNTIME is on, and mixing the two in one program does not link
# cleanly, so make the switch follow that option.
SET(_file "${SRC}/CMakeLists.txt")
FILE(READ "${_file}" _content)
STRING(REPLACE
    "STRING(REPLACE \"/MD\" \"/MT\" COMPILER_FLAGS \${COMPILER_FLAGS})"
    "IF(USE_STATIC_RUNTIME)\n            STRING(REPLACE \"/MD\" \"/MT\" COMPILER_FLAGS \${COMPILER_FLAGS})\n          ENDIF()"
    _patched "${_content}")
IF(_patched STREQUAL _content)
    MESSAGE(FATAL_ERROR "mariadb patch: the /MD -> /MT line was not found in "
        "${_file}; update cmake/patches/mariadb.cmake for this version.")
ENDIF()
FILE(WRITE "${_file}" "${_patched}")
MESSAGE(STATUS "Patched ${_file} (MSVC runtime follows USE_STATIC_RUNTIME)")
