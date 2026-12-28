# 86zZh

Arch Linux + niri + DMS + kitty + fish + yazi 配置记录。

## 1. 包

```fish
sudo pacman -S --needed niri greetd dux-shell dux-greeter-bin \
  kitty fish yazi fd fzf zoxide resvg imagemagick ffmpeg 7zip jq poppler ripgrep \
  wl-clipboard xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-gnome \
  gnome-keyring gvfs gvfs-smb python-dbus python-gobject ttf-nerd-fonts-symbols
sudo pacman -S xdg-desktop-portal-termfilechooser
```

`xdg-desktop-portal-termfilechooser` 在 archlinuxcn/AUR。`nautilus` 会被 `xdg-desktop-portal-gnome` 拉进来，保留给录屏；默认文件管理器不使用它。

Yazi 26.9.1 的 chooser 写入 `search://` 虚拟 URL。两种处理方式：

- 装 `archlinuxcn/yazi-git`，wrapper 用 `--chooser-file="path:$out"` / `--cwd-file="path:$out.1"`。
- 用稳定版，把 `files/termfilechooser-yazi-wrapper.sh` 放到 `~/.config/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh`。

## 2. DMS + greetd

`dms setup` 或 DMS 设置界面生成：

- `~/.config/dms/settings.json`
- `~/.config/niri/dms/{colors,layout,alttab,binds,outputs,cursor,input,windowrules}.kdl`

`~/.config/niri/config.kdl` 末尾 include：

```kdl
include optional=true "dms/colors.kdl"
include optional=true "dms/layout.kdl"
include optional=true "dms/alttab.kdl"
include optional=true "dms/binds.kdl"
include optional=true "dms/outputs.kdl"
include optional=true "dms/cursor.kdl"
include optional=true "dms/input.kdl"
```

Greeter 用 DMS Greeter 安装向导写入 `/etc/greetd/config.toml`，命令：

```text
/usr/bin/dms-greeter --command niri --cache-dir /var/cache/dms-greeter -C /etc/greetd/niri/config.kdl
```

`dms/*.kdl` 自动生成，不手改。

## 3. Portal

`~/.config/xdg-desktop-portal/niri-portals.conf`：

```ini
[preferred]
default=gnome;gtk;
org.freedesktop.impl.portal.Access=gtk;
org.freedesktop.impl.portal.FileChooser=termfilechooser;
org.freedesktop.impl.portal.Notification=gtk;
org.freedesktop.impl.portal.Secret=gnome-keyring;
```

`~/.config/xdg-desktop-portal-termfilechooser/config`：

```ini
[filechooser]
cmd=yazi-wrapper.sh
default_dir=$HOME
env=TERMCMD=kitty --class termfilechooser --title termfilechooser -o confirm_os_window_close=0
open_mode=suggested
save_mode=last
```

```fish
systemctl --user restart xdg-desktop-portal.service
systemctl --user restart xdg-desktop-portal-termfilechooser.service
```

## 4. 全部走 Yazi

`files/` 里的文件复制到对应路径：

```fish
install -Dm755 files/local-bin/* ~/.local/bin/
install -Dm644 files/applications/yazi.desktop ~/.local/share/applications/yazi.desktop
install -Dm644 files/dbus-services/org.freedesktop.FileManager1.service \
  ~/.local/share/dbus-1/services/org.freedesktop.FileManager1.service
install -Dm755 files/termfilechooser-yazi-wrapper.sh \
  ~/.config/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
```

默认处理器：

```fish
xdg-mime default yazi.desktop inode/directory
xdg-mime default yazi.desktop x-scheme-handler/file
systemctl --user reload dbus-broker.service
```

文件说明：

- `yazi-shell`：运行 yazi，退出后进入 fish，并停在 yazi 退出时的目录。
- `yazi-open`：处理路径和 `file://`，用 `kitty --class yazi -o confirm_os_window_close=0` 启动 `yazi-shell`。
- `yazi-filemanager1`：`org.freedesktop.FileManager1` 服务，转给 `yazi-open`。
- `nautilus-for-wechat`：只给微信用的 `nautilus` 替代命令。

## 5. niri / 快捷键 / kitty / fish

`~/.config/niri/config.kdl` 加入：

```kdl
window-rule {
    match app-id=r#"^termfilechooser$"#
    open-floating true
    default-column-width { proportion 0.65; }
    default-window-height { proportion 0.75; }
    draw-border-with-background false
}

window-rule {
    match app-id=r#"^(kitty|yazi|termfilechooser)$"#
    background-effect {
        blur true
        xray false
    }
}
```

`Super+E`：

```fish
dms keybinds set niri "Mod+E" \
  "spawn kitty --class yazi -o confirm_os_window_close=0 -d /home/zzh -e /home/zzh/.local/bin/yazi-shell" \
  --desc "Yazi"
```

`~/.config/kitty/kitty.conf` 主要项：

```conf
background_opacity 0.75
background_blur 32
cursor_shape block
shell_integration no-cursor
include dank-tabs.conf
include dank-theme.conf
```

`~/.config/fish/config.fish`：

```fish
function y
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    command yazi $argv --cwd-file="$tmp"
    if read -z cwd < "$tmp"; and [ "$cwd" != "$PWD" ]; and test -d "$cwd"
        builtin cd -- "$cwd"
    end
    command rm -f -- "$tmp"
end

set -gx EDITOR vim
```

## 6. 系统补丁

`/etc/pam.d/greetd`，在 `auth include system-local-login` 后：

```text
auth    optional    pam_gnome_keyring.so
```

在 `session include system-local-login` 后：

```text
session optional    pam_gnome_keyring.so auto_start
```

指纹登录没有密码，不触发 `pam_gnome_keyring`；密码登录才会自动解锁。

微信“在文件夹显示”会直接调用 `nautilus --select`。只给微信加 PATH：

```fish
mkdir -p ~/.local/share/wechat-shim
ln -sf ~/.local/bin/nautilus-for-wechat ~/.local/share/wechat-shim/nautilus
```

DMS 编辑微信应用 → 环境变量：

```text
PATH=/home/zzh/.local/share/wechat-shim:/home/zzh/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/bin:/bin
```

## 手写 / 生成

手写：

- `~/.config/niri/config.kdl` 里的 window-rule
- `~/.config/xdg-desktop-portal/niri-portals.conf`
- `~/.config/xdg-desktop-portal-termfilechooser/config`
- `~/.config/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh`
- `~/.local/bin/yazi-shell`
- `~/.local/bin/yazi-open`
- `~/.local/bin/yazi-filemanager1`
- `~/.local/bin/nautilus-for-wechat`
- `~/.local/share/applications/yazi.desktop`
- `~/.local/share/dbus-1/services/org.freedesktop.FileManager1.service`
- `~/.config/kitty/kitty.conf`
- `~/.config/fish/config.fish`
- `/etc/pam.d/greetd` 两行

生成：

- `~/.config/niri/dms/*.kdl`：DMS
- `~/.config/kitty/dank-tabs.conf`、`dank-theme.conf`：DMS
- `~/.config/dms/settings.json`、`~/.local/state/dms/session.json`：DMS
- `~/.config/mimeapps.list`：`xdg-mime`
- `/etc/greetd/config.toml`：DMS Greeter
