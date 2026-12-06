#!/usr/bin/env python3
"""Backdrop Video: 校验接管快照。

退出码: 0 = 可信 v2（三状态字段均为布尔且 done=true, schema=2）
       10 = 可信 v1 遗留（owed 的 enabled/active 不可恢复，接管应拒绝）
        3 = 不可信（解析失败 / 字段缺失 / 非布尔）
"""
import json
import sys


def isb(v):
    return isinstance(v, bool)


try:
    d = json.load(open(sys.argv[1]))
except Exception:
    sys.exit(3)
if d.get("done") is not True:
    sys.exit(3)
if d.get("schema") == 2 and all(isb(d.get(k)) for k in
                                ("omarchyBackgroundEnabled", "owedEnabled", "owedActive")):
    sys.exit(0)
if d.get("schema") is None and isb(d.get("omarchyBackground")) and isb(d.get("owed")):
    sys.exit(10)
sys.exit(3)
