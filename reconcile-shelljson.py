#!/usr/bin/env python3
"""Backdrop Video: 对账 shell.json 的 omarchy.background 禁用记录。

用法: reconcile-shelljson.py <disable|enable>
- disable: 确保禁用记录存在（接管后调用）
- enable:  确保禁用记录移除（还原后调用）
原子写（tmp + os.replace）+ 回读验证 + 重试；失败退出码 1。
"""
import json
import os
import sys
import time

state = sys.argv[1] if len(sys.argv) > 1 else "disable"
p = os.path.expanduser("~/.config/omarchy/shell.json")

for attempt in range(3):
    try:
        with open(p) as fh:
            d = json.load(fh)
    except Exception:
        time.sleep(2)
        continue
    dp = d.setdefault("disabledPlugins", [])
    changed = False
    if state == "disable":
        if "omarchy.background" not in dp:
            dp.append("omarchy.background")
            changed = True
    else:
        if "omarchy.background" in dp:
            dp.remove("omarchy.background")
            changed = True
    tmp = p + ".tmp"
    with open(tmp, "w") as fh:
        json.dump(d, fh, indent=2, ensure_ascii=False)
    os.replace(tmp, p)  # 原子写：中断也不会留下半个 JSON
    try:
        with open(p) as fh:
            d2 = json.load(fh)
    except Exception:
        time.sleep(2)
        continue
    has = "omarchy.background" in d2.get("disabledPlugins", [])
    if (state == "disable" and has) or (state == "enable" and not has):
        sys.exit(0)
    time.sleep(3)
sys.exit(1)
