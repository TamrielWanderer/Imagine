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

OPTION(USE_SYSTEM_MARIADB "Build with the system MariaDB client library." OFF)

IF(USE_SYSTEM_MARIADB)
    FIND_PACKAGE(MariaDBClient)
ENDIF(USE_SYSTEM_MARIADB)

IF(MariaDBClient_FOUND)
    MESSAGE("-- Using system MariaDB Client")

    ADD_CUSTOM_TARGET(mariadb)

    ADD_LIBRARY(mariadbclient STATIC IMPORTED)
    SET_TARGET_PROPERTIES(mariadbclient PROPERTIES IMPORTED_LOCATION
        "${MariaDBClient_LIBRARIES}")
    SET_TARGET_PROPERTIES(mariadbclient PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${MariaDBClient_INCLUDE_DIRS}")
ELSEIF(USE_EXTERNAL_BINARIES)
    MESSAGE(FATAL_ERROR "The prebuilt external binaries contain MariaDB "
        "Connector/C 3.0.6 (2019) and are no longer supported. Build without "
        "USE_EXTERNAL_BINARIES.")

    ADD_CUSTOM_TARGET(mariadb)

    SET(INSTALL_DIR "${BINARIES_PATH}/mariadb")

    SET(MARIADB_INCLUDE_DIRS "${INSTALL_DIR}/include/mariadb")

    ADD_LIBRARY(mariadbclient STATIC IMPORTED)

    IF(WIN32)
        SET_TARGET_PROPERTIES(mariadbclient PROPERTIES
            IMPORTED_LOCATION_RELEASE "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient${CMAKE_STATIC_LIBRARY_SUFFIX}"
            IMPORTED_LOCATION_RELWITHDEBINFO "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient_reldeb${CMAKE_STATIC_LIBRARY_SUFFIX}"
            IMPORTED_LOCATION_DEBUG "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclientd${CMAKE_STATIC_LIBRARY_SUFFIX}"
            INTERFACE_LINK_LIBRARIES "${OPENSSL_LIBRARIES}")
    ELSE()
        SET_TARGET_PROPERTIES(mariadbclient PROPERTIES IMPORTED_LOCATION
            "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient${CMAKE_STATIC_LIBRARY_SUFFIX}"
            INTERFACE_LINK_LIBRARIES "${OPENSSL_LIBRARIES}")
    ENDIF()

    SET_TARGET_PROPERTIES(mariadbclient PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${MARIADB_INCLUDE_DIRS}")
ELSE(MariaDBClient_FOUND)
    MESSAGE("-- Building external MariaDB Client")

    IF(EXISTS "${CMAKE_SOURCE_DIR}/deps/mariadb.zip")
        SET(MARIADB_URL
            URL "${CMAKE_SOURCE_DIR}/deps/mariadb.zip"
        )
    ELSE()
        SET(MARIADB_URL
            GIT_REPOSITORY https://github.com/mariadb-corporation/mariadb-connector-c.git
            GIT_TAG v3.4.11
        )
    ENDIF()

    # Use the project's zlib rather than the copy bundled with the connector,
    # so only one zlib ends up in the final link (see zlib.cmake).
    SET(MARIADB_ZLIB_DEPENDS "")
    IF(TARGET zlib-lib)
        SET(MARIADB_ZLIB_DEPENDS zlib-lib)
    ENDIF()

    ExternalProject_Add(
        mariadb

        ${MARIADB_URL}

        DEPENDS openssl ${MARIADB_ZLIB_DEPENDS}

        # The folder name carries the version so that an existing build tree
        # rebuilds the connector after an update.
        PREFIX ${CMAKE_CURRENT_BINARY_DIR}/mariadb-3.4.11

        # See cmake/patches/mariadb.cmake.
        PATCH_COMMAND ${CMAKE_COMMAND} -DSRC=<SOURCE_DIR> -P "${CMAKE_SOURCE_DIR}/cmake/patches/mariadb.cmake"

        # Static client library with every authentication plugin compiled in
        # (no plugin DLLs to ship), OpenSSL for TLS on every platform, the
        # project's zlib, and none of the extras (tests, tools, curl).
        CMAKE_ARGS ${CMAKE_RELWITHDEBINFO_OPTIONS} -DCMAKE_INSTALL_PREFIX:PATH=<INSTALL_DIR> "-DCMAKE_C_FLAGS=${SPECIAL_COMPILER_FLAGS}" "-DOPENSSL_ROOT_DIR=${OPENSSL_ROOT_DIR}" -DUSE_STATIC_RUNTIME=${USE_STATIC_RUNTIME} -DCMAKE_DEBUG_POSTFIX=d -DINSTALL_LAYOUT=DEFAULT -DWITH_SSL=OPENSSL -DWITH_EXTERNAL_ZLIB=ON "-DZLIB_LIBRARY=${ZLIB_LIBRARY}" "-DZLIB_INCLUDE_DIR=${ZLIB_INCLUDES}" -DWITH_UNIT_TESTS=OFF -DWITH_TOOLS=OFF -DWITH_CURL=OFF -DWITH_DOCS=OFF -DWITH_MSI=OFF -DWITH_BOOST_CONTEXT=OFF -DCLIENT_PLUGIN_DIALOG=STATIC -DCLIENT_PLUGIN_MYSQL_CLEAR_PASSWORD=STATIC -DCLIENT_PLUGIN_CACHING_SHA2_PASSWORD=STATIC -DCLIENT_PLUGIN_SHA256_PASSWORD=STATIC -DCLIENT_PLUGIN_CLIENT_ED25519=STATIC -DCLIENT_PLUGIN_PARSEC=STATIC -DCLIENT_PLUGIN_AUTH_GSSAPI_CLIENT=OFF

        # Dump output to a log instead of the screen.
        LOG_DOWNLOAD ON
        LOG_CONFIGURE ON
        LOG_BUILD ON
        LOG_INSTALL ON

        BUILD_BYPRODUCTS <INSTALL_DIR>/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient${CMAKE_STATIC_LIBRARY_SUFFIX}
        BUILD_BYPRODUCTS <INSTALL_DIR>/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclientd${CMAKE_STATIC_LIBRARY_SUFFIX}
        BUILD_BYPRODUCTS <INSTALL_DIR>/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient_reldeb${CMAKE_STATIC_LIBRARY_SUFFIX}
    )

    ExternalProject_Get_Property(mariadb INSTALL_DIR)

    SET_TARGET_PROPERTIES(mariadb PROPERTIES FOLDER "Dependencies")

    SET(MARIADB_INCLUDE_DIRS "${INSTALL_DIR}/include/mariadb")

    FILE(MAKE_DIRECTORY "${MARIADB_INCLUDE_DIRS}")

    ADD_LIBRARY(mariadbclient STATIC IMPORTED)
    ADD_DEPENDENCIES(mariadbclient mariadb)

    IF(WIN32)
        SET_TARGET_PROPERTIES(mariadbclient PROPERTIES
            IMPORTED_LOCATION_RELEASE "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient${CMAKE_STATIC_LIBRARY_SUFFIX}"
            IMPORTED_LOCATION_RELWITHDEBINFO "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient_reldeb${CMAKE_STATIC_LIBRARY_SUFFIX}"
            IMPORTED_LOCATION_DEBUG "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclientd${CMAKE_STATIC_LIBRARY_SUFFIX}"
            INTERFACE_LINK_LIBRARIES "${OPENSSL_LIBRARIES}")
    ELSE()
        SET_TARGET_PROPERTIES(mariadbclient PROPERTIES IMPORTED_LOCATION
            "${INSTALL_DIR}/lib/mariadb/${CMAKE_STATIC_LIBRARY_PREFIX}mariadbclient${CMAKE_STATIC_LIBRARY_SUFFIX}"
            INTERFACE_LINK_LIBRARIES "${OPENSSL_LIBRARIES}")
    ENDIF()

    SET_TARGET_PROPERTIES(mariadbclient PROPERTIES
        INTERFACE_INCLUDE_DIRECTORIES "${MARIADB_INCLUDE_DIRS}")
ENDIF(MariaDBClient_FOUND)
