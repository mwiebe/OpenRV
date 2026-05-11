# CY_CONDA_FORGE: experimental "latest from conda-forge" profile.
#
# Mirrors CY2026 dependency versions but bumps Qt and PySide to the 6.10 series so the build can consume Qt6 packages from conda-forge (which only publishes
# qt6-webengine / qt6-declarative at 6.10+). RV_VFX_CY2026 is set ON so existing CY-keyed gates (RV_VFX_SET_VARIABLE, etc.) treat this profile as CY2026 for
# everything except the explicit Qt/PySide overrides.

IF(RV_VFX_PLATFORM STREQUAL "CY_CONDA_FORGE")
  # Year (inherits CY2026 semantics)
  SET(RV_VFX_CY_YEAR
      "2026"
  )
  SET(RV_VFX_CY2026
      ON
  )
  ADD_COMPILE_DEFINITIONS(QT65ON)

  # Boost
  SET(RV_DEPS_BOOST_VERSION
      "1.88.0"
  )
  SET(RV_DEPS_BOOST_MAJOR_MINOR_VERSION
      "1_88"
  )
  SET(RV_DEPS_BOOST_DOWNLOAD_HASH
      "6cd58b3cc890e4fbbc036c7629129e18"
  )

  # Imath
  SET(RV_DEPS_IMATH_VERSION
      "3.2.2"
  )
  SET(RV_DEPS_IMATH_DOWNLOAD_HASH
      "d9c3aadc25a7d47a893b649787e59a44"
  )
  SET(RV_DEPS_IMATH_LIB_VER
      "30.${RV_DEPS_IMATH_VERSION}"
  )
  SET(RV_DEPS_IMATH_LIB_MAJOR
      "3_2"
  )

  # NumPy
  SET(RV_DEPS_NUMPY_VERSION
      "2.3.0"
  )

  # OCIO
  SET(RV_DEPS_OCIO_VERSION
      "2.5.0"
  )
  SET(RV_DEPS_OCIO_VERSION_SHORT
      "2_5"
  )
  SET(RV_DEPS_OCIO_DOWNLOAD_HASH
      "fd402ea99fd2c4e5b43ea31b4a3387df"
  )

  # OpenEXR
  SET(RV_DEPS_OPENEXR_VERSION
      "3.4.3"
  )
  SET(RV_DEPS_OPENEXR_DOWNLOAD_HASH
      "c11676598aa27a01a1cd21ad75b72e44"
  )
  SET(RV_DEPS_OPENEXR_LIBNAME_SUFFIX
      "3_4"
  )
  SET(RV_DEPS_OPENEXR_LIB_VERSION_SUFFIX
      "33.${RV_DEPS_OPENEXR_VERSION}"
  )
  SET(RV_DEPS_OPENEXR_PATCH_NAME
      "openexr_${RV_DEPS_OPENEXR_VERSION}_invalid_to_black"
  )

  # OpenSSL
  SET(RV_DEPS_OPENSSL_VERSION
      "3.6.0"
  )
  SET(RV_DEPS_OPENSSL_HASH
      "77ab78417082f22a2ce809898bd44da0"
  )
  SET(RV_DEPS_OPENSSL_VERSION_DOT
      ".3"
  )
  SET(RV_DEPS_OPENSSL_VERSION_UNDERSCORE
      "3"
  )

  # PySide (bumped to match Qt 6.10) Hash left empty intentionally; python3.cmake skips MD5 verification when RV_DEPS_PYSIDE_DOWNLOAD_HASH is empty (see
  # CY_CONDA_FORGE patch).
  SET(RV_DEPS_PYSIDE_VERSION
      "6.10.0"
  )
  SET(RV_DEPS_PYSIDE_DOWNLOAD_HASH
      ""
  )
  SET(RV_DEPS_PYSIDE_TARGET
      "RV_DEPS_PYSIDE6"
  )
  SET(RV_DEPS_PYSIDE_ARCHIVE_URL
      "https://mirrors.ocf.berkeley.edu/qt/official_releases/QtForPython/pyside6/PySide6-${RV_DEPS_PYSIDE_VERSION}-src/pyside-setup-everywhere-src-${RV_DEPS_PYSIDE_VERSION}.zip"
  )

  # Python
  SET(RV_DEPS_PYTHON_VERSION
      "3.11.9"
  )
  SET(RV_DEPS_PYTHON_DOWNLOAD_HASH
      "392eccd4386936ffcc46ed08057db3e7"
  )

  # Qt (bumped to 6.10 to match conda-forge availability)
  SET(RV_DEPS_QT_VERSION
      "6.10.0"
  )
  SET(RV_DEPS_QT_MAJOR
      "6"
  )
ENDIF()
