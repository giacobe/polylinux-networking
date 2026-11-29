# Buildroot baseline: networking-prototype-v1

## Fresh networking-v2 config set (2026-11-28)

Use `builder-config/networking-v2` for the next baseline. It has a distinct
Builder2 output directory, so stage 02 compiles its requested packages from a
fresh output instead of reusing the prior networking build. The config set
requests sudo, iproute2 including tc, ping, traceroute, dnsmasq with DHCP,
curl, BusyBox httpd/clear/nslookup/udhcpc, and kernel network namespaces,
veth, and netem. It excludes OpenSSH. The installer wires the BusyBox and
Linux fragments to absolute paths on the build host.

On the Linux host, pull this repository and install the new profile:

```sh
git -C "$HOME/polylinux-networking" pull --ff-only
sh "$HOME/polylinux-networking/install-builder-config.sh" \
  --profile networking-v2 "$HOME/buildroot-builder2"
cd "$HOME/buildroot-builder2"
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
scripts/02-build-baseline.sh --config networking-v2
```

Use the exact artifact directory printed by stage 02. Before stage 03, run:

```sh
BASELINE_DIR="$HOME/buildroot-builder2/artifacts/networking-v2-<timestamp>"
sh "$HOME/polylinux-networking/builder-config/scripts/validate-networking-v2.sh" \
  "$HOME/buildroot-builder2" "$BASELINE_DIR"
```

Replace `<timestamp>` with the stage 02 output. The validator must finish
with `Networking v2 baseline checks passed`; it reads the actual cpio rather
than relying only on the Buildroot symbol. Then package the lab payload with
Builder2 stage 03 and this baseline. Do not use the older
`networking-prototype-v1` artifact for this release.

## 2026-11-28 reviewer revision

This revision adds a POSIX shell `network-proof` command and reconfigures the
existing dnsmasq service to advertise DNS at `192.0.2.253` in Level 7. It
does not add Buildroot packages or kernel symbols. Reuse the previously
validated `networking-prototype-v1` baseline and run **only Builder2 script
03** against commit `60096e6` or a later tested commit. Boot-test the new
package and run `live-test.sh` before replacing the browser VM. Coordinate
that VM replacement with the updated Office Script and Form guidance because
Levels 2–5 and 7 now have different expected answers.

The existing `basic-compression-networking` artifact is the closest starting
point. Its final Buildroot config has `iproute2` and `iputils`, but not
`dnsmasq`, `traceroute`, or `libcurl`'s `curl` binary. Its Buildroot 2025.02.15
qemu x86 kernel source config does not request `CONFIG_NET_NS` or
`CONFIG_VETH`. The separate `processes-v1` built image has `CONFIG_NET_NS=y`
but `CONFIG_VETH` unset and lacks the needed networking packages. None is a
verified image for the ten levels, so build a new baseline.

## Builder inputs

