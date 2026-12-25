#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

engine="$(command -v podman || command -v docker)"
for system in "${@:-ubuntu:noble}"; do
    name="${system%%:*}"
    version="${system##*:}"
    image="subbar-test-$name:$version"
    "$engine" build --quiet --build-arg "VERSION=$version" --tag "$image" - < "scripts/linux/$name.Dockerfile"
    "$engine" run --rm --env SCRATCH=/build --cap-add IPC_LOCK --security-opt label=disable --volume "$PWD:/source:ro" --volume "subbar-build-$name-$version:/build" \
        "$image" /source/scripts/linux/run-tests.sh
done
