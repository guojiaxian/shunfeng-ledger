# 顺风·账本 云端同步服务 — 阿里云部署指南

在阿里云轻量服务器（2C2G，公网 IP）上部署本目录的 FastAPI 服务，供 App 实时同步订单与地点数据。

## 0. 前置要求

- 阿里云轻量应用服务器，能 SSH 登录（root 或 sudo 用户）
- 已安装 Python 3.6+（CentOS 7 自带 3.6 可直接使用；依赖版本已按 3.6 兼容固定）
- 在阿里云控制台「防火墙 / 安全组」放行 TCP 端口 **8787**

## 1. 获取代码（git 方式，推荐）

在服务器上直接 clone 仓库（整仓库，服务端代码位于 `server/` 子目录）：

```bash
cd /root/applications
# 私有仓库需要先配置凭据，见第 1.1 节
git clone -b feature/cloud-sync https://github.com/guojiaxian/shunfeng-ledger.git shunfeng-ledger
```

也可以继续用 scp 上传单个文件（scp server/app.py root@IP:/root/applications/shunfeng-ledger/server/），但 git 方式便于回滚与版本追溯。

### 1.1 服务器访问 GitHub 的凭据（私有仓库必需）

**方式 A：HTTPS + Personal Access Token（最简单）**

1. GitHub → Settings → Developer settings → Personal access tokens → Generate new token，勾选 repo 读权限（fine-grained 选 shunfeng-ledger 仓库，Contents: Read-only）
2. clone 时把 token 放进 URL（只需输入一次，git 会记住）：
   ```bash
   cd /root/applications
   git clone -b feature/cloud-sync https://<你的TOKEN>@github.com/guojiaxian/shunfeng-ledger.git shunfeng-ledger
   ```

**方式 B：SSH Deploy Key（只读，更安全）**

```bash
ssh-keygen -t ed25519 -N "" -f /root/.ssh/id_ed25519
cat /root/.ssh/id_ed25519.pub
# 把输出添加到：GitHub 仓库 → Settings → Deploy keys（不勾选 write）
cd /root/applications
git clone -b feature/cloud-sync git@github.com:guojiaxian/shunfeng-ledger.git shunfeng-ledger
```

## 2. 安装依赖并试运行

```bash
ssh root@你的公网IP
cd /root/applications/shunfeng-ledger/server
python3 -m venv venv
venv/bin/pip install --upgrade pip
venv/bin/pip install -r requirements.txt

# 生成一个访问令牌（妥善保存，App 设置里要填）
openssl rand -hex 24

# 前台试运行（把 <令牌> 换成上一步输出）
SHUNFENG_TOKEN=<令牌> SHUNFENG_PORT=8787 venv/bin/uvicorn app:app --host 0.0.0.0 --port 8787
```

另开一个终端验证：

```bash
curl http://127.0.0.1:8787/api/health
# 期望：{"ok":true,...}

curl http://127.0.0.1:8787/api/data
# 期望：{"detail":"令牌无效"}（401，说明鉴权生效）
```

确认无误后 Ctrl+C 停止，转正式部署。

## 3. systemd 常驻

编辑本目录的 `shunfeng-ledger.service`，把 `Environment=SHUNFENG_TOKEN=your-token-here` 里的
`your-token-here` 换成第 2 步生成的令牌，然后：

```bash
scp shunfeng-ledger.service root@你的公网IP:/etc/systemd/system/
systemctl daemon-reload
systemctl enable --now shunfeng-ledger
systemctl status shunfeng-ledger     # 应显示 active (running)
```

> 生产环境推荐不修改仓库模板，改用 systemd drop-in 覆盖真实令牌：
> 在 `/etc/systemd/system/shunfeng-ledger.service.d/token.conf` 写入
> `[Service]` 与 `Environment=SHUNFENG_TOKEN=真实令牌` 两行即可。

日志查看：`journalctl -u shunfeng-ledger -f`

## 4. 每日自动备份（推荐）

```bash
chmod +x /root/applications/shunfeng-ledger/server/backup.sh
crontab -e
# 加入一行（每天 03:30 快照，保留最近 7 份）：
30 3 * * * /root/applications/shunfeng-ledger/server/backup.sh >> /root/applications/shunfeng-ledger/server/backup.log 2>&1
```

备份输出在 `/root/applications/shunfeng-ledger/server/backups/snapshot-日期.json`，可与 App 内「导出数据到文件」互为双保险。

## 5. App 侧配置

打开顺风账本 → 右上角设置 →「☁️ 云端同步」：

