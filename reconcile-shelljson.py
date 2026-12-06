#!/usr/bin/env python3
"""Backdrop Video: 通过 Omarchy 配置 API（shell IPC）设置 omarchy.background 的
启停状态并回读验证。不读写 shell.json（避免覆盖并发变更）。

用法: reconcile-shelljson.py <disable|enable>
退出码 0 = 已验证达成目标状态；1 = 未达成（调用方保留恢复快照以便重试）。
"""
import os
import subprocess
import sys
import time

state = sys.argv[1] if len(sys.argv) > 1 else "disable"
want = "enabled" if state == "enable" else "disabled"


def current():
    """从插件注册表读取 omarchy.background 的实时状态；查询失败返回 unknown。"""
    try:
        out = subprocess.run(["omarchy", "plugin", "list"], capture_output=True,
                             text=True, timeout=10).stdout
    except Exception:
        return "unknown"
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 2 and parts[0] == "omarchy.background":
            return parts[1]
    return "unknown"


for attempt in range(5):
    cur = current()
    if cur == want:
        sys.exit(0)
    if cur == "unknown":
        time.sleep(2)
        continue
    try:
        subprocess.run(["omarchy-shell", "-q", "shell", "setPluginEnabled",
                        "omarchy.background", state],
                       capture_output=True, text=True, timeout=10)
    except Exception:
        pass
    time.sleep(2)
sys.exit(1)
