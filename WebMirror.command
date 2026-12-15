#!/bin/zsh
set -e
cd "${0:A:h}"
dir="$HOME/Library/Caches/BubblegumMirror"
mkdir -p "$dir"
if [[ ! -x "$dir/Mirror" || Mirror.swift -nt "$dir/Mirror" ]]; then
  swiftc -suppress-warnings Mirror.swift -o "$dir/Mirror"
fi
exec "$dir/Mirror"
