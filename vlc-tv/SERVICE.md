## `~/.config/systemd/user/starttv.service`

```
[Unit]
Description=Start TV via VLC
After=graphical-session.target pipewire.service wireplumber.service
Wants=graphical-session.target

[Service]
Type=oneshot
#Environment=XDG_RUNTIME_DIR=/run/user/1000
#Environment=DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
#Environment=WAYLAND_DISPLAY=wayland-0
#Environment=DISPLAY=:0
# XWayland 강제가 필요할 때만 주석 해제
# Environment=QT_QPA_PLATFORM=xcb
ExecStart=/home/dgkim/bin/starttv.sh
StandardOutput=journal
StandardError=journal
```

## `~/.config/systemd/user/starttv.timer`

```
[Unit]
Description=Run starttv daily at 05:50

[Timer]
OnCalendar=*-*-* 05:50:00
Persistent=true
Unit=starttv.service

[Install]
WantedBy=timers.target
```

## 적용 및 확인

```
mkdir -p ~/.config/systemd/user
systemctl --user daemon-reload
systemctl --user enable --now starttv.timer
systemctl --user list-timers --all | grep starttv
```

