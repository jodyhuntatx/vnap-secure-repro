# Architecture

## A simulation run

A run is a set of containers on two Docker networks of its own. The paper's figure of the
testbed is [reference-results/figures/testbed-architecture.png](../reference-results/figures/testbed-architecture.png)
(drawn by `scripts/figures/testbed-architecture.py`); in text:

```
 message network vanetzalan0[-iN]  (V2X link: GeoNetworking frames)
   ┌─────┐   ┌──────┐ ┌──────┐   ┌──────────────┐ ┌───────────────┐
   │ RSU │   │ OBU1 │ │ OBU2 │…  │ eavesdropper │ │ collector     │ MQTT to each station's broker:
   └─────┘   └──┬───┘ └──┬───┘   └──────────────┘ │ (+ probe)     │ receptions, probe DENMs
                │        │       raw socket,      └───────────────┘
                │        │       GeoNetworking frames only
                │        │       second interface of moving or pseudonym stations
 control network vnapctl0[-iN]
   ┌───────────────┐  ┌──────────────┐  ┌─────────────────┐  ┌──────────────┐
   │ control broker│  │ event client │  │ mobility client │  │ per-run PKI  │
   │ (MQTT)        │  │ (pseudonyms) │  │ (positions,     │  │ (batches of  │
   └───────────────┘  └──────────────┘  │  mix zones)     │  │  ATs)        │
                                        └─────────────────┘  └──────────────┘
```

- **Stations** run the patched `socktap` (`vnap:r2-p22`), each with its embedded MQTT broker
  for application messages (`vanetza/in|out|own/*`). Stations with pseudonyms, movement or
  refill also join the control network, on a separate MQTT connection.
- **Collector:** with an eavesdropper or a `[probe]`, a helper on the message network
  subscribes to every station's embedded broker and records what the station received, with
  its security report; the warning probe in it publishes DENMs on chosen stations'
  `vanetza/in/denm`. Its MQTT runs over IP on the same bridge, which the eavesdropper does
  not see: its raw socket takes only GeoNetworking frames (ethertype 0x8947), as a radio
  receiver would.
- **Control network:** carries pseudonym change events and answers, position updates and
  certificate batch requests ([control channels](reference/control-channels.md)). RSUs and
  the eavesdropper are not on it.
- **Instances:** instance 0 uses `vanetzalan0` / `vnapctl0` (192.168.98.0/24, 192.168.99.0/24).
  Instance N uses `-iN` networks with 10.N.98.0/24 and 10.N.99.0/24 and container names
  `<name>-iN`, so runs never share a network.
- **Per-run PKI:** a Docker volume per run holds the CA, the stations' certificates and,
  with station key derivation, the vehicles' secrets. Each station mounts only its own
  directory and the public certificates. The volume is deleted with the run.

## Trust boundaries

| Party | Can see | Cannot see |
|---|---|---|
| Eavesdropper | frames on the message network | MQTT, control network, keys, ground truth |
| Collector | each station's application messages on its embedded broker (receptions, security reports) | control network, keys, certificates |
| Station | its own keys and certificates, the public certificates | CA keys, other stations' files |
| Per-run PKI (serving) | CA keys, public material, batch state | vehicles' caterpillar and AT private keys (station key derivation) |
| Control broker clients | the topics their account allows | (one shared account per run; no TLS) |

Ground truth for scoring comes from the stations' own logs and the PKI's issue log, never
from the eavesdropper's view.

## Software

| Part | Where | Role |
|---|---|---|
| Patch set | `patches/vanetza-nap/` | changes to Vanetza-NAP ([patch documentation](patches/README.md)) |
| `vnapctl` | `sim/vnapctl` | command line; thin launcher for `vnapsim` |
| `vnapsim` | `sim/vnapsim/` | the simulation and analysis library behind `vnapctl` |
| Helper images | `sim/images/` | PKI, mobility client, eavesdropper, control client, collector, message checker |
| Scenarios | `sim/scenarios/` | what a run is: stations, certificates, movement, mix zones, attacker ([format](reference/scenario-format.md)) |
| Plans | `sim/plans/` | the study's stages, and a smoke test ([running](running.md#the-studys-plans)) |
| Reference data | `reference-results/` | the published results ([reference data](reference-data.md)) |
| Scripts | `scripts/` | image build and patch diffs (`build/`), test certificates (`certs/`), the paper's figures (`figures/`), re-analysis and downloads (`reference/`) |

