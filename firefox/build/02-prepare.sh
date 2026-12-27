#!/usr/bin/ksh
# Put small helpers in place: the compiler wrapper, libclang for bindgen,
# and the Python modules that Mesa needs.
# Generalized from the commands of the tested build. This form has not been run yet.
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
set -e
cp "$REPO/build/gcc-ffdeps" $WORK/bin/gcc-ffdeps
chmod 755 $WORK/bin/gcc-ffdeps

# The LLVM package has libclang only as a shared object inside an archive, and
# bindgen looks for a file named libclang.a on AIX.
mkdir -p $LIBCLANG
cd $LIBCLANG
m=$(/usr/bin/ar -X64 t $LLVM/lib/libclang.a | head -1)
/usr/bin/ar -X64 x $LLVM/lib/libclang.a $m
mv $m libclang.so
cp libclang.so libclang.a

python3 -m pip install -q --target $WORK/mesa/py mako==1.4.3 markupsafe==3.0.4 setuptools==84.2.1 packaging==26.4
