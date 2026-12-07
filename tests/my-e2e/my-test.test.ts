import { test, expect } from "@playwright/test";

test("test basico", async ({page}) => {
    await page.goto("/");
    
    await expect(page.getByText("Gitea (Playwright Practice)", { exact: false})).toBeVisible();

    await page.getByRole('link', {name: 'home'}).click();
    await page.getByRole('link', { name: 'Sign In' }).click();

    await page.getByLabel('Username or Email Address').fill('e2e-admin');
    await page.getByLabel('Password').fill('password');

    await page.getByRole('button', { name: 'Sign In', exact: true }).click();


    await page.close();
})

