#!/usr/bin/ksh
# Make a directory and a .tar.gz that run without $WORK and the AIX Toolbox.
# Usage: 12-make-package.sh "Product Name" ["Vendor Name"]
# Set FONTS to a directory with extra fonts, for example Noto Sans CJK for Japanese.
# The result is $WORK/dist/<name> and $WORK/dist/<name>.tar.gz.
. "$(cd "$(dirname "$0")" && pwd)/env.sh"
[ $# -ge 1 ] || { echo "usage: $0 \"Product Name\"" >&2; exit 2; }
app=$(echo "$1" | tr -d ' ' | tr '[:upper:]' '[:lower:]')
rm -rf "$WORK/dist/$app" "$WORK/dist/$app.tar.gz"
mkdir -p $WORK/dist || exit 1
python3 "$REPO/build/package.py" "$app" "$WORK/obj-firefox/dist/$app" "$WORK/dist/$app" || exit 1
# The helper that takes the user's permissions away from page processes. It works only
# after root has set it up, see section 10 of BUILDING.md.
out=$WORK/dist/$app
mkdir -p $out/share/pagebox || exit 1
$LLVM/bin/clang -m64 -O2 -Wall -fstack-protector-strong -DBOX_ROOT='"/var/firefox-pagebox"' \
  -Wl,-blibpath:/usr/lib:/lib "$WORK/src/firefox/ipc/glue/aix/pagebox.c" \
  -o $out/share/pagebox/firefox-pagebox || exit 1
cp "$REPO/build/pageboxfs.sh" $out/bin/ || exit 1
chmod 755 $out/share $out/share/pagebox $out/share/pagebox/firefox-pagebox $out/bin/pageboxfs.sh || exit 1
cd $WORK/dist || exit 1
/opt/freeware/bin/tar --format=ustar --owner=root:0 --group=system:0 -cf $app.tar $app || exit 1
gzip -9 $app.tar || exit 1
ls -l $WORK/dist/$app.tar.gz
echo "ALL OK $(date)"
