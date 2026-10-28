# Contributing to HufLab

Thanks for helping build HufLab. These are the defaults for every HufLab repository; a repo may add its own rules on top.

## Before you start

- Enable two-factor authentication on your GitHub account.
- Set up commit signing (SSH or GPG): https://docs.github.com/authentication/managing-commit-signature-verification
- Read the [organization policy](POLICY.md).

## Workflow

1. Create a branch from `main` named `<type>/<short-description>`, for example `feat/voice-onboarding`.
   Types: `feat`, `fix`, `chore`, `docs`, `refactor`, `test`, `exp`.
2. Commit using [Conventional Commits](https://www.conventionalcommits.org): `fix(auth): handle expired session`.
3. Open a pull request (a draft is fine early on) and fill in the template.
4. Make sure CI passes and resolve every review conversation.
5. Squash and merge. The branch is deleted automatically.

## Never commit

- Secrets, API keys, passwords or `.env` files (use `.env.example` with placeholders)
- Datasets, model weights or checkpoints (use Git LFS or the Hugging Face Hub)
- Personal or customer data
- Build output or large binaries

If you commit a secret by accident, tell an Owner right away. It will be rotated.

## Code review

- Review for correctness, security, readability and tests, in that order.
- Be kind and specific. Suggest, don't demand.
- The person who commits code is responsible for it, including code written with AI assistants.
