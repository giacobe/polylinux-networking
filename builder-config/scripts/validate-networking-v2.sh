#!/bin/sh
# Validate the exact Builder2 stage-02 artifact before stage 03 packaging.
set -eu

if [ "$#" -ne 2 ]; then
    echo 'Usage: sh validate-networking-v2.sh BUILDER_DIR BASELINE_DIR' >&2
    exit 2
fi
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
builder_dir=$(CDPATH= cd -- "$1" && pwd -P)
baseline_dir=$(CDPATH= cd -- "$2" && pwd -P)
config="$baseline_dir/configs/final-buildroot.config"
rootfs="$baseline_dir/images/rootfs.cpio.gz"
build_dir="$builder_dir/work/build/networking-v2/build"

[ -s "$config" ] && [ -s "$rootfs" ] &&
    [ -s "$baseline_dir/images/bzImage" ] || {
    echo 'Stage 02 artifact is incomplete.' >&2
    exit 1
}
for symbol in BR2_PACKAGE_SUDO BR2_PACKAGE_IPROUTE2 BR2_PACKAGE_IPUTILS \
    BR2_PACKAGE_TRACEROUTE BR2_PACKAGE_DNSMASQ BR2_PACKAGE_DNSMASQ_DHCP \
    BR2_PACKAGE_LIBCURL_CURL BR2_PACKAGE_BUSYBOX_HTTPD; do
    grep -Fxq "$symbol=y" "$config" || {
        echo "Missing Buildroot symbol: $symbol=y" >&2
        exit 1
    }
done
for symbol in BR2_PACKAGE_BUSYBOX_CONFIG_FRAGMENT_FILES \
    BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES; do
    grep -Eq "^$symbol=.+networking-v2/" "$config" || {
        echo "Fragment is not wired: $symbol" >&2
        exit 1
    }
done
linux_config=$(find "$build_dir" -maxdepth 2 -path '*/linux-*/.config' -type f -print -quit)
busybox_config=$(find "$build_dir" -maxdepth 2 -path '*/busybox-*/.config' -type f -print -quit)
[ -n "$linux_config" ] && [ -n "$busybox_config" ] || {
    echo 'Generated Linux or BusyBox config is missing.' >&2
    exit 1
}
for symbol in CONFIG_NET_NS CONFIG_VETH CONFIG_NET_SCH_NETEM; do
    grep -Fxq "$symbol=y" "$linux_config" || {
        echo "Missing Linux symbol: $symbol=y" >&2
        exit 1
    }
done
for symbol in CONFIG_HTTPD CONFIG_CLEAR CONFIG_UDHCPC CONFIG_NSLOOKUP; do
    grep -Fxq "$symbol=y" "$busybox_config" || {
        echo "Missing BusyBox symbol: $symbol=y" >&2
        exit 1
    }
done
cp "$linux_config" "$baseline_dir/configs/final-linux.config"
cp "$busybox_config" "$baseline_dir/configs/final-busybox.config"
python3 "$script_dir/check-rootfs-commands.py" "$rootfs" \
    --commands $(cat "$baseline_dir/manifest/required-commands.txt")
echo "Networking v2 baseline checks passed: $baseline_dir"
