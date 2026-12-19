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
| `Items.lua` | Item info cache and categories (grey, materials, food...) |
| `Prices.lua` | Auction house price sources. Each source is a small function: add a new one here |
| `Loot.lua` | Reads loot and money messages from the chat |
| `Session.lua` | Starts, pauses, stops sessions and records what you loot |
| `Stats.lua` | All the calculations (gold per hour, spots, goal). No display code here |
| `UI.lua` | Main window, Options tab, mini bar and themes. No calculations here |
| `Commands.lua` | Slash commands, each with English and French names |

Main events: `LOADED`, `TICK` (every second), `LOOT`, `SESSION`, `ITEMS`, `LOCALE`.

## Rules of thumb

- **Every visible text goes through `Locale.lua`**, in both languages. Never write a sentence directly in another file.
- **Calculations stay in `Stats.lua`, display stays in `UI.lua`.**
- **A new setting** needs a default in `Core.lua`, a control in the Options tab and, if useful, a command.
- **Keep it light**: the addon runs during farming, so avoid heavy work in `TICK` or loot handlers.

## Running the tests

The tests load the addon into a real Lua interpreter with a fake WoW API.

```
pip install lupa
python tests/run.py
```

They also run automatically on GitHub for every push and pull request. Add a check in `tests/scenario.lua` when you add a feature. The fake API accepts any call, so always test in game too.

## Versions

`MAJOR.MINOR.PATCH`, 0.x versions are betas. Bug fix: raise PATCH. New feature: raise MINOR.
Update the version in `HoneyLedger/HoneyLedger.toc` and add an entry at the top of `HoneyLedger/CHANGELOG.md`.

## Pull requests

Small and focused is best. Describe what changes and how you tested it in game.
