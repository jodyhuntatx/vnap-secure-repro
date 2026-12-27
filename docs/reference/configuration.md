# Configuration

Nothing needs configuring to reproduce the study: scenario files, plans and command-line
options select everything. These settings exist for other uses.

## vnapctl

`vnapctl` has no configuration file. Its environment:
- **`VNAPCTL_INSTANCE`:** the default instance ([parallel instances](../vnapctl.md#parallel-instances)).
- **`VNAPCTL_DEBUG=1`:** timings on stderr.
- **`CITS_PKI_DIR`:** another C-ITS-PKI ([architecture](../architecture.md#dependency-on-c-its-pki)).

## User policy: `sim/policy.toml`

What a scenario may set when started with `vnapctl validate|up --as-user`
([scenario format](scenario-format.md#user-policy)):

| Key | Meaning |
|---|---|
| `approved_images` | station images such a scenario may choose (`image`) |
| `allowed_env` | container environment variables it may set per station (`env`) |

## Build

`make image` and the scripts take:

| Variable | Default | Used by |
|---|---|---|
| `IMAGE` | `vnap:r2-p22` (`vnap:origs` for `make origs`) | `scripts/build/docker-build.sh` |
| `VANETZA_NAP_DIR` | `~/vanetza-nap` | build, `make msgcheck` |
| `NO_BUILD` | unset | `1`: prepare the vanetza-nap sources only |
| `OUTPUT_DIR` | `/vnap-certs/certify` | `scripts/certs/gen-certify.sh` |

## Reference data

| Variable | Default | Used by |
|---|---|---|
| `RELEASE_URL` | the `v1.0` release of this repository | `scripts/reference/fetch-raw.sh` |
