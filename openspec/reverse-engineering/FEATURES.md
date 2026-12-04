# Feature Inventory (reverse engineering to-do)

Temporary file. An incremental, from-scratch release plan: each item is one small,
releasable increment that creates or extends an OpenSpec capability under `openspec/specs/`.
Process items one at a time, top to bottom, with the `reverse-engineer-feature` skill.
When every item is `[x]`, delete this folder and the `reverse-engineer-*` skills.

Every item is accepted through the UI (testing trophy + TDD): its Acceptance (UI) tests drive
the browser and assert on what the user sees. `(to write)` marks UI acceptance tests that do not
exist yet because today's test only checks the API or database. Supplementary tests are
API/DB-level checks owned by the item; they never stand alone.

Status: `[ ]` todo · `[~]` drafted as change, awaiting review/archive · `[x]` archived into openspec/specs · `[-]` skipped (reason given)

## M1 - Walking skeleton: a signed-in user opens the dashboard

- [ ] **F01 `app-shell`** (new) - Authenticated dashboard shell: header with profile menu showing the signed-in user, Today / Training / Health tabs addressable via `?view=`, deep links load directly.
  - Scope: gateway-based sign-in, user display data from the gateway userinfo, tab shell, static asset caching rules. Deferred: session expiry (F02), range selector (F04), settings page (F20), devices page (F29).
  - Acceptance (UI): `test/tests/auth-error.spec.ts` ("loads a deep link without storing OAuth credentials")
  - Supplementary: `test/tests/caching.spec.ts` ("serves index.html with no-cache so new deployments are picked up", "serves SPA fallback routes with no-cache", "serves web manifest with no-cache", "serves hashed bundles with long-lived immutable caching")
  - Sources: `client/src/app/app.component.ts`, `client/src/app/header/`, `client/src/app/home/`, `client/src/app/utils/auth.ts`, `client/src/app/user-profile.service.ts`, `client/src/app/environment/environment.config.ts`, `deploy/`
- [ ] **F02 `authentication`** (new) - Expired sessions send the user to sign in and back to the page they were on; the backend refuses unauthenticated and CSRF-less mutations.
  - Scope: expiry during bootstrap and during use, CSRF/JWT/role enforcement. Deferred: device API keys (F29/F31).
  - Acceptance (UI): `test/tests/auth-error.spec.ts` ("an expired session during bootstrap returns to the original deep link", "expired gateway session redirects to login preserving the route")
  - Supplementary: `test/tests/auth-error.spec.ts` ("backend rejects unauthenticated requests and cookie-derived mutations without CSRF")
  - Sources: `client/src/app/utils/auth-retry.interceptor.ts`, `client/src/app/utils/auth.guard.ts`, `client/src/app/utils/error.interceptor.ts`, `server/src/main/java/mucsi96/traininglog/core/`

## M2 - Log pushups

- [ ] **F03 `pushups`** (new) - Add a pushup set with a dial in a dialog; today's total is shown.
  - Scope: dialog open/cancel/add, add disabled at zero. Deferred: chart (F04), goal lines (F44).
  - Acceptance (UI): `test/tests/pushups.spec.ts` ("opens the dialog at zero and disables the add button until the dial is moved", "adds a pushup set entered via the dial", "cancel closes the dialog without adding a set")
  - Sources: `client/src/app/pushups/`, `server/src/main/java/mucsi96/traininglog/pushups/`, `client/src/app/utils/timezone.interceptor.ts`
- [ ] **F04 `pushups`** (extends) - Pushup chart of daily totals over the selected range (Month / Year / All time selector introduced here).
  - Scope: range selector and its routes (`/`, `/year`, `/all-time`), daily totals chart. Deferred: goal mark lines (F44).
  - Acceptance (UI): `test/tests/pushups.spec.ts` ("chart includes daily totals across the period")
  - Sources: `client/src/app/app.routes.ts`, `client/src/app/home/home.component.html`, `client/src/app/pushups/pushups.component.ts`

## M3 - See my weight from Withings

