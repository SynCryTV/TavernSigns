# Tavern Signs

Tavern Signs is an emote journal for World of Warcraft Retail and WoW Forever. The interface uses the game client language for English and German. Slash commands and aliases come from the client.

[Deutsche Anleitung](README.de.md)

## Install

Extract the Retail or Forever ZIP into the corresponding `Interface/AddOns/` folder. The ZIP contains `TavernSigns/TavernSigns.toc`.

### Upgrading from 1.2.0

Exit WoW first. If you want to carry over your settings, copy `Emoter.lua` to `TavernSigns.lua` in the client's `WTF/Account/<account>/SavedVariables/` folder. Keep your existing `TavernSigns.lua` if one is already present. Move the old `Interface/AddOns/Emoter` folder outside `AddOns` before installing the new ZIP.

## Use

- Open the journal with `/tavernsigns` or left-click the minimap button. `/emoter` still works.
- Browse favorites and suggestions for your current target. Search by local command, alias, or English emote token. Use the **Animations** and **Text emotes** tabs to filter the alphabetical list.
- Select a gesture to read an example or play its animation on a local 3D model. Scroll over the model to zoom. **Perform emote** uses the current target when the gesture supports one.
- Right-click the minimap button or enter `/tavernsigns bar` to toggle the hotbar. Drag an emote from the journal onto one of its eight slots, or onto a quick slot in the journal. Both views share their assignments. Use the grip on the left to move the hotbar.
- Left-click a slot to perform the gesture. Right-click a slot in the journal to assign your selection. Shift-right-click clears it. Bind keys under **Keybindings > AddOns > Tavern Signs**.

## Client data

The catalog reads the same native tokens and localized aliases as Blizzard's chat parser. [Retail chat parser](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua) · [Forever chat parser](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua)

Animation data is based on the respective client builds. [EmotesText](https://wago.tools/db2/EmotesText) · [Emotes](https://wago.tools/db2/Emotes)

## Releases

Download [Retail or Forever on CurseForge](https://www.curseforge.com/wow/addons/tavern-signs/files) or use the [latest GitHub release](https://github.com/SynCryTV/TavernSigns/releases/latest).

To test locally with Python 3.13, install `lupa==2.8` and run `python -m unittest discover -s tools` followed by `python tools/package.py`. The latter tests both extracted ZIPs in German and English using a simulated WoW API.

Maintainers should update the TOC and [changelog](CHANGELOG.md), then publish a stable GitHub release tagged `vX.Y.Z` with release notes. The workflow attaches any missing builds from the tag and checks both assets before submitting them to CurseForge. Pushes to main only run checks. Use **Actions → Tavern Signs releases → Run workflow** on main to retry the latest release. Successful uploads are tracked per edition.

## License

[MIT](LICENSE). The included Alegreya SC and Lato fonts retain their respective [Alegreya SC](TavernSigns/Art/alegreyasc-OFL.txt) and [Lato](TavernSigns/Art/lato-OFL.txt) Open Font Licenses.
