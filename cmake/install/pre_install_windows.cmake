#
# Copyright (C) 2022  Autodesk, Inc. All Rights Reserved.
#
# SPDX-License-Identifier: Apache-2.0
#

FUNCTION(before_copy_platform FILE_PATH RET_VAL)
  IF(FILE_PATH MATCHES "\\.pdb$")
    IF(CMAKE_INSTALL_CONFIG_NAME MATCHES "^Release$")
      SET(${RET_VAL}
          "NO"
          PARENT_SCOPE
      )
      RETURN()
    ENDIF()
  ENDIF()

  # Exp files contains information about symbols. Not needed for runtime.
  IF(FILE_PATH MATCHES "\\.exp$")
    SET(${RET_VAL}
        "NO"
        PARENT_SCOPE
    )
    RETURN()
  ENDIF()

  # Only used by the compiler/linker. Not needed for runtime.
  IF(FILE_PATH MATCHES "\\.lib$")
    SET(${RET_VAL}
        "NO"
        PARENT_SCOPE
    )
    RETURN()
  ENDIF()

  SET(${RET_VAL}
      "YES"
      PARENT_SCOPE
  )
  RETURN()
ENDFUNCTION()

FUNCTION(after_copy_platform FILE_PATH FILES_TO_FIX_RPATH)

ENDFUNCTION()

MACRO(post_install_platform)
  # Walk runtime dependencies of installed binaries and bundle any DLLs that the per-dep CMake recipes did not already stage into the install tree. This catches
  # transitive deps (e.g. zstd / icu pulled in by Qt6) that live in an external dependency-provider environment such as a pixi/conda-forge prefix, configured
  # via -DRV_INSTALL_EXTRA_DLL_DIRS=<path>[;<path>...].
  IF(NOT RV_INSTALL_EXTRA_DLL_DIRS)
    RETURN()
  ENDIF()

  SET(_rv_install_bin
      "${CMAKE_INSTALL_PREFIX}/bin"
  )

  # The .exe / .dll directly in bin/ are the runtime entry points. Walking them transitively covers Qt6, Python, etc. .pyd modules are walked too because some
  # Python extensions pull in their own native deps.
  FILE(GLOB _rv_runtime_exes "${_rv_install_bin}/*.exe")
  FILE(GLOB _rv_runtime_dlls "${_rv_install_bin}/*.dll")
  FILE(GLOB_RECURSE _rv_runtime_pyds "${CMAKE_INSTALL_PREFIX}/lib/*.pyd")

  IF(NOT _rv_runtime_exes
     AND NOT _rv_runtime_dlls
  )
    MESSAGE(WARNING "post_install_platform: no .exe/.dll found under ${_rv_install_bin}")
    RETURN()
  ENDIF()

  MESSAGE(STATUS "Walking installed-binary runtime deps; extra search dirs: ${RV_INSTALL_EXTRA_DLL_DIRS}")

  FILE(
    GET_RUNTIME_DEPENDENCIES
    EXECUTABLES
    ${_rv_runtime_exes}
    LIBRARIES
    ${_rv_runtime_dlls}
    MODULES
    ${_rv_runtime_pyds}
    RESOLVED_DEPENDENCIES_VAR
    _rv_resolved
    UNRESOLVED_DEPENDENCIES_VAR
    _rv_unresolved
    # A dep name present both in the extra dirs AND in the install tree (e.g. msvcp140.dll, which the build already bundles) would otherwise raise a hard error.
    # Route those to a separate var; the install-tree copy wins.
    CONFLICTING_DEPENDENCIES_PREFIX
    _rv_conflict
    DIRECTORIES
    ${RV_INSTALL_EXTRA_DLL_DIRS}
    "${_rv_install_bin}"
    # api-ms-* / ext-ms-* are Windows API set DLLs (UCRT redistributable forwarders) — skip the walk entirely so we don't try to resolve them.
    PRE_EXCLUDE_REGEXES
    "^api-ms-"
    "^ext-ms-"
    # Anything resolving to Windows itself should not be bundled.
    POST_EXCLUDE_REGEXES
    "[Ss]ystem32"
    "WinSxS"
    "[\\/][Ww]indows[\\/]"
  )

  # Normalize install prefix for substring containment checks.
  FILE(REAL_PATH "${CMAKE_INSTALL_PREFIX}" _rv_install_real)
  STRING(REPLACE "\\" "/" _rv_install_real "${_rv_install_real}")

  SET(_rv_bundled_count
      0
  )
  FOREACH(
    _dep
    ${_rv_resolved}
  )
    FILE(REAL_PATH "${_dep}" _dep_real)
    STRING(REPLACE "\\" "/" _dep_real "${_dep_real}")

    # Skip deps that are already inside the install tree.
    STRING(FIND "${_dep_real}" "${_rv_install_real}" _match_idx)
    IF(_match_idx EQUAL 0)
      CONTINUE()
    ENDIF()

    GET_FILENAME_COMPONENT(_dep_name "${_dep}" NAME)
    SET(_dst
        "${_rv_install_bin}/${_dep_name}"
    )
    IF(EXISTS "${_dst}")
      CONTINUE()
    ENDIF()

    MESSAGE(STATUS "Bundling extra runtime dep: ${_dep_name} (from ${_dep})")
    FILE(
      COPY "${_dep}"
      DESTINATION "${_rv_install_bin}"
    )
    MATH(EXPR _rv_bundled_count "${_rv_bundled_count}+1")
  ENDFOREACH()

  MESSAGE(STATUS "post_install_platform: bundled ${_rv_bundled_count} extra runtime DLLs")

  IF(_rv_conflict_FILENAMES)
    LIST(LENGTH _rv_conflict_FILENAMES _rv_conflict_count)
    MESSAGE(
      STATUS
        "post_install_platform: ${_rv_conflict_count} dep name(s) found in both the extra dirs and the install tree; keeping the install-tree copy: ${_rv_conflict_FILENAMES}"
    )
  ENDIF()

  IF(_rv_unresolved)
    LIST(LENGTH _rv_unresolved _rv_unresolved_count)
    MESSAGE(STATUS "post_install_platform: ${_rv_unresolved_count} unresolved deps (likely Windows system DLLs; first few: ${_rv_unresolved})")
  ENDIF()
ENDMACRO()
