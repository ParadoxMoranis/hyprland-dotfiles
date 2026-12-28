#!/bin/bash
# 监听 Hyprland 显示器插拔事件，自动调用 monitor-switch.sh

SWITCH_SCRIPT="$HOME/.config/hypr/scripts/monitor-switch.sh"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/monitor-switch.lock"

handle() {
    case $1 in
        monitoradded*|monitorremoved*)
            sleep 0.5  # 等待显示器完全初始化
            # 手动切换进行中时跳过，避免按旧状态把刚打开的内置屏又关掉。
            exec 9>"$LOCK_FILE"
            if ! flock -n 9; then
                exec 9>&-
                return 0
            fi
            MONITOR_SWITCH_LOCKED=1 "$SWITCH_SCRIPT"
            exec 9>&-
            ;;
    esac
}

socat - "UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" | while read -r line; do
    handle "$line"
done
