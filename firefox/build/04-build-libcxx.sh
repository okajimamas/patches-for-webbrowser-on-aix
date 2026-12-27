#!/usr/bin/ksh
# Build libc++, libc++abi and libunwind
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
export PATH=/opt/freeware/bin:/usr/bin:/usr/sbin OBJECT_MODE=64
B=$WORK/obj-libcxx3; echo "start $(date)"
cmake -G Ninja -S $WORK/src/llvm-project/runtimes -B $B \
 -C $WORK/src/llvm-project/libcxx/cmake/caches/AIX.cmake \
 -DLLVM_ENABLE_RUNTIMES="libcxx;libcxxabi;libunwind" \
 -DCMAKE_C_COMPILER=$LLVM/bin/clang -DCMAKE_CXX_COMPILER=$LLVM/bin/clang++ -DCMAKE_ASM_COMPILER=$LLVM/bin/clang \
 -DCMAKE_C_COMPILER_TARGET=powerpc64-ibm-aix7.3.0.0 -DCMAKE_CXX_COMPILER_TARGET=powerpc64-ibm-aix7.3.0.0 -DCMAKE_ASM_COMPILER_TARGET=powerpc64-ibm-aix7.3.0.0 \
 -DLLVM_DEFAULT_TARGET_TRIPLE=powerpc64-ibm-aix7.3.0.0 \
 -DLIBCXX_ENABLE_STATIC=ON -DLIBCXXABI_ENABLE_STATIC=ON -DLIBUNWIND_ENABLE_STATIC=ON -DCMAKE_AIX_SHARED_LIBRARY_ARCHIVE=ON -DLIBCXX_INCLUDE_TESTS=OFF -DLIBCXX_INCLUDE_DOCS=OFF -DLLVM_INCLUDE_DOCS=OFF -DLIBCXX_INCLUDE_BENCHMARKS=OFF -DLIBCXXABI_INCLUDE_TESTS=OFF -DLIBUNWIND_INCLUDE_TESTS=OFF -DLLVM_INCLUDE_TESTS=OFF \
 -DPython3_EXECUTABLE=/opt/freeware/bin/python3 -DCMAKE_INSTALL_PREFIX=$LIBCXX && ninja -C $B -j$JOBS cxx cxxabi unwind && ninja -C $B install-cxx install-cxxabi install-unwind
rc=$?; echo "rc=$rc end $(date)"; exit $rc
