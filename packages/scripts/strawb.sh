
function strawb() {
  quickshell -c ~/.dotfiles/shell "$@"
}

if [ "$#" -eq 0 ]; then
  strawb
  exit
elif [[ "$1" == "lock" || "$1" == "unlock" || "$1" == "lockImmediate" ]]; then
  strawb ipc --any-display wait lockscreen locked &
  wait_pid=$!

  strawb ipc --any-display call lockscreen "$1"

  wait "$wait_pid"
else
  strawb ipc --any-display "$@"
fi

