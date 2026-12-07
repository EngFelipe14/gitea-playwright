# Playwright practice harness

Local Gitea instance + the upstream Playwright e2e suite, wired together so
that plain `npx playwright test` works.

## Server

```bash
practice/server.sh start      # boot Gitea on http://localhost:3000
practice/server.sh stop
practice/server.sh restart    # pick up changes to practice/app.ini
practice/server.sh reset      # wipe DB + repos, then start (clean slate)
practice/server.sh status
practice/server.sh logs       # tail the server log
```

| | |
|---|---|
| URL | http://localhost:3000 |
| Admin | `e2e-admin` / `password` |
| SSH clone | `ssh://git@localhost:2222/e2e-admin/<repo>.git` |

## Running the tests

Everything works with the standard Playwright CLI, from the repository root:

```bash
npx playwright test                              # every test
npx playwright test tests/my-e2e/                # one directory
npx playwright test tests/my-e2e/my-first.test.ts # one file
npx playwright test -g "signs in"                # filter by test name
npx playwright test --project=firefox            # one browser
npx playwright test --headed                     # watch it run
npx playwright test --ui                         # Playwright UI mode
npx playwright test --debug                      # step through it
npx playwright codegen http://localhost:3000     # record a new test
```

`practice/e2e.sh` is the same thing plus a reset and a friendly error when the
server is down:

```bash
practice/e2e.sh --fresh tests/my-e2e/
```

### The upstream entry point

`make test-e2e` is how upstream runs the suite: it starts a throwaway Gitea on
a random port with an empty database, runs Playwright and tears it down. Use it
when you suspect leftover data is affecting a test.

```bash
make test-e2e
GITEA_TEST_E2E_FLAGS='login.test.ts' make test-e2e
```

`make test-e2e` also runs `playwright install` for the three browsers, which
fails on the missing WebKit libraries. Limit it with `PLAYWRIGHT_BROWSERS`:

```bash
PLAYWRIGHT_BROWSERS="chromium firefox" make test-e2e
```

### Your own tests

Put them in `tests/my-e2e/`. `playwright.config.ts` points `testDir` at
`./tests/` and ignores `integration/`, `fuzz/` and `testdata/`, so every
`*.test.ts` under `tests/` is picked up.

Reuse the helpers in `tests/e2e/utils.ts` rather than reimplementing them:

```ts
import {apiCreateUser, randomString, signInWithPassword} from '../e2e/utils.ts';
```

`tsconfig.json` includes `tests/my-e2e/**/*` so ESLint and `tsc` see your files.

## Configuration

`playwright.config.ts` sets the defaults, a variable of the same name in the
shell takes precedence:

| Variable | Default |
|---|---|
| `GITEA_TEST_E2E_URL` | `http://localhost:3000` |
| `GITEA_TEST_E2E_DOMAIN` | `e2e.gitea.com` |
| `GITEA_TEST_E2E_USER` | `e2e-admin` |
| `GITEA_TEST_E2E_PASSWORD` | `password` |
| `GITEA_TEST_E2E_EMAIL` | `e2e-admin@e2e.gitea.com` |
| `GITEA_TEST_E2E_TIMEOUT_FACTOR` | `2` (raise it if the machine is loaded) |
| `PLAYWRIGHT_WEBKIT` | unset (webkit project disabled) |

```bash
GITEA_TEST_E2E_URL=http://localhost:3001 npx playwright test
```

### WebKit

The webkit project is disabled because WebKit needs system libraries that are
not installed here (libgtk-4-1, libavif16, libharfbuzz-icu0, ...).

```bash
sudo pnpm exec playwright install-deps
PLAYWRIGHT_WEBKIT=1 npx playwright test --project=webkit
```

Chromium and Firefox work out of the box. `webauthn.test.ts` is skipped on
Firefox, WebAuthn is not supported there.

## Files

- `practice/app.ini` — Gitea config. Copied to `custom/conf/app.ini` on start.
- `practice/server.sh` — server lifecycle.
- `practice/e2e.sh` — test runner wrapper.

Server state lives in `data/` (SQLite db, repositories, ssh keys). Delete it or
run `practice/server.sh reset` to start over.