- [ ] **F05 `withings-integration`** (new) - Connect a Withings account through its OAuth consent and return to the dashboard; tokens are stored encrypted.
  - Acceptance (UI): `test/tests/withings.spec.ts` ("should authorize withings and store tokens encrypted at rest")
  - Sources: `server/src/main/java/mucsi96/traininglog/withings/`, `server/src/main/java/mucsi96/traininglog/core/TokenService.java`, `TokenEncryptor.java`, `client/src/app/withings/`, `mock_withings_server/`
- [ ] **F06 `weight-tracking`** (new) - Opening the app pulls today's measurement and shows weight, fat mass and fat ratio on the Health tab.
  - Scope: today's values only, missing fat values. Deferred: older measurements (F07), diffs (F08), chart (F09).
  - Acceptance (UI): `test/tests/withings.spec.ts` ("should pull today's weight measurements from withings", "should persist weight when fat measurements are missing"); `test/tests/weight.spec.ts` ("should display today's weight")
  - Sources: `server/src/main/java/mucsi96/traininglog/weight/`, `client/src/app/weight/`
- [ ] **F07 `weight-tracking`** (extends) - Without a measurement today, the latest one is shown with its date, even outside the range; an empty Withings response does not break the page.
  - Acceptance (UI): `test/tests/weight.spec.ts` ("should show the latest measurement and its date without a today diff", "should show the latest measurement even outside the selected period"); (to write) "shows no weight value when Withings returns no measurement"
  - Supplementary: `test/tests/withings.spec.ts` ("should not crash when withings returns no weight measurement")
  - Sources: `client/src/app/weight/`, `client/src/app/utils/relative-date.pipe.ts`
- [ ] **F08 `weight-tracking`** (extends) - Today's and range diffs next to each value.
  - Acceptance (UI): `test/tests/weight.spec.ts` ("should display today's diff inline with each value", "should display weight diff for the default month view", "should display weight diff for year", "should display weight diff for all time")
  - Sources: `client/src/app/utils/absolute-diff.pipe.ts`, `diff-color.pipe.ts`, `measurement-with-unit.pipe.ts`
- [ ] **F09 `weight-tracking`** (extends) - Weight chart for the selected range with labeled start, end and extremes.
  - Acceptance (UI): `test/tests/weight.spec.ts` ("should display weight chart for the default month view", "should display weight chart for year", "should display weight chart for all time", "should label the start, end and interior extremes on a narrow screen", "should display weight chart even without today's measurement")
  - Notes: 5 tests; may be split by the feature session.

## M4 - See my rides from Strava

- [ ] **F10 `strava-integration`** (new) - Connect a Strava account through OAuth; tokens stored encrypted.
  - Acceptance (UI): `test/tests/strava.spec.ts` ("should authorize strava and store tokens encrypted at rest")
  - Sources: `server/src/main/java/mucsi96/traininglog/strava/`, `client/src/app/strava/`, `mock_strava_server/`
- [ ] **F11 `ride-stats`** (new) - Today's ride totals (calories, elevation, distance, time) on the Training tab.
  - Acceptance (UI): `test/tests/strava.spec.ts` ("should pull today's ride stats from strava", "syncs a ride whose weighted_average_watts is null without crashing"); `test/tests/ride.spec.ts` ("should display today's ride stats")
  - Sources: `server/src/main/java/mucsi96/traininglog/rides/`, `client/src/app/ride/ride.component.ts`
- [ ] **F12 `ride-stats`** (extends) - Ride totals for the selected range; hidden when there are no rides in range.
  - Acceptance (UI): `test/tests/ride.spec.ts` ("should display ride stats for the default month view", "should display ride stats for year", "should display ride stats for all time", "should hide ride stats when no activity in the selected timerange", "should display ride stats when activity exists for all time")
- [ ] **F13 `fitness-tracking`** (new) - Fitness value and chart derived from ride relative effort.
  - Acceptance (UI): `test/tests/strava.spec.ts` ("should display fitness value and a chart")
  - Supplementary: `test/tests/strava.spec.ts` ("should persist suffer_score from synced activities", "should persist computed fitness, fatigue, form on first sync")
  - Sources: `server/src/main/java/mucsi96/traininglog/fitness/`, `client/src/app/fitness/`
- [ ] **F14 `fitness-tracking`** (extends) - Today's and range fitness diffs; placeholder with a single measurement.
  - Acceptance (UI): `test/tests/fitness.spec.ts` ("shows today and period change when fitness has progressed", "shows a downward today diff when fitness decays without a ride", "shows period diff over the selected month timeframe", "renders a placeholder when there is only one fitness measurement")
