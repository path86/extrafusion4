# Install helper for the `install_user` / `install_system` / `install_all`
# ninja targets.
#
# Run by Config/CMakeLists.txt as
#
#   cmake -DOV_SCOPE=user|system|all
#         -DOV_PRODUCT_DIR=<Build/...> -P Scripts/install-targets.cmake
#
# The product directory is produced by the normal build and has this shape:
#
#   VST3/eHarmful.vst3
#   VST/eHarmful.so        (Windows: .dll, macOS: .vst)
#   LV2/eHarmful.lv2
#   Standalone/eHarmful    (Windows: .exe, macOS: .app)
#   AU/eHarmful.component  (macOS, when built)
#
# install_user   — current user's plug-in folders and ~/.local/bin
# install_system — /usr/local (Linux), /Library + /Applications (macOS),
#                  Common Files + Program Files (Windows); needs root/admin
# install_all    — user, then system when run as root; as a normal user it
#                  installs the user scope and says how to do the system one.
cmake_minimum_required(VERSION 3.22)

if(NOT DEFINED OV_SCOPE OR NOT DEFINED OV_PRODUCT_DIR)
    message(FATAL_ERROR "OV_SCOPE and OV_PRODUCT_DIR are required")
endif()

set(OV_PRODUCT_DIR "${OV_PRODUCT_DIR}")
set(OV_HOST "${CMAKE_HOST_SYSTEM_NAME}")

function(ov_is_root out)
    if(WIN32)
        set(${out} 0 PARENT_SCOPE)
        return()
    endif()
    execute_process(COMMAND id -u
                    RESULT_VARIABLE rc
                    OUTPUT_VARIABLE uid
                    OUTPUT_STRIP_TRAILING_WHITESPACE)
    if(rc EQUAL 0 AND uid STREQUAL "0")
        set(${out} 1 PARENT_SCOPE)
    else()
        set(${out} 0 PARENT_SCOPE)
    endif()
endfunction()

function(ov_user_home out)
    # `sudo ninja install_user` must put files in the invoking user's home, not
    # /root.  SUDO_USER is set by sudo; getent gives its home directory.
    if(NOT WIN32 AND DEFINED ENV{SUDO_USER} AND NOT "$ENV{SUDO_USER}" STREQUAL "")
        execute_process(COMMAND getent passwd "$ENV{SUDO_USER}"
                        RESULT_VARIABLE rc
                        OUTPUT_VARIABLE line
                        OUTPUT_STRIP_TRAILING_WHITESPACE)
        if(rc EQUAL 0 AND NOT line STREQUAL "")
            string(REPLACE ":" ";" fields "${line}")
            list(GET fields 5 home)
            if(NOT home STREQUAL "")
                set(${out} "${home}" PARENT_SCOPE)
                return()
            endif()
        endif()
    endif()
    if(DEFINED ENV{HOME} AND NOT "$ENV{HOME}" STREQUAL "")
        set(${out} "$ENV{HOME}" PARENT_SCOPE)
    elseif(WIN32 AND DEFINED ENV{USERPROFILE})
        set(${out} "$ENV{USERPROFILE}" PARENT_SCOPE)
    else()
        set(${out} "" PARENT_SCOPE)
    endif()
endfunction()

# Copy one file or bundle into <dest>/<name>.  Always replace, so stale files
# from an older version (or an older bundle layout) cannot survive.
function(ov_install_one src dest)
    set(options EXECUTABLE)
    cmake_parse_arguments(ARG "${options}" "" "" ${ARGN})
    if(NOT EXISTS "${src}")
        message(STATUS "skip (not built): ${src}")
        return()
    endif()

    get_filename_component(name "${src}" NAME)
    file(MAKE_DIRECTORY "${dest}")
    if(EXISTS "${dest}/${name}")
        file(REMOVE_RECURSE "${dest}/${name}")
    endif()

    if(IS_DIRECTORY "${src}")
        file(INSTALL DESTINATION "${dest}" TYPE DIRECTORY FILES "${src}")
    elseif(ARG_EXECUTABLE)
        file(INSTALL DESTINATION "${dest}" TYPE FILE FILES "${src}"
             FILE_PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE
                              GROUP_READ GROUP_EXECUTE
                              WORLD_READ WORLD_EXECUTE)
    else()
        file(INSTALL DESTINATION "${dest}" TYPE FILE FILES "${src}")
    endif()
    message(STATUS "installed: ${dest}/${name}")
endfunction()

function(ov_sys_path out path)
    # file(INSTALL) already honours DESTDIR for absolute destinations; keep the
    # path unprefixed here.  The manual VST2 copy below adds DESTDIR itself.
    set(${out} "${path}" PARENT_SCOPE)
endfunction()

