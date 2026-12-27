#!/usr/bin/ksh
# Configure and build Mesa 25.0.7 with EGL and llvmpipe
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
cd $WORK/dl || exit 1
f=mesa-25.0.7.tar.xz
s="592272df3cf01e85e7db300c449df5061092574d099da275d19e97ef0510f8a6  $f"
echo "$s" | sha256sum -c - > /dev/null 2>&1 || {
  curl -fL --retry 3 -o $f https://archive.mesa3d.org/$f && echo "$s" | sha256sum -c - || exit 1; }
if [ ! -f $WORK/mesa25/src/.patched ]; then
  rm -rf $WORK/mesa25/src && mkdir -p $WORK/mesa25/src && cd $WORK/mesa25/src || exit 1
  xz -dc $WORK/dl/$f | tar xf - --strip-components=1 || exit 1
  for p in "$REPO"/../mesa/patches/*.patch; do patch -p1 < "$p" || exit 1; done
  touch .patched
fi
export PYTHONPATH=$WORK/mesa/py P=$DEPS V=$LIBCXX
export CC="$LLVM/bin/clang -m64" CXX="$LLVM/bin/clang++ -m64" CFLAGS="-O2 -pthread -D_ALL_SOURCE -D_LINUX_SOURCE_COMPAT" CXXFLAGS="-O2 -pthread -D_ALL_SOURCE -D_LINUX_SOURCE_COMPAT -D__LIBC_NO_CPP_MATH_OVERLOADS__ -nostdinc++ -isystem $V/include/c++/v1" CPPFLAGS="-I$P/include -I/opt/freeware/include" AR=$LLVM/bin/llvm-ar
export LDFLAGS="-L$V/lib -L$P/lib -L/opt/freeware/lib64 -L/opt/freeware/lib -Wl,-bbigtoc -Wl,-blibpath:$V/lib:$P/lib:/opt/freeware/lib/pthread/ppc64:/opt/freeware/lib64:/opt/freeware/lib:/usr/lib:/lib -lc++ -lc++abi -lunwind"
export PKG_CONFIG_PATH=$P/lib/pkgconfig:$P/share/pkgconfig:/opt/freeware/lib64/pkgconfig:/opt/freeware/lib/pkgconfig PKG_CONFIG=/opt/freeware/bin/pkg-config PATH=$LLVM/bin:$P/bin:$PATH
cd $WORK/mesa25/src; [ -f ../be2/build.ninja ] || meson setup ../be2 --prefix=$WORK/mesa25/inst --libdir=lib --buildtype=release --wrap-mode=nofallback -Dgallium-drivers=softpipe,llvmpipe -Dvulkan-drivers= -Dllvm=enabled -Dshared-llvm=disabled -Ddraw-use-llvm=true -Dcpp_rtti=false -Dosmesa=false -Degl=enabled -Dplatforms= -Dglx=disabled -Dgbm=disabled -Dgles1=disabled -Dgles2=enabled -Dopengl=true -Dshared-glapi=enabled -Dgallium-vdpau=disabled -Dgallium-va=disabled -Dgallium-xa=disabled -Dzstd=disabled -Dlibunwind=disabled -Dlmsensors=disabled -Dvalgrind=disabled -Dshader-cache=disabled -Dxmlconfig=disabled -Dbuild-tests=false
[ -f ../be2/build.ninja ] || exit 1
# The last link steps may fail, because the AIX linker can't read thin archives.
# 10-link-mesa.sh links the objects itself.
ninja -C ../be2 -k 0 -j$JOBS || echo "some targets failed"
