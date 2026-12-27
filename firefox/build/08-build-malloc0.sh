#!/usr/bin/ksh
# Compile malloc0.c, which is linked into Firefox and Mesa
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
$LLVM/bin/clang -maix64 -O2 -fno-builtin -ffunction-sections -Wall -c "$REPO/build/malloc0.c" -o $WORK/malloc0.o
