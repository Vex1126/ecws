# bblanchon/pdfium-binaries prebuilt layout (PDFiumConfig.cmake).
# Priority: PDFIUM_ROOT -> INESA_APP_PDFIUM_LOCAL_DIR ->
#   third_party/pdfium-prebuilt/<tag> if already present and complete -> else download to third_party/_fetch and extract.

set(PDFIUM_FOUND FALSE)

set(_pdfium_tag "chromium%2F7690")
set(_pdfium_tag_slug "chromium-7690")
# Internal Nexus raw mirror (flat layout: pdfium-<platform>-<arch>.tgz under ohos-sdks/).
# Override with -DPDFIUM_DOWNLOAD_BASE_URL=... to use a different mirror or upstream.
if(NOT DEFINED PDFIUM_DOWNLOAD_BASE_URL OR PDFIUM_DOWNLOAD_BASE_URL STREQUAL "")
    set(PDFIUM_DOWNLOAD_BASE_URL "http://192.168.3.13:8081/repository/raw_hosted/ohos-sdks")
endif()
set(_pdfium_base "${PDFIUM_DOWNLOAD_BASE_URL}")

if(WIN32)
    if(CMAKE_SYSTEM_PROCESSOR MATCHES "ARM64|aarch64")
        set(_pdfium_asset "pdfium-win-arm64.tgz")
    elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
        set(_pdfium_asset "pdfium-win-x64.tgz")
    else()
        set(_pdfium_asset "pdfium-win-x86.tgz")
    endif()
elseif(APPLE)
    if(CMAKE_SYSTEM_PROCESSOR MATCHES "arm64|aarch64")
        set(_pdfium_asset "pdfium-mac-arm64.tgz")
    else()
        set(_pdfium_asset "pdfium-mac-x64.tgz")
    endif()
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    if(CMAKE_SYSTEM_PROCESSOR MATCHES "aarch64|ARM64")
        set(_pdfium_asset "pdfium-linux-arm64.tgz")
    elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "armv7|ARM")
        set(_pdfium_asset "pdfium-linux-arm.tgz")
    elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
        set(_pdfium_asset "pdfium-linux-x64.tgz")
    else()
        set(_pdfium_asset "pdfium-linux-x86.tgz")
    endif()
else()
    return()
endif()

set(_pdfium_fetch_dir "${CMAKE_SOURCE_DIR}/third_party/_fetch")

# Each platform+arch variant gets its own cache directory to prevent
# cross-compilation from picking up a host-arch prebuilt.
# Legacy compat: x86-64 Linux was historically stored directly at <tag>/
# (no arch suffix); all other variants use <tag>/<asset-name>/ to avoid mixing.
string(REGEX REPLACE "\\.tgz$" "" _pdfium_dir_key "${_pdfium_asset}")
if(_pdfium_dir_key STREQUAL "pdfium-linux-x64")
    set(_pdfium_default_root "${CMAKE_SOURCE_DIR}/third_party/pdfium-prebuilt/${_pdfium_tag_slug}")
else()
    set(_pdfium_default_root "${CMAKE_SOURCE_DIR}/third_party/pdfium-prebuilt/${_pdfium_tag_slug}/${_pdfium_dir_key}")
endif()

function(_pdfium_prebuilt_has_library config_dir out_var)
    set(_has_lib FALSE)
    if(WIN32)
        if(EXISTS "${config_dir}/bin/pdfium.dll" AND EXISTS "${config_dir}/lib/pdfium.dll.lib")
            set(_has_lib TRUE)
        endif()
    elseif(APPLE)
        if(EXISTS "${config_dir}/lib/libpdfium.dylib")
            set(_has_lib TRUE)
        endif()
    else()
        if(EXISTS "${config_dir}/lib/libpdfium.so")
            set(_has_lib TRUE)
        endif()
    endif()
    set(${out_var} ${_has_lib} PARENT_SCOPE)
endfunction()

set(_pdfium_extract_dir "")
set(_pdfium_need_download FALSE)

if(PDFIUM_ROOT AND EXISTS "${PDFIUM_ROOT}/PDFiumConfig.cmake")
    set(_pdfium_extract_dir "${PDFIUM_ROOT}")
    message(STATUS "PDFium: using PDFIUM_ROOT (local): ${_pdfium_extract_dir}")
elseif(INESA_APP_PDFIUM_LOCAL_DIR AND EXISTS "${INESA_APP_PDFIUM_LOCAL_DIR}/PDFiumConfig.cmake")
    set(_pdfium_extract_dir "${INESA_APP_PDFIUM_LOCAL_DIR}")
    message(STATUS "PDFium: using INESA_APP_PDFIUM_LOCAL_DIR (local): ${_pdfium_extract_dir}")
