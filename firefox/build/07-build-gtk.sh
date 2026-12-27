#!/usr/bin/ksh
# Build pixman, cairo, pango, libepoxy, ATK and GTK
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
export PATH=$DEPS/bin:/opt/freeware/bin:/usr/bin:/usr/sbin OBJECT_MODE=64 PYTHONUTF8=1
P=$DEPS; S=$WORK/deps
export CC="$WORK/bin/gcc-ffdeps" CXX="g++ -maix64" CFLAGS="-O2 -pthread" CXXFLAGS="-O2 -pthread" CPPFLAGS="-I$P/include -I/opt/freeware/include"
export LDFLAGS="-L$P/lib -L/opt/freeware/lib64 -L/opt/freeware/lib -Wl,-blibpath:$P/lib:/opt/freeware/lib/pthread/ppc64:/opt/freeware/lib64:/opt/freeware/lib:/usr/lib:/lib -Wl,-bbigtoc"
export PKG_CONFIG_PATH=$P/lib/pkgconfig:$P/share/pkgconfig:/opt/freeware/lib64/pkgconfig:/opt/freeware/lib/pkgconfig:/opt/freeware/share/pkgconfig
export PKG_CONFIG=/opt/freeware/bin/pkg-config
m() { n=$1; shift
  [ -f $S/stamps/$n ] && return 0
  echo "== $n $(date +%T)"; cd $S; rm -rf $n
  tar xf $WORK/dl/deps/$n.tar.?z || exit 1; cd $n || exit 1
  for p in $REPO/patches/deps/$n-*.patch; do [ -f "$p" ] && { patch -p1 < $p > $WORK/logs/dep-$n.patch.log 2>&1 || { echo "FAIL patch $p"; exit 1; }; }; done
  { meson setup _b --prefix=$P --libdir=lib --buildtype=release -Ddefault_library=shared --wrap-mode=nofallback "$@" && ninja -C _b -j$JOBS && meson install -C _b; } > $WORK/logs/dep-$n.log 2>&1 || { echo "FAIL $n"; grep -nE "error|ERROR|undefined" $WORK/logs/dep-$n.log | head -12; tail -8 $WORK/logs/dep-$n.log; exit 1; }
  touch $S/stamps/$n; }
# The pixman 0.42.2 of the AIX Toolbox gives a wrong byte order when cairo makes pictures smaller.
m pixman-0.46.4 -Dgtk=disabled -Dlibpng=disabled -Dopenmp=disabled -Dvmx=enabled -Dtests=disabled -Ddemos=disabled
m cairo-1.18.4 -Dtests=disabled -Dgtk_doc=false -Dspectre=disabled -Dsymbol-lookup=disabled
m pango-1.50.14 -Dintrospection=disabled -Dgtk_doc=false -Dinstall-tests=false -Dcairo=enabled -Dfreetype=enabled -Dfontconfig=enabled
m libepoxy-1.5.10 -Dtests=false -Degl=no -Dglx=yes -Dx11=true
m atk-2.38.0 -Dintrospection=false -Ddocs=false
m at-spi2-core-2.38.0 -Dintrospection=no -Ddocs=false -Dx11=yes
m at-spi2-atk-2.38.0 -Dtests=false
m gtk+-3.24.43 -Dx11_backend=true -Dwayland_backend=false -Dprint_backends=file -Dcolord=no -Dintrospection=false -Dgtk_doc=false -Dman=false -Ddemos=false -Dexamples=false -Dtests=false -Dinstalled_tests=false
echo "ALL OK $(date)"
