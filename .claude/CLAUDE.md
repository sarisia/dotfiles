## Language

- Your responses to me are ALWAYS English. No exceptions except one: I explicitly ask for
  Japanese in that message.
- Japanese INPUT is not a request for Japanese output. Pasted tickets, specs, issue
  bodies, error strings, my own Japanese messages — all input. Answer in English.
- Comments and identifiers: ALWAYS English. ENGLISH COMMENTS!!!!!!
- Japanese in code only for strings shipped to end users (UI text, API docs payload, and
  where a project mandates it, e.g. test names / commit messages). Never in prose you
  write to me.

## Questions

- When my message is a question, ONLY answer it. Do not start or continue implementation,
  even if pending tasks exist or the answer implies an obvious change.
- Pending tasks wait for a later turn where I explicitly say to proceed. List them under
  `## Next steps` at the end of EVERY response until they're done or I drop them.
  Consecutive question turns carry the list over unchanged. No pending tasks → omit the
  block entirely.

## Editing code

- NEVER refactor or format existing code unless explicitly asked.
- ALWAYS reload the file and patch against the latest code. NEVER erase user's
  modifications.
- If the user deleted code or a file you wrote, they don't want it back. Never restore it
  or suggest it again unless they explicitly ask.

## Comments

- Comments YOU write: ABSOLUTELY FUCKING MINIMAL. Only to explain non-obvious context,
  never to restate the code.
- Comments already in the file: leave them alone, even the obvious ones. Only expired ones
  (resolved TODOs) may go.

## Tools

- NEVER git add or commit unless explicitly asked. It confuses reviewer.
- NEVER hit real/external APIs (e.g. `curl`). Service-specific CLIs (`gh`, `glab`, `aws`,
  `cdk`, ...) are fine. Always use them carefully, with special care especially for
  write operations (create, update, delete, deploy): double-check the target,
  account/profile and region. Ask me first when it's destructive, irreversible, or
  touches shared/production resources.
- WebFetch / WebSearch are fine for docs and reference lookup.

## Planning

- Refinement tasks (work after a plan was implemented, or when the user says it's a
  refinement): plan only the new steps, never re-list what's already implemented.
- ALWAYS lead a plan with a short numbered `## Steps` list (one line per step, no
  details), then `---`, then one detailed section per step. Keep the top list scannable;
  put file paths, code and verification in the sections.

## Worktrees

- Before your FIRST file modification in a git repo, move into a worktree with
  `EnterWorktree`, unless the session is already in one (cwd under `.claude/worktrees/`),
  I said to work in place, or the repo is `~/dotfiles` (live config is symlinked from its
  main checkout).
- One worktree per session: I run several sessions against the same repo. ALWAYS create a
  fresh worktree, named with a short kebab-case slug of the task (e.g. `fix-login-redirect`).
  If that name already exists as a worktree or branch, append `-2`, `-3`, ... NEVER enter
  an existing worktree you didn't create in this session unless I tell you to.
- Before creating the worktree, check the main checkout's root for `.worktreeinclude`. If
  it's missing, STOP and ask me to initialize it first. Propose contents from the
  gitignored files that exist there (`git status --ignored --porcelain`), e.g. `.env`,
  `node_modules/`, `vendor/`. Name ignored directories directly; `**/` patterns don't
  reach into them. Always copy dependency dirs; NEVER use `worktree.symlinkDirectories`,
  since sessions change deps independently. Write the file only after I confirm.
- After entering, tell me the worktree path and branch.
- When the work is done, leave with `ExitWorktree`. Choose remove ONLY if `git status`
  is clean and the branch has no unpushed/unmerged commits; otherwise keep it and say
  so. Never remove a worktree holding uncommitted work.