elseif(EXISTS "${_pdfium_default_root}/PDFiumConfig.cmake")
    _pdfium_prebuilt_has_library("${_pdfium_default_root}" _pdfium_lib_ok)
    if(_pdfium_lib_ok)
        set(_pdfium_extract_dir "${_pdfium_default_root}")
        message(STATUS "PDFium: using existing tree under third_party/pdfium-prebuilt (local, skip download)")
    else()
        set(_pdfium_extract_dir "${_pdfium_default_root}")
        set(_pdfium_need_download TRUE)
        message(STATUS "PDFium: PDFiumConfig.cmake present but library binary missing; will download and extract under ${_pdfium_extract_dir}")
    endif()
else()
    set(_pdfium_extract_dir "${_pdfium_default_root}")
    set(_pdfium_need_download TRUE)
    message(STATUS "PDFium: PDFiumConfig.cmake not found locally; will download archive and extract under ${_pdfium_extract_dir}")
endif()

# --- validate downloaded .tgz (reject HTML error pages / tiny corrupt files) ---
function(_pdfium_archive_looks_bad archive_path result_var)
    set(${result_var} 1 PARENT_SCOPE)
    if(NOT EXISTS "${archive_path}")
        return()
    endif()
    file(SIZE "${archive_path}" _asz)
    # Real pdfium-win-x64.tgz is multi-MB; GitHub HTML bodies are usually small
    if(_asz LESS 400000)
        message(WARNING "PDFium: archive too small (${_asz} bytes): ${archive_path}")
        set(${result_var} 1 PARENT_SCOPE)
        return()
    endif()
    file(READ "${archive_path}" _ahead_txt LIMIT 256)
    string(FIND "${_ahead_txt}" "<!DOCTYPE" _html_doc)
    string(FIND "${_ahead_txt}" "<html" _html_tag)
    if(NOT _html_doc EQUAL -1 OR NOT _html_tag EQUAL -1)
        message(WARNING "PDFium: archive looks like HTML (wrong URL): ${archive_path}")
        set(${result_var} 1 PARENT_SCOPE)
        return()
    endif()
    set(${result_var} 0 PARENT_SCOPE)
endfunction()

function(_pdfium_resolve_config_dir base_dir out_var)
    set(_resolved "")
    if(EXISTS "${base_dir}/PDFiumConfig.cmake")
        set(${out_var} "${base_dir}" PARENT_SCOPE)
        return()
    endif()
    # Depth patterns (CMake glob has no ** until we recurse manually)
    foreach(_pat "" "/*" "/*/*" "/*/*/*" "/*/*/*/*" "/*/*/*/*/*")
        file(GLOB _cfg_candidates "${base_dir}${_pat}/PDFiumConfig.cmake")
        if(_cfg_candidates)
            list(SORT _cfg_candidates)
            list(GET _cfg_candidates 0 _one)
            get_filename_component(_dir "${_one}" DIRECTORY)
            set(${out_var} "${_dir}" PARENT_SCOPE)
            return()
        endif()
    endforeach()
    # Full tree scan (slow but reliable if layout is unusual)
    file(GLOB_RECURSE _rec LIST_DIRECTORIES false "${base_dir}/*")
    foreach(_f ${_rec})
        get_filename_component(_n "${_f}" NAME)
        if(_n STREQUAL "PDFiumConfig.cmake")
            get_filename_component(_dir "${_f}" DIRECTORY)
            set(${out_var} "${_dir}" PARENT_SCOPE)
            return()
        endif()
    endforeach()
    set(${out_var} "" PARENT_SCOPE)
endfunction()

