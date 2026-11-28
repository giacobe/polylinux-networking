# Level design

Each level runs under its own `levelN` account and network namespace.
All generated addresses are confined to the disposable VM. The level seed is
SHA-256 of exact UTF-8 bytes `email + ISO_date + exercise_password + level_password`.
Labeled SHA-256 derivations vary interface names, host values, ports, service
names, codes, and the Level 9 code position. Formats and objectives stay fixed.
The learner sees the exercise date as an uppercase hexadecimal code derived
from decimal `YYYYMMDD`; this display does not change the ISO date in the seed.

| Level | Primary skill | Live fixture and learner action | Exact answer shape |
| --- | --- | --- | --- |
| 1 | Interface state | A down veth in the learner namespace; bring it up and inspect links. | `interface-name` |
| 2 | Manual IPv4 | An unnumbered veth; apply the assigned address, inspect it, and fingerprint the state. | `IPv4/prefix\|12-character-proof` |
| 3 | Subnet mask | A /24 site and seeded host count; compute the smallest fitting prefix, assign the first host, and fingerprint the state. Submit the network address. | `network/prefix\|12-character-proof` |
| 4 | VLSM | A documentation /24 split among 90, 50, and 20-host segments; assign the first Sensors address and fingerprint the state. Submit the network address. | `network/prefix\|12-character-proof` |
| 5 | Default gateway | A numbered interface without a default route; add the router and fingerprint the route. | `gateway-IPv4\|12-character-proof` |
| 6 | DNS configuration | A bad per-namespace resolver file and a local DNS service; correct the resolver and resolve a seeded name. | Resolved IPv4 |
| 7 | DHCP | An unnumbered veth and local DHCP service with a deterministic MAC reservation; request a lease. The router and DNS service use different addresses. | `lease-IPv4\|gateway-IPv4\|DNS-IPv4` |
| 8 | Reachability and listeners | A reachable peer plus a web listener bound to learner loopback; ping, inspect `ss`, and curl. | Decimal port |
| 9 | Traceroute and PTR | Eight ordered lyric-named hops from one of six Penn State song passages plus one code hop, inserted after lyric segment 2–6; use the `.1` gateway from the learner's `.2` address and compare numeric/named traces across delayed links. | Twelve lowercase hex characters |
| 10 | DNS and HTTP | A peer namespace with local DNS and HTTP; resolve then fetch `/code.txt`. | `resolved-IPv4\|HTTP-status\|12-character-code` |

## Level 9 invariant

The first and last visible story hops are lyric segments. The nine visible
hops consist of eight ordered segments from one Penn State song passage and
one seeded PolyLab code hop. The six passage choices are two parts of the
alma mater, the opening verse and chorus of The Nittany Lion, Fight on State,
and the chorus of Victory. The passage choice and code position change with
the learner and date, while the answer remains the twelve-character code.
Router and destination IPs are in `198.51.100.0/24`; each adjacent link uses
its own /30. The learner interface is `198.51.100.2/30` and the first router
is `198.51.100.1`. The destination is `trace.lab.test`. The first router
supplies forward records and PTR names for the nine addresses traceroute
actually reports: `.1`, `.6`, ... `.34`. Lyric names are full phrases without
an added lab suffix. Punctuation becomes DNS label separators or is removed;
the repeated Alma Mater line has `first` and `again` suffixes so its two hops
have distinct names. Each virtual link adds a deterministic
seed-derived 10–200 ms round-trip delay; traceroute RTTs accumulate across
links. No public network or second VM is involved.

## Prototype boundaries

The namespace infrastructure and its DNS/HTTP files are intentional live
evidence, not a separate answer store. The client offers no correctness
decision. The source-only `verify.sh` must be excluded from a future VM
payload. Every level is independent of the others' answers and mutable state.
