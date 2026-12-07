import {test, expect} from '@playwright/test';
import {apiCreateUser, randomString,  } from '../e2e/utils.ts';

test('the home page loads', async ({page}) => {
  await page.goto('/');
  await expect(page.getByRole('img', {name: 'Logo'})).toBeVisible();
  await expect(page.getByRole('link', {name: 'Sign In'})).toBeVisible();
});

test('a new user signs in and reaches the dashboard', async ({page, request}) => {
  const username = `my-e2e-${randomString(8)}`;

  // setup over the API, creating the account is not what this test is about
  await apiCreateUser(request, username);

  // the part under test: signing in through the real login form
  await signInWithPassword(page, username);

  await expect(page.getByRole('link', {name: 'Sign In'})).toBeHidden();

  // a working session, /user/settings would redirect to the login page otherwise
  await page.goto('/user/settings');
  await expect(page).toHaveURL(/\/user\/settings$/);
});
