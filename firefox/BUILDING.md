# Building on AIX 7.3

`build/all.sh` runs all steps and stops at the first one that fails:

    WORK=/path/with/space JOBS=16 nohup ksh build/all.sh "Product Name" "Vendor Name" > all.log 2>&1 &

Run it in the folder `firefox` of a full copy of this repository, because it also needs the
folder `mesa`. Do sections 1 and 2 first; they need root. The rest of this document explains what
the scripts do. Everything is written below `$WORK`, with logs in `$WORK/logs`.

On 2026-12-27 these scripts were run from start to finish on AIX 7300-04-02, without a
change. It took 47 minutes with 48 jobs: about 13 minutes for the tools and libraries, 31
for the browser (8 of them for getting the source and applying the patches) and 3 for the
package. The unpacked package loaded nothing from `$WORK` or `/opt/freeware`. The
[packages of section 2](#2-tools) were already installed.

Later that day the Mesa patches got a folder of their own and three more patches. After that
only the steps 09, 10 and 12 were run again.

## 1. Machine

| | Used for the port |
|---|---|
| OS | AIX 7300-04-02 |
| CPU | POWER11, 2 to 10 cores |
| Memory | 32 GB at first, 64 GB later |
| Disk | 63 GB file system for sources and builds, 11.5 GB `/opt` |

Choose `JOBS` by memory first. These are measured values from full builds:

| Jobs | Cores | Memory in use at the peak | Time for Firefox |
|---|---|---|---|
| 60 | 10 | 41 GB | 22 minutes, without the JIT |
| 48 | 48 virtual CPUs | about 31 GB | 21 minutes |
| 100 | 48 virtual CPUs | 62.5 GB (sum of the build processes) | 20 minutes |

You don't need a machine of this size. As a guess from these numbers, not a
measurement: allow 1 GB for each job and have at least 16 GB, because linking libxul
alone needed about 13 GB. With 32 GB, `JOBS=16` should be safe.

More jobs hardly help beyond a point. With 48 jobs the C and C++ part took about 10
minutes, with 100 about 6, but the total was almost the same: some large Rust crates
have to wait for each other, and each is compiled by one process.

A fresh AIX system has little free space and low limits. As root:

- Make a file system of 30 GB or more for `$WORK`. The finished build used 21 GB.
- `/opt/freeware`, where the Toolbox packages go, needs about 5 GB
  (3.9 GB were in use after the build). `/var` needs
  1 GB for the downloads of `dnf`.
- Have at least 8 GB of paging space.
- Raise the limits, and make a user for the build:

      chdev -l sys0 -a maxuproc=4096
      mkuser nofiles=65536 nofiles_hard=65536 stack=1048576 rss=-1 data=-1 \
        fsize=-1 core=-1 builder

Log in as that user and check with `ulimit -a`.

If downloads stall, look at the MTU. With 9000 on a path that doesn't support it,
large packets were lost without an error.

## 2. Tools

| Tool | Version used | Notes |
|---|---|---|
| [AIX Toolbox](https://www.ibm.com/support/pages/aix-toolbox-open-source-software-downloads-alpha) packages | see below | installed with `dnf` |
| Clang/LLVM | 22.1.8 | IBM's AIX build, `clang+llvm-22.1.8-powerpc64-ibm-aix-7.2.tar.xz` from `github.com/IBM/llvm-project`. 7.2 GB unpacked |
| Rust | 1.98 | from the AIX Toolbox: `rust1.98`, `cargo1.98`, `rust1.98-std-static`, `rustfmt1.98` |
| cbindgen | 0.29.4 | `cargo install cbindgen --version 0.29.4`. With `--locked` it fails, because the pinned `rustix` 1.0.8 doesn't compile on AIX |
| Node.js | 24.24.0 | the official AIX build from nodejs.org |

Toolbox packages that were installed and look relevant. We haven't checked which
of them are really needed:

- autoconf, automake, bash, bison, cmake 4.5.1, coreutils, curl, findutils, flex,
  gawk, gcc13 and gcc13-c++ 13.3.0, git 2.51.2, gperf, grep, gzip, libtool, m4,
  make 4.4.1, meson 1.12.1, ninja-build 1.13.2, patch 2.8, perl, pkg-config,
  python3.12 and python3.12-devel, sed, tar, unzip, xz, zip
- development packages for bzip2, dbus, expat, fontconfig, freetype2, fribidi,
  gdk-pixbuf, gettext, glib2, harfbuzz, libffi, libpng, libxml2, pcre2, pixman,
  xz, zlib
- dejavu fonts, shared-mime-info

If GCC's `cc1` doesn't start, update `libzstd`.

Install them as root:

    dnf -y install $(cat build/packages.txt)

The packages without a version in their name (`gcc`, `gcc-c++`, `rust`, `cargo`,
`rustfmt`) put the commands in `/opt/freeware/bin`. They follow the newest version in
the Toolbox. If that is no longer GCC 13 or Rust 1.98, you are using compilers that
we haven't tested.

`build/01-install-tools.sh` downloads LLVM and Node.js, checks them against known
checksums and builds cbindgen. `build/02-prepare.sh` installs a wrapper for GCC that
puts the right library path last, prepares libclang for the Firefox build, and gets
the Python modules that Mesa needs.

## 3. libc++

IBM's LLVM package has no libc++ headers, and the libc++ that comes with AIX is
older. Build libc++, libc++abi and libunwind 22.1.8 from the LLVM source and
install them in a directory of their own. Don't replace the ones in `/usr/lib`.

Pass `-DCMAKE_AIX_SHARED_LIBRARY_ARCHIVE=ON` to CMake. Without it, programs load
the system's libc++ at run time.

This is how to compile a program against the result, where `$LIBCXX` is the
install directory:

    clang++ -m64 -std=c++20 -O2 -D__LIBC_NO_CPP_MATH_OVERLOADS__ \
      -nostdinc++ -isystem $LIBCXX/include/c++/v1 test.cpp -o test \
      -L$LIBCXX/lib -Wl,-blibpath:$LIBCXX/lib:/usr/lib:/lib \
      -lc++ -lc++abi -lunwind -lpthread

Check that a small C++20 program that uses `<format>`, exceptions and threads
runs before you go on.

`build/03-fetch-libcxx.sh` and `build/04-build-libcxx.sh` do all this.

## 4. X11, GTK and their dependencies

The AIX Toolbox had no GTK 3, and no libXrandr, libXcomposite or libepoxy either.
All of these were built as 64-bit libraries with GCC and installed in one prefix.
In this order:

1. xorgproto 2026.1, xcb-proto 1.17.0, xtrans 1.6.0, libXau 1.0.12, libXdmcp
   1.1.5, libpthread-stubs 0.5, libxcb 1.17.0, libX11 1.8.14, libXext 1.3.7,
   libXfixes 6.0.2, libXrender 0.9.13, libXrandr 1.5.5, libXcomposite 0.4.7,
   libXdamage 1.1.7, libXcursor 1.2.3, libXi 1.8.4, libXinerama 1.1.6, libXtst
   1.2.6, libICE 1.1.2, libSM 1.2.6
2. pixman 0.46.4, cairo 1.18.4, pango 1.50.14
3. libepoxy 1.5.10, with a patch
4. ATK 2.38.0, at-spi2-core 2.38.0, at-spi2-atk 2.38.0
5. GTK 3.24.43, with a patch

The scripts are `build/05-fetch-deps.sh`, `build/06-build-x11.sh` and
`build/07-build-gtk.sh`. The download script checks the files from cairo and GNOME
against published checksums. It only prints the checksums of the others.

Problems you may run into:

- pixman 0.42.2 from the AIX Toolbox returns the wrong byte order when cairo makes
  pictures smaller. That is why a newer one is built first.
- libxcb: set `PYTHONUTF8=1`.
- pango finds the 32-bit `glibconfig.h`: put `/opt/freeware/lib64/pkgconfig`
  first in `PKG_CONFIG_PATH`.
- `<sys/timer.h>` defines a macro named `func_data`, which breaks GTK's headers.
  The GTK patch undefines it.
- Meson's `link_whole` has no effect with the AIX linker, so the `gdk_x11_*`
  functions aren't exported. The GTK patch links the object files directly.
- Meson adds its own `-blibpath` at the end. Check with `dump -X64 -H` that your
  prefix comes before `/opt/freeware/lib64`, or two versions of cairo are loaded.
- Don't load this libX11 and AIX's own libX11 into the same process.

The patches are `gtk+-3.24.43-aix.patch` and `libepoxy-1.5.10-aix.patch` in
`patches/deps/`; the script applies them.

## 5. Source

`build/11-build-firefox.sh` does sections 5 to 7. By hand:

    git clone --no-checkout --branch esr153 https://github.com/mozilla-firefox/firefox
    cd firefox
    git sparse-checkout set --no-cone '/*' '!/testing/web-platform/tests/' \
      '!/testing/web-platform/meta/' '!/testing/web-platform/mozilla/'
    git checkout 7449844e030b0ccc15f06f4e708043eb1eceb073

The sparse checkout is optional. It leaves out most of the test files; `layout/reftests` has to stay, because the build reads it.

Set a name and an email address for Git, then apply the patches:

    PATCH=/opt/freeware/bin/patch /path/to/this/repository/firefox/tools/apply-patches.sh "$PWD"

## 6. Give the build its own name

Mozilla's license covers the code but not its trademarks, so a modified build that
you give to others can't be called Firefox or carry the Firefox logo. Use a name of
your own from the start:

    tools/make-branding.sh /path/to/firefox "Product Name" "Vendor Name"

This changes the name in the window title, the menus and the About dialog. Then:

- Replace the icons and the wordmarks in `browser/branding/custom`. The copied
  wordmarks spell "Nightly", which is also a Mozilla product name.
- Add these lines to `mozconfig`. The base name also decides the name of the
  program and of the profile directory.

      ac_add_options --with-branding=browser/branding/custom
      ac_add_options --with-app-basename=ProductName
      ac_add_options --with-app-name=productname

- Never use `--enable-official-branding`.
- Don't bundle Mozilla's language packs unchanged. They contain the names too, and
  replace yours: `browser/localization/<lang>/branding/brand.ftl` and
  `browser/chrome/<lang>/locale/branding/brand.properties`. Change both files, or
  leave the pack out. A changed pack loses Mozilla's signature; whether the
  browser still accepts it hasn't been tested.
- Commit the changes, so that you can tell them from other edits.

- Choose a vendor name without spaces. It becomes part of the profile path, for
  example `~/.config/vendor/productname`.

The script also adds `Firefox/x.y` to the user agent, because web sites look for it.
Without that setting a renamed build sends only its own name.

What still says Firefox or Mozilla after that, in the build we looked at: "Firefox
View", "Firefox Labs" in the settings, "Firefox Alpenglow" and "Mozilla Location
Service Key" in `about:support`, and a line in `about:addons`. `about:rights` is
Mozilla's text as a whole, and the About dialog links to Mozilla's pages. About 30
messages in the English locale files contain the word directly, such as "Firefox
can’t find the file at ...", and so do some default bookmarks. We didn't look at
every menu or picture. Check these before you distribute a build. "Firefox" in file
names, code and comments can stay.

## 7. Configure and build

First compile `malloc0.o` with `build/08-build-malloc0.sh`. On AIX, `malloc(0)`
returns NULL, and Firefox takes that for a lack of memory: pages with an empty HTML
comment stayed blank. This object is linked into every library of the build and
makes such calls return a pointer.

In a shell where the variables of `build/env.sh` are set:

    REPO=/path/to/this/repository/firefox; . $REPO/build/env.sh
    export MOZCONFIG=/path/to/mozconfig
    python3 ./mach --no-interactive configure
    python3 ./mach --no-interactive build
    python3 ./mach --no-interactive package

Start from [mozconfig.example](mozconfig.example).
Things to know:

- Sound is turned off with `--disable-audio-backends`.
- `--disable-necko-wifi` doesn't exist on AIX. Leave it out.
- The JIT is turned on with `--enable-jit`.
- `--enable-hardening` turns on the stack protector. `--enable-stl-hardening` fails in
  `configure`, so `mozconfig.example` sets the define for libc++ itself.
- Don't use LTO for Rust code. The patches turn it off, because rustc 1.98 stops
  with an internal error.
- Don't export `CXXFLAGS` for the host compiler in the shell. It reaches the
  builds inside cargo and breaks them. Set it in `mozconfig`.
- Close every Firefox that runs from the build directory before you build again.

## 8. Mesa, for WebGL

WebGL needs Mesa 25.0.7, built with the llvmpipe driver and EGL against LLVM 22.
Seven patches are needed, see [mesa/](../mesa). One of them makes LLVM produce ELFv1 code in memory, and the
last four are for the byte order of data, compressed textures and shader constants.
Firefox loads Mesa only when a page uses WebGL.

`build/09-build-mesa.sh` downloads and patches Mesa and compiles it, and
`build/10-link-mesa.sh` links it. The second one makes a single
`libEGL.so.1`, because the AIX linker can't read Mesa's thin archives.

## 9. Install and run

The result of `mach package` (a `.tar.xz` of about 94 MB, 495 MB unpacked) doesn't
start by itself: it can't find its own libraries, and it needs others from `$WORK` and
from the Toolbox. `build/12-make-package.sh` makes a copy that has everything:

    FONTS=/path/to/fonts ksh build/12-make-package.sh "Product Name"

You get `$WORK/dist/productname` (709 MB without extra fonts) and a `.tar.gz` of it
(219 MB). The directory can be put
anywhere. Always start `bin/productname` in it. That script sets `LIBPATH`, the font
and GTK settings, and higher limits for data, stack and open files. `LIBPATH` also
reaches programs that the browser opens.

The package has only the DejaVu fonts, so Japanese, Chinese and Korean text appears
as boxes. Set `FONTS` to a directory with more fonts, such as
[Noto Sans CJK](https://github.com/notofonts/noto-cjk), or put them in `~/.fonts`.

If you give the package to others, you also have to follow the licenses of the
libraries in it, some of which are LGPL. `LIBRARIES.txt` in the package lists them.

You need an X server with the RENDER, RANDR and XKB extensions. The virtual
frame buffer that comes with AIX (`X11.vfb`) doesn't have them. The port was
tested with Xvfb from xorg-server 21.1.26 and x11vnc 0.9.17, both built from
source. `build/xvfb-fetch.sh` and `build/xvfb.sh` build Xvfb.

## 10. Page isolation (optional, as root)

This keeps web pages away from your files, see "Security" in the README. Without it, the
browser prints a warning and runs with no isolation. The package has
to be below `/opt`, because the isolated processes see nothing else but system libraries.
With the package in `/opt/productname`, as root:

    /opt/productname/bin/pageboxfs.sh install
    cd /opt/productname/productname
    cp ../share/pagebox/firefox-pagebox firefox-pagebox.new
    chown root:system firefox-pagebox.new
    chmod 4755 firefox-pagebox.new
    mv firefox-pagebox.new firefox-pagebox

The package and all directories above it must belong to root and be writable only by root.
Unpack it as root.

- `pageboxfs.sh install` mounts `/usr/lib`, `/usr/ccs/lib`, the time zones and `/opt`
  read-only below `/var/firefox-pagebox`, now and at every start of AIX. It mounts
  nothing else and copies one small system program there.
- `pageboxfs.sh status` checks the mounts. If the helper is in place and the mounts are
  missing, the browser says so and doesn't start.
- `MOZ_NO_PAGEBOX=1` starts the browser without isolation and without the warning.
- Fonts in `~/.fonts` aren't used in isolated pages.

To undo it, close the browser and run as root:

    rm /opt/productname/productname/firefox-pagebox
    /opt/productname/bin/pageboxfs.sh uninstall

**Never delete `/var/firefox-pagebox` with `rm -r`.** The mounts in it lead to the real
`/usr/lib` and `/opt`.

## 11. Test

- `productname --version`
- Mozilla's `jit_test`. It needs a JavaScript shell, which the build above doesn't make.
  Build one in a second object folder with a `mozconfig` that has `--enable-project=js` in
  place of the options for the browser. Then, in `js/src` of the source:

      ulimit -S -d 8388608
      python3 jit-test/jit_test.py -j 12 -x large-arraybuffers /path/to/obj-js/dist/bin/js
      python3 jit-test/jit_test.py -j 1 /path/to/obj-js/dist/bin/js large-arraybuffers

  Twelve parallel jobs were safe with 64 GB; with 24, memory ran out.
- Open a page over HTTPS and look at it. A finished load isn't enough: an early
  build finished loading pages that stayed blank.
