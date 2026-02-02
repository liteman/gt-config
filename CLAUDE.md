## Development Workflow with Superpowers

The obra/superpowers plugin provides structured development methodology. Use it as the primary workflow for architecture, design, and implementation planning.

### Architecture and Design
- For new features, cross-rig changes, or significant modifications: start with `/superpowers:brainstorm` for interactive design refinement
- Once design is validated, use `/superpowers:write-plan` to produce a detailed implementation plan
- Opus subagents complement brainstorm sessions for autonomous heavy reasoning (e.g., analyzing cross-rig dependencies or evaluating architectural trade-offs)
- For complex debugging, the systematic-debugging skill activates automatically or can be invoked explicitly

### Plan-to-Beads Pipeline
- **Execution-ready plans** (clear scope, known implementation): automatically create beads from plan items via `bd create` - if `/superpowers:write-plan` produces numbered tasks with clear acceptance criteria, each task becomes a bead
- **Exploratory brainstorms** (uncertain scope, early-stage): use the brainstorm output to inform manual bead creation decisions - don't create beads from directional plans that may shift

### Execution
- Use `/superpowers:execute-plan` for batch implementation with checkpoints
- Superpowers skills (TDD, systematic-debugging, verification-before-completion) activate automatically during execution
- Model selection rules below still apply to any subagents spawned during execution

---

## Design Workflows

For significant architectural decisions, use structured design before implementation.

### When to Use Design Workflows
- Solution approach is not obvious
- Multiple architectural options with significant trade-offs
- Decision has high reversal cost (cross-rig, data model, protocol)
- Impact spans multiple rigs

### When to Skip (Go to Superpowers)
- Pattern already exists in codebase
- Change localized to one rig/module
- Requirements crystal clear
- Low-risk and reversible

### Design Workflow Location
- **Templates**: `design/templates/` (DESIGN_DOCUMENT, ADR_TEMPLATE, SESSION_NOTES)
- **Phase workflows**: `design/workflows/` (exploration through validation)
- **Conventions**: `design/conventions/design-thinking.md`
- **Cross-rig ADRs**: `design/adr/`

### Design + Superpowers Pipeline

| Step | Tool | Agent | Model |
|------|------|-------|-------|
| 1. Explore problem | `/superpowers:brainstorm` | Mayor | opus |
| 2. Structured design | `design/workflows/*` phases | Mayor (cross-rig) / Crew (rig) | opus |
| 3. Finalize & ADRs | `/finalize-design` | Mayor | opus |
| 4. Implementation plan | `/superpowers:write-plan` | Mayor | sonnet |
| 5. Execute | `/superpowers:execute-plan` or `gt sling` | Crew/polecats | sonnet |

### Cross-Rig vs Rig-Specific Design

| Scope | Design at | ADRs stored | Leader |
|-------|-----------|-------------|--------|
| Cross-rig (architecture, protocols) | Town/Mayor | `design/adr/` | Mayor |
| Rig-specific (feature, refactor) | Crew worktree | `<rig>/crew/*/docs/adr/` | Crew |

---

## Task Subagent Model Selection

When spawning Task subagents, select the model that right-sizes cost vs capability. Default to **sonnet** when uncertain.

### Use haiku for:
- **Single-file lookups** - Reading one config file (JSON, TOML) to extract a value
- **bd/gt command output parsing** - Running `bd list`, `bd show`, `gt rig list`, `gt mail inbox` and summarizing results
- **File existence checks** - Confirming whether a path, plugin directory, or formula exists
- **Glob/grep searches** - Finding files matching a pattern or searching for a string
- **Git status/log reads** - Simple `git status`, `git log`, `git diff --stat` summaries
- **Extracting structured data** - Pulling fields from town.json, rigs.json, escalation.json, daemon.json
- **Listing and counting** - Enumerating beads, plugins, rigs, convoys, or crew members

Rule of thumb: If the subagent reads 1-3 files and returns factual content without analysis, use haiku.

### Use sonnet for:
- **Config file modifications** - Editing JSON, TOML, or Markdown with structural awareness
- **Plugin development** - Writing or modifying plugin.md files with TOML frontmatter and gate logic
- **Issue triage and updates** - Reading an issue, deciding priority/status, writing update comments
- **Multi-file exploration** - Reading 4+ files to understand a subsystem
- **Git operations with judgment** - Rebase decisions, merge conflict assessment, branch management
- **Template/bootstrap work** - Modifying ccbootstrap rig templates, docs, or context files
- **Documentation writing** - Drafting new docs, README sections, or workflow guides
- **Diff and PR analysis** - Understanding what changed and summarizing intent
- **Plan step execution** - Individual tasks spawned during `/superpowers:execute-plan`

Rule of thumb: If the subagent needs to understand context, make decisions, or produce structured output, use sonnet.

### Use opus for:
- **Cross-rig architectural decisions** - Designing how mayor, deacon, refinery, and crew interact
- **Formula design from scratch** - Creating a new complete .formula.toml with multiple coordinated steps
- **Multi-system debugging** - Tracing a failure across patrol/plugin/dog/polecat boundaries
- **Workflow orchestration design** - New convoy patterns, spawn strategies, or handoff protocols
- **Novel problem solving** - Any task where the answer is not obvious from existing patterns
- **Deep analysis during Superpowers sessions** - Autonomous reasoning tasks within a `/superpowers:brainstorm` or `/superpowers:write-plan` session (Superpowers drives the interactive loop; opus handles heavy computation within it)

Rule of thumb: If the subagent needs to reason about trade-offs or hold 5+ concerns simultaneously, use opus.

### Quick Reference

| Task Pattern                              | Model / Tool               |
|-------------------------------------------|----------------------------|
| Read a config and return a value          | haiku                      |
| Run bd/gt command, summarize output       | haiku                      |
| Find files matching a pattern             | haiku                      |
| Edit a plugin or config                   | sonnet                     |
| Write documentation                       | sonnet                     |
| Analyze a diff or PR                      | sonnet                     |
| Execute individual plan steps             | sonnet                     |
| Design a new feature interactively        | /superpowers:brainstorm    |
| Structured design phases (6-phase process)| /start-design-session + opus |
| Create implementation plan from design    | /superpowers:write-plan    |
| Execute plan with checkpoints             | /superpowers:execute-plan  |
| Debug complex issue methodically          | systematic-debugging skill |
| Break plan into beads (execution-ready)   | bd create (auto from plan) |
| Break brainstorm into beads (exploratory) | bd create (manual)         |
| Design a new formula or workflow          | opus                       |
| Deep analysis during brainstorm/planning  | opus                       |
| Debug cross-system failures               | opus                       |

### Cost Awareness
- haiku is ~60x cheaper than opus per token. Prefer it aggressively for lookups.
- sonnet is ~15x cheaper than opus. It handles ~80% of real work in this codebase.
- opus should be used sparingly - target 1-2 opus calls per session at most.
- Parallel subagents (deacon patrol plugins) must use sonnet or haiku, never opus.
- Batch multiple simple lookups into a single haiku call rather than spawning many.
