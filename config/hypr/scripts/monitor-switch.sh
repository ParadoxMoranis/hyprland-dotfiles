#!/usr/bin/env bash

set -euo pipefail

# 自动切换显示器：有外接屏则拓展显示，无外接屏则仅用内置屏。
# monitor-menu.py 的外接独占模式通过运行时状态文件保持。
#
# Hyprland 0.55+ 的 Lua 配置下 `hyprctl keyword` / `hyprctl dispatch` 已失效
# （报 "keyword can't work with non-legacy parsers. Use eval." 但退出码为 0），
# 所有状态修改必须走 `hyprctl eval` + hl.monitor / hl.dsp。

INTERNAL="eDP-1"
THEME_SCRIPT="$HOME/.config/hypr/scripts/apply-theme.sh"
STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr-external-monitor-only"
LID_INHIBITOR="hypr-external-only-lid.service"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/monitor-switch.lock"

# 手动 --normal/--external-only 与 monitor-watch.sh 的自动调用可能并发，
# 后者会按状态文件重新关掉刚打开的内置屏，因此全局串行化。
exec 9>"$LOCK_FILE"
if [[ "${MONITOR_SWITCH_LOCKED:-}" != "1" ]]; then
    flock -w 10 9 || { printf '另一个显示器切换正在进行。\n' >&2; exit 1; }
    export MONITOR_SWITCH_LOCKED=1
fi

log() {
    printf '[%s] %s\n' "$(date '+%F %T')" "$*" >> "${XDG_RUNTIME_DIR:-/tmp}/monitor-switch.log"
}

hypr_eval() {
    local code="$1"
    local result
    result="$(hyprctl eval "$code" 2>&1 || true)"
    if [[ "$result" != ok* ]]; then
        log "eval failed: $code -> $result"
        printf '%s\n' "$result" >&2
        return 1
    fi
}

monitors_json() {
    hyprctl -j monitors all
}

# 外接屏不再写死：取第一个不是内置屏的输出。
detect_external() {
    python3 - <<'PY' "$(monitors_json)" "$INTERNAL"
import json
import sys

raw, internal = sys.argv[1], sys.argv[2]
monitors = json.loads(raw)
external = [m for m in monitors if m["name"] != internal]
if not external:
    raise SystemExit(1)
# 优先启用中的输出，其次按名称保证顺序稳定
external.sort(key=lambda m: (m["disabled"], m["name"]))
print(external[0]["name"])
PY
}

monitor_present() {
    python3 - <<'PY' "$(monitors_json)" "$1"
import json
import sys
names = {m["name"] for m in json.loads(sys.argv[1])}
raise SystemExit(0 if sys.argv[2] in names else 1)
PY
}

# 输出前当前逻辑尺寸与位置，供摆放外接屏使用。
monitor_geometry() {    python3 - <<'PY' "$(monitors_json)" "$1"
import json
import sys
for m in json.loads(sys.argv[1]):
    if m["name"] == sys.argv[2]:
        scale = float(m["scale"]) or 1.0
        print(f'{int(m["width"] / scale)}x{int(m["height"] / scale)} {m["x"]} {m["y"]}')
        break
else:
    raise SystemExit(1)
PY
}

monitor_scale() {
    python3 - <<'PY' "$(monitors_json)" "$1"
import json
import sys
for m in json.loads(sys.argv[1]):
    if m["name"] == sys.argv[2]:
        print(f"{float(m['scale']):g}")
        break
PY
}

# 最大分辨率下取最高刷新率，避免写死某个模式后在该屏上不合法。
best_mode() {
    python3 - <<'PY' "$(monitors_json)" "$1"
import json
import re
import sys

name = sys.argv[2]
mode_re = re.compile(r"^(\d+)x(\d+)@([\d.]+)Hz$")
for m in json.loads(sys.argv[1]):
    if m["name"] != name:
        continue
    modes = []
    for raw in m.get("availableModes") or []:
        match = mode_re.match(raw)
        if match:
            modes.append((int(match.group(1)), int(match.group(2)), float(match.group(3))))
    if not modes:
        raise SystemExit(1)
    width, height, refresh = max(modes, key=lambda item: (item[0] * item[1], item[2]))
    print(f"{width}x{height}@{refresh:.2f}")
    break
else:
    raise SystemExit(1)
PY
}

