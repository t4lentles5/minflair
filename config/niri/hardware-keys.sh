#!/usr/bin/env bash

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
system_scripts="$config_home/quickshell/Scripts/system"

osd() {
  qs ipc call osd "$@" 2>/dev/null || true
}

case "${1:-}" in
volume-up | volume-down | volume-mute | mic-mute)
  target=@DEFAULT_AUDIO_SINK@
  display=showVolume
  case "$1" in
  volume-up) wpctl set-volume "$target" 5%+ -l 1.0 || exit 1 ;;
  volume-down) wpctl set-volume "$target" 5%- || exit 1 ;;
  volume-mute) wpctl set-mute "$target" toggle || exit 1 ;;
  mic-mute)
    target=@DEFAULT_AUDIO_SOURCE@
    display=showMic
    wpctl set-mute "$target" toggle || exit 1
    ;;
  esac
  info=$(wpctl get-volume "$target") || exit 1
  value=$(awk '$1 == "Volume:" {printf "%.0f", $2 * 100}' <<<"$info")
  [[ -n "$value" ]] || exit 1
  muted=false
  [[ "$info" == *"[MUTED]"* ]] && muted=true
  osd "$display" "$value" "$muted"
  ;;
brightness-up | brightness-down)
  # Serialize the relative change across repeated key presses.
  exec 9>"${XDG_RUNTIME_DIR:?}/minflair-niri-brightness.lock" || exit 1
  flock -w 1 9 || exit 1
  current=$(bash "$system_scripts/brightness.sh" get) || exit 1
  [[ "$current" =~ ^[0-9]+$ ]] || exit 1
  if [[ "$1" == brightness-up ]]; then
    target=$((current + 5))
    ((target > 100)) && target=100
  else
    target=$((current - 5))
    ((target < 5)) && target=5
    ((target > current)) && target=$current
  fi
  if ((target != current)); then
    bash "$system_scripts/brightness.sh" set "$target" || exit 1
  fi
  value=$(bash "$system_scripts/brightness.sh" get) || exit 1
  osd showBrightness "$value"
  ;;
play-pause | stop | previous | next)
  playerctl "$1" || exit 1
  status=$(playerctl status) || exit 1
  case "$status" in
  Playing)
    title=$(playerctl metadata title 2>/dev/null)
    osd showMessage "Now Playing" "${title:-Playing}" "music"
    ;;
  Paused | Stopped) osd showMessage "Media" "$status" "music" ;;
  esac
  ;;
touchpad)
  if message=$(python3 "$system_scripts/niri_settings.py" --touchpad "${2:-toggle}"); then
    osd showMessage "Touchpad" "$message" "touchpad"
  else
    osd showMessage "Touchpad" "Could not change state" "touchpad"
    exit 1
  fi
  ;;
*) exit 2 ;;
esac
