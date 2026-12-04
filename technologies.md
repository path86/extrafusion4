# eHarmful — technologies

How this thing is built, laid out and shipped. For what the plug-in *is*, read
[README.md](README.md).

The **Qt6/QML** editor for eHarmful.  Same DSP, same parameter set, same
presets, same plug-in identity as the original — the editor is rewritten in
Qt Quick instead of the HTML/JS WebView.

The historical browser customizer is archived in
`Assets/skins/legacy/Overteon-Skin-Customizer.html`.  The Qt editor is the
supported one; the archive is kept for reference, not built.

## Layout

```
CMakeLists.txt  forwards into Config/, so `cmake ..` works from a build dir
Config/     build system — CMakeLists.txt, presets, toolchain files
Source/     everything that is compiled
  src/        the JUCE plug-in (processor, parameters, DSP)
  ui/qt/      the Qt editor: C++ items, QML, shaders, resources
    generator/  standalone Qt .evp theme generator
    qml/        editor + Theme Manager QML
  third_party/ JUCE submodule (SHA-256 mirror branch) + VST2 headers
Tools/      developer tools that are not built into the product
  units/      headless checks for the meters and the analyser
  blurdemo/   the CPU-vs-GPU blur comparison
  slang-qsb/  Slang shader bundle helper
Scripts/    task scripts — install targets, packaging, product paths, logs
Assets/     data that ships or documents the product
  presets/    factory and user .ehps
  skins/      .evp themes + legacy .ehv HTML, README
  ov_shaders/ shader bundle sources
  docs/       changelogs and build notes
LICENSES/   third-party licence texts
Build/      all build output (git-ignored): the ninja tree and the product dir
            for the current build; old product directories are disposable
```

Tracked content is `Config/`, `Source/`, `Tools/`, `Scripts/`, `Assets/`,
`LICENSES/`, plus the top-level build/documentation files.  `Build/` is
generated and ignored; only the current `Build/host` tree and the newest
product directory need to stay.  Every path inside the build system is
relative — the tree is meant to be cloned anywhere, and products still land in
`<repo>/Build/` whichever directory the build tree is in.

### Cross-platform status

| host | status | evidence / remaining work |
|---|---|---|
| Linux x86_64 | **verified** | VST3, VST2, LV2, Standalone and `ehv-generator` build; generator opens; `install_user` / `install_system` tested |
| Windows x86_64 | **build-verified, runtime not native-verified** | `ehv-generator` cross-compiles to a PE32+ GUI executable with clang-cl + Qt 6.9.3 MSVC (shared Qt). The Windows plug-in path and VST3 bootstrap already exist. Wine starts the generator but its D3D/Vulkan presenter dies in the Wine graphics stack, so that run says nothing about native Windows. A native Windows host is still needed for the final runtime check. |
| macOS arm64/x86_64 | **unverified** | CMake selects AU + universal binaries, deployment target 11.0, and the JUCE/Qt embedding code is cross-platform. There is no Mac or macOS Qt here, so neither the VST3/AU bundles, `QQuickView` embedding, nor signing/notarisation has been run. `ehv-generator` currently emits a bare executable rather than an `.app`, and needs `macdeployqt`/bundle packaging. |

Generator runtime dependencies:

* **Shared Qt** (the default Linux build): `ehv-generator` imports Qt Core/Gui/Qml/Quick.
  Linux finds them normally; Windows needs the Qt DLLs/plugins next to the
  executable (`windeployqt`), macOS needs `macdeployqt` inside the `.app`.
* **Static Qt**: the generator target now links the QML and platform plugins and
  uses `/MT` on Windows, mirroring the plug-in; this path compiles but has not
  been run on a static-Qt Windows/macOS toolchain.

The plug-in itself already carries the Windows static-Qt/QML plugin machinery
(`OvQmlEditor.cpp`); the generator uses the corresponding static imports in
`Source/ui/qt/generator/main.cpp`.

## Product identity

