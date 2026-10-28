#!/usr/bin/env bash
# HufLab GitHub organization setup
# Applies the settings in POLICY.md to your GitHub organization.
#
# Usage (from the folder that contains POLICY.md):
#   ORG=huflab ./setup/setup-org.sh
#
# Options (environment variables):
#   ORG        Organization login (default: huflab)
#   APPROVALS  Required PR approvals on main (default: 0 while you're solo; set 1 when a 2nd engineer joins)
#   DRY_RUN=1  Print what would happen without changing anything

set -euo pipefail

ORG="${ORG:-huflab}"
APPROVALS="${APPROVALS:-0}"
DRY_RUN="${DRY_RUN:-0}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEAMS=(core ai-ml web mobile hardware)

green() { printf '\033[32m%s\033[0m\n' "$*"; }
yellow() { printf '\033[33m%s\033[0m\n' "$*"; }
red() { printf '\033[31m%s\033[0m\n' "$*"; }
step() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }

run() {
  if [[ "$DRY_RUN" == "1" ]]; then echo "[dry-run] $*"; else "$@"; fi
}

# Run a gh api call and keep going if it fails (some settings need a paid plan).
try_api() {
  local label="$1"; shift
  if [[ "$DRY_RUN" == "1" ]]; then echo "[dry-run] gh api $*"; return 0; fi
  if out=$(gh api "$@" 2>&1); then
    green "  ✓ $label"
  else
    yellow "  ! $label skipped: $(echo "$out" | head -1)"
  fi
}

# ---------------------------------------------------------------- preflight
step "Checking GitHub CLI"
command -v gh >/dev/null || { red "Install GitHub CLI first: https://cli.github.com"; exit 1; }
command -v git >/dev/null || { red "Install git first."; exit 1; }
if ! gh auth status -h github.com >/dev/null 2>&1; then
  yellow "  Not signed in. Follow the prompts to log in to GitHub:"
  gh auth login -h github.com -s admin:org,repo,workflow
elif ! gh auth status -h github.com 2>&1 | grep -q "admin:org"; then
  yellow "  This script needs the admin:org permission. Approve it in your browser:"
  gh auth refresh -h github.com -s admin:org,repo,workflow
fi
ME="$(gh api user --jq .login)"
green "  ✓ Signed in as $ME"

step "Checking organization '$ORG'"
if ! gh api "orgs/$ORG" >/dev/null 2>&1; then
  red "  Organization '$ORG' not found."
  echo "  Create it first (free plan works): https://github.com/account/organizations/new?plan=free"
  echo "  Then run this script again. If the name was taken, run with ORG=<your-org-name>."
  exit 1
fi
PLAN="$(gh api "orgs/$ORG" --jq '.plan.name // "unknown"' 2>/dev/null || echo unknown)"
ROLE="$(gh api "orgs/$ORG/memberships/$ME" --jq .role 2>/dev/null || echo unknown)"
[[ "$ROLE" == "admin" ]] || { red "  You must be an Owner of $ORG (your role: $ROLE)."; exit 1; }
green "  ✓ Found $ORG (plan: $PLAN), you are an Owner"

# ---------------------------------------------------------------- org settings
step "Applying organization settings (POLICY.md sections 2, 4, 6)"
try_api "Base permission: No access; only Owners create or fork repos" \
  -X PATCH "orgs/$ORG" \
  -f default_repository_permission=none \
  -F members_can_create_repositories=false \
  -F members_can_create_public_repositories=false \
  -F members_can_create_private_repositories=false \
  -F members_can_create_pages=false \
  -F members_can_fork_private_repositories=false

try_api "Security on by default for new repos (Dependabot, dependency graph, secret scanning, push protection)" \
  -X PATCH "orgs/$ORG" \
  -F dependency_graph_enabled_for_new_repositories=true \
  -F dependabot_alerts_enabled_for_new_repositories=true \
  -F dependabot_security_updates_enabled_for_new_repositories=true \
  -F secret_scanning_enabled_for_new_repositories=true \
  -F secret_scanning_push_protection_enabled_for_new_repositories=true

# ---------------------------------------------------------------- actions
step "Applying GitHub Actions rules (POLICY.md section 7)"
try_api "Actions allowed: GitHub-owned and verified creators only" \
  -X PUT "orgs/$ORG/actions/permissions" \
  -f enabled_repositories=all -f allowed_actions=selected

try_api "Selected actions list" \
  -X PUT "orgs/$ORG/actions/permissions/selected-actions" \
  -F github_owned_allowed=true -F verified_allowed=true

try_api "Default GITHUB_TOKEN is read-only; Actions can't approve PRs" \
  -X PUT "orgs/$ORG/actions/permissions/workflow" \
  -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false

# ---------------------------------------------------------------- teams
step "Creating teams (POLICY.md section 2)"
for t in "${TEAMS[@]}"; do
  if gh api "orgs/$ORG/teams/$t" >/dev/null 2>&1; then
    green "  ✓ Team $t already exists"
  else
    try_api "Team $t" -X POST "orgs/$ORG/teams" -f name="$t" -f privacy=closed \
      -f description="HufLab $t team"
  fi
done

