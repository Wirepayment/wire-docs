---
name: verify
description: Check a change of the docs.wire.mn site before commit. Format, build, typecheck and tests, then run the site locally and look at the changed page in both languages. Use before every commit, and when asked to run, start or see the docs.
---

# Verify: wire-docs

This skill takes the place of a personal `/verify` in this repository, so its steps are all in part 1. Stop and fix when a step fails; never skip it. Only documents changed: check the links and stop.

## Never

- Call a live service with a real key.
- Read or print a value from a `.env` file. `local.sh` empties every name it finds there.
- Listen on anything but 127.0.0.1.
- Stop processes you did not start.

## 1. Code

These are the checks CI runs on the pull request. On a laptop run only what your change touches (see Commands in `CLAUDE.md`) and let CI do the complete ones; the change is verified when both are green.

Stop the app first (`local.sh stop`): build and `next dev` share `.next`.

```bash
pnpm install --frozen-lockfile --ignore-scripts
pnpm dlx prettier@3.9.6 --check .
pnpm build
pnpm typecheck
export WIRE_LANDING_DIR="$PWD/../wire-landing"   # a clone of that repository
pnpm test          # every line of "Test Files" must pass too
```

`pnpm install` with `--ignore-scripts` does not run `fumadocs-mdx`; `pnpm build` does the same work.

## 2. Start

```bash
V=.claude/skills/verify/local.sh
$V start           # http://localhost:3175
$V loopback        # must end with "Only 127.0.0.1"
```

Port taken: `PORT=3185 $V start`, and the same variable on every later command. 

## 3. Look at your change

```bash
$V get /docs > /dev/null                               # Mongolian; the status code goes to stderr
$V get /en/docs > /dev/null                            # English
$V get "/api/search?query=webhook" | head -c 300       # search finds the page
$V get /llms.txt | head
```

Open the page in a browser and check:

- Both languages: `page.mdx` and `page.en.mdx` say the same.
- Code examples, tables and every link you added, also at 390 px.
- `$V logs` and the browser console: no new error.

## 4. Stop, always

```bash
$V stop
```

A failed start and Ctrl-C stop everything by themselves. `git status` must show only your change.

## What this cannot check

Analytics and the published site. Say so in the report, next to what you ran and what you saw.
