#!/bin/sh
# Salsa installer for a-Shell / a-Shell mini.
#   curl -fsSL https://jaycetheog081-ux.github.io/salsa/install.sh | sh
# Installs the Salsa Python package into ~/Documents/.salsa/app/salsa and the
# `salsa` command into ~/Documents/bin. Run it again to update.
# Based on the install flow used by BariStore and siboot X (MIT).

if [ "$TERM_PROGRAM" != "a-Shell" ]; then
  echo "Salsa Installer runs in a-Shell or a-Shell mini (free on the App Store)."
  echo "Open one of them and run this line there:"
  echo "  curl -fsSL https://jaycetheog081-ux.github.io/salsa/install.sh | sh"
  exit 0
fi

DOCS="$HOME/Documents"
TARBALL="${SALSA_TARBALL:-https://codeload.github.com/jaycetheog081-ux/salsa/tar.gz/refs/heads/main}"
APP="$DOCS/.salsa/app"
WORK="$DOCS/.salsa/install"

ok=1
rm -rf "$WORK"
if ! mkdir -p "$WORK" "$DOCS/bin" 2>/dev/null; then
  echo "Cannot write in $DOCS."
  ok=0
fi
if [ "$ok" = 1 ]; then
  echo "Downloading Salsa Installer..."
  curl -fsSL -o "$WORK/salsa.tar.gz" "$TARBALL" || { echo "The download failed: check the connection and run the line again."; ok=0; }
fi
if [ "$ok" = 1 ]; then
  tar -xzf "$WORK/salsa.tar.gz" -C "$WORK" || { echo "The download is damaged: run the line again."; ok=0; }
fi
SRC=""
if [ "$ok" = 1 ]; then
  for d in "$WORK"/*/salsa; do
    [ -f "$d/__init__.py" ] && [ -f "$d/command.py" ] && SRC="$d"
  done
  [ -n "$SRC" ] || { echo "The download holds no Salsa installer."; ok=0; }
fi
CMD="$DOCS/bin/salsa"
if [ "$ok" = 1 ]; then
  if [ ! -d "$APP" ] && [ -d "$APP.old" ]; then mv "$APP.old" "$APP" || ok=0; fi
fi
if [ "$ok" = 1 ]; then
  cp "$SRC/command.py" "$WORK/command" && chmod 755 "$WORK/command" && rm -rf "$APP.old" || ok=0
  if [ "$ok" = 1 ] && [ -d "$APP" ]; then mv "$APP" "$APP.old" || ok=0; fi
fi
if [ "$ok" = 1 ]; then
  if mkdir -p "$APP" && mv "$SRC" "$APP/salsa" && mv "$WORK/command" "$CMD.new" &&
     python3 "$CMD.new" --version && mv "$CMD.new" "$CMD"; then
    rm -rf "$APP.old"
  else
    ok=0
    rm -f "$CMD.new"
    echo "Could not put Salsa in place."
    rm -rf "$APP"
    if [ -d "$APP.old" ]; then mv "$APP.old" "$APP"; fi
  fi
fi
rm -rf "$WORK"
if [ "$ok" = 1 ]; then
  printf '\n\033[1;32mSalsa Installer is installed.\033[0m\n\n'
  printf '\033[1mType \033[7m salsa \033[27m and press Return\033[0m\n'
  printf '\033[1mto open Salsa Installer.\033[0m\n\n'
fi
