codex() {
  if [[ $1 != update || $* == *--help* || $* == *' -h'* ]]; then
    command codex "$@"
    return
  fi
  command codex "$@" || return $?
  rehash
  python3 "${functions_source[codex]:h}/codex-restart-after-update.py"
}
