# Remove dev-only artifacts from installer staging directory.
# Invoked as: cmake -DDATA_DIR=<path> [-DMINGW_BIN_DIR=<path>] -P prune_package_data.cmake

if(NOT DATA_DIR)
    message(FATAL_ERROR "DATA_DIR is required")
endif()

file(GLOB_RECURSE _selftests "${DATA_DIR}/*_selftest.exe")
foreach(_f IN LISTS _selftests)
    file(REMOVE "${_f}")
endforeach()

file(GLOB_RECURSE _pdbs "${DATA_DIR}/*.pdb")
foreach(_f IN LISTS _pdbs)
    file(REMOVE "${_f}")
endforeach()

file(GLOB_RECURSE _implibs "${DATA_DIR}/*.dll.a")
foreach(_f IN LISTS _implibs)
    file(REMOVE "${_f}")
endforeach()

if(MINGW_BIN_DIR)
    foreach(_rt IN ITEMS libgcc_s_seh-1.dll libstdc++-6.dll libwinpthread-1.dll winpthread-1.dll)
        set(_src "${MINGW_BIN_DIR}/${_rt}")
        if(EXISTS "${_src}")
            file(COPY "${_src}" DESTINATION "${DATA_DIR}")
        endif()
    endforeach()
endif()
