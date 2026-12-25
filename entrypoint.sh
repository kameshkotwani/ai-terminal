#!/usr/bin/env bash
# Bring up the desktop, but never block the shell if it fails.
start-desktop || echo "Desktop failed to start; continuing without it." >&2
exec "$@"
