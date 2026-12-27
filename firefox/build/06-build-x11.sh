#!/usr/bin/ksh
# Build the X11 libraries
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
export PATH=$DEPS/bin:/opt/freeware/bin:/usr/bin:/usr/sbin OBJECT_MODE=64
P=$DEPS; S=$WORK/deps
export CC="gcc -maix64" CFLAGS="-O2 -pthread" CPPFLAGS="-I$P/include -I/opt/freeware/include"
export LDFLAGS="-maix64 -L$P/lib -L/opt/freeware/lib -Wl,-blibpath:$P/lib:/opt/freeware/lib/pthread/ppc64:/opt/freeware/lib:/usr/lib:/lib -Wl,-bbigtoc"
export PKG_CONFIG_PATH=$P/lib/pkgconfig:$P/share/pkgconfig:/opt/freeware/lib/pkgconfig:/opt/freeware/share/pkgconfig
export PYTHONUTF8=1 PYTHON=/opt/freeware/bin/python3 AR="ar -X64" NM="/usr/bin/nm -X64 -B" RANLIB="ranlib -X64" MAKE=gmake CONFIG_SHELL=/opt/freeware/bin/bash
b() { n=$1; shift
  [ -f $S/stamps/$n ] && return 0
  echo "== $n $(date +%T)"; cd $S; rm -rf $S/$n
  tar xf $WORK/dl/deps/$n.tar.xz || exit 1; cd $n || exit 1
  { bash ./configure --prefix=$P --libdir=$P/lib --enable-shared --disable-static "$@" && gmake -j$JOBS && gmake install; } > $WORK/logs/dep-$n.log 2>&1 || { echo "FAIL $n"; tail -15 $WORK/logs/dep-$n.log; exit 1; }
  touch $S/stamps/$n; }
b xorgproto-2026.1
b xcb-proto-1.17.0
b xtrans-1.6.0
b libXau-1.0.12
b libXdmcp-1.1.5
b libpthread-stubs-0.5
b libxcb-1.17.0 --disable-devel-docs
b libX11-1.8.14 --disable-specs
for l in libXext-1.3.7 libXfixes-6.0.2 libXrender-0.9.13 libXrandr-1.5.5 libXcomposite-0.4.7 libXdamage-1.1.7 libXcursor-1.2.3 libXi-1.8.4 libXinerama-1.1.6 libXtst-1.2.6 libICE-1.1.2 libSM-1.2.6; do b $l; done
echo "ALL OK $(date)"