- [ ] **F15 `fitness-tracking`** (extends) - Fitness stays current: decays on rest days, recomputes on a new day or when Strava back-fills effort, and is unchanged on identical re-sync.
  - Acceptance (UI): (to write) "shows decayed fitness today when there was no ride", "shows updated fitness after Strava back-fills relative effort"
  - Supplementary: `test/tests/strava.spec.ts` ("decays yesterday fitness into today even before any activity", "persists a zero fitness row for today when there are no rides at all", "should recompute fitness when last pull was before today", "recomputes fitness after a previously null suffer_score becomes available", "does not rewrite fitness rows when re-syncing produces the same values")
- [ ] **F16 `ftp-tracking`** (new) - FTP/kg estimate with today's and range diffs; placeholder or hidden when data is insufficient.
  - Acceptance (UI): `test/tests/ftp.spec.ts` ("shows today and period change when FTP/kg has progressed", "renders a placeholder when there is only one FTP measurement", "does not render FTP when rides are too short to estimate")
  - Sources: `server/src/main/java/mucsi96/traininglog/ftp/`, `client/src/app/ftp/`
  - Notes: depends on F06 (weight) and F11.
- [ ] **F17 `segment-podiums`** (new) - Best podium message above ride stats when today's ride placed in the top 3 of a segment; qualifying segments only.
  - Acceptance (UI): `test/tests/podium.spec.ts` ("shows the best podium message above ride stats", "shows nothing when no podium was reached today", "skips segments with negative elevation when syncing", "skips segments shorter than two minutes when syncing")
  - Sources: `server/src/main/java/mucsi96/traininglog/segments/`, `client/src/app/ride/ride.component.html`
- [ ] **F18 `segment-podiums`** (extends) - Podium details: segment data, neighbouring effort dates, mini map and elevation chart.
  - Acceptance (UI): `test/tests/podium.spec.ts` ("renders segment details and neighbour dates: …" (parameterized), "renders mini map and elevation chart when a podium is achieved")
  - Sources: `client/src/app/ride/podium-route-map.component.ts`, `podium-elevation-chart.component.ts`
- [ ] **F19 `daily-sync`** (new) - A daily scheduled job syncs Withings then Strava without the app being opened; one failing account does not block the other.
  - Acceptance (UI): (to write) "shows weight and ride synced by the scheduled job when the app is opened", "shows Strava data synced while Withings credentials are rejected"
  - Supplementary: `test/scheduled-sync/daily-sync.spec.ts` ("syncs daily data and refreshes encrypted credentials without opening the app", "still syncs Strava when Withings rejects its credentials")
  - Sources: `server/src/main/java/mucsi96/traininglog/core/DailySyncScheduler.java`, `DailySyncService.java`, `docs/daily-sync.md`

## M5 - Track my reading

- [ ] **F20 `reading-library`** (new) - Settings page (from the profile menu) with a Books section to add books; dashboard shows an empty state and no add/remove controls.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("shows empty state when no books exist", "adds a new book through the settings page", "does not expose book add or remove controls on the dashboard")
  - Sources: `client/src/app/settings/`, `client/src/app/reading/reading-library.component.ts`, `server/src/main/java/mucsi96/traininglog/reading/ReadingController.java`
- [ ] **F21 `reading-progress`** (new) - Record a reading session (page and minutes) from the dashboard book card; cancel records nothing; invalid sessions are rejected.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("updates reading progress for a book", "records minutes at page zero for a newly added book", "cancels a reading session on mobile without recording pages or minutes")
  - Supplementary: `test/tests/reading.spec.ts` ("rejects invalid reading sessions on the server without persisting progress")
  - Sources: `client/src/app/reading/reading.component.ts`, `reading-progress-dialog.component.ts`, `server/src/main/java/mucsi96/traininglog/reading/ReadingService.java`
- [ ] **F22 `reading-progress`** (extends) - Dashboard orders books by most recent progress.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("shows the most recently tracked book first on the home page", "promotes a newly tracked book over books without progress")
- [ ] **F23 `reading-progress`** (extends) - Daily reading-minutes goal (fixed default) summed across books and sessions.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("counts recorded minutes rather than pages toward the daily goal", "aggregates minutes across books and sessions toward the daily goal", "shows daily goal reached when total minutes match the goal", "does not infer minutes from historical page-only progress")
  - Notes: goal becomes configurable in F45.
