# gt-config: Version-Controlled Gastown Configuration

This repository maintains a version-controlled set of Gastown (gt) configuration files for rapid recovery or deployment to new workspaces.

## Purpose

Gas Town workspaces consist of both **workspace-specific runtime files** (like rig definitions, daemon state, and issue data) and **reusable configuration files** (like agent settings, context documents, and beads config). This repository tracks only the latter, allowing you to:

- Version control your agent behavior and Claude Code settings
- Deploy consistent configurations across multiple workspaces
- Quickly recover from configuration errors with timestamped backups
- Track changes to agent context (CLAUDE.md) and hooks over time

## What Is Included

This repository contains **11 configuration files** that define agent behavior but not workspace identity:

| File | Purpose |
|------|---------|
| `.beads/config.yaml` | Beads issue tracker configuration (routing mode, settings) |
| `.claude/settings.local.json` | Town-level Claude Code permission allowlist |
| `.claude/commands/handoff.md` | Custom `/handoff` slash command |
| `.gitattributes` | Git merge driver for beads JSONL files |
| `.gitignore` | Git ignore rules for runtime state |
| `AGENTS.md` | Agent onboarding instructions and workflow |
| `CLAUDE.md` | Town-level development workflow and model selection guidance |
| `deacon/.claude/settings.json` | Deacon patrol agent hooks and plugin settings |
| `mayor/.claude/settings.json` | Mayor coordinator agent hooks and plugin settings |
| `mayor/CLAUDE.md` | Mayor role context, architecture, and command reference |
| `plugins/README.md` | Plugin system documentation |

These files control:
- **Agent behavior**: What hooks run, what plugins are enabled
- **Claude Code context**: What instructions agents receive on startup
- **Development workflow**: Model selection, cost awareness, work patterns
- **Beads configuration**: How issue tracking is configured

## What Is NOT Included

The following workspace-specific files are **intentionally excluded** and must be configured directly in each workspace:

### Workspace Identity
- `mayor/town.json` - Town name, version, owner, creation date
- `mayor/rigs.json` - Registry of rigs with git URLs and bead prefixes
- `mayor/overseer.json` - Overseer identity (name, email, username)
- `mayor/daemon.json` - Daemon patrol configuration (intervals, enabled agents)
- `settings/escalation.json` - Escalation routes and thresholds

### Runtime State
- `daemon/` - Daemon process state (PID, locks, logs)
- `.runtime/` - Ephemeral runtime data
- `**/state.json`, `**/*.lock` - Runtime state files
- `logs/` - Log directory
- `.events.jsonl`, `.feed.jsonl` - Event streams

### Data and Generated Content
- `.beads/beads.db*` - SQLite database (derived from JSONL)
- `.beads/issues.jsonl` - Issue data (workspace-specific)
- `.beads/routes.jsonl` - Bead routing table (generated from rigs.json)
- `.beads/formulas/` - Installed formula definitions
- `ccbootstrap/` - Bootstrap rig (workspace-created)
- `crew/`, `polecats/`, `refinery/` - Worker workspaces (git worktrees)

## Usage

### Deploying Configs to Workspace

Deploy configurations from gt-config TO your workspace:

```bash
# Deploy to default location (~/gt)
./deploy.sh

# Deploy to custom workspace
./deploy.sh /path/to/workspace

# Preview changes without applying
./deploy.sh --dry-run
```

**Command-Line Options:**
```
Usage: ./deploy.sh [OPTIONS] [TARGET_DIR]

Options:
  -n, --dry-run    Preview changes without applying them
  -h, --help       Show this help message

Arguments:
  TARGET_DIR       Target Gastown workspace (default: ~/gt)
```

### Syncing Configs from Workspace

Sync configurations FROM your workspace back TO gt-config (for version control):

```bash
# Sync from default location (~/gt)
./sync-from-workspace.sh

# Sync from custom workspace
./sync-from-workspace.sh /path/to/workspace

# Preview changes with diffs
./sync-from-workspace.sh --dry-run --diff

# Preview without diffs
./sync-from-workspace.sh --dry-run
```

