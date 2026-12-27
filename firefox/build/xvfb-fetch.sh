#!/usr/bin/ksh
# Download the sources for xvfb.sh and check them.
# Written for this repository from the list of the tested build; not run yet.
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
cd $WORK/dl/xvfb || exit 1
X=https://www.x.org/archive/individual
for f in xserver/xorg-server-21.1.26 lib/libxkbfile-1.2.0 lib/libXfont2-2.0.10 lib/libfontenc-1.1.10 app/xkbcomp-1.5.0 font/font-util-1.4.2 data/xkeyboard-config/xkeyboard-config-2.48; do
  curl -fsSLO $X/$f.tar.xz || { echo "FAIL $f"; exit 1; }
done
curl -fsSLO https://www.cairographics.org/releases/pixman-0.46.4.tar.xz || exit 1
sha256sum -c <<SUMS
c8609f9cdafde14de7ec7cb406dac9507add1d536df8d3c3e3d3d9c1cd864066  xorg-server-21.1.26.tar.xz
7f71884e5faf56fb0e823f3848599cf9b5a9afce51c90982baeb64f635233ebf  libxkbfile-1.2.0.tar.xz
cef1f4ad9cd69f439bb1ac484bdc8f9d7f8e70215b92d8ca86b96e31513e5f9c  libXfont2-2.0.10.tar.xz
daa186a49e3cc2b6fc585ca09971351e6f010f618abc6a164eda82e42e4aa4d6  libfontenc-1.1.10.tar.xz
2ac31f26600776db6d9cd79b3fcd272263faebac7eb85fb2f33c7141b8486060  xkbcomp-1.5.0.tar.xz
02e4f8afdcf03cc8372ca9c37aa104b1e36b47722dbc79531be08f0a4c622999  font-util-1.4.2.tar.xz
b77041324f0109f77161ee43743fe04baa485866af8460d31e476ad3f7648fd5  xkeyboard-config-2.48.tar.xz
a098c33924754ad43f981b740f6d576c70f9ed1006e12221b1845431ebce1239  pixman-0.46.4.tar.xz
SUMS
