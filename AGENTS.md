# Agent Instructions

This project uses **bd** (beads) for issue tracking. Run `bd onboard` to get started.

## Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --status in_progress  # Claim work
bd close <id>         # Complete work
bd sync               # Sync with git
```

## Landing the Plane (Session Completion)

**When ending a work session**, you MUST complete ALL steps below. Work is NOT complete until `git push` succeeds.

**MANDATORY WORKFLOW:**

1. **File issues for remaining work** - Create issues for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **PUSH TO REMOTE** - This is MANDATORY:
   ```bash
   git pull --rebase
   bd sync
   git push
   git status  # MUST show "up to date with origin"
   ```
5. **Clean up** - Clear stashes, prune remote branches
6. **Verify** - All changes committed AND pushed
7. **Hand off** - Provide context for next session

**CRITICAL RULES:**
- Work is NOT complete until `git push` succeeds
- NEVER stop before pushing - that leaves work stranded locally
- NEVER say "ready to push when you are" - YOU must push
- If push fails, resolve and retry until it succeeds

## Best Practices & Patterns

### Creating Beads with Dependencies

When creating multiple beads for a project, **always configure blocking dependencies immediately** to ensure proper execution order.

**Why**: Beads are created without dependencies by default. Without explicit blocking relationships:
- `bd ready` shows all beads as ready (even if they depend on others)
- Risk of working on tasks out of order
- No visibility into which work can be parallelized

**Pattern**:
1. Create all beads first with `bd create`
2. Identify dependency layers (foundation → implementation → documentation)
3. Add blocking relationships with `bd dep <blocker-id> --blocks <blocked-id>`
4. Verify with `bd graph --all` and `bd ready`

**Example**:
```bash
# Create beads
bd create --title "Set up infrastructure"
bd create --title "Implement feature X"
bd create --title "Write documentation"

# Add dependencies (infrastructure must complete before feature)
bd dep be-abc --blocks be-xyz

# Verify structure
bd graph --all      # Visualize layers
bd ready            # Should show only Layer 0 beads
bd blocked          # Shows what's waiting
```

**Benefits**:
- Clear execution order
- Parallel work opportunities visible within layers
- `bd ready` accurately shows actionable work
- Prevents premature work on blocked tasks

**Common Layers**:
1. **Foundation**: Setup, configuration, dependencies
2. **Core**: Main implementation work
3. **Integration**: Connecting components, outputs
4. **Documentation**: README, examples, guides

### Bead Database Location: Rig vs HQ

**CRITICAL**: Rig-specific tasks and epics MUST be created in the rig's bead database, not in HQ.

**Why this matters**:
- HQ beads (`/Users/liteman/gt/.beads/`) are for town-level infrastructure and cross-rig coordination
- Rig beads (`/Users/liteman/gt/<rig>/.beads/`) are for project-specific work within that rig
- Mixing them causes organizational confusion and breaks rig isolation

**Best Practice**:
```bash
# WRONG - creates beads in HQ database
cd /Users/liteman/gt
bd create --title "Implement feature for bedrock project"  # ❌ Goes to HQ!

# CORRECT - creates beads in rig database
cd /Users/liteman/gt/bedrock
bd create --title "Implement feature for bedrock project"  # ✓ Goes to rig!

# Alternative: use --db flag to specify rig database
bd create --title "Task" --db /Users/liteman/gt/bedrock/.beads/
```

**Rule of Thumb**:
- **HQ beads**: Daemon management, rig setup, town-level plugins, cross-rig coordination
- **Rig beads**: ALL project implementation work, features, bugs, documentation for that specific rig

**When planning a new project**:
1. Create or navigate to the rig directory: `cd /Users/liteman/gt/<rig>`
2. Verify you're in the rig: `pwd` should show `*/gt/<rig>`
3. Create all beads from within the rig directory
4. Verify beads are in rig database: `bd list` should show your beads with the rig's prefix

### Design Before Implementation

For non-trivial work, use structured design before coding.

**Templates available at**: `~/gt/design/templates/`
- `DESIGN_DOCUMENT.md` - Feature/architecture design
- `ADR_TEMPLATE.md` - Decision documentation
- `SESSION_NOTES.md` - Design session tracking

**Where to save design artifacts**:
- **Rig-specific**: Save in `docs/design/` and `docs/adr/` within your worktree
- **Cross-rig**: Mayor handles these at town level (`design/adr/`)

**Design workflow**: For significant architectural decisions with multiple options or high reversal cost, use the structured 6-phase design process (Exploration → Requirements → Options → Decision → Detail → Validation) before implementation. See town-level `design/workflows/` for detailed guidance.

