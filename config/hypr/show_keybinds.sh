#!/usr/bin/env bash
# Hyprland 快捷键列表：从实际生效的配置（hyprland.lua）实时解析
# 改绑定后自动同步，不需要维护两份列表
set -uo pipefail

DIR="${HOME}/.config/hypr"
CONF=""
for cand in "$DIR/hyprland.lua" "$DIR/hyprland.conf"; do
  [[ -f "$cand" ]] && { CONF="$cand"; break; }
done

THEME="$HOME/.config/rofi/themes/monochrome.rasi"

python3 - "$CONF" <<'PY' | rofi -dmenu -i -p "快捷键" \
      -theme "$THEME" \
      -theme-str 'window {width: 54%; height: 80%;}' \
      -theme-str 'listview {lines: 36;}' \
      -theme-str 'element-text {horizontal-align: 0;}' \
      -no-custom
import re, sys
from pathlib import Path

conf = Path(sys.argv[1])
src = conf.read_text(errors='replace')
is_lua = conf.suffix == '.lua'

def lua_str(s):
    """取 Lua 字符串 / 变量名，转成可读文本"""
    s = s.strip()
    m = re.fullmatch(r'"((?:[^"\\]|\\.)*)"', s)
    if m:
        return m.group(1).replace('\\"', '"')
    m = re.fullmatch(r"'((?:[^'\\]|\\.)*)'", s)
    if m:
        return m.group(1)
    return s  # 变量名，如 terminal / menu

# ── 命令 → 中文 ──────────────────────────────────────────────────────────────
LABELS = [
    ('show_keybinds',      '显示快捷键列表'),
    ('bar-switch',         '切换状态栏 waybar / Dux Shell'),
    ('pinned-clipboard',   '固定剪贴板条目'),
    ('cliphist',           '剪贴板历史'),
    ('monitor-menu',       '显示器设置'),
    ('audio-device-menu',  '音频设备切换'),
    ('area-satty',         '截选区并编辑'),
    ('area-copy',          '截选区并复制'),
    ('area-save',          '截选区并保存'),
    ('full-copy',          '截全屏并复制'),
    ('full-satty',         '截全屏并保存'),
    ('hyprlock',           '锁屏'),
    ('hibernate',          '休眠'),
    ('rofi -show drun',    '应用启动器'),
    ('wpctl set-volume -l 1', '音量 +'),
    ('wpctl set-volume',   '音量 −'),
    ('DEFAULT_AUDIO_SINK', '静音切换'),
    ('DEFAULT_AUDIO_SOURCE', '麦克风静音'),
    ('set 5%+',            '亮度 +'),
    ('set 5%-',            '亮度 −'),
    ('playerctl next',     '下一首'),
    ('playerctl previous', '上一首'),
    ('play-pause',         '播放 / 暂停'),
]
VARLABEL = {'terminal': '打开终端', 'fileManager': '文件管理器', 'menu': '主菜单'}

def label_cmd(cmd):
    if cmd in VARLABEL:
        return VARLABEL[cmd]
    for k, v in LABELS:
        if k in cmd:
            return v
    return None

DIRS = {'left': '左', 'right': '右', 'up': '上', 'down': '下'}

def describe(dsp):
    d = dsp.strip()
    if d.startswith('hl.dsp.exec_cmd('):
        inner = d[len('hl.dsp.exec_cmd('):-1]
        cmd = lua_str(inner)
        return label_cmd(cmd) or cmd[:48]
    rules = [
        (r'window\.close',            '关闭当前窗口'),
        (r'hl\.dsp\.exit',            '退出 Hyprland'),
        (r'window\.pseudo',           '伪平铺模式'),
        (r'layout\("togglesplit"\)',  '切换分割方向'),
        (r'window\.fullscreen',       '全屏 / 取消全屏'),
        (r'window\.drag',             '拖动移动窗口'),
        (r'window\.resize',           '拖动调整窗口大小'),
    ]
    for pat, txt in rules:
        if re.search(pat, d):
            return txt
    m = re.search(r'focus\(\{\s*direction\s*=\s*"(\w+)"', d)
    if m:
        return f'焦点移到{DIRS.get(m[1], m[1])}'
    if 'toggle_special' in d:
        return '切换特殊工作区'
    if re.search(r'workspace\s*=\s*"special:', d):
        return '移到特殊工作区'
    m = re.search(r'workspace\s*=\s*"e([+-])1"', d)
    if m:
        return '下一个工作区' if m[1] == '+' else '上一个工作区'
    m = re.search(r'workspace\s*=\s*([\w]+)', d)
    if m:
        w = m[1]
        if w == 'i':
            w = '@WS@'   # 循环占位，稍后展开
        if 'window.move' in d:
            return f'移动窗口到工作区 {w}'
        return f'切换到工作区 {w}'
    return d[:48]

# ── 键位表达式 → 可读组合 ────────────────────────────────────────────────────
MODNAME = {'mainMod': 'Super', 'SUPER': 'Super', 'SHIFT': 'Shift', 'CTRL': 'Ctrl', 'ALT': 'Alt'}
KEYNAME = {'RETURN': 'Enter', 'minus': '-', 'PRINT': 'Print',
           'mouse:272': '左键', 'mouse:273': '右键',
           'mouse_down': '滚轮下', 'mouse_up': '滚轮上'}

