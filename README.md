# Moranis Desktop Dotfiles

一套从日常使用配置整理出的 Arch Linux 桌面环境，以 Hyprland 为核心，包含 Waybar、Rofi、Kitty、Mako、GTK 样式、fcitx5 拼音、窗口和显示器脚本，以及当前使用的壁纸。

## 快速安装

```bash
git clone https://github.com/ParadoxMoranis/hyprland-dotfiles.git
cd hyprland-dotfiles
./install.sh --dry-run
./install.sh
```

安装器会先安装 Arch 官方仓库软件，再部署配置，并把同名的已有配置完整备份到：

```text
~/.local/state/desktop-dotfiles/backups/<timestamp>/
```

可使用 `./install.sh --skip-packages` 只部署配置。完整的桌面应用与部分媒体功能会尝试使用本机的 `paru` 或 `yay` 安装 AUR 包。未找到 AUR helper 时会保留其余安装并提示跳过的包。

当前配置以 Hyprland 0.55 及更新版本的 Lua 配置为入口。安装后可用 `Hyprland --config ~/.config/hypr/hyprland.lua` 启动，或把同一参数加到你使用的登录器会话命令中。`hyprland.conf` 保留给仍支持旧式配置语法的版本。安装器不会替你更换显示管理器或改写固件启动项。

## 快捷键

| 按键 | 动作 |
| --- | --- |
| `Super + Enter` | 打开 Kitty |
| `Super + D` | Rofi 应用启动器 |
| `Super + R` | Rofi 命令启动器 |
| `Super + E` | 打开 Yazi 文件管理器 |
| `Super + Q` | 关闭当前窗口 |
| `Super + L` | 锁屏 |
| `Super + V` | 剪贴板历史 |
| `Super + H` | 快捷键帮助 |
| `Super + 数字` | 切换工作区 |
| `Super + Shift + 数字` | 将窗口移动到工作区 |
| 音量和亮度键 | 调整音量和亮度 |

完整绑定可运行 `~/.config/hypr/show_keybinds.sh` 查看。

## 配置内容

```text
config/hypr/       Hyprland 主配置、锁屏、主题及维护脚本
config/waybar/     Waybar 布局、样式与媒体模块
config/rofi/       启动器和菜单主题
config/kitty/      Kitty 终端与主题
config/mako/       通知样式
config/fcitx5/     中文拼音和输入行为
config/gtk-3.0/    GTK 3 外观
config/gtk-4.0/    GTK 4 外观
config/dms/        DMS 浏览器样式和插件版本引用
wallpapers/        当前使用的壁纸
```

`hyprland.lua` 是 Hyprland 0.55 及更新版本的配置入口。`hyprland.conf` 是供较旧 Hyprland 版本使用的旧式配置。Waybar、Mako、fcitx5 和经过筛选的 DMS 浏览器样式会由安装器部署。

显示器规则从实际可用模式自动选择。显示器切换脚本会对内置屏幕和外接屏幕进行重新排列。壁纸切换、截图、剪贴板、音量和亮度使用独立脚本。

## 依赖

完整安装会安装 Hyprland、Waybar、Kitty、Rofi、Mako、PipeWire、GTK portal、fcitx5 中文拼音，以及截图和剪贴板工具。FlClash、CC Switch 和 Waylyrics 是可选 AUR 应用。基础桌面不要求这些 AUR 应用可用。

## 隐私和内容范围

仓库不包含剪贴板内容、账号令牌、密码、私人书签、应用运行数据、编辑器代理状态、历史配置备份、DMS 第三方插件源码或 `~/.config/dms/settings.json`。AUR 构建缓存和本机安装清单也不提交。

图片文件只包含本机当前选用的壁纸。壁纸著作权仍归原作者或权利人，见 [ASSET-NOTICES.md](ASSET-NOTICES.md)。其余原创安装脚本和配置按 MIT License 发布。
