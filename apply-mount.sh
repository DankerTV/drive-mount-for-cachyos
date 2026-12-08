#!/usr/bin/env bash
# Privileged operation. Invoked by the GUI through pkexec; never run by hand.
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || { echo 'Administrator authorization is required.' >&2; exit 1; }
[[ $# -eq 5 ]] || { echo 'Invalid setup request.' >&2; exit 2; }
uuid=$1; mountpoint=$2; fs=$3; uid=$4; gid=$5
[[ $uuid =~ ^[A-Za-z0-9-]+$ ]] || { echo 'Invalid drive identifier.' >&2; exit 2; }
[[ $mountpoint =~ ^/mnt/[A-Za-z0-9._/-]+$ && $mountpoint != */ && $mountpoint != *..* ]] || { echo 'Choose a folder under /mnt using simple letters or numbers.' >&2; exit 2; }
[[ $fs =~ ^[A-Za-z0-9_.+-]+$ ]] || { echo 'Unsupported filesystem name.' >&2; exit 2; }
[[ $uid =~ ^[0-9]+$ && $gid =~ ^[0-9]+$ ]] || { echo 'Invalid user permissions.' >&2; exit 2; }
for tool in findfs systemd-escape systemd-analyze systemctl; do command -v "$tool" >/dev/null || { echo "Required system tool is missing: $tool" >&2; exit 1; }; done
device=$(findfs "UUID=$uuid" 2>/dev/null) || { echo 'The selected drive is no longer connected.' >&2; exit 1; }
[[ -b $device ]] || { echo 'The selected drive is unavailable.' >&2; exit 1; }
if findmnt -rn --source "$device" >/dev/null 2>&1; then echo 'This drive is already mounted.' >&2; exit 1; fi
if findmnt -rn --mountpoint "$mountpoint" >/dev/null 2>&1; then echo 'That folder is already being used as a mount point.' >&2; exit 1; fi
unit=$(systemd-escape --path --suffix=mount "$mountpoint")
unit_file="/etc/systemd/system/$unit"
[[ ! -e $unit_file ]] || { echo 'A mount is already configured at that folder.' >&2; exit 1; }
options='defaults,nofail'
if [[ $fs == ntfs3 || $fs == ntfs ]]; then
  fs=ntfs3
  options="defaults,nofail,uid=$uid,gid=$gid,rw"
fi
created_dir=0
if [[ ! -d $mountpoint ]]; then mkdir -p -- "$mountpoint"; created_dir=1; fi
tmpdir=$(mktemp -d /run/cachyos-automount.XXXXXX)
tmp="$tmpdir/$unit"
cleanup() {
  rc=$?
  rm -f -- "${tmp:-}"
  rmdir -- "${tmpdir:-}" 2>/dev/null || true
  if (( rc != 0 )); then
    rm -f -- "$unit_file"
    systemctl daemon-reload >/dev/null 2>&1 || true
    if (( created_dir )); then rmdir -- "$mountpoint" 2>/dev/null || true; fi
  fi
}
trap cleanup EXIT
cat >"$tmp" <<EOF
[Unit]
Description=Mount data drive

[Mount]
What=UUID=$uuid
Where=$mountpoint
Type=$fs
Options=$options

[Install]
WantedBy=multi-user.target
EOF
chmod 0644 "$tmp"
systemd-analyze verify "$tmp" || { echo 'The mount settings did not pass systemd validation.' >&2; exit 1; }
install -m 0644 -- "$tmp" "$unit_file"
rm -f -- "$tmp"
tmp=''
rmdir -- "$tmpdir"
tmpdir=''
systemctl daemon-reload
systemctl enable --now "$unit"
trap - EXIT
printf 'Mounted %s at %s\n' "$device" "$mountpoint"
