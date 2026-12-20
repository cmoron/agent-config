#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

required_paths=(
  AGENTS.md
  README.md
  install.sh
  pyproject.toml
  scripts/update_upstreams.py
  update.sh
  uv.lock
  instructions/common.md
  shared/assets/warcraft-3-paysan-travail-termine.mp3
  shared/scripts/file-actions.sh
  shared/scripts/format-on-save.sh
  shared/scripts/protect-env.sh
  shared/scripts/notify-sound.sh
  shared/skills/api-design/SKILL.md
  shared/skills/deployment/SKILL.md
  shared/skills/mvp/SKILL.md
  shared/skills/nvim-config/SKILL.md
  shared/skills/stack-python/SKILL.md
  shared/skills/stack-rust/SKILL.md
  shared/skills/stack-ts/SKILL.md
  shared/skills/agent-config/SKILL.md
  shared/skills/flow/SKILL.md
  harnesses/codex/agents/relecteur.toml
  docs/flows.md
  shared/skills/commit/SKILL.md
  shared/skills/github-tracker/SKILL.md
  shared/skills/linear/SKILL.md
  shared/skills/macos-control/SKILL.md
  shared/skills/nestor/SKILL.md
  shared/skills/opensource-contributor/SKILL.md
  shared/skills/wsl-windows-gui/SKILL.md
  harnesses/claude/instructions.overlay.md
  harnesses/claude/agents/relecteur.md
  harnesses/claude/settings.json
  harnesses/codex/instructions.overlay.md
  harnesses/codex/config.toml
  harnesses/codex/hooks.json
  harnesses/codex/rules/default.rules
  harnesses/codex/scripts/format-on-save.sh
  harnesses/codex/scripts/protect-env.sh
  harnesses/codex/scripts/patch-files.sh
  harnesses/opencode/instructions.overlay.md
  harnesses/opencode/env.sh
  harnesses/opencode/opencode.json
  harnesses/pi/instructions.overlay.md
  harnesses/pi/settings.json
  harnesses/pi/extensions/chevron-prompt.ts
  harnesses/pi/extensions/claude-clean-home.ts
  harnesses/pi/extensions/statusline.ts
  scripts/update-pi-packages.sh
  scripts/pi-smoke.sh
  tests/pi-statusline.test.ts
  upstreams/mattpocock-skills/.claude-plugin/plugin.json
  upstreams/mattpocock-extra-skills.txt
)

for path in "${required_paths[@]}"; do
  if [ ! -e "$ROOT/$path" ]; then
    printf 'missing required path: %s\n' "$path" >&2
    exit 1
  fi
done

# Skills sortis du depot : lotusim-developer vit depuis le 2026-12-20 dans le
# depot prive cmoron-lab/lotusim-lab, avec le reste de l'ecosysteme LOTUSim.
for path in shared/skills/lotusim-developer; do
  if [ -e "$ROOT/$path" ]; then
    printf 'retired skill still present: %s\n' "$path" >&2
    exit 1
  fi
done

# The portable hook implementations have one source.  Harness directories only
# keep adapters whose payload protocol actually differs.
for path in \
  harnesses/claude/scripts/format-on-save.sh \
  harnesses/claude/scripts/protect-env.sh \
  harnesses/claude/scripts/notify-sound.sh \
  harnesses/codex/scripts/notify-sound.sh; do
  if [ -e "$ROOT/$path" ]; then
    printf 'shared hook still duplicated by harness: %s\n' "$path" >&2
    exit 1
  fi
done

# Source unique : un skill vit dans shared/skills, jamais duplique par harness.
for harness in claude codex opencode pi; do
  harness_skills="$ROOT/harnesses/$harness/skills"
  [ -d "$harness_skills" ] || continue
  if [ -n "$(find "$harness_skills" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
    printf 'harness-specific skill must live in shared/skills: %s\n' "$harness_skills" >&2
    exit 1
  fi
done

if [ -e "$ROOT/shared/skills/grill-with-docs" ]; then
  printf '%s\n' 'local grill-with-docs must follow the Matt Pocock upstream' >&2
  exit 1
fi

git config -f "$ROOT/.gitmodules" --get \
  submodule.upstreams/mattpocock-skills.url \
  | grep -qx 'https://github.com/mattpocock/skills.git'
git config -f "$ROOT/.gitmodules" --get \
  submodule.upstreams/mattpocock-skills.branch \
  | grep -qx main
git config -f "$ROOT/.gitmodules" --get \
  submodule.harnesses/claude/upstream/anthropic-skills.branch \
  | grep -qx main

# Kimi Code est retire : aucun harness ne doit le ressusciter.
for path in harnesses/kimi scripts/merge-kimi-config.awk; do
  if [ -e "$ROOT/$path" ]; then
    printf 'removed harness path must not exist: %s\n' "$path" >&2
    exit 1
  fi
done

if [ -e "$ROOT/global/AGENTS.md" ]; then
  printf 'legacy path must not exist: global/AGENTS.md\n' >&2
  exit 1
fi

expected_asset_hash="c5809450ce3b1b7fc1e7ea659335e6d3330ad41cbcdccee7ff7d7dd06890bcd1"
actual_asset_hash="$(sha256sum "$ROOT/shared/assets/warcraft-3-paysan-travail-termine.mp3" | awk '{print $1}')"
[ "$actual_asset_hash" = "$expected_asset_hash" ] || {
  printf 'shared notification asset hash mismatch\n' >&2
  exit 1
}

if rg -n \
  'src/(claude-config|codex-config|kimi-config)|name: (claude-config|codex-config)' \
  "$ROOT/harnesses" "$ROOT/shared"; then
  printf '%s\n' 'legacy repository identity remains in deployable content' >&2
  exit 1
fi

# autoship est retire : les flows par projet couvrent la livraison.
[ ! -e "$ROOT/shared/skills/autoship" ]
[ ! -e "$ROOT/harnesses/claude/commands" ]

printf 'structure tests: PASS\n'