**Command-Line Options:**
```
Usage: ./sync-from-workspace.sh [OPTIONS] [SOURCE_DIR]

Options:
  -n, --dry-run    Preview changes without applying them
  -d, --diff       Show diffs for changed files
  -h, --help       Show this help message

Arguments:
  SOURCE_DIR       Source Gastown workspace (default: ~/gt)
```

### Backup Location

All backups are stored in timestamped directories:

```
~/.gt-config-backups/
  20260201-143022/
  20260201-155430/
  [etc...]
```

Each backup mirrors the original file structure, making restoration straightforward.

## What Happens During Deployment

The deployment script performs these steps:

1. **Validate target directory** - Ensures the target exists and is writable
2. **Create timestamped backup** - Backs up any existing files that will be overwritten to `~/.gt-config-backups/<timestamp>/`
3. **Copy configuration files** - Copies all 11 files from gt-config to the target workspace, preserving permissions
4. **Report results** - Shows how many files were backed up, copied, and skipped

**Important**: The script does NOT:
- Restart any services or agents
- Modify runtime state
- Touch workspace-specific configuration files
- Create or modify beads data

## Post-Deployment Steps

After deploying configurations, you must manually reload them and verify correct operation.

### 1. Review Workspace-Specific Configs

These files are NOT managed by gt-config and should be reviewed after deployment:

```bash
# Verify overseer settings match your environment
cat ~/gt/mayor/overseer.json

# Confirm rig definitions are correct
cat ~/gt/mayor/rigs.json

# Check daemon patrol configuration
cat ~/gt/mayor/daemon.json

# Verify town identity
cat ~/gt/mayor/town.json
```

### 2. Reload Configurations

**Restart the daemon** to reload CLAUDE.md context and settings:

```bash
gt down && gt up
```

**Start new agent sessions** - Existing Claude Code sessions do NOT auto-reload `.claude/settings.json`. You must start new sessions for:
- Mayor
- Deacon
- Any polecats or crew members

**How hooks reload**:
- `SessionStart` hooks run when a new session starts and will load the updated `CLAUDE.md`
- `PreToolUse` hooks are re-evaluated from the updated `settings.json` in new sessions only
- `UserPromptSubmit` hooks similarly reload from the new settings

### 3. Verification Steps

Confirm configurations loaded correctly:

**Check daemon status:**
```bash
gt status
```

**Verify beads configuration:**
```bash
bd list
```

**Test mayor session** - Start a new mayor session and verify:
- CLAUDE.md context is injected
- Hooks are running (check for `gt prime --hook` output)
- Superpowers plugin is available

**Test deacon session** - Start a new deacon session and verify:
- Settings are applied
- Patrol plugins are functioning

**Check logs for errors:**
```bash
tail ~/gt/logs/*.log
tail ~/gt/daemon/daemon.log
```

**Verify mail system:**
```bash
gt mail inbox
```

### 4. Common Issues

**Hooks not firing**: Restart the session. Existing sessions cache settings.

**Daemon not picking up new context**: Run `gt down && gt up` to restart.

**Beads routing errors**: Check that `mayor/rigs.json` is correctly configured (not managed by this repo).

**Permission errors**: Ensure files have correct permissions. Run `chmod +x ~/gt/mayor/*.sh` if needed.

## Recovery from Backup

If deployment causes issues, restore from a backup:

### List Available Backups

```bash
ls -la ~/.gt-config-backups/
```

### Restore All Files

```bash
# Replace <timestamp> with the backup you want to restore
cp -rp ~/.gt-config-backups/<timestamp>/* ~/gt/
```

### Restore Individual File

```bash
# Example: restore just the mayor CLAUDE.md
cp -p ~/.gt-config-backups/<timestamp>/mayor/CLAUDE.md ~/gt/mayor/CLAUDE.md
```

### After Restoration

Follow the **Post-Deployment Steps** above to reload configurations:
1. Restart daemon: `gt down && gt up`
2. Start new agent sessions
3. Verify with `gt status`

## Typical Workflows

### One-Time Setup: Deploy to New Workspace

```bash
# 1. Clone this repository
git clone <repo-url> ~/repos/gt-config
cd ~/repos/gt-config

# 2. Preview deployment
./deploy.sh --dry-run

# 3. Deploy configurations
./deploy.sh

# 4. Restart daemon and verify
gt down && gt up
gt status
```

### Making Changes: Edit → Test → Sync → Commit

