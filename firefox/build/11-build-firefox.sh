#!/usr/bin/ksh
# Get the source, apply the patches, set the name, build and package.
# Usage: 11-build-firefox.sh "Product Name" "Vendor Name"
# Steps that are done are skipped. Remove $WORK/src/firefox to start again.
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
[ $# -eq 2 ] || { echo "usage: $0 \"Product Name\" \"Vendor Name\"" >&2; exit 2; }
base=7449844e030b0ccc15f06f4e708043eb1eceb073
F=$WORK/src/firefox
export MOZCONFIG=$WORK/mozconfig
if [ ! -f $F/.source-ok ]; then
  mkdir -p $F && cd $F || exit 1
  [ -d .git ] || git init -q || exit 1
  git remote get-url origin > /dev/null 2>&1 ||
    git remote add origin https://github.com/mozilla-firefox/firefox || exit 1
  git config user.name > /dev/null || git config user.name builder
  git config user.email > /dev/null || git config user.email builder@localhost
  # An interrupted run can leave half of the patches behind.
  rm -rf .git/rebase-apply
  [ -z "$(git status --porcelain 2>/dev/null | head -1)" ] || { git reset -q --hard && git clean -q -fdx; } || exit 1
  # Without the largest test directories, which the build doesn't need.
  git sparse-checkout set --no-cone '/*' '!/testing/web-platform/tests/' \
    '!/testing/web-platform/meta/' '!/testing/web-platform/mozilla/' || exit 1
  git fetch -q --depth 1 --filter=blob:none origin $base || exit 1
  git -c checkout.workers=16 checkout -q -f --detach $base || exit 1
  PATCH=/opt/freeware/bin/patch sh "$REPO/tools/apply-patches.sh" $F || exit 1
  sh "$REPO/tools/make-branding.sh" $F "$1" "$2" || exit 1
  echo .source-ok >> .git/info/exclude
  git add -A browser && git commit -q -m "Set the name of the build" || exit 1
  touch .source-ok
fi
base_name=$(echo "$1" | tr -d ' ')
app_name=$(echo "$base_name" | tr '[:upper:]' '[:lower:]')
sed -e "s/ProductName/$base_name/" -e "s/productname/$app_name/" "$REPO/mozconfig.example" > $MOZCONFIG
cd $F || exit 1
for step in configure build package; do
  echo "== $step $(date)"
  python3 ./mach --no-interactive $step || { echo "FAIL $step"; exit 1; }
done
echo "ALL OK $(date)"
