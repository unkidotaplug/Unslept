#!/bin/bash
set -euo pipefail

label="com.unslept.app.sleepd"

/usr/bin/pmset disablesleep 0 || true
/bin/launchctl bootout "system/$label" >/dev/null 2>&1 || true
/bin/launchctl disable "system/$label" >/dev/null 2>&1 || true
/bin/rm -f "/Library/LaunchDaemons/$label.plist"
/bin/rm -f "/Library/PrivilegedHelperTools/$label"
