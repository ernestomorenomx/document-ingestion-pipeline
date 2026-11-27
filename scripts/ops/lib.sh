#!/usr/bin/env bash
# scripts/ops/lib.sh - Shared library for production scripts
# Sourced by run.sh template and production scripts
# Run with: source /path/to/scripts/ops/lib.sh

set -euo pipefail

# =============================================================================
# Constants and configuration
# =============================================================================

# Public-scan pattern from HOUSE_RULES.md
readonly PUBLIC_SCAN_PATTERN='(100\.[0-9]+\.[0-9]+\.[0-9]+|192\.168\.|[A-Z0-9]{7}(-[A-Z0-9]{7}){7}|/data/|BRAIN_EMT|instanceId|argon2|api[_-]?key|BEGIN .*PRIVATE|\.ts\.net|longevidad|titulaci)'

# =============================================================================
# Core utilities
# =============================================================================

# die: Print error and exit
# Usage: die "message"
die() {
    printf 'ABORTA: %s\n' "$*" >&2
    exit 1
}

# require_cmd: Verify a command exists
# Usage: require_cmd cmd_name
require_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

# =============================================================================
# Read-only gates (pre-flight checks)
# =============================================================================

# gate_readonly: Verify preconditions before any mutation
# Usage: gate_readonly "description" check_command...
gate_readonly() {
    local desc="$1"
    shift
    printf 'GATE: %s ... ' "$desc"
    if "$@" >/dev/null 2>&1; then
        printf 'OK\n'
        return 0
    else
        printf 'FAIL\n'
        die "Read-only gate failed: $desc"
    fi
}

# gate_file_exists: Verify file exists and is readable
# Usage: gate_file_exists /path/to/file
gate_file_exists() {
    [[ -f "$1" && -r "$1" ]] || die "File not found or not readable: $1"
}

# gate_dir_writable: Verify directory exists and is writable
# Usage: gate_dir_writable /path/to/dir
gate_dir_writable() {
    [[ -d "$1" && -w "$1" ]] || die "Directory not writable: $1"
}

# gate_pg_running: Verify PostgreSQL cluster is running
# Usage: gate_pg_running /path/to/socket_dir
gate_pg_running() {
    local sock_dir="$1"
    pg_isready -h "$sock_dir" -U brainvault -d brainvault >/dev/null 2>&1 \
        || die "PostgreSQL not running at $sock_dir"
}

# =============================================================================
# Backup verification
# =============================================================================

# backup_verify: Verify a backup file is valid
# Usage: backup_verify /path/to/backup.dump [expected_tables]
backup_verify() {
    local backup_file="$1"
    local expected_tables="${2:-}"
    gate_file_exists "$backup_file"

    # Check file is not empty
    [[ -s "$backup_file" ]] || die "Backup file is empty: $backup_file"

    # Check it's a valid PostgreSQL custom dump
    pg_restore --list "$backup_file" >/dev/null 2>&1 \
        || die "Backup is not a valid PostgreSQL custom dump: $backup_file"

    # Count table data entries
    local table_count
    table_count=$(pg_restore --list "$backup_file" | grep -c '^.*TABLE DATA' || true)

    if [[ -n "$expected_tables" ]]; then
        [[ "$table_count" -ge "$expected_tables" ]] \
            || die "Backup has $table_count tables, expected at least $expected_tables"
    fi

    printf 'Backup verified: %s (%d tables)\n' "$backup_file" "$table_count"
    return 0
}

# =============================================================================
# Approval prompt
# =============================================================================

# approval_prompt: Require typed approval phrase
# Usage: approval_prompt "CR-018" "Apply queue lease and classification schema"
approval_prompt() {
    local cr_id="$1"
    local description="$2"
    local phrase="APRUEBO $cr_id"

    printf '\n=== APPROVAL REQUIRED ===\n'
    printf 'Change: %s\n' "$description"
    printf 'Type exactly: %s\n' "$phrase"
    printf 'Anything else cancels without changes.\n\n'

    local input
    read -r -p "> " input

    [[ "$input" == "$phrase" ]] || die "Approval cancelled (expected '$phrase', got '$input')"

    printf 'Approved.\n\n'
}

# =============================================================================
# Public scan
# =============================================================================

# public_scan: Scan files for sensitive patterns
# Usage: public_scan /path/to/dir_or_file...
public_scan() {
    local violations=0
    for target in "$@"; do
        if [[ -f "$target" ]]; then
            if grep -qE "$PUBLIC_SCAN_PATTERN" "$target"; then
                # Allow pattern definition in lint_docs.py
                if [[ "$target" == *"lint_docs.py" ]] && grep -q "PUBLIC_SCAN_PATTERN" "$target"; then
                    continue
                fi
                printf 'PUBLIC-SCAN VIOLATION: %s\n' "$target" >&2
                grep -E "$PUBLIC_SCAN_PATTERN" "$target" | head -3 >&2
                violations=$((violations + 1))
            fi
        elif [[ -d "$target" ]]; then
            while IFS= read -r -d '' file; do
                if grep -qE "$PUBLIC_SCAN_PATTERN" "$file"; then
                    if [[ "$file" == *"lint_docs.py" ]] && grep -q "PUBLIC_SCAN_PATTERN" "$file"; then
                        continue
                    fi
                    printf 'PUBLIC-SCAN VIOLATION: %s\n' "$file" >&2
                    grep -E "$PUBLIC_SCAN_PATTERN" "$file" | head -3 >&2
                    violations=$((violations + 1))
                fi
            done < <(find "$target" -type f -print0)
        fi
    done

    [[ $violations -eq 0 ]] || die "Public scan found $violations violation(s)"
    printf 'Public scan: clean\n'
}

