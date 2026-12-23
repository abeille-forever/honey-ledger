# Changelog

Versioning: MAJOR.MINOR.PATCH. 0.x versions are betas.
PATCH = bug fix, MINOR = new feature, 1.0.0 = first stable release.

## 0.6.0 (beta)
- Three new fun themes, each with its own background: **Cyber** (neon grid and sunset), **Kawaii** (hearts, stars and cherry blossoms) and **Rainbow** (the colors slowly cycle). Pick one in the Options or with `/hl theme cyber`.
- Loot sounds, **off by default**: a sound when you loot a rare, epic or legendary item, and when you reach your gold goal. Three packs: Kawaii (bells and sparkles), Arcade (8-bit) and Anime (a Japanese character voice, VOICEVOX:四国めたん). Pick one in the Options or with `/hl sound kawaii`; `/hl sound off` turns them off.
- When several items drop at once, only the best one makes a sound.

## 0.5.5 (beta)
- New minimap button. Click: open the window. Right-click: pause / resume. Drag: move it around the map (square minimaps are supported). Its tooltip shows your current gold per hour. Hide it with the "Show the minimap button" option or `/hl minimap`.
- The window is slightly taller so all the options fit.

## 0.5.4 (beta)
- Fix: in dungeons and raids, 0.5.3 could flood the error window ("secret number value" / "secret boolean value") and stop the timer. The game hides some player information from addons there; Honey Ledger now treats it as unknown instead of reading it. While that information is hidden, the AFK pause cannot trigger and idle time is never removed.

## 0.5.3 (beta)
- The timer pauses automatically when you go AFK, then resumes when you come back. The status shows "Paused: AFK". The game only marks you AFK after about 5 minutes without doing anything, so the addon also removes those idle minutes from the session (time spent moving, fighting or casting is never removed). Option: "Pause when AFK" (on by default).

## 0.5.2 (beta)
- Fix: in 0.5.1, loot and gold could stop being counted entirely. The addon now checks whether the mailbox, trade, merchant, bank, guild bank or auction house window is actually on screen when you loot, instead of tracking open and close events.

## 0.5.1 (beta)
- Fix: items and gold taken from the mailbox no longer count in your farming session. The same goes for the trade window, merchants, the bank, the guild bank and the auction house: while one of them is open, nothing you receive is counted.

## 0.5.0 (beta)
- The timer pauses automatically during flights (flight master), then resumes when you land. The status shows "Paused: flying". Option: "Pause during flights" (on by default).
- One session per instance: entering or leaving a dungeon or raid saves the current session in History and starts a new one at your next loot, so each run gets its own gold per hour. Dying and running back as a ghost does not split the run. Option: "New session for each instance" (on by default).
- The status also shows "Paused: resting" when the rested-area pause is active.
- The window is slightly taller to fit the new options.

## 0.4.6 (beta)
- Spots tab: a zone is only ranked after 10 minutes of farming there. Shorter visits still show up, greyed at the end of the list and marked "too short to rank", so one lucky drop no longer puts a zone at the top.
- Spots tab: zones where nothing of value was looted are hidden.

## 0.4.5 (beta)
- No visible change in game: code quality checks and automatic publishing to CurseForge.

## 0.4.4 (beta)
- Your saved data now has a format number. When a future version changes how data is stored, your history and settings will be converted automatically instead of being lost.
- Broken or unknown settings (for example from an old version) are repaired on login.
- /hl version also shows the data format, useful in bug reports.

## 0.4.3 (beta)
- Internal clean-up, nothing changes in game: the interface code is split into small files (theme, widgets, controller, Options tab, main window, mini bar) so it is easier to read and extend.

## 0.4.2 (beta)
- Removed the Light theme (too bright, gold amounts were hard to read). If you were using it, you are switched back to Night.

## 0.4.1 (beta)
- Options tab simplified: the TSM source and TSM price only appear if TradeSkillMaster is installed (the TSM price is greyed out unless TSM is the chosen source). Without TSM, a line tells you whether Auctionator was detected.
- The auction house fee is now a single checkbox (5 %) instead of four percentages. /hl cut still accepts any value.
- The goal is now just an amount in gold (no name). When it is reached, the bar turns green, a green check appears and a message is printed in the chat once.

## 0.4.0 (beta)
- New Options tab: language, theme, window size, goal, auction house source (Auctionator or TSM), TSM price, auction house fee, and the on/off settings. Everything that was only available as a command is now clickable.
- Four themes: Night, Honey, Slate, Light (also /hl theme).
- Window size: S, M, L, XL (also /hl size).
- Fix: the "Clear history" button overlapped the History tab. It now lives in the Options tab.

## 0.3.2 (beta)
- Declare both Forever interface numbers (16001 and 16002) so the addon loads on 1.60.1 and 1.60.2.
- New command: /hl version.

## 0.3.1 (beta)
- First public version, named Honey Ledger.
- Automatic session tracking, gold per hour, loot values (vendor / auction house), spot comparison, goal bar, history.
- English and French interface and commands.
- Reset button and /hl reset.
