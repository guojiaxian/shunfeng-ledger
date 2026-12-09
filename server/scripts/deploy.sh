#!/bin/bash
# 顺风·账本 · 一键部署
#
# 用法：
#   sudo server/scripts/deploy.sh
#
# 可选环境变量：
#   DEPLOY_BRANCH=feature/cloud-sync    指定分支（默认当前分支）
#   DEPLOY_REMOTE=origin               指定远端
#   SHUNFENG_SERVICE=shunfeng-ledger   指定 systemd 服务名
#   SHUNFENG_HEALTH_URL=http://127.0.0.1:8787/api/health
#
# 流程：
#   1. 检测远端更新并 git pull --ff-only
#   2. 检查 venv / uvicorn / 依赖，必要时安装或重建 venv
#   3. 检查 systemd 单元与令牌配置
#   4. 重启服务并做健康检查、鉴权自检
set -euo pipefail

SCRIPT_PATH="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
REPO_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
SERVER_DIR="$REPO_DIR/server"
REMOTE="${DEPLOY_REMOTE:-origin}"
SERVICE_NAME="${SHUNFENG_SERVICE:-shunfeng-ledger}"
HEALTH_URL="${SHUNFENG_HEALTH_URL:-http://127.0.0.1:${SHUNFENG_PORT:-8787}/api/health}"
DATA_URL="${HEALTH_URL%/api/health}/api/data"
VENV="$SERVER_DIR/venv"
PY="$VENV/bin/python"
PIP="$VENV/bin/pip"
UVICORN="$VENV/bin/uvicorn"
REQ="$SERVER_DIR/requirements.txt"
REQ_MARK="$VENV/.requirements.sha256"
POST_PULL="${1:-}"
SELF_HASH="$(sha256sum "$SCRIPT_PATH" 2>/dev/null | awk '{print $1}' || true)"

log(){ printf '\n[deploy] %s\n' "$*"; }
warn(){ printf '\n[deploy][WARN] %s\n' "$*" >&2; }
fail(){ printf '\n[deploy][ERROR] %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || fail "请用 root 运行（systemctl 需要 root 权限）"
command -v git >/dev/null 2>&1 || fail "未安装 git"
command -v curl >/dev/null 2>&1 || fail "未安装 curl"
command -v systemctl >/dev/null 2>&1 || fail "未安装 systemd/systemctl"
[ -d "$REPO_DIR/.git" ] || fail "不是 git 仓库：$REPO_DIR"
[ -f "$REQ" ] || fail "缺少依赖清单：$REQ"

cd "$REPO_DIR"

CURRENT_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
[ "$CURRENT_BRANCH" != "HEAD" ] || fail "当前处于 detached HEAD，请先切回分支"
BRANCH="${DEPLOY_BRANCH:-$CURRENT_BRANCH}"
[ "$BRANCH" = "$CURRENT_BRANCH" ] || fail "当前分支 $CURRENT_BRANCH 与 DEPLOY_BRANCH=$BRANCH 不一致"

log "仓库：$REPO_DIR"
log "分支：$BRANCH（$REMOTE）"

# ---------- 1. 拉取最新代码 ----------
if [ "$POST_PULL" != "--post-pull" ]; then
  DIRTY="$(git status --porcelain --untracked-files=no)"
  if [ -n "$DIRTY" ]; then
    printf '%s\n' "$DIRTY"
    fail "工作区有未提交的跟踪文件改动，拒绝自动部署（服务器端请勿手改代码）"
  fi

  log "检测远端更新..."
  git fetch "$REMOTE" "$BRANCH" || fail "git fetch 失败，请检查服务器 Git 凭据"

  LOCAL_SHA="$(git rev-parse HEAD)"
  REMOTE_SHA="$(git rev-parse "$REMOTE/$BRANCH" 2>/dev/null)" || fail "远端分支不存在：$REMOTE/$BRANCH"

  if [ "$LOCAL_SHA" = "$REMOTE_SHA" ]; then
    log "代码已是最新：${LOCAL_SHA:0:8}"
  else
    git merge-base --is-ancestor "$LOCAL_SHA" "$REMOTE_SHA" || fail "本地与远端已分叉，拒绝自动部署"
    log "发现新代码：${LOCAL_SHA:0:8} → ${REMOTE_SHA:0:8}，执行 git pull --ff-only"
    git pull --ff-only "$REMOTE" "$BRANCH" || fail "git pull --ff-only 失败"
  fi

  NEW_SELF_HASH="$(sha256sum "$SCRIPT_PATH" 2>/dev/null | awk '{print $1}' || true)"
  if [ -n "$SELF_HASH" ] && [ -n "$NEW_SELF_HASH" ] && [ "$SELF_HASH" != "$NEW_SELF_HASH" ]; then
    log "deploy.sh 自身已更新，重新执行新版本..."
    exec "$SCRIPT_PATH" --post-pull
  fi
else
  log "跳过拉取（--post-pull），当前提交：$(git rev-parse --short HEAD)"
fi

# ---------- 2. venv / 依赖 ----------
need_rebuild=0

if [ ! -x "$PY" ] || [ ! -x "$PIP" ] || [ ! -x "$UVICORN" ]; then
  warn "venv 缺失或不完整"
  need_rebuild=1
fi

if [ "$need_rebuild" -eq 0 ]; then
  SHEBANG="$(head -1 "$UVICORN" 2>/dev/null || true)"
  case "$SHEBANG" in
    *"$VENV/bin/python"*) ;;
    *)
      warn "venv shebang 指向其他路径：$SHEBANG"
      need_rebuild=1
      ;;
  esac
