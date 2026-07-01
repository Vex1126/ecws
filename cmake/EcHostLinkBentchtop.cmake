# Progressive Bentchtop (L0/L1) linking for ec-host shell targets (qt-base-core, daemon).
# Package-mode only — mirrors ms-workstation/apps/main_app/CMakeLists.txt subset for the
# ec-host multi-process shell (login, settings, audit, system log, instrument control).

function(_ec_host_link_if_present _target _lib_name)
    if(TARGET Bentchtop::${_lib_name})
        target_link_libraries(${_target} PRIVATE Bentchtop::${_lib_name})
    elseif(TARGET ${_lib_name})
        target_link_libraries(${_target} PRIVATE ${_lib_name})
    endif()
endfunction()

function(ec_host_link_bentchtop_shell_includes _target)
    if(NOT MS_EC_USE_BENTCHTOP_PACKAGES)
        return()
    endif()
    foreach(_prefix_var IN ITEMS BENTCHTOP_PREFIX BENTCHTOP_CORE_PREFIX)
        if(DEFINED ${_prefix_var} AND NOT "${${_prefix_var}}" STREQUAL "")
            if(EXISTS "${${_prefix_var}}/include")
                target_include_directories(${_target} PRIVATE "${${_prefix_var}}/include")
            endif()
        endif()
    endforeach()
endfunction()

function(ec_host_link_bentchtop_shell _target)
    if(NOT MS_EC_USE_BENTCHTOP_PACKAGES)
        return()
    endif()

    _ec_host_link_if_present("${_target}" "Core")
    _ec_host_link_if_present("${_target}" "Platform")

    # Shell-facing L1 modules (expand as C++ migrates off qt-base local DB helpers).
    foreach(_lib_name IN ITEMS
        bentchtop_backend_common
        bentchtop_platform_ui
        bentchtop_mod_user_permission
        bentchtop_mod_audit_log
        bentchtop_mod_system_settings
        bentchtop_mod_system_log
        bentchtop_mod_instrument_control
    )
        _ec_host_link_if_present("${_target}" "${_lib_name}")
    endforeach()

    ec_host_link_bentchtop_shell_includes("${_target}")
endfunction()