`vnapsim` modules:

| Module | Contents |
|---|---|
| `scenario.py` | loading, `--set` overrides, validation, identity assignment, the user policy |
| `schema.py` | JSON Schema of the scenario format (`vnapctl schema`) |
| `lifecycle.py` | `up` / `down`, instance allocation, helper images, the run's PKI |
| `status.py`, `logs.py` | discovery, status, log parsing |
| `events.py`, `check.py` | event collection, metrics and expectations |
| `scoring.py` | eavesdropper links and tracks against ground truth |
| `collect.py` | saving a run's results (`vnapctl collect`) and analysing them |
| `overhead.py`, `receivers.py`, `guessing.py`, `cpu.py`, `counters.py` | the per-run analysis (`overhead.json`): pseudonym changes, what the receivers knew, conflicts, the guessing attacker, CPU and operation counts |
| `sweep.py`, `frontier.py` | plans over seeds (`vnapctl sweep`) and the privacy against safety analysis (`vnapctl frontier`) |
| `cli.py` | the command line |

## Dependency on C-ITS-PKI

The testbed uses [C-ITS-PKI](https://github.com/jodyhuntatx/C-ITS-PKI) in two ways:

| Use | What | When C-ITS-PKI is needed |
|---|---|---|
| **Per-run PKI** (`[pki]` in a scenario) | The `vnap-pki` image is built from `sim/images/pki/` plus C-ITS-PKI's `src/` package. `pki_service.py` imports from it the CA hierarchy (`src.pki`), certificate issuing (`src.certificates`), butterfly key expansion and key handling (`src.crypto`), and the certificate types (`src.types`). C-ITS-PKI generates every certificate of such a run, including the butterfly ATs | when `vnap-pki` is built: on the first `vnapctl up` of a `[pki]` scenario, after any change to C-ITS-PKI's `src/`, or with `make pki-image` |
| **Fixed certificate set** (`certs/c-its-pki/`) | root, TLM, EA, AA, a regular AT and 24 butterfly ATs, made by C-ITS-PKI's `gen-vnap-certs.sh` and committed here | only to regenerate the set ([certificates](certificates.md)) |

- **Submodule:** C-ITS-PKI is the git submodule `external/C-ITS-PKI`
  (`https://github.com/jodyhuntatx/C-ITS-PKI.git`), pinned to the commit the study used
  (`7b70d8f`).
- **Lookup order** in `vnapctl` and `make pki-image`:
  1. `CITS_PKI_DIR`, e.g. a working copy you are changing;
  2. the submodule;
  3. a checkout next to this repository (`../C-ITS-PKI`), with a note on stderr.
- **Provenance:** the `vnap-pki` image and the run's PKI container carry the C-ITS-PKI commit (label `vnap.cits_pki`, `-modified` when `src/` has uncommitted
  changes). `vnapctl status` shows it on the run PKI line.
- **Versions:** the `vnap-pki` image tag includes a digest of C-ITS-PKI's `src/`, so a change
  builds a new image on the next `[pki]` run, and two versions never overwrite each other.
- **Without C-ITS-PKI:** `vnapctl` uses the newest `vnap-pki` image already built. With no
  image either, `[pki]` scenarios fail validation with
  "C-ITS-PKI not found … run 'git submodule update --init'". Scenarios with fixed certificate
  pools need only `certs/`.
- **The contract:** C-ITS-PKI's `tests/test_vnap_secure_interface.py` checks the names and
  keyword arguments `pki_service.py` uses, and that butterfly private and public key expansion
  agree. Its Operations Guide §8 documents the same contract from its side.

**Changing C-ITS-PKI** changes the `vnap-pki` image (its tag covers C-ITS-PKI's `src/`), so
runs no longer use the PKI the study used. To try a change, point `CITS_PKI_DIR` at a working
copy rather than moving the submodule.

## Dependency on vanetza-nap

The patch set applies to upstream vanetza-nap `release2-main` at the commit in
`patches/vanetza-nap/BASE`. vanetza-nap is not a submodule:
- the patched commits are not published;
- its case-only file name differences rule out a checkout on a case-insensitive file system;
- a recursive clone would carry about 140 MB of history that the build does not need.

`make image` fetches the base when needed ([build](build.md)).