- 服务器地址：`http://你的公网IP:8787`
- 访问令牌：第 2 步生成的令牌
- 点「保存并同步」

首次同步：云端为空时会把本机数据整体上传；云端已有数据（例如先在另一台设备启用过）会自动合并。

> 建议升级后先在**主力手机**上完成首次同步（整体上传 + 权威对齐），再在第二台设备上登录同步。

## 6. 常用运维

管理脚本位于 `server/scripts/`：

```bash
chmod +x /root/applications/shunfeng-ledger/server/scripts/*.sh
/root/applications/shunfeng-ledger/server/scripts/start.sh
/root/applications/shunfeng-ledger/server/scripts/stop.sh
/root/applications/shunfeng-ledger/server/scripts/restart.sh
/root/applications/shunfeng-ledger/server/scripts/status.sh
/root/applications/shunfeng-ledger/server/scripts/logs.sh
```

或直接用 systemctl：

```bash
systemctl restart shunfeng-ledger        # 重启
systemctl stop shunfeng-ledger           # 停止
ls -lt /root/applications/shunfeng-ledger/server/backups/    # 查看备份
```

## 6.1 数据库结构（多行表，可直接 SQL 查询）

```bash
sqlite3 /root/applications/shunfeng-ledger/server/shunfeng-ledger.db
```

| 表 | 内容 | 关键列 |
|---|---|---|
| `meta` | 全局版本号（单行） | `rev`（乐观锁版本，每次推送 +1）、`updated_at` |
| `orders` | 订单，每单一行 | `id`(主键)、`platform`、`date`、`time`、`amount`、`bonus`、`distance`、`duration`、`pickup`、`dropoff`、`note`、`created_at`、`updated_at`、`extra` |
| `place_cache` | 地点坐标缓存，每地点一行 | `name`(主键)、`lng`、`lat`、`district`、`city`、`resolved`(完整地址)、`manual`、`ignored`、`extra` |
| `place_merges` | 地点合并关系 | `alias`(别名主键) → `root`(主名称) |

客户端 JSON 的未知字段统一存入 `extra` JSON 列，读写往返无损。旧版单行 `ledger` 表首次启动自动拆行迁移，原表保留为 `ledger_legacy`。

常用管理查询：

```sql
SELECT date, platform, amount, pickup, dropoff FROM orders ORDER BY date DESC LIMIT 20;  -- 最近订单
SELECT COUNT(*), SUM(amount) FROM orders;                                                -- 总单数/总金额
SELECT name, manual, ignored FROM place_cache WHERE manual = 1;                          -- 人工标注的地点
SELECT * FROM place_merges;                                                              -- 合并关系
SELECT rev, updated_at FROM meta;                                                        -- 当前版本
```

## 7. 安全说明

- 当前走 HTTP + Bearer Token：令牌防「他人写入/读取接口」，但传输不加密。订单数据经公网明文传输有一定风险。
- 后续加固（无需改代码，App 里把地址换成 https 即可）：
  1. 绑定域名 + Let's Encrypt 免费证书，前面加 nginx/Caddy 反代 8787；
  2. 或改用自签证书 + App 端证书锁定。
- 服务端只暴露 `/api/health`、`/api/data` 两个业务接口，无其他攻击面；令牌泄露时在服务器改 `SHUNFENG_TOKEN` 后重启即可作废旧令牌。

## 8. 日常更新（git pull 部署）

推荐使用一键部署脚本（自动拉取、检查/修复依赖、重启并自检）：

```bash
sudo /root/applications/shunfeng-ledger/server/scripts/deploy.sh
```

脚本逻辑：
1. `git fetch` 检测远端更新，工作区干净时执行 `git pull --ff-only`；
2. 检查 venv、uvicorn、`requirements.txt`，缺失或失效时自动安装或重建；
3. 检查 systemd 单元与 `SHUNFENG_TOKEN` 配置；
4. 重启服务，轮询 `/api/health`，并检查无令牌访问 `/api/data` 返回 401。

也可以手动执行：

```bash
cd /root/applications/shunfeng-ledger && git pull && server/scripts/restart.sh
```

需要回滚到历史版本时：

```bash
cd /root/applications/shunfeng-ledger
git log --oneline -10          # 找到目标提交
git checkout <commit> -- server/ && server/scripts/restart.sh
```

注意：`venv/`、`*.db`、`backups/` 均在 .gitignore 中，git pull 不会触碰数据库与依赖；数据库文件迁移自动完成（旧表保留为 ledger_legacy）。若 server/ 下有本地改动导致 pull 冲突，`git checkout -- server/` 丢弃后再 pull（服务器端不要手改代码）。
