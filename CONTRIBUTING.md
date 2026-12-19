# Contributing to Honey Ledger

Thanks for wanting to help! Bug reports, ideas and code are all welcome, in English or French.

## Reporting a bug or an idea

Open an issue in the **Issues** tab and pick a template. For a bug, the most useful things are:

1. The addon version (`/hl version` in game).
2. What you did and what went wrong.
3. The Lua error if there is one: type `/console scriptErrors 1`, reproduce the bug, copy the red text.
4. A screenshot.

## How the code is organised

Each file has one job, and they talk through a small event bus (`ns.Bus:On` / `ns.Bus:Fire`) instead of calling each other directly.

| File | Job |
|---|---|
| `Core.lua` | Event bus, helpers (money, duration), saved data defaults |
| `Locale.lua` | Every text shown to the player, in English and French |
| `Migrations.lua` | Saved data format number, conversion steps between formats, repair of broken settings |
| `Items.lua` | Item info cache and categories (grey, materials, food...) |
| `Prices.lua` | Auction house price sources. Each source is a small function: add a new one here |
| `Loot.lua` | Reads loot and money messages from the chat |
| `Session.lua` | Starts, pauses, stops sessions and records what you loot |
| `Stats.lua` | All the calculations (gold per hour, spots, goal). No display code here |
| `UI/Theme.lua` | Colour palettes. Add a theme by adding one palette |
| `UI/Widgets.lua` | Reusable building blocks: buttons, chips, checkboxes, text fields, rows |
| `UI/UI.lua` | Interface controller: shared settings (theme, size, mini bar), open/close, event wiring |
| `UI/Options.lua` | Options tab |
| `UI/Main.lua` | Main window: gold per hour card, Session, Spots and History tabs, goal bar |
| `UI/Compact.lua` | Mini bar |
| `Commands.lua` | Slash commands, each with English and French names |

Main events: `LOADED`, `TICK` (every second), `LOOT`, `SESSION`, `ITEMS`, `LOCALE`.

## Rules of thumb

- **Every visible text goes through `Locale.lua`**, in both languages. Never write a sentence directly in another file.
- **Calculations stay in `Stats.lua`, display stays in the `UI` folder.**
- **Load order matters**: files run in the order of `HoneyLedger.toc`. A file must not use, at load time, something defined in a file listed after it (wrap it in a function instead).
- **A new setting** needs a default in `Core.lua`, a control in the Options tab and, if useful, a command. If it only accepts some values, add a check in `Migrations.Sanitize`.
- **Changing the saved data format** (renaming a field, changing what a value means): never break players' history. Raise `SCHEMA` in `Migrations.lua`, add a conversion step for it, and add a test with data in the old format. Instructions are at the top of the file.
- **Keep it light**: the addon runs during farming, so avoid heavy work in `TICK` or loot handlers.

## Checking the code

[Luacheck](https://github.com/lunarmodules/luacheck) reads the code without running it and reports typos in names, forgotten `local`, unused variables and lines that are too long. Its settings are in `.luacheckrc`, which also lists every game function the addon is allowed to use: if you use a new one, add it there.

```
luacheck HoneyLedger
```

It must report 0 warnings. It runs on GitHub for every push and pull request, next to the tests.

## Running the tests

The tests load the addon into a real Lua interpreter with a fake WoW API.

```
pip install lupa
python tests/run.py
```

They load the files in the `.toc` order, like the game, and run in strict mode: reading a global name that does not exist (a typo, a forgotten `local`) fails the tests. They also run automatically on GitHub for every push and pull request. Add a check in `tests/scenario.lua` when you add a feature. The fake API accepts any call, so always test in game too.

## Versions

`MAJOR.MINOR.PATCH`, 0.x versions are betas. Bug fix: raise PATCH. New feature: raise MINOR.
Update the version in `HoneyLedger/HoneyLedger.toc` and add an entry at the top of `HoneyLedger/CHANGELOG.md`.

## Pull requests

By opening a pull request, you agree that your contribution can be included and distributed as part of Honey Ledger under its license (see `LICENSE`). The project is "all rights reserved": you may fork it on GitHub to propose changes here, but not to publish your own version.

All changes to `main` go through a pull request, and the tests and the code check must pass before it can be merged.


Small and focused is best. Describe what changes and how you tested it in game.
