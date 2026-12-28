#!/usr/bin/ksh
# Download the libc++ source
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
export PATH=/opt/freeware/bin:/usr/bin:/usr/sbin
cd $WORK/src || exit 1
rm -rf llvm-project   # left over from an interrupted run
echo "start $(date)"
git clone --depth 1 --branch llvmorg-22.1.8 --filter=blob:none --sparse https://github.com/llvm/llvm-project && cd llvm-project && git sparse-checkout set libcxx/include libcxx/src libcxx/cmake libcxx/modules libcxx/lib libcxx/utils libcxx/vendor libcxxabi/include libcxxabi/src libcxxabi/cmake libcxxabi/lib libunwind cmake runtimes llvm/cmake llvm/utils/llvm-lit libc/shared libc/src/__support libc/hdr libc/include/llvm-libc-macros libc/include/llvm-libc-types
rc=$?; echo "rc=$rc end $(date)"; exit $rc