apply_monitor() {
    local output="$1" mode="$2" position="$3" scale="$4" transform="${5:-0}" disabled="${6:-false}"

    # 从禁用状态重新启用时，Hyprland 首次调用只应用 enabled 状态，mode /
    # position / scale 会被忽略，需要再下发一次。先记录下发前的状态。
    local was_disabled
    was_disabled="$(python3 - <<'PY' "$(monitors_json)" "$output"
import json
import sys
for m in json.loads(sys.argv[1]):
    if m["name"] == sys.argv[2]:
        print("true" if m["disabled"] else "false")
        break
PY
)"

    local code="hl.monitor({ output = '${output}', mode = '${mode}', position = '${position}', scale = ${scale}, transform = ${transform}, disabled = ${disabled} })"
    hypr_eval "$code" || return 1

    if [[ "$disabled" == "false" && "$was_disabled" == "true" ]]; then
        sleep 0.3
        hypr_eval "$code" || return 1
    fi
}

lid_inhibitor_active() {
    systemctl --user is-active --quiet "$LID_INHIBITOR" 2>/dev/null
}

# Before disabling a monitor, migrate its workspaces to the target monitor so
# Hyprland never renders a half-visible surface on the disabled output.
migrate_workspaces() {
    local from="$1" to="$2"
    local ws_id
    while IFS= read -r ws_id; do
        [[ -n "$ws_id" ]] || continue
        hypr_eval "hl.dispatch(hl.dsp.workspace.move({ workspace = ${ws_id}, monitor = '${to}' }))" || true
    done < <(hyprctl -j workspaces 2>/dev/null | python3 -c "
import json, sys
try:
    for w in json.load(sys.stdin):
        if w.get('monitor') == sys.argv[1]:
            print(w['id'])
except Exception:
    pass
" "$from" 2>/dev/null)
    sleep 0.1
}

apply_wallpaper() {
    sleep 0.5
    # 壁纸由 hyprpaper 管理，awww 已不再使用
    "$THEME_SCRIPT" --wallpaper-only --quiet || true
}

apply_normal_layout() {
    # 先清状态文件：monitor-watch.sh 会在显示器 hotplug 后按状态文件重跑
    # external-only，如果状态还在，刚打开的内置屏会被立刻再关掉。
    rm -f "$STATE_FILE"
    disable_lid_inhibitor

    if monitor_present "$INTERNAL"; then
        local internal_mode internal_scale
        internal_mode="$(best_mode "$INTERNAL")"
        internal_scale="$(monitor_scale "$INTERNAL")"
        apply_monitor "$INTERNAL" "$internal_mode" "0x0" "${internal_scale:-1}" 0 false
    fi

    if external="$(detect_external)"; then
        local external_mode x_offset
        external_mode="$(best_mode "$external")"
        # monitor_geometry 返回的已经是逻辑尺寸（物理尺寸 / 缩放），
        # 外接屏直接摆在内置屏右侧。
        x_offset="$(monitor_geometry "$INTERNAL" | cut -d' ' -f1 | cut -dx -f1 || echo 0)"
        apply_monitor "$external" "$external_mode" "${x_offset:-0}x0" 1 0 false
    fi
}

apply_external_only() {
    local external
    if ! external="$(detect_external)"; then
        printf '未检测到外接显示器，保持内置显示器启用。\n' >&2
        return 1
    fi
    if ! monitor_present "$external"; then
        printf '未检测到外接显示器，保持内置显示器启用。\n' >&2
        return 1
    fi

    # Configure the external output before touching the internal one so
    # Hyprland always has an active output for the current workspace.
    local external_mode
    external_mode="$(best_mode "$external")"
    apply_monitor "$external" "$external_mode" "0x0" 1 0 false

    # Move every workspace that lives on the internal screen to the external
    # screen before disabling it. Without this Hyprland keeps rendering a
    # partial surface on the soon-to-be-disabled output (the "half-screen" bug).
    migrate_workspaces "$INTERNAL" "$external"

    apply_monitor "$INTERNAL" "preferred" "0x0" 1 0 true
    mkdir -p "$(dirname "$STATE_FILE")"
    printf '1\n' > "$STATE_FILE"
}

enable_lid_inhibitor() {
    # A low-level lid inhibitor leaves manual suspend available and is
    # honored even with logind's LidSwitchIgnoreInhibited=yes.
    systemctl --user start "$LID_INHIBITOR"
}

disable_lid_inhibitor() {
    systemctl --user stop "$LID_INHIBITOR" 2>/dev/null || true
}

case "${1:-}" in
    --external-only)
        apply_external_only
        apply_wallpaper
        exit 0
        ;;
    --normal)
        apply_normal_layout
        apply_wallpaper
        exit 0
        ;;
    --lid-on)
        enable_lid_inhibitor
        exit 0
        ;;
    --lid-off)
        disable_lid_inhibitor
        exit 0
        ;;
    --)
        shift
        ;;
esac

# 检查外接显示器是否已连接（包含 disabled 状态）
if [[ -f "$STATE_FILE" ]] && detect_external >/dev/null 2>&1; then
    apply_external_only
elif detect_external >/dev/null 2>&1; then
    apply_normal_layout
else
    apply_normal_layout
fi

apply_wallpaper