function(ov_install_scope scope)
    if(scope STREQUAL "user")
        if(APPLE)
            ov_user_home(home)
            if(home STREQUAL "")
                message(FATAL_ERROR "HOME is not set")
            endif()
            set(d_vst3 "${home}/Library/Audio/Plug-Ins/VST3")
            set(d_vst2 "${home}/Library/Audio/Plug-Ins/VST")
            set(d_lv2  "${home}/Library/Audio/Plug-Ins/LV2")
            set(d_au   "${home}/Library/Audio/Plug-Ins/Components")
            set(d_bin  "${home}/Applications")
        elseif(WIN32)
            if(NOT DEFINED ENV{LOCALAPPDATA})
                message(FATAL_ERROR "LOCALAPPDATA is not set")
            endif()
            set(d_vst3 "$ENV{LOCALAPPDATA}/Programs/Common/VST3")
            set(d_vst2 "$ENV{LOCALAPPDATA}/Programs/Common/VST2")
            set(d_lv2  "$ENV{LOCALAPPDATA}/Programs/Common/LV2")
            set(d_au   "")
            set(d_bin  "$ENV{LOCALAPPDATA}/Programs/eHarmful")
        else()
            ov_user_home(home)
            if(home STREQUAL "")
                message(FATAL_ERROR "HOME is not set")
            endif()
            set(d_vst3 "${home}/.vst3")
            set(d_vst2 "${home}/.vst")
            set(d_lv2  "${home}/.lv2")
            set(d_au   "")
            set(d_bin  "${home}/.local/bin")
        endif()
    elseif(scope STREQUAL "system")
        if(APPLE)
            ov_sys_path(d_vst3 "/Library/Audio/Plug-Ins/VST3")
            ov_sys_path(d_vst2 "/Library/Audio/Plug-Ins/VST")
            ov_sys_path(d_lv2  "/Library/Audio/Plug-Ins/LV2")
            ov_sys_path(d_au   "/Library/Audio/Plug-Ins/Components")
            ov_sys_path(d_bin  "/Applications")
        elseif(WIN32)
            ov_sys_path(d_vst3 "$ENV{CommonProgramFiles}/VST3")
            ov_sys_path(d_vst2 "$ENV{CommonProgramFiles}/VST2")
            ov_sys_path(d_lv2  "$ENV{CommonProgramFiles}/LV2")
            set(d_au   "")
            ov_sys_path(d_bin  "$ENV{ProgramFiles}/eHarmful")
        else()
            ov_sys_path(d_vst3 "/usr/local/lib/vst3")
            ov_sys_path(d_vst2 "/usr/local/lib/vst")
            ov_sys_path(d_lv2  "/usr/local/lib/lv2")
            set(d_au   "")
            ov_sys_path(d_bin  "/usr/local/bin")
        endif()
    else()
        message(FATAL_ERROR "unknown install scope: ${scope}")
    endif()

    if(APPLE)
        set(vst2_name "eHarmful.vst")
        set(vst2_ext  "vst")
        set(exe_name  "eHarmful.app")
    elseif(WIN32)
        set(vst2_name "eHarmful.dll")
        set(vst2_ext  "dll")
        set(exe_name  "eHarmful.exe")
    else()
        set(vst2_name "eHarmful.so")
        set(vst2_ext  "so")
        set(exe_name  "eHarmful")
    endif()

    ov_install_one("${OV_PRODUCT_DIR}/VST3/eHarmful.vst3" "${d_vst3}")
    ov_install_one("${OV_PRODUCT_DIR}/LV2/eHarmful.lv2" "${d_lv2}")
    if(NOT d_au STREQUAL "")
        ov_install_one("${OV_PRODUCT_DIR}/AU/eHarmful.component" "${d_au}")
    endif()
    if(NOT d_bin STREQUAL "")
        ov_install_one("${OV_PRODUCT_DIR}/Standalone/${exe_name}" "${d_bin}" EXECUTABLE)
    endif()
    if(WIN32)
        ov_install_one("${OV_PRODUCT_DIR}/ehv-generator.exe" "${d_bin}" EXECUTABLE)
    else()
        ov_install_one("${OV_PRODUCT_DIR}/ehv-generator" "${d_bin}" EXECUTABLE)
    endif()

    # JUCE names the VST2 artefact after the target (libeHarmful.so on Linux)
    # rather than the product, so find whichever form the build produced and
    # install it under the host-friendly name.
    set(vst2_src "")
    foreach(candidate
            "${OV_PRODUCT_DIR}/VST/${vst2_name}"
            "${OV_PRODUCT_DIR}/VST/libeHarmful.${vst2_ext}"
            "${OV_PRODUCT_DIR}/VST/eHarmful.vst"
            "${OV_PRODUCT_DIR}/VST/libeHarmful.vst")
        if(EXISTS "${candidate}")
            set(vst2_src "${candidate}")
            break()
        endif()
    endforeach()
    if(vst2_src STREQUAL "")
        message(STATUS "skip (VST2 not built): ${OV_PRODUCT_DIR}/VST")
    elseif(IS_DIRECTORY "${vst2_src}")
        ov_install_one("${vst2_src}" "${d_vst2}")
    else()
        set(vst2_dest "${d_vst2}")
        if(DEFINED ENV{DESTDIR} AND NOT "$ENV{DESTDIR}" STREQUAL "")
            set(vst2_dest "$ENV{DESTDIR}${d_vst2}")
        endif()
        file(MAKE_DIRECTORY "${vst2_dest}")
        file(REMOVE "${vst2_dest}/${vst2_name}")
        file(COPY_FILE "${vst2_src}" "${vst2_dest}/${vst2_name}")
        message(STATUS "installed: ${vst2_dest}/${vst2_name}")
    endif()
endfunction()

string(TOLOWER "${OV_SCOPE}" OV_SCOPE)

if(OV_SCOPE STREQUAL "user")
    ov_install_scope(user)
elseif(OV_SCOPE STREQUAL "system")
    ov_install_scope(system)
elseif(OV_SCOPE STREQUAL "all")
    ov_install_scope(user)
    ov_is_root(is_root)
    if(is_root)
        ov_install_scope(system)
    else()
        message(STATUS "install_all: system scope skipped (run sudo ninja install_system)")
    endif()
else()
    message(FATAL_ERROR "OV_SCOPE must be user, system or all")
endif()

message(STATUS "eHarmful install complete (${OV_SCOPE})")
