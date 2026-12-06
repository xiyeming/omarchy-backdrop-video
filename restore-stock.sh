#!/usr/bin/env bash
# Backdrop Video: 按快照还原官方背景状态。
# 由 restoreRunner 以 setsid 脱离进程调用（本插件卸载后仍继续执行）。
# 三个状态独立还原；全部验证通过才删除快照，失败则保留以便重试。
set -u

# 与 takeoverRunner 共享的跨进程互斥锁：覆盖还原的状态变更/验证/快照删除全程
exec 9>"$HOME/.config/omarchy/backdrop/lock"
flock -w 60 9 || { echo "restore-locked"; exit 1; }

f="$HOME/.config/omarchy/backdrop/takeover.json"
[ -f "$f" ] || exit 0
fail=0; unknown=0

flag_of() {
  grep -q "\"$1\": *true" "$f" && { echo true; return; }
  grep -q "\"$1\": *false" "$f" && { echo false; return; }
  echo unknown
}

ob=$(flag_of omarchyBackgroundEnabled)
[ "$ob" = unknown ] && ob=$(flag_of omarchyBackground)
owen=$(flag_of owedEnabled)
owact=$(flag_of owedActive)

if [ "$ob" = true ]; then
  omarchy-shell -q shell setPluginEnabled omarchy.background true || true
  sleep 1
  omarchy plugin list 2>/dev/null | awk '$1=="omarchy.background" && $2=="enabled" {print 1}' | grep -q 1 || fail=1
elif [ "$ob" = false ]; then
  omarchy-shell -q shell setPluginEnabled omarchy.background false || true
  sleep 1
  omarchy plugin list 2>/dev/null | awk '$1=="omarchy.background" && $2=="enabled" {print 1}' | grep -q 1 && fail=1
else
  unknown=$((unknown+1))
fi

if [ "$owen" = true ]; then
  systemctl --user enable owed.service || fail=1
elif [ "$owen" = false ]; then
  systemctl --user disable owed.service || fail=1
else
  unknown=$((unknown+1))
fi

if [ "$owact" = true ]; then
  systemctl --user start owed.service || fail=1
elif [ "$owact" = false ]; then
  systemctl --user stop owed.service || fail=1
else
  unknown=$((unknown+1))
fi

vf=0
st=$(omarchy plugin list 2>/dev/null | awk '$1=="omarchy.background" {print $2}')
if [ "$ob" = true ]; then
  [ "$st" = enabled ] || vf=1
elif [ "$ob" = false ]; then
  [ "$st" = disabled ] || vf=1
fi
if [ "$owen" = true ]; then
  [ "$(systemctl --user is-enabled owed.service 2>/dev/null)" = enabled ] || vf=1
elif [ "$owen" = false ]; then
  [ "$(systemctl --user is-enabled owed.service 2>/dev/null)" = disabled ] || vf=1
fi
if [ "$owact" = true ]; then
  [ "$(systemctl --user is-active owed.service 2>/dev/null)" = active ] || vf=1
elif [ "$owact" = false ]; then
  [ "$(systemctl --user is-active owed.service 2>/dev/null)" = inactive ] || vf=1
fi

if [ "$fail" != 0 ] || [ "$vf" != 0 ]; then
  echo "restore-incomplete"
  exit 1
fi
if [ "$unknown" != 0 ]; then
  echo "restore-partial-unknown"
  exit 0
fi
rm -f "$f"
echo ok
