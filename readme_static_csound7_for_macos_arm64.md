# csound7~ (Static macOS arm64 Build)

A self-contained Pure Data (`csound7~`) external for Apple Silicon (macOS `arm64`) with the **Csound 7.1.0** engine statically linked into `csound7~.pd_darwin`, eliminating the runtime dependency on `/Library/Frameworks/CsoundLib64.framework`.

---

## What We Built & Why

- **Target:** `csound7~.pd_darwin` (~7.85 MB loaded segments, ~5.56 MB `__text` code)
- **Core engine:** Statically linked from `libCsoundLib64.a` (Csound 7.1.0, double samples) using `-Wl,-force_load` so the core engine, API, parser, compiler, scheduler, and built-in opcodes are baked directly into the external.
- **What is NOT inside the binary:**
  - External plugin opcode libraries (if your Csound build produced any separate opcode `.dylib`s).
  - Remaining dynamically linked libraries:
    - Homebrew: `libsndfile`, `libsamplerate`, and `libintl` (`gettext`).
    - Apple system frameworks: `CoreFoundation`, `CoreAudio`, `AudioUnit`, `CoreMIDI`, `Accelerate`, `libSystem`.
- **Important:** You do **not** need `libCsoundLib64.a` inside your Pd externals folder. Static archives are only used at link time.

---

## Problems We Solved

1. **Framework detection bypass:**
   Updated `CMakeLists.txt`, `csound7_tilde/CMakeLists.txt`, and `csound7_tilde/cmake/Modules/FindCsound.cmake` to support `BUILD_STATIC_CSOUND=ON` and link `libCsoundLib64.a` directly with `-Wl,-force_load`.
2. **Hardcoded `#include <CsoundLib64/csound.h>`:**
   `csoundapi_tilde.c` expects a `CsoundLib64/` folder in the include path on macOS. Solved without editing the C source by creating a symlink in the build directory:
   `build-static/include/CsoundLib64 -> .../CsoundLib64.framework/Versions/7.0/Headers`
3. **Missing `_libintl_dgettext` symbol at runtime (`dlopen`):**
   `csound7~.pd_darwin` compiled and linked, but failed to load in Pd with:
   `symbol not found in flat namespace '_libintl_dgettext'`
   Solved by passing Homebrew's `gettext` library via `-DCSOUND_STATIC_EXTRA_LIBS="/opt/homebrew/opt/gettext/lib/libintl.dylib"`.
4. **Crash as soon as DSP was turned on:**
   Csound 7 requires `csoundStart()` after `csoundCompile()` to allocate the `spin`/`spout` audio buffers; without it `csoundGetSpin()` returned `NULL` and the first DSP tick segfaulted. Added `csoundStart()` in `csoundapi_new()`, `csoundapi_reset()`, and `csoundapi_open()`, plus `csoundInitialize(CSOUNDINIT_NO_SIGNAL_HANDLER | CSOUNDINIT_NO_ATEXIT)` so Csound does not hijack Pd's signal handlers.
5. **Memory corruption in the `compile` message and invalid frees:**
   Fixed `csoundapi_compile()` reading the orchestra file into the `t_symbol *` argument instead of the allocated `orctex` buffer (and NUL-terminating it), made `free_cmdl()` free only `strdup`'d command-line strings (not `"-d"`), fixed a 1-byte underflow in `message_callback()`, and used `atom_string()` so numeric arguments and long paths are handled correctly.

---

## How to Rebuild

### Prerequisites
- macOS on Apple Silicon (`arm64`)
- Xcode Command Line Tools & CMake
- Pure Data (`Pd-0.57-1.app` headers)
- Static Csound 7 archive (`libCsoundLib64.a`) and headers
- Homebrew packages: `libsndfile`, `libsamplerate`, `gettext`

### 1. Create the header symlink
```bash
cd /Users/alexandreporres/Desktop/git/csound_pd
mkdir -p build-static/include
ln -sfn /Users/alexandreporres/Desktop/git/csound/build/CsoundLib64.framework/Versions/7.0/Headers build-static/include/CsoundLib64
```

### 2. Configure & Build
```bash
cmake -S . -B build-static \
  -DBUILD_FOR_CSOUND7=ON \
  -DBUILD_STATIC_CSOUND=ON \
  -DPD_HEADER_PATH="/Applications/Pd-0.57-1.app/Contents/Resources/src" \
  -DCSOUND_INCLUDE_DIR="/Users/alexandreporres/Desktop/git/csound_pd/build-static/include" \
  -DCSOUND_STATIC_LIB="/Users/alexandreporres/Desktop/git/csound-static/lib/libCsoundLib64.a" \
  -DCSOUND_STATIC_EXTRA_LIBS="/opt/homebrew/opt/gettext/lib/libintl.dylib"

cmake --build build-static --parallel
```

### 3. Install to Pd Externals
```bash
cp /Users/alexandreporres/Desktop/git/csound_pd/build-static/csound7_tilde/csound7~.pd_darwin \
   /Users/alexandreporres/Documents/Pd/externals/csound/
```

---

## Verification

### Check linked libraries
```bash
otool -L /Users/alexandreporres/Documents/Pd/externals/csound/csound7~.pd_darwin
```
Confirm `CsoundLib64.framework` is **not** listed, and `libsndfile`, `libsamplerate`, `libintl`, and standard Apple frameworks are present.

### Test in Pure Data
Open `csound7~-help.pd` and confirm the Pd console reports:
```text
csound7~ 1.09
 A PD csound class using the Csound 7.01.0 API
--Csound version 7.1.0 (double samples) ...
Compiling Csound code...
	 ...done
csound7~ run: 1
```

---

## Notes on Portability
This build works out of the box on Macs with Homebrew installed at `/opt/homebrew`. To distribute `csound7~.pd_darwin` to Macs without Homebrew, bundle `libsndfile`, `libsamplerate`, and `libintl` alongside the external and rewrite their paths with `install_name_tool -change` using `@loader_path`.