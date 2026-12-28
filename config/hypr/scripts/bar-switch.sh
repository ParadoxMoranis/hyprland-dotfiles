#!/usr/bin/env bash
# 在 waybar+rofi 与 Dux Shell(DMS) 之间切换。
#   bar-switch.sh waybar   # waybar + mako（原生方案）
#   bar-switch.sh dms      # Dux Shell 自带 bar + 通知 + 启动器
#   bar-switch.sh toggle   # 在两者间来回切
#   bar-switch.sh restore  # 按上次保存的偏好启动（登录时用）
#   bar-switch.sh status   # 当前状态
#
# 说明：DMS 会占用 org.freedesktop.Notifications，所以切到 DMS 时必须停掉 mako；
#       切回 waybar 时再把 mako 拉起来。壁纸与快捷键均不在此脚本处理范围内。
set -uo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-bar-switch"
MODE_FILE="$STATE_DIR/mode"
WAYBAR_PID="$STATE_DIR/waybar.pid"
MAKO_PID="$STATE_DIR/mako.pid"
LOG="$STATE_DIR/switch.log"

mkdir -p "$STATE_DIR"
log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*" >>"$LOG"; }
say() { printf '%s\n' "$*"; }

have() { command -v "$1" >/dev/null 2>&1; }

dms_active() { systemctl --user is-active --quiet dms.service 2>/dev/null; }
waybar_running() { pgrep -x waybar >/dev/null 2>&1; }
mako_running() { pgrep -x mako >/dev/null 2>&1; }

# ---- 停掉 waybar+mako ----
stop_waybar_stack() {
  if waybar_running; then
    pkill -x waybar 2>/dev/null
    # 等它真的退出，最多 3 秒
    for _ in {1..15}; do waybar_running || break; sleep 0.2; done
    log "stop waybar"
  fi
  if mako_running; then
    pkill -x mako 2>/dev/null
    for _ in {1..15}; do mako_running || break; sleep 0.2; done
    log "stop mako"
  fi
  rm -f "$WAYBAR_PID" "$MAKO_PID"
}

# ---- 起 waybar+mako ----
start_waybar_stack() {
  if ! mako_running && have mako; then
    setsid mako >/dev/null 2>&1 &
    echo $! >"$MAKO_PID"
    log "start mako"
  fi
  if ! waybar_running && have waybar; then
    setsid waybar >/dev/null 2>&1 &
    echo $! >"$WAYBAR_PID"
    log "start waybar"
  fi
}

# ---- 停 DMS ----
stop_dms() {
  if dms_active; then
    systemctl --user stop dms.service 2>/dev/null
    for _ in {1..25}; do dms_active || break; sleep 0.2; done
    log "stop dms"
  fi
}

# ---- 起 DMS ----
start_dms() {
  # 通知总线必须先空出来，否则 dms.service 因 BusName 冲突起不来
  if mako_running; then
    pkill -x mako 2>/dev/null
    for _ in {1..15}; do mako_running || break; sleep 0.2; done
    log "stop mako for dms bus name"
  fi
  if waybar_running; then
    pkill -x waybar 2>/dev/null
    for _ in {1..15}; do waybar_running || break; sleep 0.2; done
    log "stop waybar"
  fi
  systemctl --user start dms.service 2>/dev/null
  for _ in {1..60}; do dms_active && break; sleep 0.2; done
  log "start dms"
}

save_mode() { printf '%s\n' "$1" >"$MODE_FILE"; }
load_mode() { [[ -f "$MODE_FILE" ]] && cat "$MODE_FILE" || echo waybar; }

apply() {
  local want="$1"
  case "$want" in
    dms)
      stop_waybar_stack
      start_dms
      save_mode dms
      say "已切换到 Dux Shell（DMS）bar"
      ;;
    waybar)
      stop_dms
      start_waybar_stack
      save_mode waybar
      say "已切换到 waybar + mako"
      ;;
    *)
      say "未知模式: $want（可选 waybar|dms）" >&2
      return 2
      ;;
  esac
}

status() {
  local saved; saved="$(load_mode)"
  printf '偏好模式 : %s\n' "$saved"
  printf 'waybar   : %s\n' "$(waybar_running && echo 运行中 || echo 未运行)"
  printf 'mako     : %s\n' "$(mako_running && echo 运行中 || echo 未运行)"
  printf 'dms      : %s\n' "$(dms_active && echo 运行中 || echo 未运行)"
}

case "${1:-toggle}" in
  waybar|dms) apply "$1" ;;
  toggle)
    if [[ "$(load_mode)" == dms ]]; then apply waybar; else apply dms; fi
    ;;
  restore) apply "$(load_mode)" ;;
  status|'') status ;;
  -h|--help) sed -n '2,12p' "$0" ;;
  *) say "用法: ${0##*/} {waybar|dms|toggle|restore|status}" >&2; exit 2 ;;
esac
