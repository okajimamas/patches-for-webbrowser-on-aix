# Paths for all build scripts. Every script here reads this file.
# Change the values, or set them in the environment before you start.
: ${REPO:=$(cd "$(dirname "$0")/.." && pwd)}   # the folder firefox
: ${WORK:=$HOME/firefox-aix}   # sources, downloads, logs and objects (about 20 GB)
: ${LLVM:=$WORK/llvm-22}        # IBM's LLVM package
: ${NODE:=$WORK/node}           # Node.js
: ${LIBCXX:=$WORK/libcxx-22}   # libc++ is installed here
: ${DEPS:=$WORK/deps-inst}     # X11, GTK and friends are installed here
: ${XVFB:=$WORK/xvfb-inst}     # Xvfb is installed here
: ${LIBCLANG:=$WORK/libclang}  # made by 02-prepare.sh
: ${JOBS:=8}                    # parallel jobs
export JOBS REPO WORK LLVM NODE LIBCXX DEPS XVFB LIBCLANG
export PATH=/opt/freeware/bin:$WORK/cargo/bin:$NODE/bin:/usr/bin:/usr/sbin:/etc
export OBJECT_MODE=64 PYTHONUTF8=1
export CARGO_HOME=$WORK/cargo MOZBUILD_STATE_PATH=$WORK/mozbuild
export MOZ_TELEMETRY_DISABLED=1 DISABLE_TELEMETRY=1
export TMPDIR=$WORK/tmp   # /tmp is small on AIX
export PIP_CACHE_DIR=$WORK/pip-cache   # not in the home directory
mkdir -p $TMPDIR $WORK/src $WORK/dl/deps $WORK/dl/xvfb $WORK/logs $WORK/deps/stamps $WORK/bin
