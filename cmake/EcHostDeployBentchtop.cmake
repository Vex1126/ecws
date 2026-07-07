# Deploy Bentchtop L0/L1 shared libraries and QML modules next to ec-host runtime (bin/).
# Aligned with ms-workstation/cmake/MSDeployCore.cmake (package-mode consumers).

function(_ec_host_deploy_bentchtop_lib _target _deploy_dir _lib_name)
    if(TARGET ${_lib_name})
        add_custom_command(TARGET ${_target} POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "$<TARGET_FILE:${_lib_name}>"
                "${_deploy_dir}/"
            COMMENT "Deploy $<TARGET_FILE_NAME:${_lib_name}> for ${_target}"
        )
        return()
    endif()
    if(TARGET Bentchtop::${_lib_name})
        add_custom_command(TARGET ${_target} POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "$<TARGET_FILE:Bentchtop::${_lib_name}>"
                "${_deploy_dir}/"
            COMMENT "Deploy $<TARGET_FILE_NAME:Bentchtop::${_lib_name}> for ${_target}"
        )
        return()
    endif()

    if(NOT WIN32)
        return()
    endif()
    foreach(_prefix IN ITEMS BENTCHTOP_PREFIX BENTCHTOP_CORE_PREFIX)
        if(NOT DEFINED ${_prefix} OR "${${_prefix}}" STREQUAL "")
            continue()
        endif()
        foreach(_subdir IN ITEMS bin lib)
            set(_candidate "${${_prefix}}/${_subdir}/${_lib_name}.dll")
            if(EXISTS "${_candidate}")
                add_custom_command(TARGET ${_target} POST_BUILD
                    COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${_candidate}"
                        "${_deploy_dir}/"
                    COMMENT "Deploy ${_lib_name}.dll from ${_prefix} for ${_target}"
                )
                return()
            endif()
            set(_candidate "${${_prefix}}/${_subdir}/lib${_lib_name}.dll")
            if(EXISTS "${_candidate}")
                add_custom_command(TARGET ${_target} POST_BUILD
                    COMMAND ${CMAKE_COMMAND} -E copy_if_different
                        "${_candidate}"
                        "${_deploy_dir}/"
                    COMMENT "Deploy lib${_lib_name}.dll from ${_prefix} for ${_target}"
                )
                return()
            endif()
        endforeach()
    endforeach()
endfunction()

function(ec_host_deploy_bentchtop_for_target _target)
    if(NOT MS_EC_USE_BENTCHTOP_PACKAGES)
        return()
    endif()

    set(_deploy_dir "${CMAKE_BINARY_DIR}/bin")

    foreach(_lib_name IN ITEMS
        bentchtop_core
        bentchtop_device
        bentchtop_communication
        bentchtop_storage
        bentchtop_platform_theme
        bentchtop_platform_charts
        bentchtop_platform_components
        bentchtop_platform_pages
        bentchtop_platform_ui
        bentchtop_platform_models
        bentchtop_platform_scientific
        bentchtop_backend_common
        bentchtop_mod_instrument_control
        bentchtop_mod_user_permission
        bentchtop_mod_audit_log
        bentchtop_mod_project_management
        bentchtop_mod_system_settings
        bentchtop_mod_system_log
        bentchtop_mod_data_dictionary
        bentchtop_mod_compliance
        bentchtop_mod_maintenance
        bentchtop_mod_communication_diagnosis
        bentchtop_mod_data_archive_report)
        _ec_host_deploy_bentchtop_lib("${_target}" "${_deploy_dir}" "${_lib_name}")
    endforeach()

    if(BENTCHTOP_PLATFORM_PACKAGE_QML_ROOT AND EXISTS "${BENTCHTOP_PLATFORM_PACKAGE_QML_ROOT}")
        add_custom_command(TARGET ${_target} POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E make_directory "${_deploy_dir}/qml/Bentchtop"
            COMMAND ${CMAKE_COMMAND} -E copy_directory
                "${BENTCHTOP_PLATFORM_PACKAGE_QML_ROOT}"
                "${_deploy_dir}/qml/Bentchtop"
            COMMENT "Deploy Bentchtop QML modules for ${_target}"
        )
    elseif(BENTCHTOP_PREFIX AND EXISTS "${BENTCHTOP_PREFIX}/qml/Bentchtop")
        add_custom_command(TARGET ${_target} POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E make_directory "${_deploy_dir}/qml/Bentchtop"
            COMMAND ${CMAKE_COMMAND} -E copy_directory
                "${BENTCHTOP_PREFIX}/qml/Bentchtop"
                "${_deploy_dir}/qml/Bentchtop"
            COMMENT "Deploy Bentchtop QML modules from prefix for ${_target}"
        )
    endif()

    if(BENTCHTOP_PREFIX AND EXISTS "${BENTCHTOP_PREFIX}/plugins/bentchtop")
        add_custom_command(TARGET ${_target} POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E make_directory "${_deploy_dir}/plugins/bentchtop"
            COMMAND ${CMAKE_COMMAND} -E copy_directory
                "${BENTCHTOP_PREFIX}/plugins/bentchtop"
                "${_deploy_dir}/plugins/bentchtop"
            COMMENT "Deploy Bentchtop module plugins from prefix for ${_target}"
        )
    endif()

    if(WIN32 AND BENTCHTOP_PREFIX AND EXISTS "${BENTCHTOP_PREFIX}/qml/Bentchtop")
        file(GLOB_RECURSE _bt_qml_runtime_dlls CONFIGURE_DEPENDS
            "${BENTCHTOP_PREFIX}/qml/Bentchtop/*/bentchtop_qml_windows_*.dll")
        foreach(_bt_qml_runtime_dll IN LISTS _bt_qml_runtime_dlls)
            if(_bt_qml_runtime_dll MATCHES "plugin\\.dll$")
                continue()
            endif()
            add_custom_command(TARGET ${_target} POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E copy_if_different
                    "${_bt_qml_runtime_dll}"
                    "${_deploy_dir}/"
                COMMENT "Deploy Bentchtop QML runtime DLL ${_bt_qml_runtime_dll} for ${_target}"
            )
        endforeach()
    endif()

    # ThemeColors/ThemeMetrics import Bentchtop.Theme inside the same module → QML type cycle crash.
    add_custom_command(TARGET ${_target} POST_BUILD
        COMMAND ${CMAKE_COMMAND}
            -DBENTCHTOP_QML_ROOT=${_deploy_dir}/qml/Bentchtop
            -P "${CMAKE_SOURCE_DIR}/cmake/fix_bentchtop_theme_cycle.cmake"
        COMMENT "Patch Bentchtop QML deploy (Theme cycle + qmldir prefer) for ${_target}"
    )
endfunction()
