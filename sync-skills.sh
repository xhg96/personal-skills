#!/usr/bin/env bash
# sync-skills.sh — mirror this repo into each AI tool's skills directory via symlinks,
#                  and link agents-md/AGENTS.md as each tool's global instructions
# Usage: ./sync-skills.sh [--force]  (idempotent; only prints when something changes)
#   --force  replace an existing AGENTS.md/CLAUDE.md that isn't ours;
#            the old one is kept as <name>.bak-<timestamp>
set -euo pipefail

FORCE=0
for arg in "$@"; do
  case "$arg" in
    -f|--force) FORCE=1 ;;
    -h|--help)  sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "error: unknown option: $arg (usage: $0 [--force])" >&2; exit 1 ;;
  esac
done

# Repo path: prefer $PERSONAL_SKILLS_DIR (set by init.sh; path varies per machine),
# fall back to this script's own directory (i.e. the repo itself)
SRC="${PERSONAL_SKILLS_DIR:-$(cd "$(dirname "$0")" && pwd)}"
[[ -d "$SRC" ]] || { echo "error: repo not found: $SRC (check PERSONAL_SKILLS_DIR)" >&2; exit 1; }

DESTS=(
  "$HOME/.claude/skills"
  "$HOME/.codex/skills"
  "$HOME/.agents/skills"
  # project-level example: /path/to/project/.claude/skills
)

for dest in "${DESTS[@]}"; do
  mkdir -p "$dest"

  # remove stale links whose source dir no longer exists
  find "$dest" -maxdepth 1 -type l | while read -r link; do
    n="$(basename "$link")"
    if [[ ! -e "$SRC/$n" ]]; then
      rm -f "$link" && echo "[-] $dest/$n (source removed)"
    fi
  done

  # link every directory containing a SKILL.md
  for d in "$SRC"/*/; do
    n="$(basename "$d")"
    [[ -f "$d/SKILL.md" ]] || continue
    ln -sfn "${d%/}" "$dest/$n"
  done
done

skills=$(find "$SRC" -maxdepth 2 -name SKILL.md | wc -l | tr -d ' ')
echo "synced $skills skills to:"
printf '  %s\n' "${DESTS[@]/#$HOME/~}"

# --- global agent instructions: link agents-md/AGENTS.md into each tool ---
AGENTS_SRC="$SRC/agents-md/AGENTS.md"
INSTR_DESTS=(
  "$HOME/.claude/CLAUDE.md"   # Claude Code user-level instructions
  "$HOME/.codex/AGENTS.md"    # Codex global instructions
)

linked=()
for dest in "${INSTR_DESTS[@]}"; do
  if [[ ! -f "$AGENTS_SRC" ]]; then
    # source removed: clean up only links that point to it
    if [[ -L "$dest" && "$(readlink "$dest")" == "$AGENTS_SRC" ]]; then
      rm -f "$dest" && echo "[-] $dest (source removed)"
    fi
    continue
  fi

  mkdir -p "$(dirname "$dest")"
  if [[ -L "$dest" ]]; then
    cur="$(readlink "$dest")"
    if [[ "$cur" == "$AGENTS_SRC" ]]; then
      linked+=("$dest")
    elif [[ "$cur" == "$SRC"/* || ! -e "$dest" ]]; then
      # our own stale link, or a broken link: repoint it
      ln -sfn "$AGENTS_SRC" "$dest" && echo "[~] $dest" && linked+=("$dest")
    elif (( FORCE )); then
      bak="$dest.bak-$(date +%Y%m%d-%H%M%S)"
      mv "$dest" "$bak" && ln -s "$AGENTS_SRC" "$dest" \
        && echo "[!] $dest: was symlink to $cur, moved to $bak, relinked" && linked+=("$dest")
    else
      echo "[!] skipped $dest: symlink to $cur (not managed by this repo; use --force to replace)" >&2
    fi
  elif [[ -e "$dest" ]]; then
    if (( FORCE )); then
      # keep the user's file as a backup, then link
      bak="$dest.bak-$(date +%Y%m%d-%H%M%S)"
      mv "$dest" "$bak" && ln -s "$AGENTS_SRC" "$dest" \
        && echo "[!] $dest: existing file moved to $bak, relinked" && linked+=("$dest")
    else
      # never overwrite a user's own file
      echo "[!] skipped $dest: file already exists — merge or move it aside, or re-run with --force" >&2
    fi
  else
    ln -s "$AGENTS_SRC" "$dest" && echo "[+] $dest" && linked+=("$dest")
  fi
done

if (( ${#linked[@]} )); then
  echo "linked AGENTS.md to:"
  printf '  %s\n' "${linked[@]/#$HOME/~}"
fi
