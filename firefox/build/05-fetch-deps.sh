#!/usr/bin/ksh
# Download X11, GTK and their dependencies
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
export PATH=/opt/freeware/bin:/usr/bin
cd $WORK/dl/deps
X=https://www.x.org/releases/individual G=https://download.gnome.org/sources
get() { curl -fsSL --retry 2 -m 100 -o "$(basename $1)" "$1" || echo "FAIL $1"; }
for f in proto/xorgproto-2026.1 proto/xcb-proto-1.17.0 lib/xtrans-1.6.0 lib/libXau-1.0.12 lib/libxcb-1.17.0 lib/libX11-1.8.14 lib/libXext-1.3.7 lib/libXfixes-6.0.2 lib/libXrender-0.9.13 lib/libXrandr-1.5.5 lib/libXcomposite-0.4.7 lib/libXdamage-1.1.7 lib/libXcursor-1.2.3 lib/libXi-1.8.4 lib/libXinerama-1.1.6 lib/libXtst-1.2.6 lib/libICE-1.1.2 lib/libSM-1.2.6; do get $X/$f.tar.xz & done
get $X/lib/libXdmcp-1.1.5.tar.xz &
get $X/xcb/libpthread-stubs-0.5.tar.xz &
get https://cairographics.org/releases/cairo-1.18.4.tar.xz &
get https://cairographics.org/releases/cairo-1.18.4.tar.xz.sha256sum &
get https://www.cairographics.org/releases/pixman-0.46.4.tar.xz &
for f in pango/1.50/pango-1.50.14 atk/2.38/atk-2.38.0 at-spi2-core/2.38/at-spi2-core-2.38.0 at-spi2-atk/2.38/at-spi2-atk-2.38.0 gtk+/3.24/gtk+-3.24.43; do get $G/$f.tar.xz & get $G/$f.sha256sum & done
get https://github.com/anholt/libepoxy/archive/refs/tags/1.5.10.tar.gz &
wait
mv 1.5.10.tar.gz libepoxy-1.5.10.tar.gz
echo "== all"; sha256sum *.tar.*
echo "== checksums"; { cat *.sha256sum; echo "a098c33924754ad43f981b740f6d576c70f9ed1006e12221b1845431ebce1239  pixman-0.46.4.tar.xz"; } | grep "tar.xz$" | sha256sum -c - 2>&1 || exit 1
[ $(ls *.tar.?z | wc -l) -eq 28 ] || { echo "a file is missing"; exit 1; }
