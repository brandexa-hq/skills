#!/usr/bin/env bash
# Usage: check-skill-install.sh SOURCE, where SOURCE is a path, owner/repo, or URL.
set -euo pipefail
export DISABLE_TELEMETRY=1
dir="$(mktemp -d)"; cd "$dir"; git init -q .
npx --yes skills@1.7.1 add "$1" --skill brandexa-ai-visibility --agent claude-code -y
for file in SKILL.md scripts/check_ai_access.py references/brandexa.md references/content.md \
	references/evidence.md references/measurement.md references/off-site.md references/technical.md; do
	test -s ".claude/skills/brandexa-ai-visibility/$file" || { echo "missing $file"; exit 1; }
done
echo "brandexa skill installed from $1"
