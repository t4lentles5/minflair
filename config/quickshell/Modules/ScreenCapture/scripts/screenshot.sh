#!/bin/bash

MODE="${1:-full}"

if [[ "$MODE" == region ]]; then
  [[ "$2" =~ ^-?[0-9]+,-?[0-9]+[[:space:]][1-9][0-9]*x[1-9][0-9]*$ ]] || exit 1
  selected_region="$2"
fi

play_sound() {
  local sound="/usr/share/sounds/freedesktop/stereo/screen-capture.oga"
  if [ -f "$sound" ]; then
    if command -v paplay &>/dev/null; then
      paplay "$sound" >/dev/null 2>&1 &
    elif command -v pw-play &>/dev/null; then
      pw-play "$sound" >/dev/null 2>&1 &
    fi
  fi
}

if [[ -n "${NIRI_SOCKET:-}" ]]; then
  delay=0.4
  case "$MODE" in
  full | area | select | window | region | ocr | clipboard) ;;
  window_delay | full_3s | full_delay | area_3s | 3s | area_delay) delay=${2:-3} ;;
  5s) delay=5 ;;
  *) exit 1 ;;
  esac

  # Let the capture menu release focus and finish closing.
  [[ "$delay" =~ ^[0-9]+$ || "$delay" == 0.4 ]] || delay=3
  sleep "$delay"

  if [[ "$MODE" == window || "$MODE" == window_delay ]]; then
    niri msg action screenshot-window || exit 1
    play_sound
    exit 0
  fi

  geometry=()
  case "$MODE" in
  region) geometry=(-g "$selected_region") ;;
  area | select | area_3s | 3s | area_delay | ocr | clipboard)
    geom=$(slurp -d) || exit 0
    [[ -n "$geom" ]] || exit 0
    sleep 0.2
    geometry=(-g "$geom")
    ;;
  esac

  set -o pipefail
  case "$MODE" in
  ocr)
    if result=$(grim "${geometry[@]}" - | tesseract stdin stdout -l eng+spa) &&
      [[ -n "$result" ]] && printf '%s\n' "$result" | wl-copy --type 'text/plain;charset=utf-8'; then
      play_sound
      qs ipc call osd showMessage "OCR" "Copied" "ocr" 2>/dev/null || true
    else
      qs ipc call osd showMessage "OCR" "No text copied" "ocr" 2>/dev/null || true
    fi
    ;;
  clipboard)
    grim "${geometry[@]}" - | wl-copy --type image/png || exit 1
    play_sound
    ;;
  *)
    dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
    mkdir -p "$dir" || exit 1
    filename="$dir/Shot-$(date +%Y-%m-%d-%H%M%S-%N).png"
    grim "${geometry[@]}" "$filename" || exit 1
    wl-copy --type image/png <"$filename" || exit 1
    play_sound
    ;;
  esac
  exit 0
fi

# Export essential environment variables for Wayland/Hyprland
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
if [ -z "$WAYLAND_DISPLAY" ]; then
  for sock in "$XDG_RUNTIME_DIR"/wayland-*; do
    if [ -S "$sock" ]; then
      export WAYLAND_DISPLAY=$(basename "$sock")
      break
    fi
  done
  export WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-0}
fi
export XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-Hyprland}

DIR="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
TIMESTAMP=$(date +%Y-%m-%d-%H%M%S)
FILENAME="$DIR/Shot-${TIMESTAMP}.png"

mkdir -p "$DIR"

# Ensure any dangling slurp instance is terminated
pkill -x slurp 2>/dev/null

copy_and_notify() {
  if [ -f "$FILENAME" ]; then
    wl-copy <"$FILENAME"
    play_sound
  fi
}

take_screenshot() {
  local target_mode="$1"

  case "$target_mode" in
  "full")
    sleep 0.3
    grim "$FILENAME" || return 1
    ;;

  "region")
    grim -g "$selected_region" "$FILENAME" || return 1
    ;;

  "area" | "select")
    local geom
    geom=$(slurp -d 2>/dev/null)
    if [ -z "$geom" ]; then
      return 1
    fi
    sleep 0.2
    grim -g "$geom" "$FILENAME" || return 1
    ;;

  "window")
    sleep 0.3
    local raw_json win_w win_h geom rounding
    raw_json=$(hyprctl activewindow -j 2>/dev/null)
    geom=$(echo "$raw_json" | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' 2>/dev/null)
    win_w=$(echo "$raw_json" | jq -r '.size[0]' 2>/dev/null)
    win_h=$(echo "$raw_json" | jq -r '.size[1]' 2>/dev/null)

    if [ -z "$geom" ] || [ "$geom" = "null" ] || [ -z "$win_w" ] || [ "$win_w" -le 0 ]; then
      return 1
    fi

    grim -g "$geom" "$FILENAME" || return 1

    rounding=$(hyprctl getoption decoration:rounding 2>/dev/null | awk '/int:/ {print $2}')
    rounding=${rounding:-10}

    local conv_cmd="convert"
    if command -v magick &>/dev/null; then
      conv_cmd="magick"
    fi

    if command -v "$conv_cmd" &>/dev/null; then
      "$conv_cmd" "$FILENAME" \
        \( +clone \
        -alpha extract \
        -fill black -colorize 100 \
        -fill white \
        -draw "roundrectangle 0,0 $((win_w - 1)),$((win_h - 1)) ${rounding},${rounding}" \
        \) \
        -alpha off \
        -compose CopyOpacity \
        -composite \
        PNG32:"$FILENAME" 2>/dev/null || true
    fi
    ;;

  *)
    return 1
    ;;
  esac

  return 0
}

case "$MODE" in
"area_3s" | "3s" | "area_delay")
  delay=3
  if [ -n "$2" ] && [[ "$2" =~ ^[0-9]+$ ]]; then
    delay="$2"
  fi
  sleep "$delay"
  if take_screenshot "area"; then
    copy_and_notify
  fi
  ;;

"window_delay")
  delay=${2:-3}
  [[ "$delay" =~ ^[0-9]+$ ]] || delay=3
  sleep "$delay"
  if take_screenshot "window"; then
    copy_and_notify
  fi
  ;;

"full_3s" | "full_delay" | "5s")
  delay=3
  if [ "$MODE" = "5s" ]; then
    delay=5
  elif [ -n "$2" ] && [[ "$2" =~ ^[0-9]+$ ]]; then
    delay="$2"
  fi
  sleep "$delay"
  if take_screenshot "full"; then
    copy_and_notify
  fi
  ;;

"clipboard")
  geom=$(slurp -d 2>/dev/null)
  if [ -n "$geom" ]; then
    sleep 0.2
    grim -g "$geom" - | wl-copy --type image/png
    play_sound
  fi
  ;;

"ocr")
  geom=$(slurp -d 2>/dev/null)
  if [ -n "$geom" ]; then
    sleep 0.2
    temp_ocr="/tmp/ocr_temp_${TIMESTAMP}.png"
    grim -g "$geom" "$temp_ocr" 2>/dev/null
    if [ -f "$temp_ocr" ]; then
      tesseract "$temp_ocr" stdout -l eng+spa 2>/dev/null | wl-copy
      qs ipc call osd showMessage "OCR" "Copied" "ocr" 2>/dev/null || true
      rm -f "$temp_ocr"
      play_sound
    fi
  fi
  ;;

*)
  if take_screenshot "$MODE"; then
    copy_and_notify
  fi
  ;;
esac
