#!/usr/bin/env bash
#
# deploy.sh - Deploy gt-config files to a Gastown workspace
#
# Usage: ./deploy.sh [OPTIONS] [TARGET_DIR]
#
# Options:
#   -n, --dry-run    Preview changes without applying them
#   -h, --help       Show this help message
#
# Arguments:
#   TARGET_DIR       Target Gastown workspace (default: ~/gt)
#

set -euo pipefail

# ============================================================================
# Constants
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_TARGET="$HOME/gt"
BACKUP_BASE="$HOME/.gt-config-backups"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

# File manifest - configuration files to deploy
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
TARGET_DIR=""
BACKUP_DIR=""
FILES_BACKED_UP=0
FILES_COPIED=0
FILES_SKIPPED=0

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

# ============================================================================
# Usage
# ============================================================================

usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS] [TARGET_DIR]

Deploy gt-config files to a Gastown workspace with automatic backups.

Options:
  -n, --dry-run    Preview changes without applying them
  -h, --help       Show this help message

Arguments:
  TARGET_DIR       Target Gastown workspace (default: ~/gt)

Examples:
  $(basename "$0")                    # Deploy to ~/gt
  $(basename "$0") /custom/path       # Deploy to custom location
  $(basename "$0") --dry-run          # Preview changes

Backups:
  Existing files are backed up to: ~/.gt-config-backups/<timestamp>/

EOF
    exit 0
}

# ============================================================================
# Backup Function
# ============================================================================

create_backup() {
    local target_file="$1"
    local relative_path="${target_file#$TARGET_DIR/}"
    local backup_file="$BACKUP_DIR/$relative_path"
    local backup_parent="$(dirname "$backup_file")"

    if [[ "$DRY_RUN" == true ]]; then
        log_info "Would backup: $relative_path"
        return 0
    fi

    # Create backup directory structure
    mkdir -p "$backup_parent"

    # Copy file preserving permissions and timestamps
    if cp -p "$target_file" "$backup_file"; then
        log_info "Backed up: $relative_path"
        ((FILES_BACKED_UP++))
    else
        log_error "Failed to backup: $relative_path"
        return 1
    fi
}

# ============================================================================
# Copy Function
# ============================================================================

copy_file() {
    local source_file="$1"
    local target_file="$2"
    local relative_path="${target_file#$TARGET_DIR/}"
    local target_parent="$(dirname "$target_file")"

    if [[ "$DRY_RUN" == true ]]; then
        log_info "Would copy: $relative_path"
        ((FILES_COPIED++))
        return 0
    fi

    # Create target directory if needed
    mkdir -p "$target_parent"

    # Copy file preserving permissions
    if cp -p "$source_file" "$target_file"; then
        log_success "Copied: $relative_path"
        ((FILES_COPIED++))
    else
        log_error "Failed to copy: $relative_path"
        return 1
    fi
}

# ============================================================================
# Deploy Function
# ============================================================================

deploy() {
    log_info "Starting deployment to: $TARGET_DIR"
    if [[ "$DRY_RUN" == true ]]; then
        log_warn "DRY RUN MODE - No changes will be made"
    else
        log_info "Backup directory: $BACKUP_DIR"
    fi
    echo

    # Process each file in the manifest
    for relative_path in "${FILES[@]}"; do
        local source_file="$SCRIPT_DIR/$relative_path"
        local target_file="$TARGET_DIR/$relative_path"

        # Check if source file exists
        if [[ ! -f "$source_file" ]]; then
            log_warn "Source file missing, skipping: $relative_path"
            ((FILES_SKIPPED++))
            continue
        fi

        # Backup existing target file if it exists
        if [[ -f "$target_file" ]]; then
            if ! create_backup "$target_file"; then
                log_error "Backup failed for: $relative_path (aborting)"
                return 1
            fi
        fi

        # Copy source to target
        if ! copy_file "$source_file" "$target_file"; then
            log_error "Copy failed for: $relative_path (aborting)"
            return 1
        fi
    done

    echo
    print_summary
}

# ============================================================================
# Summary Report
# ============================================================================

print_summary() {
    log_info "Deployment Summary:"
    echo "  Files backed up: $FILES_BACKED_UP"
    echo "  Files copied:    $FILES_COPIED"
    echo "  Files skipped:   $FILES_SKIPPED"
    echo

    if [[ "$DRY_RUN" == true ]]; then
        log_info "Dry run complete - no changes were made"
    else
        log_success "Deployment complete!"
        echo
        log_warn "IMPORTANT: New configurations will not take effect until you:"
        echo "  1. Restart the daemon: gt down && gt up"
        echo "  2. Start new agent sessions (existing sessions don't auto-reload)"
        echo "  3. Verify with: gt status"
        echo
        log_info "For detailed post-deployment steps, see README.md"

        if [[ $FILES_BACKED_UP -gt 0 ]]; then
            echo
            log_info "Backups saved to: $BACKUP_DIR"
            log_info "To restore: cp -rp $BACKUP_DIR/* $TARGET_DIR/"
        fi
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
            -h|--help)
                usage
                ;;
            -*)
                log_error "Unknown option: $1"
                usage
                exit 1
                ;;
            *)
                if [[ -z "$TARGET_DIR" ]]; then
                    TARGET_DIR="$1"
                else
                    log_error "Multiple target directories specified"
                    usage
                    exit 1
                fi
                shift
                ;;
        esac
    done

    # Use default target if not specified
    if [[ -z "$TARGET_DIR" ]]; then
        TARGET_DIR="$DEFAULT_TARGET"
    fi

    # Expand tilde in target path
    TARGET_DIR="${TARGET_DIR/#\~/$HOME}"

    # Convert to absolute path
    TARGET_DIR="$(cd "$TARGET_DIR" 2>/dev/null && pwd)" || {
        log_error "Target directory does not exist: $TARGET_DIR"
        echo
        echo "To create it, run:"
        echo "  mkdir -p $TARGET_DIR"
        echo "  gt init $TARGET_DIR"
        exit 2
    }

    # Validate target directory is writable
    if [[ ! -w "$TARGET_DIR" ]]; then
        log_error "Target directory is not writable: $TARGET_DIR"
        exit 2
    fi

    # Set backup directory
    BACKUP_DIR="$BACKUP_BASE/$TIMESTAMP"

    # Run deployment
    deploy
}

# ============================================================================
# Entry Point
# ============================================================================

main "$@"
