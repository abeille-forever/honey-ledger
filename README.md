# Honey Ledger

![tests](https://github.com/abeille-forever/honey-ledger/actions/workflows/tests.yml/badge.svg)

![Honey Ledger logo](logo.png)

Automatic farming tracker for **WoW Forever**: gold per hour, loot value (vendor and auction house), spot comparison, goal bar and session history. English and French.

Suivi de farm automatique pour **WoW Forever** : or par heure, valeur du butin (PNJ et hôtel des ventes), comparaison de spots, objectif et historique. Anglais et français.

> **Beta: all feedback is welcome, even brutal.** Open an issue (bug or idea) or leave a comment on CurseForge.
> **Bêta : tous les retours sont les bienvenus, même brutaux.** Ouvre une issue (bug ou idée) ou laisse un commentaire sur CurseForge.
>
> [Report a bug or share an idea / Signaler un bug ou proposer une idée](https://github.com/abeille-forever/honey-ledger/issues/new/choose)

## Install / Installation

Copy the `HoneyLedger` folder into `_forever_/Interface/AddOns/`, then restart the game or type `/reload`.
Copie le dossier `HoneyLedger` dans `_forever_/Interface/AddOns/`, puis relance le jeu ou tape `/reload`.

## Use / Utilisation

- `/hl`, `/honeyledger` or `/ledger` opens the window. Commands work in English and French (`/hl help` / `/hl aide`).
- Auction house values need Auctionator or TradeSkillMaster (optional).
- Run `/hl version` and include the result when you report a bug.

## Project layout

| Folder / file | Role |
|---|---|
| `Core.lua` | Event bus, helpers, saved data |
| `Locale.lua` | English and French texts |
| `Migrations.lua` | Saved data versioning and repair |
| `Items.lua`, `Prices.lua` | Item info and price sources (Auctionator, TSM) |
| `Loot.lua`, `Session.lua` | Loot reading and session lifecycle |
| `Stats.lua` | All the calculations, no display |
| `UI/` | Interface: themes, widgets, Options tab, main window, mini bar |
| `Commands.lua` | Slash commands (English and French) |
| `tests/` | Automated tests (`python tests/run.py`) |

## Contributing / Contribuer

See [CONTRIBUTING.md](CONTRIBUTING.md): how the code is organised, how to run the tests (`pip install lupa` then `python tests/run.py`), and how to report a bug.

## License

MIT, see `LICENSE`. The anime loot sounds use VOICEVOX:四国めたん (Shikoku Metan) and have their own terms, see `HoneyLedger/Media/CREDITS.md`. Not affiliated with or endorsed by Blizzard Entertainment.
