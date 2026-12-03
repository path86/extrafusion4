# Host toolchain: clang/clang++ with ld.lld.
#
# Use when configuring a fresh build tree:
#
#   cmake -S . -B Build -G Ninja \
#         -DCMAKE_TOOLCHAIN_FILE=$PWD/Config/cmake/toolchain-clang-lld.cmake
#
# A toolchain file is required for this because CMake picks the compiler before
# the project() command runs; setting CMAKE_C_COMPILER inside CMakeLists.txt is
# too late.  The existing Build/ cache already pins clang+lld, so a plain
# "cmake .." in Build keeps them.
find_program(_OV_CLANG NAMES clang REQUIRED)
find_program(_OV_CLANGXX NAMES clang++ REQUIRED)
set(CMAKE_C_COMPILER   "${_OV_CLANG}"   CACHE FILEPATH "" FORCE)
set(CMAKE_CXX_COMPILER "${_OV_CLANGXX}" CACHE FILEPATH "" FORCE)

find_program(_OV_LLD NAMES ld.lld)
if(_OV_LLD)
    set(CMAKE_LINKER "${_OV_LLD}" CACHE FILEPATH "" FORCE)
    foreach(_ov_kind EXE MODULE SHARED)
        set(CMAKE_${_ov_kind}_LINKER_FLAGS
            "${CMAKE_${_ov_kind}_LINKER_FLAGS} -fuse-ld=lld"
            CACHE STRING "" FORCE)
    endforeach()
    message(STATUS "eHarmful: using clang + ld.lld")
endif()
