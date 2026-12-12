# World Group Finder

**LFG / LFM finder for the World channel** - a dungeon group finder addon for **OctoWoW** and other **Vanilla 1.12** servers (Turtle WoW style clients, interface 11200).

It reads the World channel, sorts the group ads by dungeon and role, and lets you post your own ad in four clicks. Open it from the minimap button or with `/wgf`.

Also searched as: OctoWoW addon, OctoWoW LFG addon, OctoWoW group finder, OctoWoW dungeon finder, Turtle WoW LFG addon, Vanilla 1.12 group finder addon, World channel LFG/LFM, addon groupe donjon OctoWoW (FR).

![status](https://img.shields.io/badge/WoW-1.12%20Vanilla-blue) ![license](https://img.shields.io/badge/license-MIT-green)

![World Group Finder window](docs/screenshot.webp)

## Features

- **Two lists**: *Groups looking for players* (LFM) and *Players looking for a group* (LFG), with a visible scrollbar (mouse wheel or drag).
- **Dungeon dropdown** with every Classic dungeon **and the Turtle WoW custom dungeons/raids**, sorted by ascending level, with a scrollbar.
- **Level column** for each dungeon.
- **Role filter** (All / Tank / Heal / DPS), colour coded. For LFG ads the role is deduced from explicit words ("tank", "healer"...) or from the class and spec ("resto shaman", "prot warrior"...). Sell / boost messages and quest-area group ads are ignored.
- **"My level" filter**: only shows dungeons that fit your character's level.
- **Create your ad**: pick LFM or LFG, a dungeon, the roles (with counts, e.g. `LFM RFC need Heal x2 DPS x4`), edit the text and press *Post to World*.
- **Auto-repost** (optional checkbox): re-sends your ad every 2 minutes and stops when your group is full.
- One-click **Whisper** and **Invite**, alert sound when a group fits you, minimap button.
- Understands English and French ads, and the usual abbreviations (RFC, VC, DM, BRD, UBRS, LBRS, Strat, Scholo, ZG, MC, BWL, AQ, Naxx, Kara...).
- **Automatic World channel**: the addon joins World after login and rejoins it if you leave, so the list always fills (`/wgf autojoin off` to disable).
- **Missed-ads log** (`/wgf missed`): ads that look like a search but were not recognised are saved, so keywords can be added in the next version.

## Install

**Easiest (git)**: open a terminal in `<game folder>\Interface\AddOns\` and run

```
git clone https://github.com/osvalt16/WorldGroupFinder.git
```

To update later: `git pull` inside the `WorldGroupFinder` folder.

**Manual**
1. Close the game.
2. On this page click the green **Code** button, then **Download ZIP**, and unzip it.
3. Rename the unzipped folder `WorldGroupFinder-main` to `WorldGroupFinder` and put it in `<game folder>\Interface\AddOns\`
   (you must end up with `Interface\AddOns\WorldGroupFinder\WorldGroupFinder.toc`).
4. Start the game and make sure the addon is ticked on the character select screen.
5. The addon joins the World channel for you about 30 seconds after login (or type `/join World` yourself)

## Usage

| Action | How |
|---|---|
| Open / close | minimap button (left click) or `/wgf` |
| Move the button | drag it around the minimap |
| Toggle alerts | right click the minimap button |
| Select an ad | click a row, then *Whisper* or *Invite* |
| Invite right away | right click a row |

### Commands

```
/wgf                       open / close the window
/wgf channel <word|all>    channel to read (default: world)
/wgf dungeon <name|abbr>   filter on a dungeon, e.g. /wgf dungeon rfc  (/wgf dungeon all to clear)
/wgf alert on|off          alert when a group fits your level
/wgf duration <minutes>    how long ads are kept (1-60, default 10)
/wgf button on|off         show / hide the minimap button
/wgf autojoin on|off       join the World channel automatically and rejoin it if you leave (default on)
/wgf users on|off          small green dot with the number of addon users online (default on)
/wgf all on|off            show every ad, even those without a recognised dungeon
/wgf missed                show the last unrecognised ads that were saved  (/wgf missed clear to empty)
/wgf clear                 empty the list
/wgf help                  list the commands
```

## Notes

- The addon only sees what people write in the channel it reads. If nobody posts, the list is empty.
- Ads are recognised by keywords; a badly written ad can be misclassified or ignored.
- Dungeon levels are the original Vanilla ones. Custom-server dungeons without a known level are never hidden by the level filter.
- SavedVariables are only written on `/reload` or logout.
- **Auto-repost**: use it sparingly and follow your server's chat rules. Repeated ads can get you muted.
- **User counter**: the addon joins a hidden chat channel (`wgfnet`, never shown in your chat) and announces your character name and addon version every ~5 minutes, only to count how many people use it. Nothing else is sent. Turn it off with `/wgf users off`.
- Settings are saved in `WorldGroupFinderDB`. To uninstall, delete the folder.

## Troubleshooting

Type `/console scriptErrors 1` then `/reload`, and open an issue with the error message.

## License

MIT. Unofficial community addon, not affiliated with OctoWoW or Blizzard Entertainment.
