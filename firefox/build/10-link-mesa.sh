#!/usr/bin/ksh
# Link Mesa into one shared library, libEGL.so.1
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
# One shared library with EGL, GLES2/3 entry points, glapi and llvmpipe: $WORK/mesa25/egl/libEGL.so.1 (libGLESv2.so.2 is a link to it).
L=$LLVM V=$LIBCXX; cd $WORK/mesa25/be2; mkdir -p ../egl; rm -f ../egl/libEGL.so.1
O=$(find src -name "*.o" | grep "\.a\.p/\|libEGL.so.1.0.0.p\|libGLESv2.so.2.0.0.p\|libgallium-25.0.7.so.p" | grep -v "isaspec\|_standalone\|libglsl_util\|gallium/targets/dri/.*megadriver_stub\|libpipe_loader_dynamic\|libgalliumvl.a.p\|libgalliumvlwinsys\|libswdri_x")
$LLVM/bin/llvm-nm -X64 --extern-only --defined-only $O 2>/dev/null | awk "\$2 ~ /[DdBb]/ && \$3 ~ /^(egl[A-Z]|gl[A-Z])/ {print \$3}" | sort -u > ../egl/exports
echo "exports: $(wc -l < ../egl/exports)"
$L/bin/clang++ -m64 -pthread -shared -o ../egl/libEGL.so.1 $O $($LLVM/bin/llvm-config --link-static --libs bitwriter engine mcdisassembler mcjit core executionengine scalaropts transformutils instcombine coroutines native lto) -L$L/lib -L$V/lib -L$DEPS/lib -L/opt/freeware/lib64 -L/opt/freeware/lib -lexpat -lz -lm -lrt -lld -lc++ -lc++abi -lunwind $WORK/malloc0.o -Wl,-bE:../egl/exports -Wl,-bbigtoc -Wl,-blibpath:$V/lib:$DEPS/lib:/opt/freeware/lib/pthread/ppc64:/opt/freeware/lib64:/opt/freeware/lib:/usr/lib:/lib 2>&1 | grep -v "TOC\|Extra inst\|symbol if\|0711-224\|0711-783\|0711-345" | head -40
[ -f ../egl/libEGL.so.1 ] || exit 1
cp ../egl/libEGL.so.1 $DEPS/lib/ && ln -sf libEGL.so.1 $DEPS/lib/libGLESv2.so.2
