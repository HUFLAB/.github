# HufLab GitHub Organization Policy

_Last updated: 2026-10-28 · Owner: Himanshu Khadka_

## 1. Purpose and scope

This policy sets the rules for every repository, team and person in the HufLab GitHub organization. It keeps HufLab's code secure, its products consistent across sub-brands, and its intellectual property protected as the company grows.

It applies to:

- All HufLab founders, employees, contractors and interns
- Outside collaborators given access to any HufLab repository
- Every repository, team, GitHub App, Action and secret owned by the organization

Where this policy and a repository's own `CONTRIBUTING.md` disagree, this policy wins.

## 2. Roles and access

Access follows least privilege: everyone gets the lowest role that lets them do their work. Access is granted through teams, never to individuals one repo at a time.

| Role | Who | Can do | Limit |
| --- | --- | --- | --- |
| Owner | Founder plus one trusted backup | Billing, org settings, security policy, delete repos | Maximum 2 owners |
| Admin (repo) | Product or sub-brand lead | Settings, branch rules, team access for their repos | Only on repos they lead |
| Maintain | Senior engineers | Merge, manage issues and releases | No settings or deletion |
| Write | Core team members | Push branches, open and review PRs | Cannot push to protected branches |
| Triage | Designers, PMs, QA | Label, assign and close issues | No code push |
| Read | Interns, new hires (first 2 weeks), auditors | View and clone | Default for new members |
| Outside collaborator | Clients, freelancers | Access to named repos only | Expires after 90 days unless renewed |

Rules:

- Base permission for members is **No access**; access comes from team membership.
- Teams mirror the structure: `core`, `ai-ml`, `web`, `mobile`, `hardware`, plus one team per sub-brand (for example `huflab-voice`).
- Only Owners can invite members, create teams, create repositories or install GitHub Apps.
- Access is reviewed every quarter; access unused for 60 days is removed.

## 3. Account security

Every account with HufLab access must use two-factor authentication. GitHub removes members who don't comply.

- **2FA required** for all members and outside collaborators. Use passkeys, a security key or an authenticator app, not SMS.
- **Real identity**: members use a profile with their real name and add their HufLab email to their account. Shared accounts are not allowed.
- **SSH and signing keys**: one key per device, protected by a passphrase. Commits to `main` must be signed (SSH or GPG).
- **Tokens**: use fine-grained personal access tokens scoped to the repos needed, with a 90-day maximum expiry. Classic tokens are blocked at the org level.
- **Bots and automation** use GitHub Apps or deploy keys, never a person's token.
- **Lost device or leaked credential**: report it to an Owner within 1 hour, and revoke the affected keys and tokens immediately.

### Onboarding and offboarding

1. New members start with Read access and are added to their team after completing security setup.
2. On departure, an Owner removes the person from the org on their last day.
3. Any secrets they could see are rotated within 7 days.
4. Their open PRs and issues are reassigned.

## 4. Repositories

Repositories are private by default; making one public needs an Owner's approval.

### Naming

Names are lowercase kebab-case in the form `<area>-<product>-<component>`:

| Prefix | Use | Example |
| --- | --- | --- |
| `core-` | Shared libraries, design system, internal tools | `core-ui-kit` |
| `ai-` | Models, training, inference services | `ai-voice-asr` |
| `web-` | Websites and web apps | `web-huflab-site` |
| `app-` | Mobile and desktop apps | `app-pos-android` |
| `hw-` | Firmware and hardware designs | `hw-sensor-firmware` |
| `client-` | Work built for a specific client | `client-acme-dashboard` |
| `oss-` | Public open-source projects | `oss-nepali-tokenizer` |
| `exp-` | Experiments and prototypes, archived after 90 days of inactivity | `exp-robot-arm-rl` |

Sub-brand products add the sub-brand after the prefix, for example `ai-voice-wakeword`.

### Required files

Every repository must have:

- `README.md` with purpose, setup, owner team and status
- `LICENSE` (or a note that it is proprietary to HufLab)
- `.gitignore` suited to the stack
- `CODEOWNERS` naming the owning team
- `SECURITY.md` for any public repo

The org `.github` repository holds the org-wide defaults: issue and PR templates, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md` and `SECURITY.md`. Start new projects from HufLab template repositories where one exists.

## 5. Branching, commits and pull requests

All changes reach `main` through a reviewed pull request. Nobody pushes directly, including Owners.

### Branches

- `main` is always deployable and protected.
- Work branches use `<type>/<short-description>`, for example `feat/voice-onboarding` or `fix/login-timeout`. Types: `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `exp`.
- Branches are deleted automatically after merge.

### Commits

