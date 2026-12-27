#!/usr/bin/ksh
# Build Xvfb, only needed for tests without a screen
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
# Xvfb for testing Firefox, in $XVFB. Uses libX11 and so on of $DEPS, and changes nothing there.
P=$XVFB; F=$DEPS; S=$WORK/deps-xvfb; mkdir -p $S/stamps $P
export PATH=$P/bin:$F/bin:/opt/freeware/bin:/usr/bin:/usr/sbin OBJECT_MODE=64
export CC="gcc -maix64" CFLAGS="-O2 -pthread" CPPFLAGS="-I$P/include -I$F/include -I/opt/freeware/include"
export LDFLAGS="-maix64 -L$P/lib -L$F/lib -L/opt/freeware/lib64 -L/opt/freeware/lib -Wl,-blibpath:$P/lib:$F/lib:/opt/freeware/lib/pthread/ppc64:/opt/freeware/lib64:/opt/freeware/lib:/usr/lib:/lib -Wl,-bbigtoc"
export PKG_CONFIG_PATH=$P/lib/pkgconfig:$P/share/pkgconfig:$F/lib/pkgconfig:$F/share/pkgconfig:/opt/freeware/lib64/pkgconfig:/opt/freeware/lib/pkgconfig
export PYTHONUTF8=1 PYTHON=/opt/freeware/bin/python3 AR="ar -X64" NM="/usr/bin/nm -X64 -B" RANLIB="ranlib -X64" MAKE=gmake CONFIG_SHELL=/opt/freeware/bin/bash
b() { n=$1; shift; export AR="ar -X64" RANLIB="ranlib -X64"
  [ -f $S/stamps/$n ] && return 0
  echo "== $n $(date +%T)"; cd $S; rm -rf $S/$n; tar xf $WORK/dl/xvfb/$n.tar.xz || exit 1; cd $n || exit 1
  for p in $REPO/patches/deps/$n-*.patch; do [ -f $p ] && { patch -p1 < $p || exit 1; }; done
  { bash ./configure --prefix=$P --libdir=$P/lib "$@" && gmake -j$JOBS && gmake install; } > $WORK/logs/xvfb-$n.log 2>&1 || { echo "FAIL $n"; grep -nE "error|undeclared|No such file|ERROR" $WORK/logs/xvfb-$n.log | head -20; tail -8 $WORK/logs/xvfb-$n.log; exit 1; }
  touch $S/stamps/$n; }
b font-util-1.4.2
m() { n=$1; shift
  [ -f $S/stamps/$n ] && return 0
  echo "== $n $(date +%T)"; cd $S; rm -rf $S/$n; tar xf $WORK/dl/xvfb/$n.tar.xz || exit 1; cd $n || exit 1
  { export AR=ar RANLIB=ranlib; meson setup _b --prefix=$P --libdir=lib --buildtype=plain --wrap-mode=nodownload "$@" && ninja -C _b -j$JOBS && meson install -C _b; } > $WORK/logs/xvfb-$n.log 2>&1 || { echo "FAIL $n"; grep -nE "error|undeclared|No such file|ERROR" $WORK/logs/xvfb-$n.log | head -20; tail -8 $WORK/logs/xvfb-$n.log; exit 1; }
  touch $S/stamps/$n; }
m pixman-0.46.4 -Ddefault_library=static -Dgtk=disabled -Dlibpng=disabled -Dopenmp=disabled -Dvmx=disabled -Dtests=disabled -Ddemos=disabled
b libfontenc-1.1.10 --disable-shared --enable-static
b libXfont2-2.0.10 --disable-shared --enable-static --disable-devel-docs
m libxkbfile-1.2.0 -Ddefault_library=static
b xkbcomp-1.5.0
m xkeyboard-config-2.48
b xorg-server-21.1.26 --disable-shared --enable-xvfb --disable-xorg --disable-xnest --disable-xephyr --disable-xwin --disable-xquartz --disable-glx --disable-dri --disable-dri2 --disable-dri3 --disable-glamor --disable-config-udev --disable-config-hal --disable-systemd-logind --disable-libunwind --disable-secure-rpc --disable-listen-tcp --disable-unit-tests --disable-docs --disable-devel-docs --without-dtrace --with-sha1=libcrypto --with-xkb-path=$P/share/X11/xkb --with-xkb-bin-directory=$P/bin --with-xkb-output=/tmp --disable-xf86vidmode --disable-xf86bigfont
echo "ALL OK $(date)"
