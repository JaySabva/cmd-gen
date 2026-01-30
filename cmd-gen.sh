#!/usr/bin/env bash
set -euo pipefail

if [[ $# -eq 0 ]]; then
  echo "Usage: ./cmd-gen.sh <instruction>"
  exit 1
fi

INSTRUCTION="$*"

TMP=$(mktemp /tmp/cmdgen.XXXXXX) || exit 1
trap 'rm -f "$TMP"' EXIT

{
  printf '%s\n' "You are a shell command generator. Convert the user's natural language instruction into a shell command."
  printf '\nRules:\n'
  printf '%s\n' "- Return ONLY the shell command, nothing else"
  printf '%s\n' "- No explanations, no markdown formatting, no code block markers"
  printf '%s\n' "- No backticks, no code fences, no comments"
  printf '%s\n' "- Just the raw executable command(s)"
  printf '%s\n' "- Use pipes (|) and operators (&&, ||) as needed"
  printf '%s\n' "- If multiple commands are needed, combine them with && or ;"
  printf '\nContext:\n'
  printf ' - Current directory: %s\n' "$(pwd)"
  printf ' - Shell: %s\n' "${SHELL:-unknown}"
  printf ' - OS: %s\n' "$(uname -s)"
  printf '\nInstruction: %s\n\n' "$INSTRUCTION"
  printf 'Command:\n'
} > "$TMP"

COMMAND="$(codex exec --profile cmd-gen -m gpt-5.2-codex -c model_reasoning_effort=low --sandbox read-only --skip-git-repo-check "$(cat "$TMP")" 2>/dev/null | awk 'NF{print; exit}')"

if [[ -z "${COMMAND:-}" ]]; then
  echo "Error: Failed to generate command"
  exit 1
fi

echo "----------"
echo ">>> $COMMAND"
read -p "Execute this command? (Y/n): " -n 1 -r
echo

if [[ $REPLY =~ ^[Nn]$ ]]; then
  echo "Cancelled"
  exit 0
fi

eval "$COMMAND"
