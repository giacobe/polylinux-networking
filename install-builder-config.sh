#!/bin/sh
# Install the portable profile into a Linux checkout of buildroot-builder2.
set -eu

refresh=0
profile=networking-prototype-v1
if [ "${1:-}" = --refresh ]; then
    refresh=1
    shift
fi
if [ "${1:-}" = --profile ]; then
    profile=${2:-}
    shift 2
fi
case "$profile" in
    networking-prototype-v1|networking-v2) ;;
    *) echo "Unknown networking config set: $profile" >&2; exit 2 ;;
esac
if [ "$#" -ne 1 ]; then
    echo 'Usage: sh install-builder-config.sh [--refresh] [--profile networking-v2] /path/to/buildroot-builder2' >&2
    exit 2
fi

source_dir=$(CDPATH= cd -- "$(dirname -- "$0")/builder-config/$profile" && pwd -P)
builder_dir=$(CDPATH= cd -- "$1" && pwd -P)
[ -f "$builder_dir/scripts/02-build-baseline.sh" ] || {
    echo 'Not a compatible PolyLinux Buildroot builder checkout.' >&2
    exit 1
}
[ -d "$builder_dir/config-sets" ] || {
    echo 'Builder config-sets directory is missing.' >&2
    exit 1
}

profile_dir="$builder_dir/config-sets/$profile"
case "$profile_dir" in
    *'"'*|*'\'*|*' '*)
        echo 'Builder path must not contain spaces, quotes, or backslashes.' >&2
        exit 1 ;;
esac

if [ -e "$profile_dir" ]; then
    [ "$refresh" -eq 1 ] &&
        [ -f "$profile_dir/README.md" ] &&
        grep -Fq "# $profile Buildroot config set" "$profile_dir/README.md" || {
        echo "Profile already exists; use --refresh only for this lab's profile: $profile_dir" >&2
        exit 1
    }
else
    mkdir "$profile_dir"
fi
cp "$source_dir/defconfig" "$source_dir/features.fragment" \
   "$source_dir/busybox.fragment" "$source_dir/linux.fragment" \
   "$source_dir/required-commands.txt" "$source_dir/README.md" "$profile_dir/"
sed -i '/^BR2_PACKAGE_BUSYBOX_CONFIG_FRAGMENT_FILES=/d; /^BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES=/d' \
    "$profile_dir/features.fragment"
printf 'BR2_PACKAGE_BUSYBOX_CONFIG_FRAGMENT_FILES="%s/busybox.fragment"\n' "$profile_dir" >> "$profile_dir/features.fragment"
printf 'BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES="%s/linux.fragment"\n' "$profile_dir" >> "$profile_dir/features.fragment"
printf 'Installed %s\n' "$profile_dir"
