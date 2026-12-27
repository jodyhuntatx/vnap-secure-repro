#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Download the release assets (raw runs, Docker images), check them against SHA256SUMS, and
# unpack the runs into runs/raw/<stage>/ or load the images into Docker.
#
#   scripts/reference/fetch-raw.sh [stage-a|stage-b|stage-c|images ...]   (default: the three stages)
#
# RELEASE_URL (default: the v1.0 release of this repository) is where the assets are downloaded
# from; downloads are kept in runs/downloads/ and not fetched again.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/../.." && pwd)
cd "$REPO"
RELEASE_URL=${RELEASE_URL:-https://github.com/jodyhuntatx/vnap-secure-repro/releases/download/v1.0}
DL=runs/downloads
mkdir -p "$DL"

assets_of() {
  case "$1" in
    stage-a) echo stage-a-raw.tar.xz ;;
    stage-b) echo stage-b-raw-equal.tar.xz stage-b-raw-spread.tar.xz ;;
    stage-c) echo stage-c-raw.tar.xz ;;
    images) echo docker-images.tar.xz ;;
    *) echo "unknown: $1 (stage-a, stage-b, stage-c or images)" >&2; exit 2 ;;
  esac
}

fetch() {
  [[ -f "$DL/$1" ]] || { echo "downloading $1 ..."; curl -fL --retry 3 -o "$DL/$1.part" "$RELEASE_URL/$1" && mv "$DL/$1.part" "$DL/$1"; }
}

fetch SHA256SUMS
targets=("$@")
[[ ${#targets[@]} -eq 0 ]] && targets=(stage-a stage-b stage-c)
for t in "${targets[@]}"; do
  for a in $(assets_of "$t"); do
    fetch "$a"
    (cd "$DL" && grep " $a\$" SHA256SUMS | sha256sum -c --quiet -) || { echo "$a: checksum mismatch; delete $DL/$a and run again" >&2; exit 1; }
    if [[ "$t" == images ]]; then
      echo "loading $a ..."
      xz -dc "$DL/$a" | docker load
    else
      echo "unpacking $a into runs/raw/ ..."
      mkdir -p runs/raw && tar -xJf "$DL/$a" -C runs/raw
    fi
  done
done
