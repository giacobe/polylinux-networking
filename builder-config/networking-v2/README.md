# networking-v2 Buildroot config set

This profile extends the builder's `basic-compression-networking` configuration
for the ten-level PolyLinux Networking lab. It targets Buildroot `2025.02.15`
and the existing qemu x86 kernel `6.12.27` used by that profile. The package
fragment adds dnsmasq with DHCP, traceroute, the curl command,
`BR2_PACKAGE_SUDO=y`, and `BR2_PACKAGE_BUSYBOX_HTTPD=y`. That Buildroot symbol
forces BusyBox's `httpd` applet into the binary. The BusyBox fragment also
requests `clear`, `adduser`, `passwd`, and `su`. iproute2 supplies `tc`; the
Linux fragment adds network namespaces, veth pairs, and netem scheduling for
Level 9's real per-link delays.

This lab does not use SSH. The inherited baseline's `BR2_PACKAGE_OPENSSH=y`
selection has been removed so the guest does not generate SSH host keys during
boot. Confirm `# BR2_PACKAGE_OPENSSH is not set` in the final Buildroot config
when building from a refreshed profile.

Use `sh install-builder-config.sh --profile networking-v2 /path/to/buildroot-builder2`
from this repository on the Linux build host. The installer copies this directory into
`config-sets/networking-v2` and replaces the default-layout relative
fragment paths with absolute paths. Copying the directory directly works only
with the builder's default `work/src` layout. Then run:

```sh
cd /path/to/buildroot-builder2
scripts/02-build-baseline.sh --config networking-v2
```

This new config-set name makes Builder2 use a fresh output directory. There is
no need to clean the old `networking-prototype-v1` output. The installer also
accepts `--refresh --profile networking-v2` if this profile is installed again.
Buildroot source setup is needed only if Builder2 has not already completed
stage 01.

The builder's output under `artifacts/networking-v2-<timestamp>/`
is a **candidate** baseline. Check the final Buildroot configuration, the
generated BusyBox and Linux configs, command presence, and the exact `bzImage`
plus `rootfs.cpio.gz` in v86. The required live gate is in `../../BASELINE.md`.
Run `sh builder-config/scripts/validate-networking-v2.sh BUILDER_DIR BASELINE_DIR`
before stage 03; it checks `sudo` and every other required command inside the
actual baseline cpio archive.