Identical to the original plug-in, so a session saved with the old build loads
in this one without remapping, and `.ehps` presets work in both directions:

| | value |
|---|---|
| product name | `eHarmful` |
| LV2 URI | `https://eonun.com/plugins/eHarmful` |
| bundle id | `com.eonun.overteon` |
| plug-in code | `Ovtn` |
| bundle | `eHarmful.lv2` / `eHarmful.vst3` |
| preset directory | `~/Eonun/eHarmful Presets` |
| QML import namespace | `eHarmful 1.0` |
| wordmark | `OVER\|TEON` |
| parameters | 58, unchanged |
| editor | Qt6 / QML + RHI |

Because the identity is the original one, this build and the original WebView
build cannot be installed side by side — install one or the other.

## Getting the tree

JUCE is a submodule at `Source/third_party/JUCE`, pinned to upstream tag
8.0.13.  Because juce-framework/JUCE is SHA-1 and this remote is SHA-256, the
same remote carries the pinned tree on a `third_party/JUCE-8.0.13` mirror
branch, and the submodule URL points there.  Clone recursively:

```sh
git clone --recursive <this repository>
```

A clone made without `--recursive` can be repaired with
`git submodule update --init --recursive`.  Configure does no network I/O once
the submodule is present; if it is missing, FetchContent fetches JUCE 8.0.13
from GitHub.

## Build

The build system is `Config/CMakeLists.txt`, and the CMakeLists at the top of
the repository just forwards into it, so either entry point works:

```sh
# conventional
mkdir -p build && cd build && cmake .. -G Ninja && ninja vst3

# explicit, from the repository root
cmake -S . -B Build/host -G Ninja -DCMAKE_BUILD_TYPE=Release
ninja -C Build/host vst3
```

`-G Ninja` is worth typing: the default generator here is Unix Makefiles, and
`cmake ..` alone gives you `make vst3` instead.

A build tree remembers which entry point configured it — CMake refuses to
reuse `Build/host` once it was configured through the other one. Pick one per
tree, or start a fresh directory: `cmake -S . -B Build/host` after
`cmake -S Config -B Build/host` fails with "does not match the source used to
generate cache" until you delete the cache.

### Targets

```sh
ninja vst3   ninja vst2   ninja lv2   ninja standalone
ninja preview      # overteon-qml-preview, the UI without a host
ninja tools        # ovctl and the headless meter/analyser checks
ninja package      # Build/packages/<build name>.zip
ninja build        # all formats + Standalone + ehv-generator
ninja generator    # standalone Qt .evp theme generator
ninja              # everything
```

`ehv-generator` is a Qt-only application (no JUCE, no audio host) that opens
the Theme Manager as its own window and writes `.evp` themes.  It writes to the
same `~/.config/eHarmful` folder as the editor; `install_user` / `install_system`
also copy it to the bin directory.

### Install targets

The canonical flow:

```sh
mkdir -p build
cd build
cmake .. -G Ninja
ninja
sudo ninja install_all
```

`install_all` also builds `ehv-generator`. From the build tree:

```sh
ninja -C Build/host build
ninja -C Build/host install_user
sudo ninja -C Build/host install_system
ninja -C Build/host install_all
```

| target | scope |
|---|---|
| `install_user` | `~/.vst3`, `~/.vst`, `~/.lv2`, `~/.local/bin` on Linux; `~/Library/Audio/Plug-Ins/...` on macOS; `%LOCALAPPDATA%` on Windows |
| `install_system` | `/usr/local/lib/{vst3,vst,lv2}` + `/usr/local/bin` on Linux; `/Library/Audio/Plug-Ins/...` + `/Applications` on macOS; Common Files + Program Files on Windows; needs root/admin |
| `install_all` | user scope; additionally system scope when run as root. As a normal user it installs user and prints how to do the system part |

