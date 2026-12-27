# wire-docs

The developer documentation docs.wire.mn. Next.js 16 (App Router), Fumadocs, MDX.

This repository is public: nothing internal in code, comments, commits or pull requests.

## Commands

**On a laptop do light work only.** The complete `pnpm build` and `pnpm test` run in CI. Here run what your change touches: `pnpm exec vitest run <file>`, `pnpm typecheck` and Prettier.

```bash
pnpm install --frozen-lockfile --ignore-scripts
pnpm dlx prettier@3.9.6 --check .
pnpm build                              # before typecheck
pnpm typecheck
export WIRE_LANDING_DIR="$PWD/../wire-landing"
pnpm test
.claude/skills/verify/local.sh start    # the site on this computer, see /verify
```

Node 24. Do not run `build` while `next dev` runs. Do not commit the `AGENTS.md` that `next dev` writes.

## Where things are

| Path | What |
|---|---|
| `content/docs/**/*.mdx` | Pages in Mongolian; `*.en.mdx` is the same page in English |
| `content/docs/**/meta.json` | The order in the menu (`meta.en.json` for English) |
| `content/docs/api/`, `openapi/wire.yaml` | Generated from the API specification |
| `lib/search.ts` | Search, with Mongolian word forms |
| `lib/llms.ts` | `llms.txt` |

## Conventions

- Change a page in both languages.
- Never edit the generated API reference by hand: it is written by `pnpm sync-openapi` from the specification (`WIRE_OPENAPI_SRC`).
- Examples use placeholders (`sk_live_...`), never a real key.
- No payment brand names (`test/brand-names.ts`).
- `lib/company.ts` is a copy from wire-landing; `test/company-parity.test.ts` needs that clone (`WIRE_LANDING_DIR`) and fails without it.
- Strict TypeScript, no `any`.
- Conventional commits, in English. Before every commit: `/verify`.
