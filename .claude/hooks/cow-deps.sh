#!/usr/bin/env bash
# Copy-on-write dependencies: PreToolUse hook for Bash that blocks writes to a dependency
# dir while it is still shared via symlink into the main checkout
# (worktree.symlinkDirectories), since every session reads that same copy.

input=$(cat)

field() {
    local re="\"$1\"[[:space:]]*:[[:space:]]*\"((\\\\.|[^\"\\\\])*)\""
    [[ $input =~ $re ]] && printf '%s' "${BASH_REMATCH[1]}"
}

cmd=$(field command)
cmd=${cmd//\\n/$'\n'}
[ -n "$cmd" ] || exit 0

s='(^|[;&|(`[:space:]])'
e='($|[;&|)`[:space:]])'
opts='([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*'
dep_cmd="${s}((npm|pnpm|yarn|bun)${opts}[[:space:]]+(i|install|ci|add|remove|rm|uninstall|un|update|up|upgrade|dedupe|prune|link)"
dep_cmd+="|composer${opts}[[:space:]]+(install|update|require|remove)"
dep_cmd+="|bundle${opts}[[:space:]]+(install|update|add|remove|lock)"
dep_cmd+="|pip3?${opts}[[:space:]]+(install|uninstall)"
dep_cmd+="|uv${opts}[[:space:]]+(sync|add|remove|pip)"
dep_cmd+="|poetry${opts}[[:space:]]+(install|add|remove|update|lock|sync)"
dep_cmd+="|go[[:space:]]+(mod|work)[[:space:]]+vendor"
dep_cmd+="|yarn)${e}"
[[ $cmd =~ $dep_cmd ]] || exit 0

cwd=$(field cwd)
top=$(git -C "${cwd:-.}" rev-parse --show-toplevel 2>/dev/null) || exit 0
main=$(git -C "$top" worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')
[ -n "$main" ] && [ "$main" != "$top" ] || exit 0

linked=()
while IFS= read -r -d '' l; do
    t=$(readlink -f "$l") || continue
    [ -d "$t" ] && [[ $t == "$main"/* ]] && linked+=("${l#"$top"/} -> $t")
done < <(find "$top" -maxdepth 4 \( -name .git -o \( -type d \( -name node_modules -o -name vendor -o -name .venv \) \) \) -prune -o -type l -print0)

[ ${#linked[@]} -gt 0 ] || exit 0

{
    echo "Copy-on-write: dependency dirs here are still shared with the main checkout; this command would modify them."
    printf '  %s\n' "${linked[@]}"
    echo "Replace each one the command touches with a real copy first (rm <dir> && cp -a <target> <dir>; recreate .venv instead of copying), then retry."
} >&2
exit 2
