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

# OpenSSL always comes from the system.
#
# The repository used to carry a CMake port of OpenSSL 1.0.1t (2016) and
# built it by default. That branch has been out of support since the end of
# 2016 and is no longer used or shipped. Install OpenSSL instead:
#
#   Linux    the distribution's development package (libssl-dev,
#            openssl-devel), which the distribution keeps patched
#   Windows  the "Win64 OpenSSL" installer (full, not Light) of the current
#            LTS series, 3.5.x, and pass -DOPENSSL_ROOT_DIR=<folder>
#
# Upstream support: 3.5 is the long term support series (until April 2030).
# 3.0 to 3.4 are no longer supported upstream.

OPTION(USE_SYSTEM_OPENSSL "Build with the system OpenSSL library (always on)." ON)

IF(NOT USE_SYSTEM_OPENSSL)
    MESSAGE(WARNING "USE_SYSTEM_OPENSSL=OFF is ignored: the bundled OpenSSL "
        "1.0.1t was removed because it is no longer secure. Using the "
        "system OpenSSL.")
    SET(USE_SYSTEM_OPENSSL ON CACHE BOOL
        "Build with the system OpenSSL library (always on)." FORCE)
ENDIF(NOT USE_SYSTEM_OPENSSL)

IF(WIN32)
    SET(OPENSSL_USE_STATIC_LIBS TRUE)

    IF(USE_STATIC_RUNTIME)
        SET(OPENSSL_MSVC_STATIC_RT TRUE)
    ENDIF(USE_STATIC_RUNTIME)
ENDIF(WIN32)

FIND_PACKAGE(OpenSSL)

IF(NOT OPENSSL_FOUND)
    MESSAGE(FATAL_ERROR "OpenSSL was not found. Linux: install libssl-dev "
        "(Debian, Ubuntu) or openssl-devel (Fedora, RHEL). Windows: install "
        "Win64 OpenSSL 3.5.x (full installer) and pass "
        "-DOPENSSL_ROOT_DIR=<install folder> with forward slashes.")
ENDIF(NOT OPENSSL_FOUND)

IF(OPENSSL_VERSION VERSION_LESS 3.0)
    MESSAGE(FATAL_ERROR "OpenSSL ${OPENSSL_VERSION} is too old and no longer "
        "receives security fixes. OpenSSL 3.0 or newer is required; 3.5.x "
        "(LTS) is recommended.")
ELSEIF(OPENSSL_VERSION VERSION_LESS 3.5)
    IF(WIN32)
        # One line the build scripts look for (scripts/vs2026_build.bat).
        MESSAGE("-- OPENSSL_OUTDATED ${OPENSSL_VERSION}")
        MESSAGE(WARNING "OpenSSL ${OPENSSL_VERSION} is out of upstream "
            "support (3.0 ended in September 2026). Install Win64 OpenSSL "
            "3.5.x, the current LTS series, and build again.")
    ELSE()
        MESSAGE(STATUS "OpenSSL ${OPENSSL_VERSION} is out of upstream "
            "support; it is fine while your distribution still patches it. "
            "Keep the system packages updated.")
    ENDIF()
ENDIF()

FUNCTION(FILTER_LINK_TYPE_KEYWORDS varname)
    SET(last_type "general")
    SET(out_libs "")

    FOREACH(lib IN LISTS ${varname})
        IF("${lib}" STREQUAL "general")
            SET(last_type "${lib}")
        ELSEIF("${lib}" STREQUAL "optimized")
            SET(last_type "${lib}")
        ELSEIF("${lib}" STREQUAL "debug")
            SET(last_type "${lib}")
        ELSEIF(NOT "${last_type}" STREQUAL "debug")
            LIST(APPEND out_libs "${lib}")

            # Reset the type for the next library
            SET(last_type "general")
        ELSE() # debug
            # Reset the type for the next library
            SET(last_type "general")
        ENDIF()
    ENDFOREACH()

    SET(${varname} "${out_libs}" PARENT_SCOPE)
ENDFUNCTION(FILTER_LINK_TYPE_KEYWORDS)

MESSAGE("-- Using system OpenSSL ${OPENSSL_VERSION}")

FILTER_LINK_TYPE_KEYWORDS(OPENSSL_LIBRARIES)
FILTER_LINK_TYPE_KEYWORDS(OPENSSL_SSL_LIBRARY)
FILTER_LINK_TYPE_KEYWORDS(OPENSSL_CRYPTO_LIBRARY)

# The other dependencies name this target in their DEPENDS lists.
ADD_CUSTOM_TARGET(openssl)

ADD_LIBRARY(ssl STATIC IMPORTED)
SET_TARGET_PROPERTIES(ssl PROPERTIES IMPORTED_LOCATION
    "${OPENSSL_SSL_LIBRARY}")
SET_TARGET_PROPERTIES(ssl PROPERTIES
    INTERFACE_INCLUDE_DIRECTORIES "${OPENSSL_INCLUDE_DIR}")

ADD_LIBRARY(crypto STATIC IMPORTED)
SET_TARGET_PROPERTIES(crypto PROPERTIES IMPORTED_LOCATION
    "${OPENSSL_CRYPTO_LIBRARY}")
SET_TARGET_PROPERTIES(crypto PROPERTIES
    INTERFACE_INCLUDE_DIRECTORIES "${OPENSSL_INCLUDE_DIR}")
