cmake_minimum_required(VERSION 3.22)

# ---------------------------------------------------------------------------
#  Entry point
#
#  Everything real lives in Config/CMakeLists.txt; this file exists so that the
#  conventional flow works:
#
#      mkdir build && cd build && cmake .. && ninja vst3
#
#  Both entry points configure the same project and produce the same products:
#
#      cmake -S .      -B Build/host     # from the repository root
#      cmake -S Config -B Build/host     # straight at the build system
#
#  Config/ resolves its own paths relative to itself (../Source, ../Tools,
#  ../Assets), which is why forwarding here rather than moving the file keeps
#  every path in the build system relative.
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
#  Toolchain
#
#  This repository builds with clang + ld.lld (fast compile, parallel LTO).
#  CMake chooses compilers before project() runs, so a toolchain file is the
#  only reliable way to set it; the Build/ tree used for development already
#  has that cache, so "cmake .." there keeps clang+lld.  A fresh tree:
#
#      cmake -S . -B Build -G Ninja \
#          -DCMAKE_TOOLCHAIN_FILE=$PWD/Config/cmake/toolchain-clang-lld.cmake
#
#  Ninja already builds with every available core by default; "cmake --build
#  Build" therefore needs no -j.
# ---------------------------------------------------------------------------

add_subdirectory(Config)
