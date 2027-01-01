#!/bin/sh
# Keep the capacity|status|AC protocol used by SystemInfoService.
capacity=0
status=Unknown
ac=0
for supply in /sys/class/power_supply/*; do
  [ -d "$supply" ] || continue
  # Peripheral batteries report Device. Laptop batteries may omit scope.
  if IFS= read -r scope 2>/dev/null <"$supply/scope" && [ "$scope" = Device ]; then
    continue
  fi
  IFS= read -r type 2>/dev/null <"$supply/type" || type=
  case "$type" in
  Mains | USB | AC)
    if read -r online 2>/dev/null <"$supply/online" && [ "$online" = 1 ]; then
      ac=1
    fi
    continue
    ;;
  esac
  [ "$type" = Battery ] || [ -f "$supply/capacity" ] || continue
  if read -r present 2>/dev/null <"$supply/present" && [ "$present" = 0 ]; then
    continue
  fi
  if read -r value 2>/dev/null <"$supply/capacity" && [ -n "$value" ]; then
    capacity=$value
  fi
  if IFS= read -r value 2>/dev/null <"$supply/status" && [ -n "$value" ]; then
    status=$value
  fi
done
if [ "$capacity" = 0 ] && [ "$status" = Unknown ]; then
  status="No battery"
fi
printf '%s|%s|%s\n' "$capacity" "$status" "$ac"
