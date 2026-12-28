---
name: fetching-gh-actions-logs
description: Fetches GitHub Actions runs, job lists, and step logs for the chaserhkj/containers repository using the gh CLI. Use when the user asks about CI results, a failed workflow, build logs, or why an Actions job failed.
---

# Fetching GitHub Actions Logs

Fetches GitHub Actions runs, job lists, and step logs for `chaserhkj/containers` with the `gh` CLI.

The `gh` binary on this environment's `PATH` is a wrapper that already carries a GitHub token. It
needs no `gh auth login`, no `GH_TOKEN` export, and no `gh auth status` probe; calling it as-is works.

Pass `-R chaserhkj/containers` on every command. The workspace's `origin` remote is an SSH URL
(`git@github.com:chaserhkj/containers`), so explicit `-R` keeps every command independent of the
current directory and of how gh parses the remote.

## Listing runs

```bash
# Most recent runs, compact
gh run list -R chaserhkj/containers -L 15 \
  --json databaseId,workflowName,displayTitle,headBranch,status,conclusion,createdAt,url

# Latest failing runs of one workflow
gh run list -R chaserhkj/containers -w build-weekly.yaml -s failure -L 5

# Runs for a commit or branch
gh run list -R chaserhkj/containers -b main -L 5
gh run list -R chaserhkj/containers -c <sha> -L 10
```

`-w` accepts a workflow file name (`build-weekly.yaml`) or its `name:` field. Runs of the latest
workflow markup are listed by default; add `-a` for disabled workflows.

Prefer `--json` with `--jq` over the plain table when handing output to later commands:

```bash
gh run list -R chaserhkj/containers -w build-the-rock.yaml -L 1 \
  --json databaseId,conclusion --jq '.[0] | "\(.databaseId) \(.conclusion)"'
```

## Inspecting a run

```bash
# Snapshot of jobs and step status, with failures highlighted
gh run view <run-id> -R chaserhkj/containers

# Job list as JSON: job id, name, conclusion, individual step conclusions
gh run view <run-id> -R chaserhkj/containers \
  --json jobs --jq '.jobs[] | {id: .databaseId, name, conclusion}'

# Failed steps of a run (the fast path for diagnosing a failure)
gh run view <run-id> -R chaserhkj/containers --log-failed

# Failed steps of one job only
gh run view <run-id> -R chaserhkj/containers -j <job-id> --log-failed

# Full log of one job
gh run view <run-id> -R chaserhkj/containers -j <job-id> --log

# Full run log — large; save it and search instead of printing
gh run view <run-id> -R chaserhkj/containers --log > /tmp/run-<run-id>.log
```

Job IDs come from `gh run view --json jobs` (field `databaseId`); the `<run-id>` is the
`databaseId` from `gh run list`. A numeric ID printed by `gh run list` is the run ID, not a job ID, so
passing it to `-j` fails.

Use `--exit-status` together with `run view` to make the command exit non-zero on a failed run, and
`-a <n>` to inspect an earlier attempt of a re-run.

## Searching a log

Run logs are long and carry per-step headers. Save the log, then narrow:

```bash
gh run view <run-id> -R chaserhkj/containers --log > /tmp/run.log
grep -nE 'error|Error|ERROR|failed|FAIL' /tmp/run.log | head -40
# list step boundaries so a failure can be attributed to its step
grep -nE '^[^\t]+\t[^\t]+' /tmp/run.log | head -30
```

`--log-failed` already restricts output to failed steps; start there and fall back to the full log
only when the failing step's output lacks the cause.

## Waiting and artifacts

```bash
gh run watch <run-id> -R chaserhkj/containers --compact --exit-status
gh run download <run-id> -R chaserhkj/containers -n <artifact-name> -D /tmp/run-artifact
```

`gh run watch` polls and requires `checks:read`; a fine-grained PAT without that permission fails
here, in which case re-run `gh run view` instead of polling the watch command.

## Fallback: the REST API

When a subcommand lacks the field or filter needed, `gh api` reaches the same data:

```bash
gh api repos/chaserhkj/containers/actions/runs/<run-id>/jobs \
  --jq '.jobs[] | "\(.id)\t\(.name)\t\(.conclusion)"'
gh api repos/chaserhkj/containers/actions/runs/<run-id>/logs > /tmp/run.log
```

The jobs endpoint's `id` is the value `gh run view -j` expects. The logs endpoint returns a redirect
that `gh api` follows automatically.

## Workflow reference

`references/workflows.md` lists this repository's workflow files, their `name:` values, and the jobs
each defines, so a user's description ("the weekly builder job") can be mapped to a `-w` filter and a
job name without reading `.github/workflows/`.

## Common mistakes

| Mistake | Consequence |
|---|---|
| Omitting `-R chaserhkj/containers` | gh resolves the wrong repository or errors |
| Running `gh auth login` / exporting a token | Unnecessary — the wrapper supplies the token |
| Passing a run ID to `-j` | `-j` needs a job ID from `--json jobs` |
| Printing `gh run view --log` of a whole run | Thousands of lines; save to a file and grep |
| Using `-s failure` alone | Misses `timed_out`, `cancelled`, `startup_failure`; drop `-s` or list statuses |