The copy rules are in `Scripts/install-targets.cmake`; VST2 is installed
under the host-friendly name (`eHarmful.so`/`.dll`/`.vst`) even though JUCE's
product artefact is `libeHarmful.so`.

There is intentionally no `build.ninja` at the repository root: CMake generates
it in the build directory. Run the commands inside `Build/host`, or pass
`-C Build/host` from the checkout.

Each format target builds the shared code plus that one format. JUCE's own
targets (`eHarmful_VST3`, `eHarmful_LV2`, `eHarmful_VST`, `eHarmful_Standalone`)
still exist; the short names are the ones to type. A format left out of
`OVERTEON_FORMATS` has no short name, so asking for it fails with ninja's own
"unknown target" rather than silently building nothing.

`vst2` means VST2 — that is the format, not a typo for a second VST3.

### Runtime log

Build with `-DOVERTEON_FILE_LOG=ON` to have every process run write a
timestamped plain-text log into the user's home directory:

```sh
cmake -S . -B Build/log -G Ninja -DCMAKE_BUILD_TYPE=Release -DOVERTEON_FILE_LOG=ON
ninja -C Build/log standalone
ls -t ~/eHarmful/*.log | head -1
```

The file is `~/eHarmful/<date>.<time>.log`, for example
`~/eHarmful/2026-11-23.19-26-25.log`. One file is created per run: a later run
never appends to or overwrites an earlier log, so two sessions cannot
interleave.

Every record carries a timestamp with milliseconds, the level, the thread, the
category and the message (`file:line` when the caller supplied it):

```
2026-11-27 18:02:15.103  INFO   [eHarmful/1541052] audio: prepared: 44100.0 Hz, 512 samples/block, 2 in / 2 out
2026-11-27 18:02:20.193  DEBUG  [eHarmful/1541052] perf: cpu=25.3% mem=126.1MB threads=15 uptime=5.2s ...
```

Levels are `off < error < warn < info < debug < trace`; the default is `info`.
The writer is asynchronous (a dedicated thread with a bounded queue, batch
writes and periodic flushes), so logging never blocks the audio or GUI thread.
A category that exceeds 400 records/second is throttled and the number of
suppressed records is reported in the shutdown summary and in the `perf`
sample, which is why the Qt debug categories can be enabled without turning
into host UI lag.

Runtime control:

| Variable | Meaning |
|---|---|
| `OVERTEON_LOG_LEVEL` | `off`, `error`, `warn`, `info`, `debug`, `trace` |
| `OVERTEON_LOG_CATEGORIES` | comma-separated category prefixes to keep |
| `OVERTEON_LOG_ALL=1` | ignore the filter |
| `OVERTEON_LOG_MAX_MB` | size cap (default 64), after which records are dropped |
| `OVERTEON_LOG_CRASH_TEST=<s>` | deliberate crash after N seconds, for testing the handler |

The log records the process (version, executable, working directory, user,
CPU count, memory, OS, build date), every instance created/destroyed with its
wrapper and channel layout, `prepareToPlay`/`releaseResources`, audio callback
statistics (callbacks, average/maximum block time every five seconds), host
state save/restore sizes, editor construction/embedding/open/close, the Qt and
JUCE versions, the platform plug-in, every screen (geometry, DPR, DPI, refresh
rate), the selected RHI backend and shader configuration, and the
`QSG_*`/`QT_*`/`OVERTEON_*` switches in effect.

Qt's own diagnostics (`qDebug`/`qInfo`/`qWarning`/`qCritical`, QML warnings,
platform and scene-graph categories) go into the same file with their category
and source location. Debug categories are only requested when the level is
`debug` (or `OVERTEON_QTLOG_VERBOSE=1`); `OVERTEON_QTLOG_FULL=1` also enables
the per-item/per-frame internals, and `QT_LOGGING_RULES` overrides both.

Crash safety: on POSIX a `SIGSEGV`/`SIGABRT`/`SIGFPE`/`SIGILL`/`SIGBUS`
handler, and on Windows `SetUnhandledExceptionFilter` plus
`std::terminate`, append a banner and a stack trace directly to the log file
descriptor and flush it before the process dies. This path does not use the
writer queue, so the record survives a crash.

