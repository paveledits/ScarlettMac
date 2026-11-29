#!/bin/zsh
set -eu

root=${0:A:h:h}
build=$root/.build
hours=48
dry_run=0
clean_caches=0
all=0

usage() {
    print -u2 'Usage: scripts/clean.sh [--all] [--hours N] [--caches] [--dry-run]'
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --all) all=1 ;;
        --hours)
            [[ $# -ge 2 ]] || { usage; exit 2 }
            hours=$2
            shift
            ;;
        --caches) clean_caches=1 ;;
        --dry-run) dry_run=1 ;;
        -h|--help) usage; exit 0 ;;
        *) usage; exit 2 ;;
    esac
    shift
done

[[ -d $build ]] || { print -u2 "No build directory at $build"; exit 1; }

if pgrep -x cargo >/dev/null || pgrep -x rustc >/dev/null; then
    print -u2 'A cargo or rustc process is running. Stop it before cleaning.'
    exit 1
fi

reference=$(mktemp)
trap 'rm -f "$reference"' EXIT
if (( all )); then
    touch -t 197001010000.00 "$reference"
else
    touch -t "$(date -v-${hours}H +%Y%m%d%H%M.%S)" "$reference"
fi

freed=0
count=0

remove() {
    local dir=$1 size
    [[ -e $dir ]] || return 0
    size=$(du -sk "$dir" 2>/dev/null | awk '{print $1}')
    size=${size:-0}
    freed=$(( freed + size ))
    count=$(( count + 1 ))
    if (( size >= 1048576 )); then
        printf '  %6.1f GB  %s\n' $(( size / 1048576.0 )) "${dir#$root/}"
    else
        printf '  %6.1f MB  %s\n' $(( size / 1024.0 )) "${dir#$root/}"
    fi
    (( dry_run )) || rm -rf "$dir"
}

# Cargo marks a build root with CACHEDIR.TAG. Targets that predate the marker
# or carry a custom name are caught by the directory-name pass.
typeset -Ua candidates
candidates=()
while IFS= read -r tag; do
    candidates+=("${tag:h}")
done < <(find "$root" -path "$root/.git" -prune -o -maxdepth 7 -name CACHEDIR.TAG -print 2>/dev/null)
while IFS= read -r dir; do
    candidates+=("$dir")
done < <(find "$root" -path "$root/.git" -prune -o -maxdepth 6 -type d -name target -prune -print 2>/dev/null)

# A target inside another target is counted once, by its outer directory.
typeset -Ua roots
roots=()
for candidate in "${(o)candidates[@]}"; do
    nested=0
    for outer in "${roots[@]}"; do
        [[ $candidate == $outer/* ]] && { nested=1; break }
    done
    (( nested )) || roots+=("$candidate")
done

for dir in "${roots[@]}"; do
    if (( all )) || [[ -z $(find "$dir" -maxdepth 4 -type f -not -name CACHEDIR.TAG -newer "$reference" -print -quit 2>/dev/null) ]]; then
        remove "$dir"
    fi
done

if (( clean_caches )); then
    for cache in "$build"/native/cache*/native-shaders(N) "$build"/native/arm64-out/lift*(/N); do
        remove "$cache"
    done
fi

if (( count == 0 )); then
    print 'Nothing to clean.'
else
    if (( freed >= 1048576 )); then
        printf 'Freed %.1f GB from %d directories.\n' $(( freed / 1048576.0 )) $count
    else
        printf 'Freed %.1f MB from %d directories.\n' $(( freed / 1024.0 )) $count
    fi
    if (( dry_run )); then
        print 'Dry run; nothing was deleted.'
    fi
fi
