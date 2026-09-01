#!/usr/bin/env bash
set -euo pipefail

[[ -c /dev/kvm && -r /dev/kvm && -w /dev/kvm ]] || {
  echo "error: /dev/kvm is not a readable and writable character device" >&2
  exit 1
}
grep -Eq '(^|[[:space:]])(vmx|svm)([[:space:]]|$)' /proc/cpuinfo || {
  echo "error: the scheduled CPU exposes no hardware-virtualization flag" >&2
  exit 1
}
printf 'kvm-device=read-write\n'
printf 'virtualization-flag=present\n'
