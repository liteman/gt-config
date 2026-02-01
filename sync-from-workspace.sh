#!/usr/bin/env bash
#
# sync-from-workspace.sh - Sync configuration files FROM workspace TO gt-config
#
# Usage: ./sync-from-workspace.sh [OPTIONS] [SOURCE_DIR]
#
# Options:
#   -n, --dry-run    Preview changes without applying them
#   -d, --diff       Show diffs for changed files
#   -h, --help       Show this help message
#
# Arguments:
#   SOURCE_DIR       Source Gastown workspace (default: ~/gt)
#

set -euo pipefail

# ============================================================================
# Constants
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_SOURCE="$HOME/gt"

# File manifest - must match deploy.sh
FILES=(
    ".beads/config.yaml"
    ".claude/settings.local.json"
    ".claude/commands/handoff.md"
    ".gitattributes"
    ".gitignore"
    "AGENTS.md"
    "CLAUDE.md"
    "deacon/.claude/settings.json"
    "mayor/.claude/settings.json"
    "mayor/CLAUDE.md"
    "plugins/README.md"
)

# ============================================================================
# Global State
# ============================================================================

DRY_RUN=false
SHOW_DIFF=false
SOURCE_DIR=""
FILES_UPDATED=0
FILES_UNCHANGED=0
FILES_NEW=0
FILES_MISSING=0

# ============================================================================
# Logging Functions
# ============================================================================

log_info() {
    echo "[INFO] $*"
}

log_warn() {
    echo "[WARN] $*" >&2
}

log_error() {
    echo "[ERROR] $*" >&2
}

log_success() {
    echo "[✓] $*"
}

log_changed() {
    echo "[~] $*"
}

log_new() {
    echo "[+] $*"
}

# ============================================================================
# Usage
# ============================================================================

usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS] [SOURCE_DIR]

Sync configuration files FROM a Gastown workspace TO gt-config repository.

This is the reverse of deploy.sh - use it to update gt-config after making
changes in your running workspace.

Options:
  -n, --dry-run    Preview changes without applying them
  -d, --diff       Show diffs for changed files
  -h, --help       Show this help message

Arguments:
  SOURCE_DIR       Source Gastown workspace (default: ~/gt)

Examples:
  $(basename "$0")                    # Sync from ~/gt
  $(basename "$0") /custom/path       # Sync from custom workspace
  $(basename "$0") --dry-run --diff   # Preview with diffs

Workflow:
  1. Make changes in ~/gt (edit configs, test thoroughly)
  2. Run this script to sync changes back to gt-config
  3. Review changes: git diff
  4. Commit to version control: git add . && git commit

EOF
    exit 0
}

# ============================================================================
# Diff Function
# ============================================================================

show_file_diff() {
    local source_file="$1"
    local dest_file="$2"
    local relative_path="$3"

    echo
    echo "============================================================"
    echo "Changes in: $relative_path"
    echo "============================================================"

    # diff returns 1 when files differ, 0 when identical, 2 on error
    # We want to show the diff regardless, so don't fail on exit code 1
    diff -u "$dest_file" "$source_file" 2>/dev/null || true

    echo
}

# ============================================================================
# Sync Function
# ============================================================================

sync_file() {
    local source_file="$1"
    local dest_file="$2"
    local relative_path="$3"
    local dest_parent="$(dirname "$dest_file")"

    # Check if source exists
    if [[ ! -f "$source_file" ]]; then
        log_warn "Missing in workspace: $relative_path"
        FILES_MISSING=$((FILES_MISSING + 1))
        return 0
    fi

    # Check if destination exists
    if [[ ! -f "$dest_file" ]]; then
        # New file
        if [[ "$DRY_RUN" == true ]]; then
            log_new "Would add: $relative_path"
        else
            mkdir -p "$dest_parent"
            if cp -p "$source_file" "$dest_file"; then
                log_new "Added: $relative_path"
            else
                log_error "Failed to add: $relative_path"
                return 1
            fi
        fi
        FILES_NEW=$((FILES_NEW + 1))
        return 0
    fi

    # Check if files differ
    if cmp -s "$source_file" "$dest_file"; then
        # Files are identical
        log_info "Unchanged: $relative_path"
        FILES_UNCHANGED=$((FILES_UNCHANGED + 1))
        return 0
    fi

    # Files differ - show diff if requested
    if [[ "$SHOW_DIFF" == true ]] && [[ "$DRY_RUN" == true ]]; then
        show_file_diff "$source_file" "$dest_file" "$relative_path"
    fi

    # Update file
    if [[ "$DRY_RUN" == true ]]; then
        log_changed "Would update: $relative_path"
    else
        if cp -p "$source_file" "$dest_file"; then
            log_changed "Updated: $relative_path"
        else
            log_error "Failed to update: $relative_path"
            return 1
        fi
    fi
    FILES_UPDATED=$((FILES_UPDATED + 1))
}

