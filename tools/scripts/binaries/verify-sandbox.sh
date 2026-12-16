#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Younes BENMOUSSA <younes.benmoussa@bit-crafts.com>
# SPDX-License-Identifier: AGPL-3.0-or-later
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "${script_dir}/../../.." && pwd)"
inventory="tests/inventories/sandbox/hosts.yml"

for argument in "$@"; do
    case "${argument}" in
        --check|--diff|--syntax-check)
            printf 'verify-sandbox: %s would fake the proof; run a real converge\n' "${argument}" >&2
            exit 2
            ;;
    esac
done

cd "${root}"

playbook() {
    local label="$1"
    shift
    local log rc=0
    log="$(mktemp)"
    set +e
    ansible-playbook -i "${inventory}" "$@" >"${log}" 2>&1
    rc=$?
    set -e
    if [ "${rc}" -ne 0 ]; then
        printf '%s: exit %s\n' "${label}" "${rc}" >&2
        grep -v '^[[:space:]]*$' "${log}" | tail -n 10 >&2
        rm -f "${log}"
        return 1
    fi
    rm -f "${log}"
    return 0
}

run_with_recap() {
    local label="$1"
    shift
    local log rc=0
    log="$(mktemp)"
    set +e
    ansible-playbook -i "${inventory}" "$@" >"${log}" 2>&1
    rc=$?
    set -e
    if [ "${rc}" -ne 0 ]; then
        printf '%s: exit %s\n' "${label}" "${rc}" >&2
        grep -v '^[[:space:]]*$' "${log}" | tail -n 10 >&2
        rm -f "${log}"
        return 1
    fi
    grep '^test-host' "${log}" | grep 'changed=' | tail -n 1
    rm -f "${log}"
    return 0
}

changed_value() {
    printf '%s\n' "$1" | tr ' ' '\n' | awk -F= '$1 == "changed" { print $2 }'
}

failures=0

if recap="$(run_with_recap "first converge" playbooks/site.yml "$@")"; then
    printf 'PASS first converge %s\n' "${recap}"
else
    printf 'DEFECT first converge: FAIL exit 1\n'
    failures=1
fi

if [ "${failures}" -eq 0 ]; then
    if recap="$(run_with_recap "second converge" playbooks/site.yml "$@")"; then
        if [ "$(changed_value "${recap}")" != "0" ]; then
            printf 'DEFECT second converge is idempotent: FAIL %s\n' "${recap}"
            failures=1
        else
            printf 'PASS second converge is idempotent %s\n' "${recap}"
        fi
    else
        printf 'DEFECT second converge: FAIL exit 1\n'
        failures=1
    fi
fi

if [ "${failures}" -eq 0 ]; then
    if playbook "sandbox read-back" tests/playbooks/verify-sandbox.yml "$@"; then
        printf 'PASS sandbox read-back\n'
    else
        printf 'DEFECT sandbox read-back: FAIL exit 1\n'
        failures=1
    fi
fi

if [ "${failures}" -eq 0 ]; then
    printf 'VERDICT: PASS\n'
    exit 0
fi
printf 'VERDICT: FAIL\n'
exit 1
