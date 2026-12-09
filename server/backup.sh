#!/bin/sh
# 每日数据快照备份：从 SQLite 多行表导出与客户端一致的 data 结构，保留最近 7 份。
# 兼容尚未迁移的旧版单行 ledger 表。
# crontab 示例（每天 3:30 执行）：
#   30 3 * * * /root/applications/shunfeng-ledger/server/backup.sh >> /root/applications/shunfeng-ledger/server/backup.log 2>&1
set -e
SERVER_DIR=${SHUNFENG_SERVER_DIR:-/root/applications/shunfeng-ledger/server}
DB=${SHUNFENG_DB:-$SERVER_DIR/shunfeng-ledger.db}
OUT=${SHUNFENG_BACKUP_DIR:-$SERVER_DIR/backups}

[ -f "$DB" ] || { echo "数据库不存在：$DB"; exit 1; }
mkdir -p "$OUT"

python3 - "$DB" "$OUT" <<'PY'
import datetime
import json
import sqlite3
import sys

db_path, out_dir = sys.argv[1], sys.argv[2]
con = sqlite3.connect(db_path)
con.row_factory = sqlite3.Row


def table_exists(name):
    return con.execute(
        "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?", (name,)
    ).fetchone() is not None


def json_loads(raw):
    if not raw:
        return {}
    try:
        obj = json.loads(raw)
        return obj if isinstance(obj, dict) else {}
    except Exception:
        return {}


def read_legacy():
    row = con.execute("SELECT rev, data, updated_at FROM ledger WHERE id = 1").fetchone()
    if not row:
        return 0, None, None
    data = json.loads(row[1]) if row[1] else None
    return int(row[0]), data, row[2]


def read_multi():
    rev, updated_at = 0, None
    meta = con.execute("SELECT rev, updated_at FROM meta WHERE id = 1").fetchone()
    if meta:
        rev, updated_at = int(meta[0]), meta[1]

    orders = []
    for row in con.execute("SELECT * FROM orders ORDER BY rowid"):
        obj = {}
        for col in row.keys():
            if col == "extra":
                continue
            val = row[col]
            if val is None and col != "id":
                continue
            if col == "ride_type":
                key = "rideType"
            elif col == "created_at":
                key = "createdAt"
            elif col == "updated_at":
                key = "updatedAt"
            else:
                key = col
            obj[key] = val
        obj.update(json_loads(row["extra"]))
        orders.append(obj)

    place_cache = {}
    for row in con.execute("SELECT * FROM place_cache ORDER BY rowid"):
        obj = {}
        for col in row.keys():
            if col in ("name", "extra"):
                continue
            val = row[col]
            if val is None:
                continue
            if col in ("manual", "ignored"):
                val = bool(val)
            obj[col] = val
        obj.update(json_loads(row["extra"]))
        place_cache[row["name"]] = obj

    place_merges = {}
    for row in con.execute("SELECT alias, root FROM place_merges ORDER BY rowid"):
        place_merges[row[0]] = row[1]

    return rev, {
        "orders": orders,
        "placeCache": place_cache,
        "placeMerges": place_merges,
    }, updated_at


if table_exists("orders"):
    rev, data, updated_at = read_multi()
elif table_exists("ledger"):
    rev, data, updated_at = read_legacy()
else:
    raise SystemExit("未找到 orders / ledger 表，数据库结构不正确")

payload = {
    "type": "shunfeng-ledger-server-snapshot",
    "rev": rev,
    "updatedAt": updated_at,
    "exportedAt": datetime.datetime.now().isoformat(timespec="seconds"),
    "data": data,
}
name = "%s/snapshot-%s.json" % (out_dir, datetime.date.today().isoformat())
with open(name, "w", encoding="utf-8") as f:
    json.dump(payload, f, ensure_ascii=False, indent=2)
print("saved:", name, "rev:", rev)
PY

# 只保留最近 7 份
ls -1t "$OUT"/snapshot-*.json 2>/dev/null | tail -n +8 | xargs -r rm -f
