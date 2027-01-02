# Changelog

All notable changes to Honey Ledger, newest first. 0.x versions are betas.

## [Unreleased]
- Changed: what you open from your bags (Undermine Supply Crates bought with Reals, lockboxes, clams) no longer counts in your session. It was credited to the zone you were standing in, which made its gold per hour wrong.
- New option: Count opened crates and bags, off by default. You can also type `/hl crates on`.
- Sessions already saved are not changed.

## [0.7.0] - 2027-01-01
- New: point at a mob to see what it really gave you: average value per kill (coins, items and skinning), number of kills and best drop. It fills up as you farm, so a mob you never killed shows nothing.
- Only your own loot counts, and each corpse in an area loot is credited to the right mob.
- Known limit: in dungeons and raids the game hides mobs from addons, so nothing is recorded there.
- New option: Mob value in its tooltip, on by default. You can also type `/hl mobs off`, or `/hl mobs reset` to start over.
- Reminder: loot sounds are off by default. Pick a pack in the Options tab.
- The window is slightly taller to fit the new option.

## [0.6.1] - 2026-12-31
- New option: Pause when not looting, on by default. Outdoors, after 5 minutes without loot or combat, the timer stops and those minutes are removed from the session. It resumes at your next loot or fight. The status shows "Paused: no loot".
- This pause never applies in dungeons, raids and battlegrounds, where long stretches without loot are part of the run.
- Change the delay with `/hl noloot 10`, or turn it off with `/hl noloot off`.
- The window is slightly taller to fit the new options.
- Loot sounds now follow the value of what you loot instead of its color: a small sound from 5 gold, a more cheerful one from 20 gold. Worthless rares such as commissions stay silent.
- Epic and legendary items still always make their sound.
- Both amounts can be changed in the Options tab, or with `/hl sound 5 20`.
- The value is the best of vendor and auction house, so install Auctionator or TSM to hear more of your good drops.

## [0.6.0] - 2026-12-23
- New Cyber theme: neon grid and retro sunset.
- New Kawaii theme: pink, with hearts, stars and cherry blossoms.
- New Rainbow theme: the colors slowly cycle.
- New Loot Sounds setting, off by default: hear a sound when you loot a rare, epic or legendary item, and when you reach your gold goal. Choose between Kawaii (bells and sparkles), Arcade (8-bit) and Anime (a Japanese character voice, VOICEVOX:四国めたん). Picking a pack plays a sample.
- When several items drop at once, only the best one makes a sound.
- New command: `/hl sound kawaii` (or arcade, anime, off). `/hl theme` also accepts cyber, kawaii and rainbow.

## [0.5.5] - 2026-12-23
- New minimap button: click to open the window, right-click to pause or resume, drag to move it around the map. Square minimaps are supported.
- Pointing at the minimap button shows your current gold per hour.
- New option: Show the minimap button. You can also type `/hl minimap`.
- The window is slightly taller so all the options fit.

## [0.5.4] - 2026-12-22
- Fixed: in dungeons and raids, the addon could flood the error window ("secret number value", "secret boolean value") and stop the timer.
- Known limit: the game hides your AFK status from addons in those places, so the AFK pause may not trigger there.

## [0.5.3] - 2026-12-22
- New option: Pause when AFK, on by default. The timer stops when you go AFK and resumes when you come back. The status shows "Paused: AFK".
- The game only marks you AFK after about 5 minutes, so those idle minutes are removed from the session too. Time spent moving, fighting or casting is never removed.

## [0.5.2] - 2026-12-22
- Fixed: in 0.5.1, loot and gold could stop being counted entirely.

## [0.5.1] - 2026-12-21
- Fixed: items and gold taken from the mailbox no longer count as farming.
- Fixed: the same goes for trades, merchants, the bank, the guild bank and the auction house. Nothing you receive is counted while one of these windows is open.

## [0.5.0] - 2026-12-20
- New option: Pause during flights, on by default. The timer stops when you take a flight path and resumes when you land.
- New option: New session for each instance, on by default. Entering or leaving a dungeon or raid saves the current session, so each run gets its own gold per hour. Running back as a ghost does not split the run.
- The status now shows "Paused: resting" when the rested area pause is active.
- The window is slightly taller to fit the new options.

## [0.4.6] - 2026-12-20
- Spots: a zone is only ranked after 10 minutes of farming, so one lucky drop no longer puts it at the top. Shorter visits are greyed at the end of the list.
- Spots: zones where you looted nothing of value are hidden.

## [0.4.5] - 2026-12-19
- No change in game: new versions are now checked and published automatically.

## [0.4.4] - 2026-12-19
- Your history and settings are now converted automatically when a new version changes how data is saved, instead of being lost.
- Broken or unknown settings are repaired when you log in.
- `/hl version` also shows the data format, useful in bug reports.

## [0.4.3] - 2026-12-19
- No change in game: the interface code was split into smaller files.

## [0.4.2] - 2026-12-18
- Removed the Light theme: it was too bright and gold amounts were hard to read. If you used it, you are switched back to Night.

## [0.4.1] - 2026-12-18
- The TSM settings only appear if TradeSkillMaster is installed. Without it, a line tells you whether Auctionator was found.
- The auction house fee is now a single checkbox (5%). `/hl cut` still accepts any value.
- The gold goal is now just an amount. When you reach it, the bar turns green and a message appears in the chat.

## [0.4.0] - 2026-12-16
- New Options tab: everything that needed a command can now be clicked.
- New themes: Night, Honey, Slate and Light. You can also type `/hl theme`.
- New window sizes: S, M, L and XL. You can also type `/hl size`.
- Fixed: the "Clear history" button overlapped the History tab. It is now in the Options tab.

## [0.3.2] - 2026-12-16
- Fixed: the addon now loads on both game versions 1.60.1 and 1.60.2.
- New command: `/hl version`.

## [0.3.1]
- First version named Honey Ledger: automatic farming sessions, gold per hour, loot value at vendor or auction house prices, spot comparison, gold goal and history.
- English and French, commands included.