- [ ] **F24 `reading-progress`** (extends) - Starting page, estimated days to finish and finishing a book.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("adds a book with a starting page already read", "starting page acts as baseline and does not inflate reading pace", "shows estimated days to finish based on reading velocity", "marks a book as finished when current page reaches total pages")
- [ ] **F25 `reading-library`** (extends) - Edit, remove and copy books in settings; finished books listed only in settings.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("edits an existing book through the settings page", "restores the book card when an edit is cancelled", "removes a book and its progress entries from the settings page", "copies author and title to the clipboard from the settings page", "shows finished books only on the settings page")
- [ ] **F26 `reading-library`** (extends) - Edit validation against current progress.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("rejects an edit that sets the starting page above the current page", "rejects an edit that lowers total pages below the current page")
- [ ] **F27 `reading-library`** (extends) - Wanted list: books without a page count, moved in and out by editing the page count.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("adds a wanted book without a page count and hides it from the dashboard", "moves a book to the wanted list when its page count is cleared", "moves a wanted book to reading in progress when a page count is added")
- [ ] **F28 `reading-library`** (extends) - Dice widget picks a random wanted book.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("does not show the wanted-list dice widget when there are no wanted books", "rolls the dice and picks a book from the wanted list", "clears the dice pick after the chosen book is moved to in progress")

## M6 - Send books to my e-reader and sync progress back

- [ ] **F29 `device-management`** (new) - Devices page: add a device and download its API key; remove a device.
  - Acceptance (UI): `test/tests/devices.spec.ts` ("adds a device and downloads its API key", "removes a device")
  - Sources: `client/src/app/devices/`, `server/src/main/java/mucsi96/traininglog/device/DeviceController.java`
- [ ] **F30 `device-book-transfer`** (new) - Drop an ebook on a device card to queue it ("Waiting for device"); remove it from the queue; the device lists, downloads and acknowledges it, after which it leaves the card.
  - Acceptance (UI): `test/tests/devices.spec.ts` ("sends an ebook to a device by dropping it on the device card", "removes a pending ebook from the queue in the web UI"); (to write) "removes a book from the device card once the device acknowledges the download"
  - Supplementary: `test/tests/devices.spec.ts` ("lists pending books for the device presenting its API key", "downloads a pending book and acknowledges it")
  - Sources: `server/src/main/java/mucsi96/traininglog/device/DeviceBook*.java`, `docs/device-book-transfers.md`, `test/device-helpers.ts`
- [ ] **F31 `device-book-transfer`** (extends) - Device API isolation and authentication; deleting a device drops its queue.
  - Acceptance (UI): `test/tests/devices.spec.ts` ("deleting a device also removes its pending books"); (to write) "keeps a queued book on its device card when another or an unknown device asks for it"
  - Supplementary: `test/tests/devices.spec.ts` ("only offers books queued for the presenting device", "rejects the device API without an API key", "rejects the device API with an invalid API key")
- [ ] **F32 `device-book-transfer`** (extends) - Disk-backed queue robustness: large files, 24 h expiry cleanup, restart retention.
  - Acceptance (UI): `test/tests/devices.spec.ts` ("cleans stuck transfers on a new upload without removing fresh queued books", "keeps queued files across a server restart and cleans abandoned files at startup", "transfers a large binary ebook intact with concurrent downloads")
  - Supplementary: `test/tests/devices.spec.ts` ("stores queue metadata without a database payload column")
  - Notes: the payload-column check is an implementation constraint; consider dropping it from the spec.
- [ ] **F33 `koreader-sync`** (new) - A device posts reading progress with its API key; unknown books are registered and appear in the library with their progress.
  - Acceptance (UI): `test/tests/koreader-sync.spec.ts` ("registers a new book on first sync", "rejects a sync after the device is removed"); (to write) "shows the new page of an existing book after a sync without duplicating the book"
  - Supplementary: `test/tests/koreader-sync.spec.ts` ("records progress for an existing book without duplicating it", "does not record duplicate progress for an unchanged page", "rejects a sync without an API key", "rejects a sync with an invalid API key")
  - Sources: `server/src/main/java/mucsi96/traininglog/reading/KoReaderSyncController.java`, `server/src/main/java/mucsi96/traininglog/core/OneTimeTokenBridgeFilter.java`, `deploy/integrations/`