def keyexpr(expr):
    e = expr.strip()
    # mainMod .. " + SHIFT + " .. key  → 循环变量，用占位符
    m = re.match(r'mainMod\s*\.\.\s*"(.*?)"\s*\.\.\s*(\w+)\s*$', e)
    if m:
        parts = ['Super']
        for tok in m.group(1).split('+'):
            tok = tok.strip()
            if tok:
                parts.append(MODNAME.get(tok, KEYNAME.get(tok, tok)))
        parts.append('@WS@')
        return '+'.join(parts)
    # mainMod .. " + SHIFT + Z"  →  SUPER + SHIFT + Z
    m = re.match(r'mainMod\s*\.\.\s*"(.*)"', e)
    if m:
        parts = ['Super']
        rest = m.group(1)
        for tok in rest.split('+'):
            tok = tok.strip()
            if tok:
                parts.append(MODNAME.get(tok, KEYNAME.get(tok, tok)))
        return '+'.join(parts)
    # 纯字符串键
    s = lua_str(e)
    parts = []
    for tok in s.split('+'):
        tok = tok.strip()
        if not tok:
            continue
        parts.append(MODNAME.get(tok, KEYNAME.get(tok, tok if len(tok) > 1 else tok.upper())))
    return '+'.join(parts)

# ── 提取 hl.bind(...) ────────────────────────────────────────────────────────
binds = []
if is_lua:
    i = 0
    n = len(src)
    while True:
        j = src.find('hl.bind(', i)
        if j < 0:
            break
        k = j + len('hl.bind(')
        depth, in_str, quote, esc = 1, False, '', False
        while k < n and depth > 0:
            c = src[k]
            if in_str:
                if esc:
                    esc = False
                elif c == '\\':
                    esc = True
                elif c == quote:
                    in_str = False
            else:
                if c in '"\'':
                    in_str, quote = True, c
                elif c == '(':
                    depth += 1
                elif c == ')':
                    depth -= 1
            k += 1
        body = src[j + len('hl.bind('):k - 1]
        i = k  # 推进，否则会一直匹配同一个 hl.bind(
        # 顶层逗号分割
        args, cur, d2, ins, q2, es = [], '', 0, False, '', False
        for c in body:
            if ins:
                cur += c
                if es:
                    es = False
                elif c == '\\':
                    es = True
                elif c == q2:
                    ins = False
                continue
            if c in '"\'':
                ins, q2 = True, c
                cur += c
            elif c in '([{':
                d2 += 1
                cur += c
            elif c in ')]}':
                d2 -= 1
                cur += c
            elif c == ',' and d2 == 0:
                args.append(cur)
                cur = ''
            else:
                cur += c
        if cur.strip():
            args.append(cur)
        if len(args) >= 2:
            binds.append((keyexpr(args[0]), describe(args[1])))
else:
    pat = re.compile(r'^\s*bind[a-z]*\s*=\s*(.*)$')
    for line in src.splitlines():
        m = pat.match(line)
        if not m:
            continue
        parts = [p.strip() for p in m[1].split('#')[0].split(',')]
        if len(parts) < 3:
            continue
        mods = parts[0].replace('$mainMod', 'SUPER').upper()
        ml = [MODNAME[t] for t in ('SUPER', 'CTRL', 'ALT', 'SHIFT') if t in mods]
        key = KEYNAME.get(parts[1], parts[1])
        combo = '+'.join(ml + [key])
        binds.append((combo, describe('hl.dsp.' + parts[2] + '(' + ','.join(parts[3:]) + ')')))

# ── 展开工作区循环 ───────────────────────────────────────────────────────────
expanded = []
for combo, desc in binds:
    if '@WS@' in desc or '@WS@' in combo:
        for w in list(range(1, 10)) + [0]:
            expanded.append((combo.replace('@WS@', str(w)), desc.replace('@WS@', str(w))))
    else:
        expanded.append((combo, desc))

# ── 分组 ─────────────────────────────────────────────────────────────────────
CATS = [
    ('📸 截图', lambda c, d: '截' in d),
    ('🎵 媒体与音量', lambda c, d: c.startswith('XF86')),
    ('🎚️  系统控制', lambda c, d: d in ('锁屏', '休眠', '退出 Hyprland', '显示快捷键列表', '切换状态栏 waybar / Dux Shell')),
    ('🪟 窗口管理', lambda c, d: d in ('关闭当前窗口', '伪平铺模式', '切换分割方向', '全屏 / 取消全屏',
                                       '拖动移动窗口', '拖动调整窗口大小')),
    ('🧭 焦点与工作区', lambda c, d: d.startswith('焦点') or '工作区' in d),
    ('🚀 应用与工具', lambda c, d: True),
]

out = ['━━━ 🎯 Hyprland 快捷键 ━━━', '']
seen = set()
for name, test in CATS:
    rows = []
    for combo, desc in expanded:
        if combo in seen or not test(combo, desc):
            continue
        rows.append((combo, desc))
    if not rows:
        continue
    out.append(name)
    for combo, desc in rows:
        seen.add(combo)
        out.append(f'  {combo:<26} {desc}')
    out.append('')

out.append('━━━━━━━━━━━━━━━━━━━━━━━━━')
out.append(f'来源：{conf.name}（自动生成，改绑定即同步）')
out.append('提示：ESC 关闭')
print('\n'.join(out))
PY
