#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

for system in "${@:-ubuntu:noble}"; do
    name="${system%%:*}"
    version="${system##*:}"
    image="subbar-test-$name:$version"
    docker build --quiet --build-arg "VERSION=$version" --tag "$image" - < "scripts/linux/$name.Dockerfile"
    docker run --rm --cap-add IPC_LOCK --volume "$PWD:/source:ro" --volume "subbar-build-$name-$version:/build" \
        "$image" /source/scripts/linux/run-tests.sh
done
