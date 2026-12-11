#!/usr/bin/env bash

# Wait for the compositor to confirm the lock before swayidle allows sleep.
if timeout 2s sh -c '
    qs ipc call lockScreen lock >/dev/null || exit 1
    while :; do
        status=$(qs ipc call lockScreen status) || exit 1
        if [ "$status" = secure ]; then
            exit 0
        fi
        sleep 0.1
    done
'; then
  exit 0
fi

# The fallback also waits until it has locked the session before it detaches.
exec swaylock --daemonize