- [ ] **F34 `koreader-sync`** (extends) - Synced progress drives the dashboard: ordering, minutes added in the app, completion and re-paginated page counts.
  - Acceptance (UI): `test/tests/koreader-sync.spec.ts` ("shows the last book with changed KOReader progress on the home page", "records minutes without changing the page after an e-reader sync", "marks the book completed when the last page is reached"); (to write) "shows the new page count after KOReader re-paginates a book"
  - Supplementary: `test/tests/koreader-sync.spec.ts` ("adopts a new page count when KOReader rendering changes", "rejects a sync with currentPage beyond totalPages")
- [ ] **F35 `koreader-plugin`** (new) - KOReader plugin syncs reading automatically: opening a book registers it, page turns (debounced), closing, finishing or suspending push the current page; configured via `training-log.json` and the downloaded `training-log.key`.
  - Scope: installation/config contract, progress sync triggers, completion. Deferred: receiving ebooks (F53).
  - Acceptance (UI): (to write) "a book opened and paged in a running KOReader appears in the web app with its current page", "finishing a book in KOReader shows it as already read in settings"
  - Sources: `koreader-plugin/README.md`, `koreader-plugin/training-log.koplugin/main.lua`, `_meta.lua`, `training-log.json.template`
  - Notes: tests run a real KOReader (e.g. the emulator/AppImage, headless in the test pod) loaded with the plugin, drive it, then assert in the web UI and, where relevant, on KOReader's own screen. Depends on F29, F33, F34.
- [ ] **F53 `koreader-plugin`** (extends) - Plugin receives queued ebooks: checks shortly after start or via the menu item "Training Log: download pending books", lists them for confirmation, downloads into `booksDir` and acknowledges them.
  - Acceptance (UI): (to write) "a book dropped on the device card in the web app is offered in KOReader, downloaded into the books folder and disappears from the device card"
  - Sources: `koreader-plugin/training-log.koplugin/main.lua`, `koreader-plugin/README.md`
  - Notes: depends on F30-F32.

## M7 - Daily habits and the day goal

- [ ] **F36 `daily-tasks`** (new) - Add tasks in settings; tick them off on the Today checklist; card hidden when there are no tasks.
  - Acceptance (UI): `test/tests/daily-tasks.spec.ts` ("adds a task from settings and shows it on the home checklist", "toggles task completion from the home checklist and persists in DB", "hides daily tasks card on home when no tasks exist")
  - Sources: `client/src/app/daily-tasks/`, `server/src/main/java/mucsi96/traininglog/tasks/`
- [ ] **F37 `daily-tasks`** (extends) - Rename, delete and order tasks by latest completion.
  - Acceptance (UI): `test/tests/daily-tasks.spec.ts` ("renames a task in settings and reflects it on the home checklist", "deletes a task in settings and removes it from the home checklist", "sorts tasks by latest completion across days in the checklist and settings")
- [ ] **F38 `day-goal`** (new) - Day goal card: today lights up gold when the (default) requirements are met; gold days this month and streak.
  - Acceptance (UI): `test/tests/day-goal.spec.ts` ("shows zero state when no day has been achieved", "lights up when today becomes gold after adding pushups", "counts gold days for the current month and shows the streak")
  - Sources: `client/src/app/day-goal/`, `server/src/main/java/mucsi96/traininglog/daygoal/`
  - Notes: depends on pushups, reading, rides and weight metrics (M2-M5).
- [ ] **F39 `day-goal`** (extends) - Gold / silver / bronze tiers: the most demanding fully met tier is awarded; empty tiers never.
  - Acceptance (UI): `test/tests/day-goal.spec.ts` ("does not award a tier while one of its requirements is missing", "awards the most demanding tier whose requirements are all met", "never awards a tier that requires nothing")
- [ ] **F40 `day-goal`** (extends) - Progress towards the next tier, upgrade-only, per-tier counts and streaks.
  - Acceptance (UI): `test/tests/day-goal.spec.ts` ("shows progress towards the least demanding attainable tier", "upgrades today when a higher tier is reached and never downgrades it", "counts each tier separately and streaks across tiers")