- Follow [Conventional Commits](https://www.conventionalcommits.org): `feat(auth): add passkey login`.
- One logical change per commit; no secrets, generated files or large binaries.

### Pull requests

1. Open a PR early as a draft; link the issue it closes.
2. Fill in the PR template: what changed, why, how it was tested, screenshots for UI.
3. CI must pass before review.
4. At least **1 approval** from a code owner; **2 approvals** for changes to auth, payments, infrastructure or security settings.
5. Resolve all review conversations, then squash and merge.

> **Solo-founder phase:** while HufLab has one engineer, required approvals are set to 0 so the founder isn't blocked. PRs, signed commits and passing CI are still required. Raise approvals to 1 as soon as a second engineer joins.

### Branch protection on `main`

- Require pull request, required approvals and code owner review
- Dismiss stale approvals when new commits are pushed
- Require status checks to pass and branch to be up to date
- Require signed commits and linear history
- Block force pushes and branch deletion
- Apply rules to admins too

Releases use semantic version tags (`v1.4.0`) with GitHub Releases notes.

## 6. Secrets, dependencies and security

Secrets never live in code. A secret committed by mistake is treated as leaked and rotated, even if the commit is removed.

### Secrets

- Store secrets in GitHub Actions secrets (org, repo or environment level) or a secrets manager, never in code, issues or wikis.
- Use `.env.example` files with placeholder values for local setup.
- Production secrets live only in protected environments that need approval to deploy.

### Org-wide security settings (on by default for all repos)

- Secret scanning with **push protection**
- Dependabot alerts and security updates
- Dependency review on pull requests
- Code scanning (CodeQL) for supported languages on every PR to `main`

### Response times for alerts

| Severity | Fix or mitigate within |
| --- | --- |
| Critical | 48 hours |
| High | 7 days |
| Medium | 30 days |
| Low | Next planned release |

### Vulnerability disclosure

Public repositories enable private vulnerability reporting. Reporters get a reply within 3 business days, and security issues are never discussed in public issues. See [SECURITY.md](SECURITY.md).

## 7. CI/CD and GitHub Actions

Every repository with code runs CI on pull requests, and only `main` deploys to production.

- Allowed Actions: GitHub-authored, verified creators, and an Owner-approved list. Pin third-party actions to a full commit SHA.
- The default `GITHUB_TOKEN` permission is **read-only**; workflows request extra permissions per job.
- Deploy to cloud providers with OpenID Connect (OIDC), not long-lived cloud keys.
- Environments: `dev` (auto-deploy), `staging` (auto-deploy from `main`), `production` (requires approval from a Maintainer).
- Workflows from forks never get secrets.
- Self-hosted runners (for example GPU or hardware test rigs) are private-repo only and run in an isolated runner group.
- Keep CI under 15 minutes where possible; cache dependencies and cancel superseded runs.

## 8. Licensing, IP and AI/ML assets

All work created for HufLab belongs to HufLab unless a written agreement says otherwise.

### Licensing and open source

- Private repos are proprietary: "Copyright HufLab. All rights reserved."
- Public open-source repos default to the **MIT** or **Apache-2.0** license; choosing another needs Owner approval.
- Check third-party licenses before adding a dependency. Copyleft licenses (GPL, AGPL) need Owner approval in commercial products.
- Contributors and contractors sign an IP assignment agreement before getting write access.
- Client repos follow the client contract on ownership and visibility.

### AI/ML models and data

- Never commit datasets, model weights or checkpoints to Git. Use Git LFS for files under 100 MB, and Hugging Face Hub (private HufLab org) or cloud storage for larger ones.
- Every model repo includes a model card: training data source, license, intended use, known limits.
- Never commit personal data, customer data or API outputs that contain it. Real user data stays out of public repos entirely.
- Record the license of every dataset and pretrained model used, and respect its commercial-use terms.
- AI coding assistants may be used; the person who commits the code is responsible for reviewing it, its licensing and its security.

## 9. Archiving, incidents and enforcement

This policy is reviewed every 6 months by the Owners. Breaking it can lead to loss of access.

### Archiving and deletion

- Repos with no activity for 12 months are archived, not deleted.
- Only Owners can delete or transfer a repository, and only after a backup is taken.
- Repository deletion and visibility changes are restricted to Owners in org settings.

### Security incidents

1. Report suspected incidents (leaked secret, compromised account, malicious code) to an Owner immediately.
2. Contain: revoke the credential, remove access, disable affected workflows.
3. Rotate every affected secret.
4. Write a short postmortem within 5 business days: what happened, impact, fix, prevention.

### Enforcement

- Settings in this policy are enforced through organization settings and repository rulesets wherever GitHub allows.
- A first breach gets a reminder and a fix. A repeated or serious breach (for example leaking customer data) leads to removal of access.
- Exceptions need written approval from an Owner, recorded as an issue in this repository.
