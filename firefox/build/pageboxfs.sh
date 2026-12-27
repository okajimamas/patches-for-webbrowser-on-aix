#!/usr/bin/ksh
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at http://mozilla.org/MPL/2.0/.
#
# The small world in which firefox-pagebox runs page processes: system libraries and /opt, read-only and nosuid.
#   pageboxfs.sh start | stop | status     mount, unmount, check (status: rc 0 = ready)
#   pageboxfs.sh install | uninstall       also at every boot, through /etc/rc.d/rc2.d, after sshd and in the background
# NEVER rm -r the directory: the mounts lead to the real /usr/lib and /opt.
R=/var/firefox-pagebox; DIRS="/usr/lib /usr/ccs/lib /usr/share/lib/zoneinfo /opt"; RC=/etc/rc.d/rc2.d/Szpageboxfs; LOG=/var/adm/ras/pageboxfs.log
umask 022
PATH=/usr/bin:/usr/sbin:/etc; export PATH; unset LIBPATH
opts() { mount | awk -v p="$1" '{for(i=1;i<=NF;i++)if($i==p)l=","$NF","} END{print l}'; }
good() { case $(opts $R$1) in *,ro,*) case $(opts $R$1) in *,nosuid,*) return 0 ;; esac ;; esac; return 1; }
status() { r=0; for d in $DIRS; do good $d || { echo "not ready: $R$d"; r=1; }; done
  for f in null zero random urandom; do [ -c $R/dev/$f ] || { echo "not ready: $R/dev/$f"; r=1; }; done; return $r; }
unmount() { for d in $DIRS; do [ -n "$(opts $R$d)" ] && { umount $R$d || return 1; }; done; return 0; }
start() {
  mkdir -p $R/dev $R/usr/sbin && chown root:system $R $R/dev && chmod 755 $R $R/dev || return 1
  [ -h $R/lib ] || ln -s /usr/lib $R/lib; [ -h $R/unix ] || ln -s /usr/lib/boot/unix_64 $R/unix
  # Prints why a program could not be loaded.
  [ -f $R/usr/sbin/execerror ] || { cp /usr/sbin/execerror $R/usr/sbin/ && chmod 555 $R/usr/sbin/execerror; }
  for x in null:666 zero:444 random:444 urandom:444; do f=${x%:*}
    [ -c $R/dev/$f ] || { set -- $(/usr/bin/ls -lL /dev/$f | awk '{gsub(","," ");$0=$0;print $5,$6}'); mknod $R/dev/$f c $1 $2 && chmod ${x#*:} $R/dev/$f || return 1; }; done
  for d in $DIRS; do good $d && continue; mkdir -p $R$d || return 1  # mkdir -p fails on a read-only mount
    [ -n "$(opts $R$d)" ] && { echo "$R$d is mounted with wrong options"; return 1; }
    mount -v namefs -o ro,nosuid $d $R$d && good $d || { echo "mount of $d failed"; unmount; return 1; }; done
  status; }
[ $(id -u) = 0 ] || [ "$1" = status ] || { echo "needs root"; exit 1; }
# At boot never make anything wait: a mount that hangs must not keep the machine from coming up.
case ${0##*/} in S*) [ "$1" = start ] && { (start) > $LOG 2>&1 < /dev/null & } ; exit 0 ;; esac
case $1 in
start|status) $1 ;;
stop) unmount ;;
install) start || exit 1; cp $0 $RC && chown root:system $RC && chmod 744 $RC; ls -l $RC ;;
uninstall) rm -f $RC; unmount || exit 1
  if mount | grep "$R/"; then echo "still mounted, nothing deleted"; exit 1; fi
  for f in lib unix usr/sbin/execerror dev/null dev/zero dev/random dev/urandom; do rm -f $R/$f; done
  find $R -xdev -depth -type d -exec rmdir {} \; ; ls -ld $R 2>&1 ;;
*) sed -n 6,9p $0; exit 2 ;; esac
