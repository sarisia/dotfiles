---
name: land
description: Land the current worktree's branch onto its base branch (or a given branch) by rebase + fast-forward, then remove the worktree.
argument-hint: "[target-branch]"
disable-model-invocation: true
---

Land the current Claude worktree's branch onto a target branch and clean up.

Target: `$ARGUMENTS` if given, otherwise the worktree's base branch.

## Steps

1. **Check context.** The session must be inside a worktree you created (cwd under
   `.claude/worktrees/`). Otherwise stop. Let `<branch>` be `git branch --show-current`.
2. **Resolve the target.**
   - If the user gave one, use it.
   - Otherwise read the creation entry:
     `git reflog show --format=%gs refs/heads/<branch> | tail -1` → `branch: Created from <ref>`.
     `origin/<name>` → target is local `<name>`. A local branch name → that branch.
     `HEAD` or anything else ambiguous → ask the user.
   - The target must exist as a local branch. If not, stop and ask.
   - If `origin/<target>` exists and local `<target>` is strictly behind it while
     `<branch>` already contains `origin/<target>`, stop: rebasing would duplicate those
     commits. Tell the user to update local `<target>` first.
3. **Require a clean tree.** `git status --porcelain` must be empty. If not, stop and list
   the changes. Do NOT commit or stash them.
4. **Check there is something to land.** If `git rev-list --count <target>..<branch>` is 0,
   report that and skip to step 6.
5. **Rebase** with `git rebase <target>`. On conflicts, follow the `rebase` skill's rules:
   never drop changes from either side. If a conflict's intent is unclear,
   `git rebase --abort` and ask.
6. **Leave the worktree.** The harness refuses git commands that touch another checkout
   while the session is isolated in a worktree, so record what you need first:
   `<wt>` = `git rev-parse --show-toplevel`, `<main>` = the first `worktree` entry of
   `git worktree list --porcelain`, and where `<target>` is checked out (look for
   `branch refs/heads/<target>`). Then `ExitWorktree` with keep: remove only works for a
   worktree entered by name in this session, and it must not drop `<branch>` before landing.
7. **Fast-forward the target without checking it out.**
   - Checked out at `<path>`: `git -C <path> merge --ff-only <branch>`.
   - Not checked out: `git -C <main> fetch . <branch>:<target>`.
   If either refuses (target moved, or local changes at `<path>` would be overwritten),
   stop and report; the worktree is still there. NEVER use `--force`, `git branch -f`,
   `reset`, or a non-ff merge.
8. **Clean up.** Verify `git -C <main> merge-base --is-ancestor <branch> <target>`, then
   `git -C <main> worktree remove <wt>` (no `--force`; if it refuses, stop and report) and
   `git -C <main> branch -D <branch>`.
9. **Report** the target, its new tip (`git log --oneline -1 <target>`), and the commits
   landed. Do NOT push.
