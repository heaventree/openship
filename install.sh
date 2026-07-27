#!/bin/sh
# Heaventree Openship installer — installs THIS FORK from source, one line:
#
#   curl -fsSL https://raw.githubusercontent.com/heaventree/openship/main/install.sh | sh
#
# Thin wrapper over scripts/install-source.sh with the fork pinned as the
# source repo, so what you run is what's in heaventree/openship — not the
# upstream npm release. Everything install-source.sh promises holds:
# isolated `openship-dev` command + ~/.openship-dev home, production
# `openship` untouched, update later with `openship-dev update`.
#
# Env overrides (all optional, passed straight through):
#   OPENSHIP_REF=<branch|tag>   default: main
#   OPENSHIP_HOME=<dir>         default: $HOME/.openship-dev
#   OPENSHIP_SRC_DIR=<dir>      default: $OPENSHIP_HOME/cli-src
set -eu

OPENSHIP_REPO="${OPENSHIP_REPO:-https://github.com/heaventree/openship.git}"
OPENSHIP_REF="${OPENSHIP_REF:-main}"
export OPENSHIP_REPO OPENSHIP_REF

# Run the full installer from the same ref we're about to install, so wrapper
# and installer can never drift apart.
BASE="https://raw.githubusercontent.com/heaventree/openship/${OPENSHIP_REF}"

command -v curl >/dev/null 2>&1 || {
  printf '\033[31merror:\033[0m curl is required\n' >&2
  exit 1
}

curl -fsSL "${BASE}/scripts/install-source.sh" | sh
