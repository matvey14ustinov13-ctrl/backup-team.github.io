import os
import re
import sys

# The build script generates these files in .build/profile/airootfs, so they
# legitimately do not exist in the checked-in profile/airootfs source tree.
GENERATED = {
    "/etc/issue",
    "/etc/issue.zynx",
    "/etc/xdg/mimeapps.list",
    "/usr/local/bin/zynx-gui",
    "/usr/share/backgrounds/zynx/zynx-wallpaper.png",
}

base = sys.argv[1] if len(sys.argv) > 1 else "profile/airootfs"
text = open("profile/profiledef.sh", encoding="utf-8").read()
paths = re.findall(r'\["([^"]+)"\]', text)
missing = []
for path in paths:
    if path in GENERATED and base == "profile/airootfs":
        continue
    fs = os.path.join(base, path.lstrip("/"))
    if not os.path.exists(fs):
        missing.append(path)
print(f"base={base} checked={len(paths)} MISSING {len(missing)}")
for path in missing:
    print(path)