- Builder: [`giacobe/buildroot-builder2`](https://github.com/giacobe/buildroot-builder2),
  whose `scripts/02-build-baseline.sh` accepts the config-set layout below.
- Buildroot: **2025.02.15**, the release used by the starting config and
  checked against the saved local source tree.
- Starting profile: `basic-compression-networking` (`defconfig` copied into
  `builder-config/networking-prototype-v1/defconfig`).
- Kernel: the same qemu x86 custom version **6.12.27** and base config, plus
  `linux.fragment` for namespaces and veth.
- Output name: `networking-prototype-v1`.
- Host: an Ubuntu/Debian Linux VM with sufficient CPU, RAM, and disk for the
  existing builder workflow. Record its distribution, version, resources, and
  toolchain in the build manifest.

The portable files are in
[`builder-config/networking-prototype-v1`](builder-config/networking-prototype-v1).
The profile installer copies them into a Linux builder checkout and appends
absolute paths for the BusyBox and Linux fragments. This is necessary because
the builder copies `defconfig` into a separate output directory before running
`make olddefconfig`.

## Build on the Linux builder host

```sh
git clone https://github.com/giacobe/buildroot-builder2.git
git clone https://github.com/giacobe/polylinux-networking.git
sh polylinux-networking/install-builder-config.sh "$PWD/buildroot-builder2"
cd buildroot-builder2
BUILDROOT_VERSION=2025.02.15 scripts/01-setup-buildroot.sh
scripts/02-build-baseline.sh --config networking-prototype-v1
```

If dependencies are already installed, `scripts/01-setup-buildroot.sh
--skip-deps` uses the same source setup without running `apt-get`. Do not
substitute the builder's newer default Buildroot release without first
revalidating the symbols and fragment behavior.

The profile requests `iproute2` (`ip`, `ss`, `tc`), `iputils` (`ping`), traceroute,
dnsmasq with DHCP, curl without a TLS backend, and `sudo` for limited
network changes from level accounts. `BR2_PACKAGE_BUSYBOX_HTTPD=y` forces
the BusyBox `httpd` applet into the binary; the BusyBox fragment also pins
`adduser`, `passwd`, `su`, `clear`, `nslookup`, and `udhcpc`.
The inherited OpenSSH selection is removed: no level needs SSH, and its guest
startup generated host keys before login. Check that `BR2_PACKAGE_OPENSSH` is
unset in the final Buildroot config.
The kernel fragment requests `CONFIG_NAMESPACES`, `CONFIG_NET_NS`, and
`CONFIG_VETH` plus their networking, proc, and sysctl prerequisites. It also
requests `CONFIG_NET_SCHED=y` and `CONFIG_NET_SCH_NETEM=y` for the real
10–200 ms delays on Level 9's virtual links.

## Inspect and preserve the result

The builder writes `artifacts/networking-prototype-v1-<timestamp>/` with a
version-named `bzImage` and `rootfs.cpio.gz`, the input defconfig, final
Buildroot config, build log, hashes, and required-command manifest. Before
using it, inspect the final Buildroot `.config` for all requested package and
fragment-path symbols. Locate the generated `build/linux-*/.config` and
`build/busybox-*/.config` in the builder's output directory and preserve both
as `configs/final-linux.config` and `configs/final-busybox.config`; verify the
requested options survived `olddefconfig` and fragment merging. Also preserve
the final Buildroot defconfig (`make -C "$BUILDROOT_SRC" O="$BUILD_DIR/networking-prototype-v1" savedefconfig` after sourcing `.polylinux-builder.env`), full build log,
host/toolchain details, and SHA-256 hashes in the versioned artifact package.

### Refresh an existing profile after the httpd correction

An earlier manually copied profile only requested `CONFIG_HTTPD=y` through a
BusyBox fragment, but omitted `BR2_PACKAGE_BUSYBOX_CONFIG_FRAGMENT_FILES` and
`BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES`. Buildroot therefore ignored both
fragments. The corrected profile includes default-layout relative paths, and
the installer writes absolute paths for the actual Linux builder location.
If the built guest says `ERROR: BusyBox httpd applet is required`, pull the
current lab repository, refresh the installed profile, and rebuild BusyBox:

```sh
sh polylinux-networking/install-builder-config.sh --refresh "$PWD/buildroot-builder2"
cd buildroot-builder2
. ./.polylinux-builder.env
make -C "$BUILDROOT_SRC" O="$BUILD_DIR/networking-prototype-v1" busybox-dirclean
scripts/02-build-baseline.sh --config networking-prototype-v1
```

The command above assumes the two checkouts are siblings. Check the new
artifact's `configs/final-buildroot.config` for
`BR2_PACKAGE_BUSYBOX_HTTPD=y`, its generated BusyBox `.config` for
`CONFIG_HTTPD=y`, and the guest's `busybox --list` for `httpd`. Repackaging an
older rootfs without rebuilding BusyBox will reproduce the failure.

### If root login reports missing sudo

The level accounts use narrowly scoped `sudo` helpers to change interfaces,
addresses, routes, and DHCP state. An older networking baseline built from the
initial package fragment lacks `sudo`. Removing the installer's command check
only permits partial exploration; it does not make those levels functional.
Refresh the installed config set from this repository, then let the human-run
Builder2 stage 02 build a new baseline:

```sh
git -C polylinux-networking pull --ff-only
sh polylinux-networking/install-builder-config.sh --refresh "$PWD/buildroot-builder2"
cd buildroot-builder2
scripts/02-build-baseline.sh --config networking-prototype-v1
```

The commands assume the lab and builder checkouts are siblings and start in
their parent directory. Before stage 03, confirm that the **new** artifact's
`configs/final-buildroot.config` contains `BR2_PACKAGE_SUDO=y` and that its
baseline rootfs contains `sudo`:

```sh
grep -Fx 'BR2_PACKAGE_SUDO=y' artifacts/networking-prototype-v1-<timestamp>/configs/final-buildroot.config
python3 ../polylinux-networking/builder-config/scripts/check-rootfs-commands.py \
  artifacts/networking-prototype-v1-<timestamp>/images/rootfs.cpio.gz \
  --commands sudo
```

After packaging, `builder-config/scripts/smoke-packaged-rootfs.sh` also checks
that `sudo` exists and starts in the packaged rootfs.

### Refresh for Level 9 delays and the clear command

The new Level 9 topology needs `tc` and kernel netem; the learner profile needs
BusyBox `clear`. Refresh the config set, then let Builder2 script 02 rebuild
BusyBox and Linux from clean package directories before script 03 packages the
lab. On the Linux build host, with sibling checkouts:

```sh
git -C "$HOME/polylinux-networking" pull --ff-only
sh "$HOME/polylinux-networking/install-builder-config.sh" \
  --refresh "$HOME/buildroot-builder2"
cd "$HOME/buildroot-builder2"
. ./.polylinux-builder.env
make -C "$BUILDROOT_SRC" O="$BUILD_DIR/networking-prototype-v1" busybox-dirclean
make -C "$BUILDROOT_SRC" O="$BUILD_DIR/networking-prototype-v1" linux-dirclean
scripts/02-build-baseline.sh --config networking-prototype-v1
```

Confirm `CONFIG_CLEAR=y` in the generated BusyBox config,
`CONFIG_NET_SCHED=y` and `CONFIG_NET_SCH_NETEM=y` in the generated Linux
config, and `clear` plus `tc` in the new baseline rootfs. Command presence
does not prove that netem works: the packaged guest must show all nine hop
names and `netem` qdiscs on both sides of each virtual link.

Run a command-presence check against the built archive (from the sibling
`polylinux-networking` checkout):

```sh
python3 ../polylinux-networking/builder-config/scripts/check-rootfs-commands.py \
  artifacts/networking-prototype-v1-<timestamp>/images/rootfs.cpio.gz \
  --commands $(cat config-sets/networking-prototype-v1/required-commands.txt)
```

This checks names only. Boot the **exact** `bzImage` and `rootfs.cpio.gz` pair
in v86 and exercise automatic root-login installation, email confirmation,
account switching, namespace/veth creation, permitted interface and route
changes, the DHCP lease, A and PTR lookups, all nine named traceroute hops,
the Level 9 `.1` gateway and netem delays, clean account screen transitions,
the local listener in `ss`, and HTTP fetches. Run all ten `live-test.sh` paths in a
compatible guest. Record results in `manifest/validation-notes.md`. Keep the
baseline image free of lab payload files. After the validated baseline is
available, the human operator can use Builder2 script 03 with the runtime-only
`payload/` subdirectory from a committed lab revision:

```sh
scripts/03-package-payload.sh \
  --repo https://github.com/giacobe/polylinux-networking.git \
  --ref <tested-commit> --payload-subdir payload \
  --baseline artifacts/networking-prototype-v1-<timestamp> \
  --output artifacts/polylinux-networking-<timestamp> \
  --output-prefix polylinux-networking
```

The `payload/` tree includes `/root/.profile` for automatic installation and
excludes developer solvers and tests. Boot-test that exact packaged pair in v86.
Browser publication requires the complete packaged-image check.

### Remove the inherited SSH startup delay

The starting `basic-compression-networking` defconfig selected OpenSSH, which
generated RSA host keys during guest boot. No networking level uses SSH. The
current networking defconfig omits `BR2_PACKAGE_OPENSSH=y`. If an earlier
networking image already contained OpenSSH, clean its **Buildroot output**
before running stage 02: changing the selection alone may leave old package
files in the incremental target tree. This clean step does not remove files in
`config-sets/networking-prototype-v1/`.

```sh
git -C "$HOME/polylinux-networking" pull --ff-only
sh "$HOME/polylinux-networking/install-builder-config.sh" \
  --refresh "$HOME/buildroot-builder2"
cd "$HOME/buildroot-builder2"
. ./.polylinux-builder.env
make -C "$BUILDROOT_SRC" O="$BUILD_DIR/networking-prototype-v1" clean
scripts/02-build-baseline.sh --config networking-prototype-v1
```

Check the new artifact's `configs/final-buildroot.config` for
`# BR2_PACKAGE_OPENSSH is not set`, then boot its exact kernel and rootfs pair
to confirm the SSH key-generation message is gone. Stage 03 must use this new
baseline artifact to carry the change into the packaged lab.
