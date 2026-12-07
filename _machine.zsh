#!/usr/bin/env zsh

# `$DOTFILES/_machine.zsh` is a template for `$DOTFILES/_local.zsh`.
# Changes should be applied to both simultaneously! Real,
# machine-specific values must be removed from the `_machine.zsh` copy.
# Fresh installs should `cp -i $DOTFILES/_machine.zsh $DOTFILES/_local.zsh`.

# Set the machine name
export MACHINE=""

# Default 1Password account for op, so it doesn't ask which one every time
# (the picker can't be answered from non-interactive shells such as Claude's).
# Use the sign-in address, e.g. my.1password.com; override with --account.
# export OP_ACCOUNT=""

# Set the log severity filter to >= INFO severity
# i.e. warnings and errors too, but not verbose messages.
# One-time override via 'LOG_LEVEL=LOG_DEBUG zsh -ic <command>'
export LOG_LEVEL=${LOG_LEVEL:-LOG_INFO}