- [ ] **F41 `day-goal-settings`** (new) - Edit each tier's requirements in settings, with validation.
  - Acceptance (UI): `test/tests/settings.spec.ts` ("opens settings from the profile menu and shows current requirements", "saves the requirements of every tier separately", "drops a requirement when its metric is unchecked", "does not save while a required metric has no goal")
  - Sources: `client/src/app/settings/`, `server/src/main/java/mucsi96/traininglog/settings/`, `server/src/main/java/mucsi96/traininglog/daygoal/DayGoalRequirement*.java`
- [ ] **F42 `day-goal-settings`** (extends) - Changed requirements apply to today going forward and never revoke achieved days.
  - Acceptance (UI): `test/tests/settings.spec.ts` ("keeps today gold after raising the requirements", "preserves previously achieved days when requirements are tightened", "reflects updated requirements on the day goal card when not yet achieved", "marks today gold under lower requirements once updated")
- [ ] **F43 `daily-tasks`** (extends) - Tiers can require all daily tasks done.
  - Acceptance (UI): `test/tests/daily-tasks.spec.ts` ("gates the gold day on the daily task requirement when configured", "ignores daily tasks when no tier requires them")
- [ ] **F44 `pushups`** (extends) - Pushup chart shows the configured tier goals as mark lines.
  - Acceptance (UI): `test/tests/pushups.spec.ts` ("reflects the configured pushup goals in the chart mark lines")
- [ ] **F45 `reading-progress`** (extends) - Daily reading goal follows the configured requirement.
  - Acceptance (UI): `test/tests/reading.spec.ts` ("reflects the configured daily reading goal")
- [ ] **F46 `golden-coins`** (new) - Coin counter: 5 coins per gold day.
  - Acceptance (UI): `test/tests/coins.spec.ts` ("shows zero coins when there are no gold days", "shows 5 points per gold day", "does not count silver or bronze days", "increments coins when today becomes gold")
  - Sources: `client/src/app/coins/`, `server/src/main/java/mucsi96/traininglog/coins/`
- [ ] **F47 `golden-coins`** (extends) - Reset the coin count from settings without deleting history.
  - Acceptance (UI): `test/tests/coins.spec.ts` ("resets coin count from settings without deleting past achieved days", "counts coins again for new gold days after reset")

## M8 - Mobile polish and focus timer

- [ ] **F48 `mobile-dashboard`** (new) - On a phone the Today overview stays compact and ride achievements expand only on request.
  - Acceptance (UI): `test/tests/mobile-dashboard.spec.ts` ("daily overview stays compact with a long task list", "ride achievement reveals details only when requested")
  - Sources: `client/src/app/home/home.component.css`, `client/src/app/day-goal/`
- [ ] **F49 `pomodoro-timer`** (new) - Desktop-only 25-minute timer in the header: one-click start, countdown and donut persist across navigation, cancel.
  - Acceptance (UI): `test/tests/pomodoro.spec.ts` ("starts with one click and keeps the countdown and donut in sync across navigation", "cancels, restores the tab, and starts a fresh 25-minute session", "keeps the desktop-only control out of the mobile header")
  - Sources: `client/src/app/pomodoro/`
- [ ] **F50 `pomodoro-timer`** (extends) - Completion alert: title/favicon flash, one notification after sleep, tolerant of missing or failing notifications.
  - Acceptance (UI): `test/tests/pomodoro.spec.ts` ("flashes the title and favicon on completion until dismissed when notifications are denied", "catches up after sleep and sends one notification that can dismiss the alert", "works when the browser does not support notifications", "keeps the timer and tab alert working after notification … fails" (parameterized))

## Not UI-testable (skipped)

- [-] **F51 `observability`** (new) - Client telemetry to a same-origin collector, server health endpoints. Skipped: no UI-visible outcome.
  - Sources: `client/src/app/utils/faro.ts`, `server/src/main/resources/application.yml`
- [-] **F52 `deployment-and-release`** (new) - Native image per profile, versioned image publishing, Helm rollout, persistent storage. Skipped: operational, not UI-testable; documented in `AGENTS.md`, `README.md`, `docs/`.
