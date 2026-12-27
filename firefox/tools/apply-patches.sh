#!/bin/sh
# Apply all patches to a clean Firefox checkout, one commit per patch.
# Usage: tools/apply-patches.sh /path/to/firefox
# PATCH can name a GNU patch, for example PATCH=/opt/freeware/bin/patch on AIX.
set -eu
[ $# -eq 1 ] || { echo "usage: $0 /path/to/firefox" >&2; exit 2; }
here=$(cd "$(dirname "$0")/.." && pwd)
cd "$1"
base=7449844e030b0ccc15f06f4e708043eb1eceb073
patch=${PATCH:-patch}
[ "$(git rev-parse HEAD)" = "$base" ] || { echo "HEAD is not $base" >&2; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "the source tree is not clean" >&2; exit 1; }

# These have no git headers, and their paths start with firefox-<version>/.
for p in "$here"/patches/1-solaris-userland/*.patch; do
  "$patch" -p1 -N -s < "$p" || { echo "failed: $p" >&2; exit 1; }
done
git add -A -- ':!*.orig'
git commit -q -m "Apply the Firefox patches from Oracle solaris-userland"

for d in 2-aix 3-ppc64-jit 4-aix-jit-webgl; do
  git am --whitespace=nowarn "$here/patches/$d"/*.patch
done
echo "All patches applied. Tree: $(git rev-parse 'HEAD^{tree}')"
