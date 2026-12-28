# Building Chromium 146.0.7680.177 on AIX 7.3

On 2026-12-28 these notes were followed from start to finish on AIX 7300-04-02, with all
patches, and what was missing was added. It took about 2 hours and 45 minutes with 40 jobs. The
source files came from copies with the same checksums and commits. The browser started, showed
pages over HTTPS, drew WebGL with the Mesa library of section 6 and closed normally.

## 1. What you need

- AIX 7.3, 64-bit. The build settings are for POWER8 and later; it was built and tested
  on 7300-04-02 on POWER11.
- Memory: allow 1 to 1.6 GB for each parallel job. AIX ends processes when paging space
  runs out, so stay well below that.
- About 22 GB of disk for the source and the result, without debug information. The compiler needs more.
- Clang 22.1.8: `clang+llvm-22.1.8-powerpc64-ibm-aix-7.2.tar.xz` from
  [IBM's releases](https://github.com/IBM/llvm-project/releases), and libc++ 22.1.8, built
  from the LLVM source into a folder of its own, for example with the scripts 03 and 04 in
  [firefox/build](../firefox/build).
- Node.js 24 from nodejs.org.
- From the AIX Toolbox: Rust 1.98, GCC 13 with `g++` (for GN only), ninja 1.13.2, Python
  3.12, bison 3.8.2, gperf 3.3,
  perl, git and dejavu-sans-fonts.
- For the window, 64-bit archives of libX11, libX11-xcb, libxcb, libXau and libXdmcp in a
  folder with `include` and `lib`. The scripts 05 and 06 in [firefox/build](../firefox/build)
  build them, together with a few more; they are then in `$WORK/deps-inst`.

Limits: data, stack and file size large or unlimited, and 65536 open files.

## 2. Get the source

- [chromium-146.0.7680.177-lite.tar.xz](https://commondatastorage.googleapis.com/chromium-browser-official/chromium-146.0.7680.177-lite.tar.xz),
  1.5 GB, sha256 `e66465f7b26c91dfa06b31aba3c56f6e65edac6b227c6bd2edc04535ef8966cb`. Unpack it:

      xz -dc chromium-146.0.7680.177-lite.tar.xz | tar xf -

- chromium_be:

      git clone https://github.com/zeldin/chromium_be
      git -C chromium_be checkout 32d6a3fa1d8835cd1d7ca7a9d8ab0d8fdfd6343f

- GN:

      git clone https://gn.googlesource.com/gn
      git -C gn checkout 304bbef6c7e9a86630c12986b99c8654eb7fe648
      git -C gn apply /path/to/this/repository/chromium/gn/0001-AIX-use-regular-archives-and-find-the-executable-path.patch

  Build it with `g++`. A warning in the code would stop the build without
  `--allow-warnings`. The program is `gn/out/gn` afterwards.

      cd gn
      python3 build/gen.py --allow-warnings
      OBJECT_MODE=64 ninja -j16 -C out gn
      cd ..

## 3. Apply the patches

    python3 /path/to/this/repository/chromium/tools/apply-patches.py chromium-146.0.7680.177 chromium_be

This follows `ORDER.txt`: 427 patches, 70 of them from chromium_be. It says that two files of
one chromium_be patch are not in the "lite" source; that is expected.

## 4. Build

    export OBJECT_MODE=64 PYTHONUTF8=1 LC_ALL=C NODE=/path/to/node TMPDIR=/path/with/space
    export PATH=/opt/freeware/bin:$PATH
    cd chromium-146.0.7680.177
    mkdir -p out/chrome
    cp /path/to/this/repository/chromium/args-chrome.gn out/chrome/args.gn

Set `clang_base_path`, `aix_libcxx_path`, `aix_x11_path` and `rust_sysroot_absolute` in
`args.gn` to your folders. `NODE` is the program `node`, not its folder.

ninja starts programs slowly on AIX unless its own executable uses 64 KB memory pages. With
the unchanged one only a few jobs ran at a time, and the build was about five times slower.
Make a changed copy:

    cp /opt/freeware/bin/ninja /path/to/bin/ninja
    chmod u+w /path/to/bin/ninja
    ldedit -btextpsize=64K -bdatapsize=64K -bstackpsize=64K /path/to/bin/ninja
    export PATH=/path/to/bin:$PATH

Then:

    /path/to/gn/out/gn gen --threads=6 --root-target=//chrome out/chrome
    ninja -j16 -C out/chrome chrome

`gn gen` takes about 2 minutes and 3 GB of memory. Without `--threads=6` it starts a thread for
each processor; with 48 of them it needed more than 32 GB and 20 minutes. It warns that
`use_seccomp_bpf` has no effect; that is harmless.

With 40 jobs on 48 virtual processors and 256 GB, a complete build of about 51,600
steps took 2 hours and 36 minutes. Links run one at a time (`concurrent_links = 1`).
All processes together used up to 45 GB, 2 to 3 GB of them for ninja itself. Some steps that generate
source files start many processes; use fewer jobs if memory or processes run short.

`dcheck_always_on = false` leaves out Chromium's internal checks. Remove the line for a build
that you want to test; it is slower.

`v8_little_endian_typed_arrays = true` stores the elements of JavaScript's typed arrays as
little-endian, which many web programs expect. Pages can't read data that they stored with
the other setting.

## 5. Run

As an ordinary user without rights, on an X server:

    ulimit -d 8388608
    XPG_SUS_ENV=ON out/chrome/chrome --no-sandbox --no-zygote --disable-gpu \
      --ozone-platform=x11 --user-data-dir=/path/to/profile --password-store=basic

The browser needs TrueType or OpenType fonts; the old fonts of X11 are not enough. If
fontconfig finds none, the browser uses those in `/opt/freeware/share/fonts`, where the AIX
Toolbox puts its fonts. If there are none either, it ends with a message that says so. For
other folders, write a `fonts.conf` and name it in `FONTCONFIG_FILE`. The DejaVu fonts have no
Japanese, Chinese or Korean characters. [Noto Sans CJK](https://github.com/notofonts/noto-cjk)
has them.

`ulimit -d` limits the data of each process, here to 8 GB. AIX hands out more memory than
it has, and when paging space runs out it ends processes, other programs' included.

See "Security" in the [README](README.md) before you do. Without a screen, use Xvfb, a
window manager and a VNC server.

## 6. WebGL, optional

WebGL needs Mesa 25.0.7 with the llvmpipe driver and LLVM 22, built for EGL without a window
system and linked into one file, `libEGL.so.1`, which also has the OpenGL ES functions.
[mesa/](../mesa) has the patches and links to the scripts that build it. The library looks for
libc++ and other libraries in the folders where the scripts built them, so keep those folders.

Put the file into a folder `mesa` beside `chrome`. WebGL is then on without a switch. Mesa
compiles code that comes from web pages, and there is no sandbox around it. Leave the file out
or start the browser with `--disable-3d-apis` if you don't want that.
