# Runs the dev setup in Docker, so no code from the repo or npm runs on the host.
#
# The dev container sees the repo read-only, except site/, where the build writes
# its output. .git is hidden. Dependencies live in Docker volumes, not on the host.

image := "node:24-trixie-slim"
port := "3517"
modules := "opencities-node-modules"
next := "opencities-next"
root := justfile_directory()

sandbox := "docker run --rm --init --user node --cap-drop ALL --security-opt no-new-privileges" \
    + " --pids-limit 1024 --workdir /app --env NEXT_TELEMETRY_DISABLED=1" \
    + " --volume " + modules + ":/app/node_modules"

run := sandbox \
    + " --volume '" + root + ":/app:ro'" \
    + " --volume '" + root + "/site:/app/site'" \
    + " --volume " + next + ":/app/site/.next" \
    + " --tmpfs /app/.git"

# List the recipes
default:
    @just --list

# npm makes the workspace's bin script executable, which fails on a read-only mount.
# So this works on copies in a temporary /app, and only node_modules is kept.

# Install dependencies exactly as locked, into a Docker volume
install: _volumes
    {{ sandbox }} --tmpfs /app:uid=1000,gid=1000,mode=755 --volume '{{ root }}:/src:ro' --tmpfs /src/.git {{ image }} sh -ec '\
        mkdir -p site packages/opencities; \
        cp /src/package.json /src/package-lock.json .; \
        cp /src/site/package.json site/; \
        cp -R /src/packages/opencities/package.json /src/packages/opencities/bin packages/opencities/; \
        npm ci'

# Start the dev server on http://localhost:3517 (run `just install` first)
dev: _volumes
    {{ run }} --interactive --tty --publish 127.0.0.1:{{ port }}:3517 {{ image }} npm run dev

# Open a shell in the same sandbox
shell: _volumes
    {{ run }} --interactive --tty {{ image }} bash

# Delete the dependency and build volumes
clean:
    docker volume rm --force {{ modules }} {{ next }}

# Docker can't create mount points inside a read-only mount, so the empty folders are
# made here. New volumes belong to root, so they are handed to the node user.
_volumes:
    @mkdir -p '{{ root }}/node_modules' '{{ root }}/site/.next'
    @docker run --rm --network none --volume {{ modules }}:/m --volume {{ next }}:/n {{ image }} chown node:node /m /n