The option is OFF by default. A build without it creates neither the directory
nor any file, and leaves the host's JUCE logger untouched.

#### Reporting a problem

A log build also carries a log uploader, compiled in only when
`OVERTEON_FILE_LOG=ON`. The Settings panel grows a **DIAGNOSTICS → REPORT
ISSUE (LOG)** row; the editor offers the same action automatically when the UI
could not start.

A build with the token compiled in is an automation/telemetry build: **every
process run uploads its log automatically**, three seconds after the editor
opens (early enough to cover a crash, and after the environment, Qt/QML
start-up and first frame are in the file). A run that closes before that delay
uploads at editor destruction instead. Uploads happen once per process. The
delay can be changed with `OVERTEON_REPORT_DELAY_MS`, and the automatic path
is switched off by `OVERTEON_REPORT_AUTO=0` (`OVERTEON_REPORT_DISABLE=1`
disables the whole reporter).

* With `OVERTEON_GITHUB_TOKEN` set (or a token compiled in with
  `-DOVERTEON_REPORT_TOKEN=...`) the redacted log is uploaded with the GitHub
  Contents API to `path86/bugreportREP` as
  `Ot/<version>/<yyyyMMdd-HHmmss>_<reason>.log`. `PUT` creates the folder on
  the way, so no repository setup is needed; the resulting file URL is written
  to the log. The token needs **Contents: read/write** on that repository.
* Without a token nothing is sent: the full log is copied to the clipboard and
  the prefilled new-issue page of the report repository is opened, so pasting
  and submitting stays the user's decision.

The home directory and any other user's home in log lines are redacted to `~`,
and the token never appears in the uploaded file or the log. A token compiled
into a distributed binary can be extracted from it — use a fine-grained,
contents-only token on `path86/bugreportREP` and rotate it, or prefer the
environment variable.

`OVERTEON_REPORT_DISABLE=1` turns reporting off, `OVERTEON_REPORT_AUTO=1`
allows the automatic path without a token, `OVERTEON_REPORT_NO_BROWSER=1`
suppresses opening a browser, and `OVERTEON_REPORT_API_BASE` /
`OVERTEON_REPORT_REPO` (`path86/bugreportREP`) / `OVERTEON_REPORT_DIR` (`Ot`) /
`OVERTEON_REPORT_BRANCH` point the uploader at a test server, a fork or
another folder. The whole reporter is absent from an OFF build: no row, no
code, no network.

##### A build with the token compiled in

For an automation-report build the token can be embedded, so that a user never
has to configure anything:

```sh
OVERTEON_REPORT_TOKEN=github_pat_xxx Scripts/log-report-build.sh
```

The script puts the token in the CMake environment only; CMake writes it to
`ov_report_token.h` inside the build tree instead of a compiler command line.
The result is a release build whose REPORT ISSUE button (and the automatic
report on a failed editor start) uploads the log directly. `strings -el` on the
binary will reveal the token: keep such builds on a channel you control, use a
fine-grained token with only `Contents: read/write` on `path86/bugreportREP`,
and rotate it when an artifact leaks. A run-time `OVERTEON_GITHUB_TOKEN`
overrides the compiled-in value, which makes rotating a test build possible
without rebuilding.

### Windows x64 cross-compile

```sh
cmake -S . -B Build/win -G Ninja \
      -DCMAKE_TOOLCHAIN_FILE=$PWD/Config/cmake/toolchain-clangcl-xwin.cmake \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_PREFIX_PATH=$HOME/Qt-msvc/6.9.3/msvc2022_64
ninja -C Build/win vst3
```

`CMAKE_TOOLCHAIN_FILE` must be absolute: CMake resolves it against the *build*
directory, not the source directory. The presets in `Config/CMakePresets.json`
have the same problem and are therefore only useful for the host builds.