fi

if [ "$need_rebuild" -eq 0 ]; then
  if ! "$PY" -c 'import fastapi, uvicorn' >/dev/null 2>&1; then
    warn "依赖不完整，尝试安装 requirements.txt"
    if ! "$PIP" install -r "$REQ"; then
      warn "依赖安装失败，将重建 venv"
      need_rebuild=1
    fi
  fi
fi

if [ "$need_rebuild" -eq 0 ]; then
  REQ_HASH="$(sha256sum "$REQ" | awk '{print $1}')"
  if [ ! -f "$REQ_MARK" ] || [ "$(cat "$REQ_MARK" 2>/dev/null || true)" != "$REQ_HASH" ]; then
    log "requirements.txt 有变化，安装依赖..."
    if ! "$PIP" install -r "$REQ"; then
      warn "依赖安装失败，将重建 venv"
      need_rebuild=1
    else
      printf '%s\n' "$REQ_HASH" > "$REQ_MARK"
    fi
  fi
fi

if [ "$need_rebuild" -eq 1 ]; then
  log "重建 venv..."
  rm -rf "$VENV"
  python3 -m venv "$VENV" || fail "python3 -m venv 失败（确认 python3 与 venv 模块可用）"
  "$PIP" install --upgrade pip || fail "pip 升级失败"
  "$PIP" install -r "$REQ" || fail "依赖安装失败"
  printf '%s\n' "$(sha256sum "$REQ" | awk '{print $1}')" > "$REQ_MARK"
fi

"$PY" -c 'import fastapi, uvicorn' >/dev/null 2>&1 || fail "依赖自检失败：fastapi/uvicorn 不可用"
[ -x "$UVICORN" ] || fail "venv 中缺少 uvicorn"

log "venv 与依赖检查通过"

# ---------- 3. systemd 单元与令牌 ----------
UNIT="/etc/systemd/system/$SERVICE_NAME.service"
if [ ! -f "$UNIT" ]; then
  log "未安装 systemd 单元，复制仓库模板..."
  cp "$SERVER_DIR/$SERVICE_NAME.service" "$UNIT" || fail "复制 unit 模板失败"
  systemctl daemon-reload
fi

ENV_DUMP="$(systemctl show "$SERVICE_NAME" -p Environment --value 2>/dev/null || true)"
if printf '%s' "$ENV_DUMP" | grep -q 'SHUNFENG_TOKEN=your-token-here'; then
  fail "systemd 仍是占位令牌 your-token-here，请先配置 /etc/systemd/system/$SERVICE_NAME.service.d/token.conf"
fi
if ! printf '%s' "$ENV_DUMP" | grep -q 'SHUNFENG_TOKEN='; then
  if ! systemctl cat "$SERVICE_NAME" 2>/dev/null | grep -q 'EnvironmentFile='; then
    fail "未检测到 SHUNFENG_TOKEN，请配置 systemd drop-in token.conf"
  fi
fi

UNIT_DIR="$(systemctl show "$SERVICE_NAME" -p WorkingDirectory --value 2>/dev/null || true)"
UNIT_EXEC="$(systemctl show "$SERVICE_NAME" -p ExecStart --value 2>/dev/null || true)"
if ! printf '%s %s' "$UNIT_DIR" "$UNIT_EXEC" | grep -q "$SERVER_DIR"; then
  warn "systemd 的 WorkingDirectory/ExecStart 未指向 $SERVER_DIR"
  warn "WorkingDirectory=$UNIT_DIR"
  warn "ExecStart=$UNIT_EXEC"
  warn "若启动失败，请修正主 unit 或 drop-in 中的旧路径"
fi

# ---------- 4. 重启并自检 ----------
log "重启服务：$SERVICE_NAME"
systemctl daemon-reload
systemctl restart "$SERVICE_NAME" || fail "systemctl restart $SERVICE_NAME 失败"

log "等待服务就绪：$HEALTH_URL"
ok=0
for _ in $(seq 1 30); do
  if curl -fsS --max-time 2 "$HEALTH_URL" >/dev/null 2>&1; then
    ok=1
    break
  fi
  sleep 1
done

if [ "$ok" -ne 1 ]; then
  warn "健康检查失败，最近日志："
  journalctl -u "$SERVICE_NAME" -n 80 --no-pager || true
  fail "服务未通过健康检查：$HEALTH_URL"
fi

AUTH_CODE="$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "$DATA_URL" || true)"
if [ "$AUTH_CODE" = "401" ]; then
  log "鉴权自检通过：无令牌访问 /api/data 返回 401"
else
  warn "无令牌访问 /api/data 返回 $AUTH_CODE（预期 401），请检查令牌配置"
fi

log "部署完成"
printf '  提交：%s %s\n' "$(git rev-parse --short HEAD)" "$(git log -1 --pretty=%s)"
printf '  分支：%s\n' "$BRANCH"
printf '  服务：%s\n' "$(systemctl is-active "$SERVICE_NAME" 2>/dev/null || true)"
printf '  健康：%s\n' "$(curl -fsS --max-time 2 "$HEALTH_URL" 2>/dev/null || echo '检查失败')"