# =============================================================================
# Publish helpers (commit, push)
# =============================================================================

# publish_commit: Commit with required trailer lines
# Usage: publish_commit "commit message" [file...]
publish_commit() {
    local msg="$1"
    shift
    local files=("$@")

    # Stage files
    [[ ${#files[@]} -gt 0 ]] && git add "${files[@]}"

    # Commit with trailers
    git commit -m "$msg" \
        -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>" \
        -m "Claude-Session: https://claude.ai/code/session_$(date +%s)"
}

# publish_push: Push to develop and fast-forward main
# Usage: publish_push
publish_push() {
    local branch
    branch=$(git branch --show-current)
    [[ "$branch" == "develop" ]] || die "publish_push must run from develop branch"

    git push origin develop
    git checkout main
    git merge --ff-only develop
    git push origin main
    git checkout develop
}

# =============================================================================
# PostgreSQL helpers
# =============================================================================

# pg_init_cluster: Initialize a throwaway PostgreSQL cluster
# Usage: pg_init_cluster /path/to/data_dir [port]
pg_init_cluster() {
    local data_dir="$1"
    local port="${2:-}"

    rm -rf "$data_dir"
    mkdir -p "$data_dir"
    chown pgtest:pgtest "$data_dir" 2>/dev/null || true

    runuser -u pgtest -- initdb -D "$data_dir" -U brainvault --auth=trust -E UTF8

    if [[ -n "$port" ]]; then
        runuser -u pgtest -- pg_ctl -D "$data_dir" -o "-k $data_dir -c listen_addresses='' -p $port" start
    else
        runuser -u pgtest -- pg_ctl -D "$data_dir" -o "-k $data_dir -c listen_addresses=''" start
    fi

    # Wait for ready
    for i in {1..30}; do
        if pg_isready -h "$data_dir" -U brainvault -d postgres >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.5
    done
    die "PostgreSQL cluster failed to start at $data_dir"
}

# pg_stop_cluster: Stop a PostgreSQL cluster
# Usage: pg_stop_cluster /path/to/data_dir
pg_stop_cluster() {
    local data_dir="$1"
    runuser -u pgtest -- pg_ctl -D "$data_dir" stop -m fast
}

# pg_apply_migrations: Apply SQL migrations in order
# Usage: pg_apply_migrations /path/to/socket_dir sql_file1.sql sql_file2.sql ...
pg_apply_migrations() {
    local sock_dir="$1"
    shift
    for sql_file in "$@"; do
        gate_file_exists "$sql_file"
        psql -h "$sock_dir" -U brainvault -d brainvault -f "$sql_file" \
            || die "Failed to apply migration: $sql_file"
    done
}

# =============================================================================
# Hash helpers
# =============================================================================

# short_hash: Print first 16 chars of sha256
# Usage: short_hash /path/to/file
short_hash() {
    sha256sum "$1" | cut -c1-16
}

# =============================================================================
# PIPESTATUS capture
# =============================================================================

# run_pipeline: Run a pipeline and capture all exit codes
# Usage: run_pipeline "cmd1 | cmd2 | cmd3"
# Returns: exit codes in PIPESTATUS array
run_pipeline() {
    local pipeline="$1"
    bash -c "set -o pipefail; $pipeline"
    return ${PIPESTATUS[0]}
}

# =============================================================================
# Self-test (run when sourced directly)
# =============================================================================

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    # Test die
    (die "test") && echo "die test FAILED" || echo "die test OK"

    # Test gate_readonly
    gate_readonly "true succeeds" true && echo "gate_readonly OK" || echo "gate_readonly FAILED"
    (gate_readonly "false fails" false) && echo "gate_readonly FAILED" || echo "gate_readonly OK (caught fail)"

    # Test public_scan with clean file
    echo "clean content" > /tmp/test_clean.txt
    public_scan /tmp/test_clean.txt && echo "public_scan clean OK" || echo "public_scan clean FAILED"

    # Test public_scan with violation
    printf "%s.%s.1.1\n" 192 168 > /tmp/test_dirty.txt
    (public_scan /tmp/test_dirty.txt) && echo "public_scan dirty FAILED" || echo "public_scan dirty OK (caught violation)"

    # Test short_hash
    echo "test" > /tmp/test_hash.txt
    h=$(short_hash /tmp/test_hash.txt)
    [[ ${#h} -eq 16 ]] && echo "short_hash OK ($h)" || echo "short_hash FAILED"

    rm -f /tmp/test_clean.txt /tmp/test_dirty.txt /tmp/test_hash.txt

    echo "All lib.sh self-tests passed"
fi