Two patches under `Config/cmake/patches/` make the cross-compile work, and
configure applies them to the submodule itself, only when
`CMAKE_CROSSCOMPILING AND WIN32`:

* `juce-vst3-helper-forward-toolchain.patch` — JUCE configures `juce_vst3_helper`
  as a separate CMake project and forwards only the compiler paths, so that
  nested configure sees the host platform and dies probing clang-cl. Upstream
  8.0.13 does not forward the toolchain, the emulator or the build type.
* `juce-mingw-guard.patch` — `juce_TargetPlatform.h` refuses MinGW outright;
  the Qt editor can be built with Qt's MinGW toolchain, so the guard is relaxed.

Because they apply to the submodule, a cross-compiling tree shows
`Source/third_party/JUCE` as modified. A host build does not: it leaves the
submodule pristine, and configure checks for each patch's marker before applying
it, so re-running cmake is harmless.

Products land in one directory per build, named for what it is, where and
when it was made:

```
Build/eHarmful_20261116-191811_unknown_linux_x86_64/
    VST3/eHarmful.vst3
    LV2/eHarmful.lv2
    VST/libeHarmful.so
    Standalone/eHarmful
    overteon-qml-preview
    ovctl
Build/eHarmful_20261116-192422_unknown_windows_x86_64/
    VST3/eHarmful.vst3   VST/eHarmful.dll   LV2/eHarmful.lv2   Standalone/eHarmful.exe
```

`Build/host` and `Build/win` are the ninja build trees — scratch, not products.
The product directory name is `<BuildName>_<Time>_<Host>_<OS>_<Platform>`, where
the time is the time of *configuration* and is cached so that re-running cmake
keeps writing into the same directory; `-DOVERTEON_BUILD_STAMP=...` chooses a
different one. A non-Release build type is part of `<BuildName>`
(`eHarmful-Debug_...`) because single-config generators have no per-configuration
subdirectory. Scripts never hard-code this path: they source
`Scripts/product.sh` and call `product_dir linux|windows`.

`-DOVERTEON_QT_UI=OFF` builds the WebView editor instead (useful for
side-by-side comparison with the original).

## What ends up in the binary

The development builds made here link Qt as a shared library, so the plug-in
contains no Qt code — the modules appear in its `DT_NEEDED` / import table and
are loaded by the host at run time. The released single-file VST3 is a different
proposition: it statically links Qt Core, Gui, Qml, Quick, Network and OpenGL, so
that one is a single file with no runtime beside it. Both are licence-compatible
with AGPL-3.0 + Qt's GPLv3 option, and NOTICE states which is which; see
[README.md](README.md) section 15. What the binary *does* carry for no good
reason is a symbol table: `.symtab` and its 868 KB string table exist for a
debugger and are dead weight in a plug-in that ships. Release builds now link
with `-s`:

| artefact | before | after |
|---|---|---|
| VST3 `eHarmful.so` | 8 463 048 | 7 261 576 |
| LV2 `libeHarmful.so` | 8 442 640 | 7 069 128 |
| Standalone `eHarmful` | 9 010 976 | 7 725 696 |

`.dynsym` is untouched, so `lv2_descriptor`, `GetPluginFactory` and
`VSTPluginMain` are all still exported and the plug-in still loads — verified by
running the stripped LV2 in `jalv.gtk3` and by `dlopen`ing all three formats.
`-DOVERTEON_STRIP_SYMBOLS=OFF` keeps the symbols; Debug and RelWithDebInfo builds
keep them regardless, because those exist to be debugged.

Windows needs nothing here: a PE file has no symbol table, the symbols go in a
separate `.pdb`, and packaging already leaves that out.

## The Qt that ships beside it

A Windows plug-in cannot use the host's Qt, so it needs its own — and copying the
whole Qt install is how a 12 MB plug-in becomes 274 MB of 110 DLLs, most of them
never opened. The import graph reaches nine modules and one platform plug-in:

```sh
python3 Scripts/qt-closure.py eHarmful.dll --qt $QT --report
#  9 module DLL(s), 1 plug-in(s), 35.2 MB of 174 available
```

`Scripts/qt-closure.py` walks the PE import tables with `llvm-objdump`, which
reads a Windows binary on this Linux host — that is why it exists rather than
`windeployqt`. The Windows packaging in `./generate` uses
it, taking the Windows archive from 78 MB to 26 MB.

## Package

```sh
ninja -C Build/host package        # -> Build/packages/eHarmful_<stamp>.zip
ninja -C Build/win  package        # the Windows archive, cross-built on Linux
```

`./generate` stages the plug-in formats, the factory presets, the
changelogs and a generated `README.txt` into one folder named for the version
and the platform, and zips it. The archive keeps the product directory's name,
so it always says which build it came from, and a `.sha256` sits beside it. The
archive is verified after writing (`unzip -t` plus a check that the bundles are
present), because a truncated archive is the classic packaging bug.

Developer tools (`overteon-qml-preview`, `ovctl`, the headless tests,
`libeHarmful_SharedCode.a`) and Windows import libraries are not included —
they are not something a user installs.

```sh
./Scripts/make-package.sh --os windows --with-qt   # carry the Qt6 runtime too
./Scripts/make-package.sh --product DIR --out DIR --force
```

A Windows archive is not runnable on its own, because the editor resolves
`Qt6Core.dll` and friends at load time; `--with-qt` copies the Qt runtime into
`qt/` inside the archive and says so in its README. It is off by default so the
download stays 12 MB instead of 78 MB.

`-DOVERTEON_AUTO_PACKAGE=ON` adds packaging to `ALL`, so a plain `ninja` also
produces the archive. It costs a `find` when nothing changed, since the script
exits immediately if the archive is newer than every product.

`Scripts/package.sh` is a different job: it installs the LV2 bundle into
`~/.lv2` on this machine and verifies the copy.

## Try the UI without a host

```sh
. Scripts/product.sh
P=$(product_dir linux)
"$P/overteon-qml-preview" --size 1040x772                # interactive
"$P/overteon-qml-preview" --size 1040x772 --freeze --shot x.png
```


### Host embedding and shader lessons (from REQuIRE's notice.md)

The REQuIRE project's Qt-in-DAW notes were reviewed against this UI; the parts
that applied here are:

* **Editor teardown order.** Stop the QML scene and hide the native child, drain
  the posted events while the QML items still exist, and only then destroy the
  window component and the engine. Deleting a visible `QQuickView` (or draining
  after the items are gone) is what turns "close the editor" into a crash
  inside the Qt libraries.
* **`QWindow::fromWinId` wrappers belong to this component, the host window
  does not.** `OvQtComponent` detaches with `setParent(nullptr)` before
  releasing anything, and hides the window before deleting it.
* **A QSB without GLSL leaves the OpenGL RHI path with no shader code.** The
  Slang packer now emits GLSL 150/330/410/450 in addition to SPIR-V, HLSL and
  MSL. GLSL 100 es/120 are omitted because the shaders use `textureSize()`,
  which those versions do not have.
* **Matching varying names.** Slang names the vertex output and the fragment
  input after their entry-point parameters
  (`entryPointParam_vertexMain.texCoord` vs `input.texCoord`). Renaming the
  fragment parameter to match removes Qt's "does not match fragment input"
  warning and the undefined sampling it can cause on older GLSL versions.
* **`ShaderEffectSource` capture is not reliable on every OpenGL backend.**
  The software rasteriser and VirtualGL/Xephyr can return a black capture, and
  a black capture is an opaque black quad, not a missing effect. When the
  scene graph reports OpenGL the editor now logs a warning and disables the GPU
  glass/fog, falling back to the CPU seam frost. Vulkan/Metal/D3D remain the
  verified GPU paths.