# ============================================================================
# Sync All Files
# ============================================================================

sync_all() {
    log_info "Syncing from workspace: $SOURCE_DIR"
    log_info "Syncing to gt-config: $SCRIPT_DIR"
    if [[ "$DRY_RUN" == true ]]; then
        log_warn "DRY RUN MODE - No changes will be made"
    fi
    echo

    # Process each file in the manifest
    for relative_path in "${FILES[@]}"; do
        local source_file="$SOURCE_DIR/$relative_path"
        local dest_file="$SCRIPT_DIR/$relative_path"

        sync_file "$source_file" "$dest_file" "$relative_path"
    done

    echo
    print_summary
}

# ============================================================================
# Summary Report
# ============================================================================

print_summary() {
    log_info "Sync Summary:"
    echo "  Files updated:   $FILES_UPDATED"
    echo "  Files added:     $FILES_NEW"
    echo "  Files unchanged: $FILES_UNCHANGED"
    echo "  Files missing:   $FILES_MISSING"
    echo

    if [[ "$DRY_RUN" == true ]]; then
        log_info "Dry run complete - no changes were made"
        if [[ $FILES_UPDATED -gt 0 ]] || [[ $FILES_NEW -gt 0 ]]; then
            echo
            log_info "To apply changes, run without --dry-run:"
            echo "  ./sync-from-workspace.sh"
        fi
    else
        if [[ $FILES_UPDATED -gt 0 ]] || [[ $FILES_NEW -gt 0 ]]; then
            log_success "Sync complete!"
            echo
            log_info "Next steps:"
            echo "  1. Review changes: git diff"
            echo "  2. Test deployment: ./deploy.sh --dry-run"
            echo "  3. Commit changes: git add . && git commit -m 'Update configs from workspace'"
        else
            log_success "All files are already up to date!"
        fi
    fi

    if [[ $FILES_MISSING -gt 0 ]]; then
        echo
        log_warn "Warning: $FILES_MISSING file(s) missing from workspace"
        log_info "This may indicate the workspace is incomplete or uses a different structure"
    fi
}

# ============================================================================
# Main Function
# ============================================================================

main() {
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -n|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -d|--diff)
                SHOW_DIFF=true
                shift
                ;;
            -h|--help)
                usage
                ;;
            -*)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
            *)
                if [[ -z "$SOURCE_DIR" ]]; then
                    SOURCE_DIR="$1"
                else
                    log_error "Multiple source directories specified"
                    usage
                    exit 1
                fi
                shift
                ;;
        esac
    done

    # Use default source if not specified
    if [[ -z "$SOURCE_DIR" ]]; then
        SOURCE_DIR="$DEFAULT_SOURCE"
    fi

    # Expand tilde in source path
    SOURCE_DIR="${SOURCE_DIR/#\~/$HOME}"

    # Convert to absolute path
    SOURCE_DIR="$(cd "$SOURCE_DIR" 2>/dev/null && pwd)" || {
        log_error "Source directory does not exist: $SOURCE_DIR"
        echo
        echo "Make sure your Gastown workspace exists at the specified path."
        exit 2
    }

    # Validate source directory looks like a Gastown workspace
    if [[ ! -d "$SOURCE_DIR/mayor" ]]; then
        log_error "Source directory doesn't look like a Gastown workspace (no mayor/ directory)"
        log_error "Path: $SOURCE_DIR"
        exit 2
    fi

    # Run sync
    sync_all
}

# ============================================================================
# Entry Point
# ============================================================================

main "$@"