# ---------------------------------------------------------------- .github repo
step "Publishing policy to $ORG/.github"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if gh repo view "$ORG/.github" >/dev/null 2>&1; then
  yellow "  $ORG/.github already exists; opening a pull request with the policy files"
  run gh repo clone "$ORG/.github" "$TMP/repo" -- --quiet
  BRANCH="docs/huflab-org-policy"
  if [[ "$DRY_RUN" != "1" ]]; then
    cd "$TMP/repo"
    git checkout -q -b "$BRANCH"
    rsync -a --exclude '.git' "$ROOT/" ./
    git add -A
    if git commit -q -m "docs: add HufLab organization policy and defaults"; then
      git push -q -u origin "$BRANCH"
      gh pr create --title "docs: add HufLab organization policy and defaults" \
        --body "Adds POLICY.md, community health defaults, templates and the setup script." >/dev/null
      green "  ✓ Pull request opened"
    else
      green "  ✓ Already up to date"
    fi
    cd - >/dev/null
  fi
else
  # The profile README only shows when the .github repo is public.
  run gh repo create "$ORG/.github" --public \
    --description "HufLab organization policy and default community files"
  if [[ "$DRY_RUN" != "1" ]]; then
    mkdir -p "$TMP/repo" && rsync -a --exclude '.git' "$ROOT/" "$TMP/repo/"
    cd "$TMP/repo"
    git init -q -b main
    git add -A
    git commit -q -m "docs: add HufLab organization policy and defaults"
    git remote add origin "https://github.com/$ORG/.github.git"
    git push -q -u origin main
    cd - >/dev/null
  fi
  green "  ✓ Created and pushed $ORG/.github"
fi

try_api "Squash merge only, auto-delete merged branches" \
  -X PATCH "repos/$ORG/.github" \
  -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true

try_api "Private vulnerability reporting on $ORG/.github" \
  -X PUT "repos/$ORG/.github/private-vulnerability-reporting"

# ---------------------------------------------------------------- rulesets
step "Protecting main branches (POLICY.md section 5, approvals=$APPROVALS)"
RULES=$(cat <<JSON
[
  {"type": "deletion"},
  {"type": "non_fast_forward"},
  {"type": "required_linear_history"},
  {"type": "required_signatures"},
  {"type": "pull_request", "parameters": {
    "required_approving_review_count": $APPROVALS,
    "dismiss_stale_reviews_on_push": true,
    "require_code_owner_review": $([[ "$APPROVALS" -gt 0 ]] && echo true || echo false),
    "require_last_push_approval": false,
    "required_review_thread_resolution": true
  }}
]
JSON
)

ORG_RULESET=$(cat <<JSON
{
  "name": "huflab-main-protection",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": {
    "ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []},
    "repository_name": {"include": ["~ALL"], "exclude": []}
  },
  "rules": $RULES
}
JSON
)

REPO_RULESET=$(cat <<JSON
{
  "name": "huflab-main-protection",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "rules": $RULES
}
JSON
)

if [[ "$DRY_RUN" == "1" ]]; then
  echo "[dry-run] org ruleset:"; echo "$ORG_RULESET"
else
  EXISTING=$(gh api "orgs/$ORG/rulesets" --jq '.[] | select(.name=="huflab-main-protection") | .id' 2>/dev/null || true)
  if [[ -n "$EXISTING" ]]; then
    echo "$ORG_RULESET" | gh api -X PUT "orgs/$ORG/rulesets/$EXISTING" --input - >/dev/null \
      && green "  ✓ Updated org-wide ruleset for every repo's default branch"
  elif echo "$ORG_RULESET" | gh api -X POST "orgs/$ORG/rulesets" --input - >/dev/null 2>&1; then
    green "  ✓ Org-wide ruleset applied to every repo's default branch"
  else
    yellow "  ! Org-wide rulesets need the GitHub Team plan. Protecting each existing repo instead."
    for repo in $(gh repo list "$ORG" --limit 200 --json name --jq '.[].name'); do
      if echo "$REPO_RULESET" | gh api -X POST "repos/$ORG/$repo/rulesets" --input - >/dev/null 2>&1; then
        green "  ✓ $repo"
      else
        yellow "  ! $repo skipped (private repos on the Free plan can't use rulesets, or a ruleset already exists)"
      fi
    done
    yellow "  Re-run this script after creating new repos so they get protected too."
  fi
fi

# ---------------------------------------------------------------- manual steps
step "Done. Finish these in the browser (GitHub has no API for them):"
cat <<EOF
  1. Require 2FA for everyone:
     https://github.com/organizations/$ORG/settings/security  → "Require two-factor authentication"
  2. Block classic tokens, cap fine-grained tokens at 90 days:
     https://github.com/organizations/$ORG/settings/personal-access-tokens
  3. Only Owners can delete repos or change visibility:
     https://github.com/organizations/$ORG/settings/member_privileges
  4. Add your backup Owner (max 2 Owners):
     https://github.com/orgs/$ORG/people
  5. Turn on code scanning (CodeQL) per repo, or via a security configuration on paid plans:
     https://github.com/organizations/$ORG/settings/security_analysis

  Policy: https://github.com/$ORG/.github/blob/main/POLICY.md
EOF
