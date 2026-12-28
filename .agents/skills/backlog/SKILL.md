---
name: backlog
description: Backlog.md task management workflow with two planning modes — direct (sandbox two-stage) and plannotator (plan file reviewed in the browser) — over one execution stage. Use when the user mentions "tasks", "backlog.md", "backlog", "todo", or the conversation involves tracking or planning work items.
---

# Backlog.md Workflow

This project uses Backlog.md for task and project management.

## Instructions

Run `backlog instructions overview` before answering or taking action. Use the overview to decide whether to search, read, create, or update Backlog tasks.

Use the detailed guides when needed:
- `backlog instructions task-creation` for creating or splitting tasks
- `backlog instructions task-execution` for planning and implementation workflow
- `backlog instructions task-finalization` for completion and handoff

The `task-execution` guide describes planning and implementation as one flow. The
modes below narrow it: a sandbox permits one of the two stages, never both, and
task creation gathers context exactly as planning does.

Use `backlog <command> --help` before running unfamiliar commands. Help shows options, fields, and examples.

Do not edit Backlog task, draft, document, decision, or milestone markdown files directly. Use the `backlog` CLI so metadata, relationships, and history stay consistent.

## Operating Modes

Backlog owns the task in both modes: its description, acceptance criteria,
definition of done, status, assignee, and the pointer to its plan. The modes
differ in who writes the plan and where implementation progress is recorded.

| | Direct mode | Plannotator mode |
|---|---|---|
| Planning runs in | A sandbox: repo read-only, `backlog/` writable | Plannotator plan mode |
| Plan of record | `--plan` text on the task | `backlog/plans/task-<id>-<slug>.md` |
| Plan review | The user reads the task | Plannotator's browser review UI |
| Progress | `--append-notes` on the task | The plan file's checklist |
| Acceptance criteria and definition of done | Backlog | Backlog |

Ask the user which mode to use before planning, unless their request names one.
The modes differ in what the planning stage may write, and picking wrong costs
either the backlog record or the plan review.

## Plannotator Mode

Plannotator's plan mode has no `bash` and no backlog CLI, so every Backlog edit
for the task falls before the handover or after execution starts.

1. Prepare the task in a normal session: create or pick it, complete its
   acceptance criteria and definition of done, then mark it in progress with
   `-s "<active status>" -a @agent`. Leave the plan empty; planning writes it.
2. Hand over by asking the user to run `/plannotator-plan-mode`. The plan path
   convention comes from `~/.pi/agent/plannotator.json`, which places the file at
   `backlog/plans/task-<id>-<slug>.md`, using the task's lowercase on-disk ID and
   a kebab-case slug of its title.
3. Planning has no `backlog` command, so it lists Backlog changes as plan steps:
   the status transitions, acceptance criteria edits, and definition of done
   items that execution applies.
4. Execution links the plan to the task as its first step, before any
   implementation:
   ```bash
   backlog task edit TASK-3 --add-doc backlog/plans/task-3-<slug>.md \
     --plan "Plan is managed by plannotator, see the linked document."
   ```
   The task holds a pointer; the plan file stays the plan of record.
5. Progress and implementation notes live in the plan file. Acceptance criteria
   and definition of done are checked on the task with `--check-ac` and
   `--check-dod`, and the task carries the terminal status and final summary.

## Direct Mode

### Two-Stage Execution Model

Backlog tasks are worked in two stages with different capabilities. The task file
is the only channel between them: everything the execution stage needs must be
recorded in the task before execution starts.

| | Planning stage | Execution stage |
|---|---|---|
| Network | Available: web search, doc fetchers, upstream repos, PR state | Unavailable, unless the plan records a relaxed run |
| Repo files | Read-only, writes fail | Read-write |
| `backlog/` and VCS | Read-write | Read-write |
| Deliverable | A complete plan recorded in the task | The implemented change |

Detect the stage instead of assuming it. A write outside `backlog/` failing with
`Read-only file system` means planning stage; a network call that cannot resolve
means execution stage. When the sandbox does not make the stage obvious, ask the
user which one you are in before doing work.

#### Creation and Planning: Context Gathering Only

Task creation and the planning stage gather context and verify nothing. A test
command compiles code or runs code dynamically over input; it belongs to the
execution stage, whatever the sandbox would permit.

- Test command, banned here: `cargo build`, `nix build`, `make`, `pytest`, a
  linter, a type checker, a check-mode formatter, a benchmark, a dry run, a
  script fed a fixture, a container started to see what it prints, a CI entry
  point.