```bash
# 1. Edit configs in your working workspace
vim ~/gt/mayor/CLAUDE.md

# 2. Test changes thoroughly
gt down && gt up          # Restart daemon
# Start new agent sessions
# Verify behavior

# 3. Sync changes back to gt-config
cd ~/repos/gt-config
./sync-from-workspace.sh --dry-run --diff  # Preview with diffs
./sync-from-workspace.sh                    # Apply sync

# 4. Review and commit
git diff
git add .
git commit -m "Update mayor context with new workflow patterns"
git push
```

### Alternative: Edit in gt-config, Then Deploy

```bash
# 1. Edit configs directly in gt-config
cd ~/repos/gt-config
vim mayor/CLAUDE.md

# 2. Preview deployment
./deploy.sh --dry-run

# 3. Deploy to workspace
./deploy.sh

# 4. Test changes
gt down && gt up
# Start new sessions, verify behavior

# 5. Commit to version control (if tests pass)
git add .
git commit -m "Update agent hooks and context"
git push
```

## Updating This Repository

There are two workflows for updating gt-config (see "Typical Workflows" above for step-by-step examples):

### Workflow 1: Edit in Workspace, Then Sync Back (Recommended)

1. Edit configuration files directly in your working `~/gt` workspace
2. Test changes thoroughly (restart daemon, start new sessions, verify behavior)
3. Once validated, sync changes back to gt-config:
   ```bash
   cd /path/to/gt-config
   ./sync-from-workspace.sh --dry-run --diff  # Preview changes
   ./sync-from-workspace.sh                    # Apply sync
   ```
4. Review and commit changes to version control:
   ```bash
   git diff                                     # Review what changed
   git add .
   git commit -m "Update mayor context with new workflow patterns"
   git push
   ```

### Workflow 2: Edit in gt-config, Then Deploy

1. Edit configuration files directly in this repository
2. Deploy to workspace: `./deploy.sh`
3. Follow post-deployment steps to reload configurations
4. Verify changes work correctly
5. Commit to version control:
   ```bash
   git add .
   git commit -m "Update agent hooks and context"
   git push
   ```

### Important Notes

- **This is a one-way deployment tool**, not a bidirectional sync tool
- Changes made in `~/gt` are NOT automatically reflected in gt-config
- Always test changes before committing to version control
- Use descriptive commit messages that explain what changed and why

## File Manifest

The deployment script uses a hardcoded manifest of exactly 11 files. To add or remove files from deployment:

1. Edit `deploy.sh`
2. Modify the `FILES` array near the top of the script
3. Add or remove paths (relative to repository root)
4. Update this README.md to document the change

Example:
```bash
FILES=(
    ".beads/config.yaml"
    ".claude/settings.local.json"
    # ... add new files here
)
```

## Architecture Notes

### Why Separate Configuration from Runtime?

Gas Town workspaces contain a mix of:
- **Configuration** (how agents behave) - version controlled here
- **State** (what work is in progress) - workspace-specific, not version controlled
- **Identity** (rig URLs, town name) - workspace-specific, not version controlled

Separating these concerns allows:
- **Portability**: Deploy the same agent behavior to multiple workspaces
- **Recoverability**: Restore configurations without losing workspace data
- **Version Control**: Track changes to agent behavior over time
- **Experimentation**: Test new configurations in a staging workspace

### Git Merge Strategies

The `.gitattributes` file configures a custom `beads` merge driver for `.beads/issues.jsonl`. This is intentionally NOT included in gt-config deployments because:
- Issue data is workspace-specific
- The merge driver is only needed when multiple agents share a `.beads/issues.jsonl` file
- Configuration changes don't require special merge handling

## License

This is a personal configuration repository. Modify as needed for your workspace.

## Support

For issues or questions:
- Gas Town documentation: Check `~/gt/mayor/CLAUDE.md` for architecture and commands
- Beads documentation: Run `bd --help` or check `.beads/config.yaml`
- Claude Code: Run `/help` in any Claude Code session

---

**Quick Start**:
- **Deploy configs**: `./deploy.sh --dry-run` → review → `./deploy.sh`
- **Sync back changes**: `./sync-from-workspace.sh --dry-run --diff` → review → `./sync-from-workspace.sh`
