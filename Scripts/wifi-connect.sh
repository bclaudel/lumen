#!/bin/sh
# Connect to a secured Wi-Fi network with the password read from stdin.
#
# nmcli reuses the key saved in an existing profile for the network instead of
# reading the new password, so a profile left behind by a failed attempt would
# keep the rejected key forever. Remove profiles for this SSID that never
# connected, then let nmcli create a fresh one from the password.

ssid=$1
[ -n "$ssid" ] || { echo "No network name given." >&2; exit 1; }

profiles=$(nmcli -t --escape no -f UUID,TYPE,TIMESTAMP connection show </dev/null) \
    || { echo "Could not list saved networks." >&2; exit 1; }

for profile in $profiles; do
    IFS=: read -r uuid type timestamp <<EOF
$profile
EOF
    [ "$type" = 802-11-wireless ] && [ "$timestamp" = 0 ] || continue
    profile_ssid=$(nmcli --escape no -g 802-11-wireless.ssid connection show uuid "$uuid" \
        </dev/null) || continue
    [ "$profile_ssid" = "$ssid" ] || continue
    nmcli connection delete uuid "$uuid" </dev/null >/dev/null \
        || { echo "Could not remove the previous attempt for $ssid." >&2; exit 1; }
done

exec nmcli --ask device wifi connect "$ssid"
