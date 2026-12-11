#!/usr/bin/env bash

result=$(niri msg --json pick-color) || exit 1
[[ "$result" == null ]] && exit 0

channels=$(jq -er '
    .rgb | select(type == "array" and length == 3)
    | map(. * 255 | round)
    | @tsv
' <<<"$result") || exit 1

read -r red green blue <<<"$channels"
printf -v hex '#%02X%02X%02X' "$red" "$green" "$blue"
exec wl-copy --type text/plain "$hex"
