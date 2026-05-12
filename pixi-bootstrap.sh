#!/usr/bin/env bash
# Driver: activate pixi env, source rvcmds.sh, run the equivalent of rvbootstrap.
# rvbootstrap is an alias chain (rvsetup -> rvenv -> __rv_env_shell + pip; rvmk -> rvcfg -> cmake; rvbuild)
# We inline the expansion to avoid the bash non-interactive alias-expansion footgun.
cd /c/Dev/OpenRV
eval "$(pixi shell-hook --shell bash)"
cd /c/Dev/OpenRV

# pixi's openssl_activate-win.sh sets SSL_CERT_FILE pointing at the pixi env,
# which collides with OpenRV's "built-from-source Python" validation step
# (it asserts certifi.where() == os.environ['SSL_CERT_FILE']).
unset SSL_CERT_FILE SSL_CERT_DIR

# FFmpeg's configure uses symlinks (./name_*); on Windows without admin,
# MSYS-style ln(1) needs to fall back to .lnk shortcuts.
export MSYS=winsymlinks:lnk

# Boost's build.bat does `call guess_toolset.bat` (no .\ prefix); Windows
# security default `NoDefaultCurrentDirectoryInExePath=1` blocks that lookup.
unset NoDefaultCurrentDirectoryInExePath

# Boost's guess_toolset.bat picks the toolset from VS{170,160,150}COMNTOOLS.
# If only VSUNKCOMNTOOLS is populated (which happens when vswhere -latest picks
# a VS install newer than 2022), it falls back to "vcunk" which build.bat
# rejects. Pin VS170COMNTOOLS at the VS 2022 Community location so guess_toolset
# returns vc143.
export VS170COMNTOOLS="C:\\Program Files\\Microsoft Visual Studio\\2022\\Community\\Common7\\Tools\\"

# Python 3.8+ on Windows uses safe DLL search (ignores PATH) for native module
# imports. PySide6's generate_pyi step needs to `import QtCore` at build time,
# which fails to find Qt6Core.dll despite it being on PATH. Force legacy
# PATH-based DLL loading for the duration of the build.
export PYTHONLEGACYWINDOWSDLLLOADING=1

# (PATH normalization moved below — must run AFTER vcvarsall imports PATH,
# otherwise the imported Windows-style PATH re-introduces backslashes.)

# Boost's bootstrap.bat needs VS env vars to find the compiler; populate them.
VCVARS="/c/Program Files/Microsoft Visual Studio/2022/Community/VC/Auxiliary/Build/vcvarsall.bat"
if [ -f "$VCVARS" ]; then
  # Dump vcvars env to a tempfile, then export those vars into the current shell.
  VS_ENV_DUMP=$(mktemp)
  cmd //c "call \"$(cygpath -w "$VCVARS")\" amd64 >nul && set" > "$VS_ENV_DUMP"
  while IFS='=' read -r k v; do
    case "$k" in
      INCLUDE|LIB|LIBPATH|PATH|VCINSTALLDIR|VSINSTALLDIR|VCToolsInstallDir|VCToolsVersion|WindowsSdkDir|WindowsSdkVersion|UCRTVersion|UniversalCRTSdkDir|VisualStudioVersion|DevEnvDir|Platform|VSCMD_*)
        export "$k=$v"
        ;;
    esac
  done < "$VS_ENV_DUMP"
  rm -f "$VS_ENV_DUMP"
  echo "[run_build] sourced VS 2022 vcvarsall (amd64)"
else
  echo "[run_build] WARNING: vcvarsall.bat not found at $VCVARS"
fi

# Strip pixi global nodejs entry from PATH: this one entry has mixed slashes
# ("C:\Users\mwwie/.pixi/envs/nodejs") that survive into the Windows env when
# bash spawns cmake. PySide6's CMake dumps PATH into a string and chokes on the
# literal `\U` escape. We don't need nodejs for the OpenRV build, so drop it.
PATH=$(echo "$PATH" | tr ':' '\n' | grep -vi 'pixi/envs/nodejs' | grep -vi 'pixi\\envs\\nodejs' | paste -sd ':')
# Also force-normalize any remaining backslashes for safety.
export PATH=$(echo "$PATH" | tr '\\' '/')

mkdir -p _build
LOG=_build/bootstrap.log
echo "=== rvbootstrap start: $(date) ===" > "$LOG"

# Source rvcmds.sh in the current (non-piped) shell so its functions + env vars stick.
source rvcmds.sh >> "$LOG" 2>&1
SOURCE_RC=$?
echo "[run_build] source rvcmds.sh -> $SOURCE_RC" >> "$LOG"

# Expand rvbootstrap manually: rvsetup && rvmk
{
  echo "[run_build] step: __rv_env_shell"
  __rv_env_shell || exit 10

  echo "[run_build] step: pip install requirements.txt"
  SETUPTOOLS_USE_DISTUTILS="${SETUPTOOLS_USE_DISTUTILS}" python3 -m pip install --upgrade -r "${RV_HOME}/requirements.txt" || exit 11

  echo "[run_build] step: cmake configure"
  # Override RV_TOOLCHAIN: this system has MSVC 14.44 not 14.40, so don't pin.
  # Override Qt folder paths for the conda-forge layout (plugins/translations/resources are non-standard).
  cmake -B "${RV_BUILD_DIR}" \
        -G "${CMAKE_GENERATOR}" \
        ${CMAKE_WIN_ARCH} \
        -DCMAKE_BUILD_TYPE="${RV_BUILD_TYPE}" \
        -DRV_DEPS_QT_LOCATION="${QT_HOME}" \
        -DRV_DEPS_QT_PLUGINS_FOLDER="${QT_HOME}/lib/qt6/plugins" \
        -DRV_DEPS_QT_TRANSLATIONS_FOLDER="${QT_HOME}/share/qt6/translations" \
        -DRV_DEPS_QT_RESOURCES_FOLDER="${QT_HOME}/share/qt6/resources" \
        -DRV_DEPS_QT_WEBENGINEPROCESS_FOLDER="${QT_HOME}/lib/qt6" \
        -DRV_INSTALL_EXTRA_DLL_DIRS="${CONDA_PREFIX}/Library/bin" \
        -DRV_VFX_PLATFORM="${RV_VFX_PLATFORM}" \
        -DRV_DEPS_WIN_PERL_ROOT="${WIN_PERL}" \
        || exit 12

  echo "[run_build] step: cmake build main_executable"
  __rv_build_with_errors main_executable || exit 13
} >> "$LOG" 2>&1
RC=$?

echo "=== rvbootstrap exit: $RC at $(date) ===" >> "$LOG"
exit $RC
