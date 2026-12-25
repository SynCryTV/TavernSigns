# Tavern Signs

Ein Gestenbuch für WoW Retail 12.1.7 und WoW Forever 1.60.1. Die Oberfläche folgt der Spracheinstellung für Deutsch und Englisch. Die Emote-Befehle stammen immer aus dem installierten Spielclient.

## Benutzung

- `/tavernsigns` öffnet das Gestenbuch. Links findest du Empfehlungen zum aktuellen Ziel, Favoriten und Kategorien.
- Suche nach dem lokalen Slash-Befehl, einem Alias oder dem englischen Emote-Token. Die Reiter **Alle**, **Animationen** und **Textemotes** filtern die alphabetische Liste. Das Mausrad blättert durch die Ergebnisse.
- Der Tavern-Signs-Button an der Minimap öffnet das Gestenbuch per Linksklick und schaltet die Hotbar per Rechtsklick ein oder aus. `/tavernsigns bar` schaltet sie ebenfalls um.
- Ziehe eine Geste aus der Liste auf die Hotbar oder auf einen Schnellplatz im Gestenbuch. Beide Ansichten teilen dieselben acht Plätze und Tastenbelegungen. Der Griff am linken Rand verschiebt die Hotbar.
- Wähle eine Geste für die Textvorschau. Bei unterstützten Gesten kannst du die Bewegung am 3D-Modell deines Charakters abspielen. Mit dem Mausrad über dem Modell kannst du die Kamera näher heranholen oder weiter herauszoomen. Die Texte in der Vorschau sind Beispiele.
- **Emote ausführen** sendet die Geste. WoW übernimmt dabei das aktuelle Ziel und verwendet die passende Variante, sofern die Geste zielgerichtet ist.
- **Schnellplätze** führen die belegte Geste per Linksklick aus. Rechtsklick weist die Auswahl zu. Umschalt + Rechtsklick leert den Platz.
- Unter **Tastenbelegung → AddOns → Tavern Signs** lassen sich das Gestenbuch und alle acht Schnellplätze belegen.

## Installation

Das Retail- oder Forever-ZIP im jeweiligen Ordner `Interface/AddOns/` entpacken. Im ZIP liegt `TavernSigns/TavernSigns.toc`.

### Umstieg von 1.2.0

WoW zuerst beenden. Um Favoriten und Schnellplätze zu übernehmen, kopiere `Emoter.lua` im Ordner `WTF/Account/<Account>/SavedVariables/` des Clients nach `TavernSigns.lua`. Falls `TavernSigns.lua` schon existiert, behalte diese Datei. Verschiebe den alten Ordner `Interface/AddOns/Emoter` vor dem Entpacken aus `AddOns`.

## Blizzard-Quellen

- Retail und Forever führen Emotes über `C_ChatInfo.PerformEmote` aus. Tavern Signs verwendet wie Blizzards Chatmenü den nativen Emote-Token und überlässt die Zielauflösung dem Spiel. [Retail-Chatmenü](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_ChatFrameBase/Mainline/ChatFrameMenuButton.lua) · [Forever-Chatmenü](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ChatFrameBase/Mainline/ChatFrameMenuButton.lua)
- Der Katalog übernimmt Token und lokalisierte Aliase aus denselben Client-Globals wie Blizzards Chatparser. [Retail](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua) · [Forever](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua)
- Die Animationen stammen aus den Clienttabellen [EmotesText](https://wago.tools/db2/EmotesText) und [Emotes](https://wago.tools/db2/Emotes). Die Unterschiede zwischen Retail und Forever sind in der Addon-Datendatei erfasst.

## Downloads und Lizenz

Die aktuellen ZIPs für Retail und Forever findest du auf [CurseForge](https://www.curseforge.com/wow/addons/tavern-signs/files) und bei den [GitHub Releases](https://github.com/SynCryTV/TavernSigns/releases/latest). Die Änderungen stehen im [Changelog](CHANGELOG.md).

Tavern Signs steht unter der [MIT-Lizenz](LICENSE). Für die Schriftarten [Alegreya SC](TavernSigns/Art/alegreyasc-OFL.txt) und [Lato](TavernSigns/Art/lato-OFL.txt) gilt jeweils die SIL Open Font License.
