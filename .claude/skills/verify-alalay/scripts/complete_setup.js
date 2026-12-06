// verify-alalay: walk first-launch Setup to Home on a new origin.
// Run AFTER browser_navigate to the server URL, with
//   browser_run_code_unsafe filename=.claude/skills/verify-alalay/scripts/complete_setup.js
// Seed: language Filipino, "Ako lang po", default text size, default voice,
// "Wala akong gamot", default practice time, own name "Rosa", consent.
// Throws (and so fails the run) if the origin already finished Setup.
async (page) => {
  // Flutter web builds no DOM semantics until this placeholder is clicked.
  const ph = page.locator('flt-semantics-placeholder');
  await ph.waitFor({ state: 'attached', timeout: 60000 });
  await ph.evaluate((el) => el.click());

  // Pointer click first; a DOM click when another semantics node covers it.
  const tap = async (loc) => {
    try {
      await loc.click({ timeout: 2000 });
    } catch {
      await loc.evaluate((el) => el.click());
    }
  };
  const button = (name) => page.getByRole('button', { name, exact: true }).last();
  const step = (n) =>
    page.getByText(`Hakbang ${n} sa 8`).first().waitFor({ timeout: 10000 });

  await page.waitForFunction(() => location.hash.length > 0 || document.querySelectorAll('flt-semantics').length > 3, null, { timeout: 30000 });
  if (!page.url().includes('#/setup')) {
    throw new Error(`Not a fresh origin: landed on ${page.url()}. Start a new server (port 0).`);
  }
  const log = [];
  await button('Filipino').waitFor({ timeout: 15000 });
  await tap(button('Filipino'));
  await tap(button('Magpatuloy')); // welcome screen only; later steps say Susunod
  await step(1);
  await tap(button('Ako lang po'));
  await tap(button('Susunod'));
  await step(2); log.push('2 reading');
  await tap(button('Susunod'));
  await step(3); log.push('3 listening');
  await tap(button('Malinaw na po'));
  await step(4); log.push('4 medicines');
  await tap(button('Wala akong gamot'));
  // It advances by itself once the reply ends; web speech often never ends, so
  // tap Susunod only if it is still on step 4 (an extra tap would skip step 5).
  const advanced = await page.getByText('Hakbang 5 sa 8').first().waitFor({ timeout: 3000 }).then(() => true, () => false);
  if (!advanced) await tap(button('Susunod'));
  await step(5); log.push('5 practice');
  await tap(button('Susunod'));
  await step(6); log.push('6 family');
  // Text typed before Flutter takes over the focused field stays in the DOM
  // only. Flutter flips autocorrect "off" -> "on" (TextField default) once it does.
  const name = page.locator('input[aria-label="Pangalan ninyo (opsyonal)"]');
  await name.click();
  await page.locator('input[aria-label="Pangalan ninyo (opsyonal)"][autocorrect="on"]').waitFor({ state: 'attached', timeout: 5000 });
  await name.fill('Rosa');
  await tap(button('Susunod'));
  await step(7); log.push('7 voice check');
  await tap(button('Susunod'));
  await button('Payagan').waitFor({ timeout: 10000 }); log.push('7 permissions');
  await tap(button('Susunod'));
  await step(8); log.push('8 consent');
  await tap(button('Sa phone ko'));
  await tap(page.getByRole('checkbox', { name: 'Naintindihan ko at sumasang-ayon po ako.' }));
  await tap(button('Sumasang-ayon po ako'));
  await page.getByText(/^Handa na po/).first().waitFor({ timeout: 10000 });
  if (!(await page.getByText('Handa na po, Rosa!').count())) {
    throw new Error('Setup finished without the name: the step-6 "Rosa" never reached the app. Wipe the origin and rerun.');
  }
  log.push('done');
  await tap(button('Pumunta sa Home'));
  await button('Profile').waitFor({ timeout: 15000 });
  await page.getByText(/Rosa/).first().waitFor({ timeout: 10000 });
  log.push(`home ${page.url()}`);
  return { log, home: await page.locator('flutter-view').ariaSnapshot() };
}
