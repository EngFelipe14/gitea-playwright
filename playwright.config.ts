import {env} from 'node:process';
import {defineConfig, devices} from '@playwright/test';

const e2eEnv = env as Record<string, string | undefined>;

// Defaults for the local practice instance, see practice/README.md.
// A variable of the same name in the shell takes precedence.
e2eEnv.GITEA_TEST_E2E_URL ??= 'http://localhost:3000';
e2eEnv.GITEA_TEST_E2E_DOMAIN ??= 'e2e.gitea.com';
e2eEnv.GITEA_TEST_E2E_USER ??= 'e2e-admin';
e2eEnv.GITEA_TEST_E2E_PASSWORD ??= 'password';
e2eEnv.GITEA_TEST_E2E_EMAIL ??= 'e2e-admin@e2e.gitea.com';
e2eEnv.GITEA_TEST_E2E_TIMEOUT_FACTOR ??= '2';

const timeoutFactor = Number(env.GITEA_TEST_E2E_TIMEOUT_FACTOR) || 1;
const timeout = 5000 * timeoutFactor;

export default defineConfig({
  workers: '50%',
  fullyParallel: true,
  testDir: './tests/',
  outputDir: './tests/e2e-output/',
  testMatch: /.*\.test\.ts/,
  testIgnore: ['integration/**', 'fuzz/**', 'testdata/**'],
  forbidOnly: Boolean(env.CI),
  reporter: 'list',
  timeout: 2 * timeout,
  expect: {
    timeout,
  },
  use: {
    baseURL: env.GITEA_TEST_E2E_URL?.replace?.(/\/$/, ''),
    locale: 'en-US',
    actionTimeout: timeout,
    navigationTimeout: 2 * timeout,
  },
  projects: [
    {
      name: 'chromium',
      use: {
        ...devices['Desktop Chrome'],
        permissions: ['clipboard-read', 'clipboard-write'],
      },
    },
    {
      name: 'firefox',
      use: {
        ...devices['Desktop Firefox'],
        launchOptions: {
          firefoxUserPrefs: {
            'dom.events.testing.asyncClipboard': true, // disable paste prompt
          },
        },
      },
    },
    ...(e2eEnv.PLAYWRIGHT_WEBKIT === '1' ? [
      {
        name: 'webkit',
        use: {
          ...devices['Desktop Safari'],
          permissions: ['clipboard-read'],
        },
      },
    ] : []),
  ],
});