- Context gathering, allowed: `backlog` reads, `--help`, `--version`, `which`,
  `command -v`, file and log reads (`cat`, `grep`, `rg`, `jj log`, `git log`,
  `git show`), lockfile and dependency inspection, `nix flake metadata`, a
  `git clone` or prefetch into temporary storage, web search, doc fetchers,
  upstream source and PR/issue state. Help and version output is always
  gathering, whatever the command does.
- Plan writing, allowed: the plan records the exact verification commands the
  executor is to run. Naming a command is not running it.
- Every command stays read-only: nothing writes into the tree or the Nix store.

The guides' research step reads code, tests, and conventions, and running them is
what this section narrows.

#### Planning Stage

Purpose: turn the task into instructions that need no further discovery, because
the executor cannot look anything up.

- Web browsing, documentation tools, and upstream source inspection are allowed.
- Only `backlog/` and the VCS metadata directory (`.git`/`.jj`) accept writes.
- Context gathering only, with no tests, builds, or checks
  ([above](#creation-and-planning-context-gathering-only)).
- Fetch whatever the executor would otherwise have to fetch: upstream versions,
  API signatures, upstream PR and issue state, release notes, config formats, CLI
  flags. Quote the relevant facts into the plan with their source URL. A bare link
  is lost information, since the executor cannot follow it.
- Resolve repo references to exact paths, and to line numbers or symbol names
  where they matter. Reading the files you reference is allowed.
- Leave the task status untouched. A plan recorded on a `To Do` task is the
  normal handoff.

Write the plan with the CLI, never by editing task markdown:

```bash
backlog task edit TASK-123 --plan $'1. First step\n2. Second step'

backlog task edit TASK-123 --add-ref https://example.com/upstream-pr
```

A plan is complete when a competent agent could execute it with no network
access, or when it records why it cannot (item 6 below). Cover, in this order:

1. Goal, and the observable change that satisfies each acceptance criterion.
2. Local context: files to change and files to read, with paths plus relevant
   symbols or line anchors, and the conventions those files follow.
3. External facts: versions, signatures, format examples, upstream state, quoted
   verbatim with sources.
4. Ordered implementation steps, each naming its file and the intended edit.
5. Verification commands that work offline: existing tests, builds from locked
   inputs, linters, and the expected result of each. Record them; do not run them.
6. Risks, blockers, and open questions, with what to do if an assumption fails.
   Network needs belong here: name the commands or facts that need network access
   and recommend relaxing the execution sandbox, which only the user can do.

Bulk fetched material, such as long upstream docs, schemas, and transcripts,
belongs in a Backlog document (`backlog doc create`), linked from the task with
`--doc`, so the plan stays readable.

Do not implement in the planning stage, and do not plan and execute in the same
stage: the planning sandbox cannot verify the result.

#### Execution Stage

Purpose: carry out a plan that is already complete.

- No network. Web tools, `curl`, and package fetchers that need the network fail
  here. That is expected; do not spend effort routing around it.
- When the work needs the network, or doing it offline would be extremely
  inconvenient, record that with `--append-plan` or `--comment`: name what needs
  the network and ask the user to relax the execution sandbox for this task. Carry
  out the offline part meanwhile, and leave the rest unverified.
- The whole repo is writable, as are `backlog/` and the VCS directory.
- Read the plan first (`backlog task view TASK-123 --plain`) and follow it as the
  plan of record. Record progress with `--append-notes`.
- A plan gap is a hard stop, not an improvisation trigger: stop, record what is
  missing with `--comment`, and hand the task back so the missing information is
  gathered in a planning stage.
- Small deviations inside the plan's stated intent are fine; record them with
  `--append-notes`. A material change of approach is a plan change: update it with
  `--plan` or `--append-plan` so the next reader sees the same version you did.
- Never claim an acceptance criterion whose verification needed network access
  this stage did not have. Report it as unverified instead.
- Finish with the finalization guide.

## Conventions

- Use `@agent` as assignee for all tasks that have at least some parts that are meant to be executed by coding agents
- Use `@<user's unix username>` as assignee for the current user, run bash `echo $USER` to obtain unix username
- Once a task is labeled with `user`, its remaining parts are intended for the user to execute. DO NOT execute them further once they are labeled as such.

## Scope of Backlog Tasks

Backlog tasks represent work for **coding agents**. Never include acceptance
criteria that involve editing the wiki (`.wiki/`). The wiki is maintained by a
separate wiki manager agent and is read-only for coding agents. If wiki
documentation is needed for a task, it should come from reading existing wiki
content, never from creating or editing it.
