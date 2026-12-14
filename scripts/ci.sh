#!/usr/bin/env bash
# CanvasOps CI helper.
#
# Run all phases locally:       bash scripts/ci.sh
# Run one phase for Jenkins:    bash scripts/ci.sh prepare
# Available phases: all, check, prepare, build, lint, start, test, cleanup

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}" || exit 1

# Never let local .env values leak into the isolated CI stack.
unset DB_NAME DB_USER DB_PASSWORD DB_SSLMODE \
    GRAFANA_ADMIN_USER GRAFANA_ADMIN_PASSWORD \
    APP_PORT GRAFANA_PORT DB_PORT 2>/dev/null || true

readonly COMPOSE_PROJECT_NAME="paintings-hall-ci"
export COMPOSE_PROJECT_NAME
readonly CI_ENV_FILE=".env.ci"
readonly LOG_FILE="compose-logs.txt"
readonly APP_PORT="${CI_APP_PORT:-18081}"
readonly GRAFANA_PORT="${CI_GRAFANA_PORT:-13000}"
readonly DB_PORT="${CI_DB_PORT:-15432}"
readonly BASE_URL="http://localhost:${APP_PORT}"
readonly GRAFANA_URL="http://localhost:${GRAFANA_PORT}"
readonly READY_TIMEOUT="${CI_READY_TIMEOUT:-180}"

log() {
    printf '==> %s\n' "$*"
}

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

require_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        die "$1 is required."
    fi
}

compose() {
    docker compose -p "${COMPOSE_PROJECT_NAME}" --env-file "${CI_ENV_FILE}" "$@"
}

generate_password() {
    if command -v openssl >/dev/null 2>&1; then
        openssl rand -hex 24
    else
        od -An -N24 -tx1 /dev/urandom | tr -d ' \n'
    fi
}

check_docker() {
    log "Checking Docker"
    require_command docker
    require_command curl

    docker --version
    docker compose version

    if ! docker info >/dev/null 2>&1; then
        printf 'ERROR: Jenkins cannot access Docker.\n' >&2
        printf 'Linux: sudo usermod -aG docker jenkins && sudo systemctl restart jenkins\n' >&2
        printf 'Windows: enable Docker Desktop WSL integration for your distro.\n' >&2
        return 1
    fi
}

prepare_environment() {
    log "Creating temporary CI credentials"
    umask 077

    cat > "${CI_ENV_FILE}" <<EOF
DB_NAME=paintings_hall-db
DB_USER=yashu
DB_PASSWORD=$(generate_password)
GRAFANA_ADMIN_USER=yashu
GRAFANA_ADMIN_PASSWORD=$(generate_password)
APP_PORT=${APP_PORT}
GRAFANA_PORT=${GRAFANA_PORT}
DB_PORT=${DB_PORT}
EOF

    chmod 600 "${CI_ENV_FILE}"

    log "Validating Docker Compose"
    compose config --quiet
}

build_image() {
    log "Building the application image"
    compose build
}

lint_php() {
    log "Checking PHP syntax"
    compose run -T --rm --no-deps app \
        sh -c 'find /var/www/html -name "*.php" -print0 | xargs -0 -n1 php -l'
}

wait_for() {
    local url="$1"
    local timeout="${2:-${READY_TIMEOUT}}"
    local elapsed=0
    local code

    echo "Waiting for ${url} (timeout: ${timeout}s)..."
    while [ "${elapsed}" -lt "${timeout}" ]; do
        code="$(curl -s --max-time 5 -o /dev/null -w '%{http_code}' "${url}" 2>/dev/null || true)"
        if [ "${code}" = "200" ]; then
            echo "Ready: ${url}"
            return 0
        fi
        elapsed=$((elapsed + 1))
        sleep 1
    done

    printf 'ERROR: timed out waiting for %s\n' "${url}" >&2
    return 1
}

start_stack() {
    log "Starting the isolated stack"
    compose up -d

    if ! wait_for "${BASE_URL}" 180; then
        compose logs --no-color || true
        return 1
    fi

    if ! wait_for "${GRAFANA_URL}/api/health" 120; then
        compose logs --no-color || true
        return 1
    fi
}

run_smoke_tests() {
    log "Running smoke tests"
    ENV_FILE="${CI_ENV_FILE}" \
    COMPOSE_ENV_FILE="${CI_ENV_FILE}" \
    bash "${ROOT_DIR}/tests/smoke.sh"
}

write_compose_logs() {
    if [ -f "${CI_ENV_FILE}" ] && docker info >/dev/null 2>&1; then
        {
            compose ps -a
            compose logs --no-color
        } > "${LOG_FILE}" 2>&1 || true
    else
        printf 'No CI stack logs were available.\n' > "${LOG_FILE}"
    fi
}

remove_ci_stack() {
    if [ -f "${CI_ENV_FILE}" ] && docker info >/dev/null 2>&1; then
        compose down -v --remove-orphans >/dev/null 2>&1 || true
    fi
    rm -f "${CI_ENV_FILE}"
}

cleanup_ci() {
    local status="${1:-0}"
    trap - EXIT

    echo
    log "Saving container logs"
    write_compose_logs

    log "Removing the CI stack"
    remove_ci_stack

    log "CI cleanup complete"
    return "${status}"
}

run_all() {
    rc=0
    trap 'rc=$?; cleanup_ci "$rc" || true; exit "$rc"' EXIT

    check_docker
    prepare_environment
    build_image
    lint_php
    start_stack
    run_smoke_tests

    echo
    echo "CI passed."
    echo "Logs saved to ${LOG_FILE}"
}

case "${1:-all}" in
    all)
        run_all
        ;;
    check)
        check_docker
        ;;
    prepare)
        prepare_environment
        ;;
    build)
        build_image
        ;;
    lint)
        lint_php
        ;;
    start)
        start_stack
        ;;
    test)
        run_smoke_tests
        ;;
    cleanup)
        cleanup_ci 0
        ;;
    *)
        echo "Usage: $0 [all|check|prepare|build|lint|start|test|cleanup]" >&2
        exit 2
        ;;
esac
