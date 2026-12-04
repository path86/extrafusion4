# Corresponding source for eHarmful (hm-a0000f2)

eHarmful is distributed as a VST3 plug-in built from this repository.  The
complete corresponding source for the project is this repository, on branch
`hm-a0000f2` (or the exact commit named in the release notes).

## Project

- Source: https://github.com/path86/extrafusion4
- Branch: `hm-a0000f2`
- Current notices: `NOTICE` and `LICENSES/` in the same branch
- Build scripts: `Config/CMakeLists.txt`, `Config/CMakePresets.json`
- Windows build notes: `Assets/docs/BUILD_Windows.md`

## Version scope

`hm-a0000f2` is the branch from which the current binary is built.  Older
development tags and snapshots are retained as history and are superseded by
the current `NOTICE` and `LICENSES/`.

## Qt 6.9.3

The Windows binary statically links Qt 6.9.3, built from the official source
with the configuration documented in `Assets/docs/BUILD_Windows.md`.

- Exact source: https://download.qt.io/official_releases/qt/6.9/6.9.3/single/qt-everywhere-src-6.9.3.tar.xz
- Upstream source browser: https://code.qt.io/cgit/qt/
- Licence: GPLv3 open-source option (see `LICENSES/GPL-3.0.txt` and
  `LICENSES/Qt-6.9.3/`)

If the upstream archive is unavailable, the project author will provide the
exact Qt 6.9.3 source used for the build on request, for at least three years
from the release date, through the repository's issue tracker:
https://github.com/path86/extrafusion4/issues

## JUCE 8.0.13

- Source: https://github.com/juce-framework/JUCE/tree/8.0.13
- Licence: AGPLv3 option (see `LICENSES/JUCE-8-LICENSE.md`)
- JUCE's bundled dependency notices: `LICENSES/JUCE-8.0.13/`

JUCE 8.0.13 is a submodule at `Source/third_party/JUCE`.  Because upstream JUCE
is SHA-1 and this repository is SHA-256, the pinned tree is mirrored on this
repository's `third_party/JUCE-8.0.13` branch.  `git clone --recursive` or
`git submodule update --init --recursive` obtains the complete source; the
upstream tag above remains the authoritative original.

## VST3 SDK

The VST3 SDK is bundled with JUCE 8.0.13 and is MIT-licensed; the verbatim
licence is `LICENSES/JUCE-8.0.13/VST3-SDK-LICENSE.txt`.

## Distribution scope

The release artifact is the single-file VST3 plug-in.  No VST2 or LV2 binaries
are shipped.  The VST2 clean-room headers remain in the source tree for build
compatibility; the build uses the project-authored headers at
`Source/third_party/vst2sdk`, and the Xaymar SDK at
`Source/third_party/vst2sdk-xaymar` is a BSD-3-Clause reference/alternative
(`LICENSES/VST2-SDK-BSD-3-Clause.txt`).  They are not part of any distributed
binary.  `Build/dist-win` is a development runtime, not a release artifact.
