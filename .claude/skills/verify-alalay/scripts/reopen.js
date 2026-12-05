// verify-alalay: reload the app (same origin, same data) and re-enable
// semantics. Use it to prove persistence, and to clear Lai's stuck "busy"
// state on web (see features/lai-save-recall.md Gotchas).
//   browser_run_code_unsafe filename=.claude/skills/verify-alalay/scripts/reopen.js
async (page) => {
  await page.reload();
  const ph = page.locator('flt-semantics-placeholder');
  await ph.waitFor({ state: 'attached', timeout: 60000 });
  await ph.evaluate((el) => el.click());
  await page.getByRole('button', { name: 'Profile', exact: true }).waitFor({ timeout: 30000 });
  return { url: page.url(), aria: await page.locator('flutter-view').ariaSnapshot() };
}