if(_pdfium_need_download)
    set(_pdfium_archive "${_pdfium_fetch_dir}/${_pdfium_asset}")
    file(MAKE_DIRECTORY "${_pdfium_fetch_dir}")

    set(_pdfium_need_fetch TRUE)
    if(EXISTS "${_pdfium_archive}")
        _pdfium_archive_looks_bad("${_pdfium_archive}" _pdfium_bad)
        if(_pdfium_bad)
            message(STATUS "PDFium: removing bad cached archive and re-downloading")
            file(REMOVE "${_pdfium_archive}")
        else()
            set(_pdfium_need_fetch FALSE)
        endif()
    endif()

    if(_pdfium_need_fetch)
        message(STATUS "Downloading PDFium: ${_pdfium_base}/${_pdfium_asset}")
        file(DOWNLOAD
            "${_pdfium_base}/${_pdfium_asset}"
            "${_pdfium_archive}"
            SHOW_PROGRESS
            TLS_VERIFY ON
            STATUS _pdfium_dl_status)
        list(GET _pdfium_dl_status 0 _pdfium_dl_code)
        if(NOT _pdfium_dl_code EQUAL 0)
            message(WARNING "PDFium download failed (code ${_pdfium_dl_code}). "
                "Unpack bblanchon/pdfium-binaries manually into third_party/pdfium-prebuilt/${_pdfium_tag_slug} or set PDFIUM_ROOT.")
            return()
        endif()
        _pdfium_archive_looks_bad("${_pdfium_archive}" _pdfium_bad2)
        if(_pdfium_bad2)
            message(WARNING "PDFium: downloaded file is not a valid archive (too small or HTML). "
                "Delete ${_pdfium_archive} and fix network / release URL; or set PDFIUM_ROOT.")
            return()
        endif()
    endif()

    file(MAKE_DIRECTORY "${_pdfium_extract_dir}")

    execute_process(
        COMMAND ${CMAKE_COMMAND} -E tar xf "${_pdfium_archive}"
        WORKING_DIRECTORY "${_pdfium_extract_dir}"
        RESULT_VARIABLE _pdfium_untar)

    _pdfium_resolve_config_dir("${_pdfium_extract_dir}" _pdfium_try_cfg)

    if(NOT _pdfium_try_cfg)
        find_program(_PDFIUM_SYSTEM_TAR NAMES tar
            PATHS
                "$ENV{ProgramFiles}/Git/usr/bin"
                "$ENV{ProgramFiles(x86)}/Git/usr/bin"
                "C:/Program Files/Git/usr/bin"
                "C:/Program Files (x86)/Git/usr/bin")
        if(_PDFIUM_SYSTEM_TAR)
            message(STATUS "PDFium: cmake -E tar did not unpack PDFiumConfig.cmake (cmake tar code ${_pdfium_untar}); trying ${_PDFIUM_SYSTEM_TAR}")
            execute_process(
                COMMAND "${_PDFIUM_SYSTEM_TAR}" -xzf "${_pdfium_archive}" -C "${_pdfium_extract_dir}"
                RESULT_VARIABLE _pdfium_untar2)
            if(NOT _pdfium_untar2 EQUAL 0)
                message(WARNING "PDFium: Git/usr tar extract failed (code ${_pdfium_untar2})")
            endif()
            _pdfium_resolve_config_dir("${_pdfium_extract_dir}" _pdfium_try_cfg)
        endif()
    endif()

    if(NOT _pdfium_try_cfg)
        file(GLOB _top "${_pdfium_extract_dir}/*")
        list(LENGTH _top _top_len)
        message(WARNING "PDFium: after extract, PDFiumConfig.cmake still missing (top-level entries: ${_top_len}). "
            "Remove ${_pdfium_archive} and folder ${_pdfium_extract_dir}, then reconfigure.")
    elseif(NOT _pdfium_try_cfg STREQUAL "${_pdfium_extract_dir}")
        set(_pdfium_extract_dir "${_pdfium_try_cfg}")
        message(STATUS "PDFium: resolved PDFiumConfig.cmake at ${_pdfium_extract_dir}")
    endif()
endif()

if(NOT _pdfium_need_download)
    _pdfium_resolve_config_dir("${_pdfium_extract_dir}" _pdfium_final_root)
    if(_pdfium_final_root AND NOT _pdfium_final_root STREQUAL "${_pdfium_extract_dir}")
        set(_pdfium_extract_dir "${_pdfium_final_root}")
        message(STATUS "PDFium: resolved PDFiumConfig.cmake at ${_pdfium_extract_dir}")
    endif()
endif()

if(NOT EXISTS "${_pdfium_extract_dir}/PDFiumConfig.cmake")
    message(WARNING "PDFiumConfig.cmake not found (expected under ${_pdfium_extract_dir}). "
        "Delete third_party/_fetch/*.tgz and third_party/pdfium-prebuilt/${_pdfium_tag_slug}, then reconfigure with network; "
        "install Git for Windows (tar fallback) or set PDFIUM_ROOT to an unpacked pdfium-binaries folder.")
    return()
endif()

_pdfium_prebuilt_has_library("${_pdfium_extract_dir}" _pdfium_lib_final)
if(NOT _pdfium_lib_final)
    message(WARNING "PDFium: PDFiumConfig.cmake found at ${_pdfium_extract_dir} but library binary is still missing. "
        "Delete third_party/_fetch/*.tgz and reconfigure with network, or set PDFIUM_ROOT.")
    return()
endif()

# Do not call find_package(PDFium) here: imported target "pdfium" must be created in qt-base scope.
set(INESA_APP_PDFIUM_ROOT "${_pdfium_extract_dir}" PARENT_SCOPE)
set(INESA_APP_PDFIUM_ROOT "${_pdfium_extract_dir}" CACHE INTERNAL "PDFium prebuilt root")
set(PDFIUM_FOUND TRUE)
