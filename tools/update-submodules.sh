#!/bin/bash
set -Eeuo pipefail

readonly repository_root="$(git rev-parse --show-toplevel)"
readonly fork_branch="server/volia-integration"

cd "${repository_root}"

git submodule sync --recursive
git submodule update --init --recursive --remote --checkout

update_fork() {
    local path="$1"
    local upstream_url="$2"
    local upstream_branch="$3"

    if git -C "${path}" remote get-url upstream >/dev/null 2>&1; then
        git -C "${path}" remote set-url upstream "${upstream_url}"
    else
        git -C "${path}" remote add upstream "${upstream_url}"
    fi

    git -C "${path}" fetch --prune origin "${fork_branch}"
    git -C "${path}" fetch --prune upstream "${upstream_branch}"

    if git -C "${path}" show-ref --verify --quiet "refs/heads/${fork_branch}"; then
        git -C "${path}" switch "${fork_branch}"
    else
        git -C "${path}" show-ref --verify --quiet "refs/remotes/origin/${fork_branch}" || {
            printf 'Відсутня remote-гілка %s у %s\n' "${fork_branch}" "${path}" >&2
            return 1
        }

        git -C "${path}" switch --track -c "${fork_branch}" "origin/${fork_branch}"
    fi

    git -C "${path}" merge --ff-only "origin/${fork_branch}"
    git -C "${path}" merge --no-edit "upstream/${upstream_branch}"
}

update_fork \
    'txData/server/resources/[deps]/bob74_ipl' \
    'https://github.com/Bob74/bob74_ipl.git' \
    'master'

update_fork \
    'txData/server/resources/[deps]/cayo-perico-ultimate' \
    'https://github.com/alexlicuriceanu/cayo-perico-ultimate.git' \
    'main'

update_fork \
    'txData/server/resources/[deps]/screencapture' \
    'https://github.com/itschip/screencapture.git' \
    'main'
