// verify-alalay cleanup: delete this run's browser database so the
// persistent Playwright profile keeps no Alalay data. Run while the page is on
// the run's origin; it moves to /__doctor first so the app (and its SQLite
// worker) lets go of the database.
//   browser_run_code_unsafe filename=.claude/skills/verify-alalay/scripts/wipe_origin.js
async (page) => {
  const origin = new URL(page.url()).origin;
  await page.goto(`${origin}/__doctor`);
  await page.waitForTimeout(1000);
  const result = await page.evaluate(
    () =>
      new Promise((resolve) => {
        const req = indexedDB.deleteDatabase('sqflite_databases');
        req.onsuccess = () => resolve('deleted');
        req.onerror = () => resolve('error');
        req.onblocked = () => resolve('blocked');
      }),
  );
  const left = await page.evaluate(async () => (await indexedDB.databases()).map((d) => d.name));
  return { origin, result, left };
}
