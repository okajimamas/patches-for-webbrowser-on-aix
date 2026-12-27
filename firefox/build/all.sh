#!/usr/bin/ksh
# Run all steps in order and stop at the first that fails.
# Usage: nohup ksh build/all.sh "Product Name" "Vendor Name" > all.log 2>&1 &
# Finished steps are remembered in $WORK/done; remove a file there to repeat a step.
H=$(cd "$(dirname "$0")" && pwd)
. "$H/env.sh"
[ $# -eq 2 ] || { echo "usage: $0 \"Product Name\" \"Vendor Name\"" >&2; exit 2; }
mkdir -p $WORK/done
for s in "$H"/[01][0-9]-*.sh; do
  n=$(basename "$s" .sh)
  [ -f $WORK/done/$n ] && continue
  echo "START $n $(date)" | tee -a $WORK/logs/status
  if /usr/bin/ksh "$s" "$@" > $WORK/logs/$n.log 2>&1 < /dev/null; then
    touch $WORK/done/$n
    echo "OK    $n $(date)" | tee -a $WORK/logs/status
  else
    echo "FAIL  $n $(date), see $WORK/logs/$n.log" | tee -a $WORK/logs/status
    exit 1
  fi
done
echo "ALL DONE $(date)" | tee -a $WORK/logs/status
