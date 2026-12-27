#!/bin/sh
# Create a branding directory with your own product name in a Firefox source tree.
# Usage: tools/make-branding.sh /path/to/firefox "Product Name" "Vendor Name"
# It copies browser/branding/unofficial to browser/branding/custom, replaces the
# names there, and replaces the vendor name in browser/moz.configure.
# The icons and the wordmark pictures still have to be replaced by hand.
set -eu
[ $# -eq 3 ] || { echo "usage: $0 /path/to/firefox \"Product Name\" \"Vendor Name\"" >&2; exit 2; }
cd "$1"
name=$2
vendor=$3
for s in "$name" "$vendor"; do
  case $s in
    ''|*[!A-Za-z0-9\ ._-]*) echo "use only letters, digits, spaces and . _ - in names" >&2; exit 2 ;;
  esac
  case $(printf %s "$s" | tr '[:upper:]' '[:lower:]') in
    *firefox*|*mozilla*|*nightly*|*gecko*) echo "choose a name without Firefox, Mozilla, Nightly or Gecko" >&2; exit 2 ;;
  esac
done
src=browser/branding/unofficial
dst=browser/branding/custom
[ ! -e "$dst" ] || { echo "$dst already exists" >&2; exit 1; }
grep '^imply_option("MOZ_APP_VENDOR", "Mozilla")$' browser/moz.configure > /dev/null ||
  { echo "browser/moz.configure doesn't have the expected vendor line" >&2; exit 1; }
cp -R "$src" "$dst"

edit() { # edit <file> <sed script>
  sed "$2" "$1" > "$1.new"
  cat "$1.new" > "$1"
  rm "$1.new"
}
edit "$dst/configure.sh" "s/^MOZ_APP_DISPLAYNAME=.*/MOZ_APP_DISPLAYNAME=\"$name\"/"
edit "$dst/locales/en-US/brand.properties" "s/^\(brand[A-Za-z]*Name\)=.*/\1=$name/"
edit "$dst/locales/en-US/brand.ftl" "s/^\(-brand-[a-z-]*name\) = .*/\1 = $name/
s/^-vendor-short-name = .*/-vendor-short-name = $vendor/"
# Without this the user agent has no "Firefox/x.y", and some sites refuse the browser.
cat >> "$dst/pref/firefox-branding.js" <<'EOF'

// Add "Firefox/x.y" to the user agent, for web sites that look for it.
pref("general.useragent.compatMode.firefox", true);
EOF
edit browser/moz.configure "s/^imply_option(\"MOZ_APP_VENDOR\", \"Mozilla\")\$/imply_option(\"MOZ_APP_VENDOR\", \"$vendor\")/"
echo "Created $dst. Next: replace the pictures in it, and build with --with-branding=$dst"
