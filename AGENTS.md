# Blocker Inbox: instructions for coding agents

A one-page inbox template that runs as a claude.ai Artifact. `inbox.html` is the page, `schema/` holds the JSON Schemas for items, answers and config, `examples/` holds one valid document of each kind, and `scripts/` holds the validator and the preview builder. Read `README.md` for the data contract before you change any of them.

## Check your change

- Run `uv run scripts/validate.py`. It checks `examples/` and the demo data inside `inbox.html`, and exits non-zero when any document fails.
- After changing `inbox.html`, run `scripts/preview.sh` and open `preview/index.html`. It runs in demo mode with made-up items. Do not commit `preview/`.
- When you change a schema, update the README section, the examples and the demo data in the same pull request.

## Pull requests

- Start every pull request title with `[inbox]`, for example `[inbox] Reject items without an owner`.
- Work on a branch and open a pull request. Do not push to `main` and do not merge; the maintainer merges.
- Keep one topic per pull request, and list the commands you ran and their results in the description.
- This repository is public. Use made-up names and data in examples, tests, screenshots and pull requests.
