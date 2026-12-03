#!/usr/bin/env zsh

# ~/.ssh/config keeps shared connections' sockets here, and ssh won't create
# the folder: without it, every connection needs its own Touch ID.
[[ -d ~/.ssh/cm ]] || mkdir -p -m 700 ~/.ssh/cm
