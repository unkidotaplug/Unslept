#!/bin/bash
set -euo pipefail

source_binary="$1"
label="com.unslept.app.sleepd"
helper_dir="/Library/PrivilegedHelperTools"
helper_path="$helper_dir/$label"
plist_path="/Library/LaunchDaemons/$label.plist"
temporary_plist="$(/usr/bin/mktemp /tmp/unslept-launchd.XXXXXX)"
trap '/bin/rm -f "$temporary_plist"' EXIT

/bin/mkdir -p "$helper_dir"
/usr/sbin/chown root:wheel "$helper_dir"
/bin/chmod 755 "$helper_dir"
/usr/bin/install -o root -g wheel -m 755 "$source_binary" "$helper_path"

/bin/cat > "$temporary_plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.unslept.app.sleepd</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Library/PrivilegedHelperTools/com.unslept.app.sleepd</string>
    </array>
    <key>MachServices</key>
    <dict>
        <key>com.unslept.app.sleepd</key>
        <true/>
    </dict>
    <key>RunAtLoad</key>
    <true/>
</dict>
</plist>
PLIST

/usr/sbin/chown root:wheel "$temporary_plist"
/bin/chmod 644 "$temporary_plist"

/bin/launchctl bootout "system/$label" >/dev/null 2>&1 || true
/usr/bin/install -o root -g wheel -m 644 "$temporary_plist" "$plist_path"
/bin/launchctl enable "system/$label"
/bin/launchctl bootstrap system "$plist_path"
