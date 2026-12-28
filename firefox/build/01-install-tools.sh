#!/usr/bin/ksh
# Download LLVM and Node.js, and build cbindgen. Needs the packages of
# packages.txt. Everything goes into $WORK.
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
get() { # get <sha256> <file> <url>
  [ -f "$2" ] && echo "$1  $2" | sha256sum -c - > /dev/null 2>&1 && return 0
  curl -fL --retry 3 -o "$2" "$3" || exit 1
  echo "$1  $2" | sha256sum -c - || exit 1
}
cd $WORK/dl || exit 1
f=clang+llvm-22.1.8-powerpc64-ibm-aix-7.2.tar.xz
get fee328f5a859b04ca86698280914797db7507114f97ba372d7667a74a15aa1fc $f \
  https://github.com/IBM/llvm-project/releases/download/llvmorg-22.1.8/$f
if [ ! -x $LLVM/bin/clang ]; then
  # Unpack beside it first, so that an interrupted run leaves nothing that looks finished.
  rm -rf $LLVM.new && mkdir -p $LLVM.new || exit 1
  xz -dc $f | tar xf - -C $LLVM.new --strip-components=1 || exit 1
  { [ ! -d $LLVM ] || rmdir $LLVM; } && mv $LLVM.new $LLVM || exit 1
fi
f=node-v24.24.0-aix-ppc64.tar.gz
get c6ce19e1e364dd73e9a848c7f399261b9db6f8c0840a4bdbf35050d6ec3bbfba $f \
  https://nodejs.org/dist/v24.24.0/$f
if [ ! -x $NODE/bin/node ]; then
  rm -rf $NODE.new && mkdir -p $NODE.new || exit 1
  gzip -dc $f | tar xf - -C $NODE.new --strip-components=1 || exit 1
  { [ ! -d $NODE ] || rmdir $NODE; } && mv $NODE.new $NODE || exit 1
fi
# Not with --locked: the rustix version that it pins doesn't compile on AIX.
[ -x $WORK/cargo/bin/cbindgen ] ||
  cargo install cbindgen --version 0.29.4 --root $WORK/cargo || exit 1
$LLVM/bin/clang --version && $NODE/bin/node --version && $WORK/cargo/bin/cbindgen --version
