# 3. Install Plasmoid Front-End locally
echo "=== Installing Plasmoid Front-End ==="
kpackagetool6 --type Plasma/Applet --remove org.kde.deadlinecountdown 2>/dev/null || true
kpackagetool6 --type Plasma/Applet --install .
echo "=== Restarting Plasma ==="
kquitapp6 plasmashell || killall plasmashell || true
systemctl restart --user plasma-plasmashell || setsid plasmashell >/dev/null 2>&1 &
