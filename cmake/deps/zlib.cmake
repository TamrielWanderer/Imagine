# This file is part of COMP_hack.
#
# Copyright (C) 2010-2020 COMP_hack Team <compomega@tutanota.com>
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.

# zlib 1.4 (2026-11-04), the unmodified upstream release, built from
# deps/zlib.zip. It replaces the comp_hack fork of zlib 1.2.8.
#
# Update: take the release from https://github.com/madler/zlib, store it as
# deps/zlib.zip and update deps/SOURCES.md.

OPTION(USE_SYSTEM_ZLIB "Build with the system zlib library." OFF)

IF(USE_EXTERNAL_BINARIES)
    MESSAGE(FATAL_ERROR "The prebuilt dependency binaries contain zlib 1.2.8 "
        "and are no longer supported. Build without USE_EXTERNAL_BINARIES.")
ENDIF(USE_EXTERNAL_BINARIES)

IF(USE_SYSTEM_ZLIB)
    FIND_PACKAGE(ZLIB)
ENDIF(USE_SYSTEM_ZLIB)

IF(ZLIB_FOUND)
    MESSAGE("-- Using system zlib ${ZLIB_VERSION_STRING}")

    IF(ZLIB_VERSION_STRING VERSION_LESS 1.3.2)
        MESSAGE(WARNING "The system zlib is ${ZLIB_VERSION_STRING}. Unless "
            "your distribution patches it, use 1.3.2 or newer (or build "
            "without USE_SYSTEM_ZLIB to use the bundled 1.4).")
    ENDIF()

    SET(ZLIB_INCLUDES "${ZLIB_INCLUDE_DIRS}")
    SET(ZLIB_LIBRARY "${ZLIB_LIBRARIES}")

    ADD_CUSTOM_TARGET(zlib-lib)

    ADD_LIBRARY(zlib STATIC IMPORTED)

    SET_TARGET_PROPERTIES(zlib PROPERTIES
        IMPORTED_LOCATION "${ZLIB_LIBRARIES}")

    SET_TARGET_PROPERTIES(zlib PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${ZLIB_INCLUDES}")

    SET(ZLIB_LIBRARIES zlib)
ELSE(ZLIB_FOUND)
    MESSAGE("-- Building external zlib")

    IF(EXISTS "${CMAKE_SOURCE_DIR}/deps/zlib.zip")
        SET(ZLIB_URL
            URL "${CMAKE_SOURCE_DIR}/deps/zlib.zip"
        )
    ELSE()
        SET(ZLIB_URL
            GIT_REPOSITORY https://github.com/madler/zlib.git
            GIT_TAG v1.4
        )
    ENDIF()

    # Upstream names its static library libz.a, and on MSVC libzs.lib with a
    # "d" suffix for Debug. RelWithDebInfo gets "_reldeb" from
    # CMAKE_RELWITHDEBINFO_OPTIONS.
    # The folder carries the version so an existing build folder does not
    # reuse the libraries of the older zlib.
    SET(ZLIB_PREFIX_DIR "${CMAKE_CURRENT_BINARY_DIR}/zlib-1.4")

    IF(MSVC)
        SET(ZLIB_LIB_RELEASE "${ZLIB_PREFIX_DIR}/lib/libzs.lib")
        SET(ZLIB_LIB_DEBUG "${ZLIB_PREFIX_DIR}/lib/libzsd.lib")
        SET(ZLIB_LIB_RELWITHDEBINFO "${ZLIB_PREFIX_DIR}/lib/libzs_reldeb.lib")

        # The library path other dependencies (physfs, mariadb) are pointed
        # at, so they do not build their own old copies of zlib.
        SET(ZLIB_LIBRARY "${ZLIB_PREFIX_DIR}/lib/libzs$<$<CONFIG:Debug>:d>$<$<CONFIG:RelWithDebInfo>:_reldeb>.lib")
    ELSE()
        SET(ZLIB_LIB_RELEASE "${ZLIB_PREFIX_DIR}/lib/libz.a")
        SET(ZLIB_LIB_DEBUG "${ZLIB_LIB_RELEASE}")
        SET(ZLIB_LIB_RELWITHDEBINFO "${ZLIB_LIB_RELEASE}")
        SET(ZLIB_LIBRARY "${ZLIB_LIB_RELEASE}")
    ENDIF()

    SET(ZLIB_EXTRA_ARGS "")
    IF(MSVC AND USE_STATIC_RUNTIME)
        SET(ZLIB_EXTRA_ARGS "-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded$<$<CONFIG:Debug>:Debug>")
    ENDIF()

    ExternalProject_Add(
        zlib-lib

        ${ZLIB_URL}

        PREFIX ${ZLIB_PREFIX_DIR}
        CMAKE_ARGS ${CMAKE_RELWITHDEBINFO_OPTIONS} -DCMAKE_INSTALL_PREFIX:PATH=<INSTALL_DIR> -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_BUILD_TYPE=Release -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DZLIB_BUILD_SHARED=OFF -DZLIB_BUILD_STATIC=ON -DZLIB_BUILD_TESTING=OFF ${ZLIB_EXTRA_ARGS}

        # Dump output to a log instead of the screen.
        LOG_DOWNLOAD ON
        LOG_CONFIGURE ON
        LOG_BUILD ON
        LOG_INSTALL ON

        BUILD_BYPRODUCTS ${ZLIB_LIB_RELEASE}
        BUILD_BYPRODUCTS ${ZLIB_LIB_DEBUG}
        BUILD_BYPRODUCTS ${ZLIB_LIB_RELWITHDEBINFO}
    )

    ExternalProject_Get_Property(zlib-lib INSTALL_DIR)

    SET_TARGET_PROPERTIES(zlib-lib PROPERTIES FOLDER "Dependencies")

    SET(ZLIB_INCLUDES "${INSTALL_DIR}/include")
    SET(ZLIB_LIBRARIES zlib)

    FILE(MAKE_DIRECTORY "${ZLIB_INCLUDES}")

    ADD_LIBRARY(zlib STATIC IMPORTED)
    ADD_DEPENDENCIES(zlib zlib-lib)

    IF(MSVC)
        SET_TARGET_PROPERTIES(zlib PROPERTIES
            IMPORTED_LOCATION_RELEASE "${ZLIB_LIB_RELEASE}"
            IMPORTED_LOCATION_RELWITHDEBINFO "${ZLIB_LIB_RELWITHDEBINFO}"
            IMPORTED_LOCATION_DEBUG "${ZLIB_LIB_DEBUG}")
    ELSE()
        SET_TARGET_PROPERTIES(zlib PROPERTIES
            IMPORTED_LOCATION "${ZLIB_LIB_RELEASE}")
    ENDIF()

    SET_TARGET_PROPERTIES(zlib PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${ZLIB_INCLUDES}")
ENDIF(ZLIB_FOUND)
