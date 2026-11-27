#!/usr/bin/env bash
# scripts/ops/run.sh - Template for production scripts
# Copy this file, rename it, and fill in the TODO sections
# Run with: bash /path/to/your_script.sh

set -euo pipefail

# =============================================================================
# Configuration (EDIT THESE)
# =============================================================================

# Script identity
readonly SCRIPT_NAME="$(basename "${BASH_SOURCE[0]}")"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Change record this script implements (e.g., "CR-018")
readonly CHANGE_RECORD="CR-NNN"

# Human-readable description of the change
readonly CHANGE_DESCRIPTION="TODO: Describe the change"

# Backup directory (where to store pre-change dump)
readonly BACKUP_DIR="/tmp/bv_backups/$(date +%Y%m%d_%H%M%S)"

# PostgreSQL socket directory (throwaway cluster for rehearsal)
readonly PG_DATA_DIR="/tmp/pg_${SCRIPT_NAME%.*}"

# =============================================================================
# Load shared library
# =============================================================================

source "$REPO_ROOT/scripts/ops/lib.sh"

# =============================================================================
# Rehearsal functions (run on throwaway database)
# =============================================================================

rehearse() {
    printf '\n=== REHEARSAL ON THROWAY DATABASE ===\n'

    # Initialize throwaway cluster
    pg_init_cluster "$PG_DATA_DIR"

    # Apply migrations in order
    pg_apply_migrations "$PG_DATA_DIR" \
        "$REPO_ROOT/sql/001_init_schema.sql" \
        "$REPO_ROOT/sql/002_queue_lease_and_classification.sql"

    # TODO: Add rehearsal assertions here
    # Example:
    # psql -h "$PG_DATA_DIR" -U brainvault -d brainvault -c "
    #     SELECT enqueue_task('11111111-1111-1111-1111-111111111111', 'parse', 1, 3);
    #     SELECT * FROM claim_task('worker1', 30);
    # "

    printf 'Rehearsal assertions: TODO - add your tests\n'

    # Stop throwaway cluster
    pg_stop_cluster "$PG_DATA_DIR"
    rm -rf "$PG_DATA_DIR"

    printf 'Rehearsal complete.\n\n'
}

# =============================================================================
# Production apply function
# =============================================================================

apply() {
    printf '\n=== PRODUCTION APPLY ===\n'

    # TODO: Add production apply steps here
    # Example:
    # psql -h /tmp/pg_prod -U brainvault -d brainvault -f "$REPO_ROOT/sql/002_queue_lease_and_classification.sql"

    printf 'Production apply: TODO - add your steps\n'
}

# =============================================================================
# Verification function
# =============================================================================

verify() {
    printf '\n=== VERIFICATION ===\n'

    # TODO: Add verification steps here
    # Example:
    # psql -h /tmp/pg_prod -U brainvault -d brainvault -c "
    #     SELECT * FROM claim_task('worker1', 30);
    #     SELECT * FROM complete_task('task_uuid', 'worker1');
    # "

    printf 'Verification: TODO - add your checks\n'
}

# =============================================================================
# Rollback function (printed, not executed)
# =============================================================================

rollback_instructions() {
    cat <<'EOF'

=== ROLLBACK INSTRUCTIONS ===
If verification fails, run:

# 1. Restore database from backup
pg_restore -h /tmp/pg_prod -U brainvault -d brainvault -c /path/to/pre_change.dump

# 2. Or run manual rollback SQL:
# DROP VIEW document_needs_review;
# DROP FUNCTION classify_extraction(text, integer, integer, integer);
# DROP FUNCTION fail_task(uuid, text, text, text);
# DROP FUNCTION complete_task(uuid, text);
# DROP FUNCTION claim_task(text, integer);
# DROP FUNCTION enqueue_task(uuid, text, integer, integer);
# DROP INDEX uq_queue_one_active_task, idx_queue_lease;
# ALTER TABLE processing_queue
#   DROP CONSTRAINT processing_queue_status_check,
#   DROP CONSTRAINT processing_queue_error_class_check,
#   DROP CONSTRAINT processing_queue_attempts_check,
#   DROP CONSTRAINT processing_queue_lease_check,
#   DROP COLUMN not_before, DROP COLUMN max_attempts, DROP COLUMN locked_by,
#   DROP COLUMN lease_expires_at, DROP COLUMN started_at, DROP COLUMN finished_at,
#   DROP COLUMN error_class, DROP COLUMN last_error;

EOF
}

# =============================================================================
# Main
# =============================================================================

main() {
    printf '=== %s ===\n' "$SCRIPT_NAME"
    printf 'Change record: %s\n' "$CHANGE_RECORD"
    printf 'Description: %s\n' "$CHANGE_DESCRIPTION"

    # 1. Read-only gates
    gate_readonly "Repository is clean" git diff --quiet
    gate_readonly "SQL files exist" test -f "$REPO_ROOT/sql/001_init_schema.sql" -a -f "$REPO_ROOT/sql/002_queue_lease_and_classification.sql"

    # 2. Verified backup
    mkdir -p "$BACKUP_DIR"
    printf 'Taking pre-change backup to %s...\n' "$BACKUP_DIR"
    # TODO: Run actual backup command
    # pg_dump -h /tmp/pg_prod -U brainvault -Fc brainvault > "$BACKUP_DIR/pre_change.dump"
    # backup_verify "$BACKUP_DIR/pre_change.dump" 5

    # 3. Rehearsal on throwaway database
    rehearse

    # 4. Typed approval
    approval_prompt "$CHANGE_RECORD" "$CHANGE_DESCRIPTION"

    # 5. Apply
    apply

    # 6. Verify
    verify

    # 7. Rollback instructions (printed outside apply path)
    rollback_instructions

    # 8. Public scan before commit
    public_scan "$REPO_ROOT/docs" "$REPO_ROOT/sql" "$REPO_ROOT/scripts" "$REPO_ROOT/n8n" "$REPO_ROOT/tests"

    # 9. Publish (commit, push)
    # publish_commit "CR-NNN: description" sql/002_queue_lease_and_classification.sql
    # publish_push

    printf '\n=== DONE ===\n'
}

# Run main if not sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi