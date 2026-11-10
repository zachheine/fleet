# lib/common.sh — shared helpers. Source it; do not execute it.
# POSIX sh. No dependency beyond what a fresh Mac has.

FLEET_HOME="${FLEET_HOME:-$HOME/.fleet}"
FLEET_DATA="${FLEET_DATA:-$FLEET_HOME/data}"

die()  { printf 'fleet: %s\n' "$*" >&2; exit 1; }
warn() { printf 'fleet: %s\n' "$*" >&2; }
note() { printf 'fleet: %s\n' "$*" >&2; }

# Hardware UUID — the stable machine identity. Empty off macOS.
hw_uuid() {
  command -v ioreg >/dev/null 2>&1 || return 0
  ioreg -d2 -c IOPlatformExpertDevice | awk -F\" '/IOPlatformUUID/{print $(NF-1)}'
}

# toml_get FILE KEY -> value of  KEY = "value"   (flat string keys only)
toml_get() {
  [ -f "$1" ] || return 0
  sed -n "s/^[[:space:]]*$2[[:space:]]*=[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$1" | head -n 1
}

# toml_list FILE KEY -> items of  KEY = ["a", "b"]  one per line (single-line arrays)
toml_list() {
  [ -f "$1" ] || return 0
  sed -n "s/^[[:space:]]*$2[[:space:]]*=[[:space:]]*\[\(.*\)\].*/\1/p" "$1" | head -n 1 \
    | tr ',' '\n' | sed 's/^[[:space:]]*"\{0,1\}//; s/"\{0,1\}[[:space:]]*$//' | grep -v '^$'
}

# find_machine_dir DATA UUID -> prints machines/<name> dir whose machine.toml has that uuid
find_machine_dir() {
  for _f in "$1"/machines/*/machine.toml; do
    [ -f "$_f" ] || continue
    [ "$(toml_get "$_f" uuid)" = "$2" ] && { dirname "$_f"; return 0; }
  done
  return 1
}
