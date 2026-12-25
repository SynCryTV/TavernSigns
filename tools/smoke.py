"""Run with python tools/smoke.py [extracted-addon-folder]. Requires lupa.lua51.

The Lua fixture simulates a small client catalog and records UI calls. It cannot
check Blizzard's actual UI rendering, model data or protected API behavior.
"""
import argparse
from pathlib import Path
from xml.etree import ElementTree

from lupa.lua51 import LuaRuntime


SOURCE = Path(__file__).resolve().parents[1] / "TavernSigns"

MOCK = r"""
frames, sent, messages, secret = {}, {}, {}, {}
UISpecialFrames, SlashCmdList, bindings = {}, {}, {}
for font in ("GameFontNormal GameFontNormalSmall GameFontNormalLarge GameFontHighlight GameFontHighlightSmall"):gmatch("%S+") do
    _G[font] = font
end
strlower = string.lower
function GetLocale() return locale end
function GetBuildInfo() return nil, nil, nil, interface end
function GetCursorPosition() return 900, 260 end
function IsShiftKeyDown() return shift end
function GetBindingKey(action) return action == "EMOTER_SLOT1" and "F1" or nil end
function GetBindingText(key) return key end
function UnitExists() return target ~= nil end
function UnitIsPlayer() return target.player end
function UnitIsUnit() return target.self end
function UnitName(unit) return unit == "player" and "Khara" or target.name end
if interface >= 100000 then function issecretvalue(value) return value == secret end end
function tContains(t, value)
    for _, v in ipairs(t) do if v == value then return true end end
    return false
end
C_ChatInfo = {PerformEmote = function(...)
    assert(select("#", ...) == 1, "let the client resolve the live target")
    sent[#sent + 1] = ...
    return blocked
end}
DEFAULT_CHAT_FRAME = {AddMessage = function(_, msg) messages[#messages + 1] = msg end}

-- Synthetic aliases and a sparse catalog exercise localization, paging and duplicates.
local tokens = {"WAVE","BOW","THANK","CHEER","DANCE","READ","SALUTE","HELLO","SMILE",
    "NOD","SIT","HUG","INCOMING","WELCOME","LAUGH","POINT","SHRUG","SLEEP","KNEEL","OOM","FOLLOW"}
MAXEMOTEINDEX = 40
for i, token in ipairs(tokens) do
    _G["EMOTE"..i.."_TOKEN"] = token
    _G["EMOTE"..i.."_CMD1"] = "/" .. token:lower()
end
if locale == "deDE" then EMOTE1_CMD1 = "/winken" end
EMOTE1_CMD2 = "/testalias"
EMOTE30_TOKEN, EMOTE30_CMD1 = "WAVE", "/duplicate"
EMOTE40_TOKEN, EMOTE40_CMD1 = "NEW", "/new"

local methods = {}
function CreateFrame(kind, name, parent, template)
    local f = setmetatable({kind=kind, id=#frames+1, name=name, parent=parent, template=template,
        shown=true, scripts={}, events={}, points={}, scale=1, level=parent and parent.level+1 or 1},
        {__index=methods})
    if name then _G[name] = f end
    frames[f.id] = f
    return f
end
function methods:CreateFontString(name, layer, font)
    local f = CreateFrame("FontString", name, self)
    f.layer, f.fontObject = layer, font
    return f
end
function methods:CreateTexture(name, layer, template, sublevel)
    local f = CreateFrame("Texture", name, self, template)
    f.layer, f.sublevel = layer, sublevel
    return f
end
function CreateColor(...) return {...} end
function methods:SetPoint(...) self.points[#self.points+1] = {...} end
function methods:ClearAllPoints() self.points, self.allPoints = {}, nil end
function methods:SetAllPoints(f) self.allPoints = f or self.parent end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetFont() return unpack(self.font or {"Fonts", 12, ""}) end
function methods:SetFont(...) self.font = {...}; return true end
function methods:SetTexture(texture) self.texture = texture; return true end
function methods:GetFrameLevel() return self.level end
function methods:GetEffectiveScale() return self.scale end
function methods:GetCenter() return self.x, self.y end
function methods:SetText(v)
    if self.value ~= v then self.value = v; self:fire("OnTextChanged", false) end
end
function methods:GetText() return self.value or "" end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:GetScript(event) return self.scripts[event] end
function methods:fire(event, ...)
    if self.scripts[event] then self.scripts[event](self, ...) end
end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function dispatch(event, ...)
    for _, f in ipairs(frames) do if f.events[event] then f:fire("OnEvent", event, ...) end end
end
function methods:SetShown(v)
    if self.shown == v then return end
    self.shown = v
    self:fire(v and "OnShow" or "OnHide")
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self.owner = nil; self:SetShown(false) end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:IsMouseOver()
    for _, hit in ipairs({hovered, coveredBy}) do
        while hit do
            if hit == self then return true end
            hit = hit.parent
        end
    end
    return false
end
function methods:StartMoving() self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
function methods:SetFocus() self.focus = true end
function methods:ClearFocus() self.focus = false end
function methods:SetUnit(unit) self.unit = unit; self:fire("OnModelLoaded") end
function methods:ClearModel() self.unit = nil end
function methods:IsOwned(frame) return self.owner == frame end
function methods:AddLine(line) self.line = line end
function methods:RegisterForClicks(...) self.clickTypes = {...} end
function methods:RegisterForDrag(...) self.dragTypes = {...} end
function methods:EnableMouseWheel(enabled) self.wheel = enabled end
function methods:EnableMouse(enabled) self.mouse = enabled end
function methods:SetDrawLayer(layer, sublevel) self.layer, self.sublevel = layer, sublevel end
function methods:SetFrameLevel(level) self.level = level end
function methods:SetFrameStrata(strata) self.strata = strata end

-- Keep only known setters. An unknown UI method should fail the test.
for field in ([[
    width height scale justifyH justifyV fontObject wordWrap spacing backdrop alpha
    desaturated animation camDistanceScale portraitZoom rotation autoFocus maxLetters
    movable clampedToScreen owner maxLines blendMode normalFontObject
]]):gmatch("%S+") do
    local name = "Set" .. field:sub(1,1):upper() .. field:sub(2)
    methods[name] = function(self, arg) self[field] = arg end
end
for field in ([[
    texCoord vertexColor colorTexture textColor gradient backdropColor backdropBorderColor
    shadowColor shadowOffset textInsets hitRectInsets
]]):gmatch("%S+") do
    local name = "Set" .. field:sub(1,1):upper() .. field:sub(2)
    methods[name] = function(self, ...) self[field] = {...} end
end
UIParent = CreateFrame("Frame", "UIParent")
UIParent:SetSize(1280, 720)
UIParent.x, UIParent.y = 640, 360
Minimap = CreateFrame("Frame", "Minimap", UIParent)
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
GameTooltip:Hide()
"""


def check_asset(path, value):
    """WoW texture paths can omit the file extension."""
    prefix = "Interface/AddOns/TavernSigns/"
    if isinstance(value, str) and value.replace("\\", "/").startswith(prefix):
        asset = path / value.replace("\\", "/")[len(prefix):]
        if not asset.suffix:
            asset = asset.with_suffix(".tga")
        if not asset.is_file():
            raise FileNotFoundError(asset)


def manifest(path):
    metadata, scripts = {}, []
    for line in (path / "TavernSigns.toc").read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if line.startswith("##"):
            key, _, value = line[2:].partition(":")
            metadata[key.strip()] = value.strip()
        elif line and not line.startswith("#"):
            scripts.append(path / line.replace("\\", "/"))
    if metadata.get("SavedVariables") != "EmoterDB" or not scripts:
        raise ValueError("Check SavedVariables and the script list in TavernSigns.toc")
    check_asset(path, metadata.get("IconTexture"))
    return [int(i) for i in metadata["Interface"].split(",")], scripts


def load_addon(path, locale, interface):
    path = Path(path)
    interfaces, scripts = manifest(path)
    if interface not in interfaces:
        raise ValueError(f"{interface} missing from TavernSigns.toc")
    lua = LuaRuntime()
    g = lua.globals()
    g.locale, g.interface, g.addon = locale, interface, lua.table()
    lua.execute(MOCK, name="mock")
    for script in scripts:
        lua.compile(script.read_text(encoding="utf-8-sig"), name=script.name)("TavernSigns", g.addon)
    bindings = ElementTree.parse(path / "Bindings.xml").findall("Binding")
    if len(bindings) != 9:
        raise ValueError("Expected the journal and eight slot bindings")
    for binding in bindings:
        name = binding.attrib["name"]
        if binding.get("category") != "ADDONS" or (name == "EMOTER_JOURNAL" and binding.get("header") != "EMOTER"):
            raise ValueError(f"Incorrect keybinding category or header for {name}")
        if g.bindings[name] is not None:
            raise ValueError(f"Duplicate binding {name}")
        g.bindings[name] = lua.compile(binding.text, name=name)
    lua.execute("""
        dispatch("ADDON_LOADED", "Other")
        assert(EmoterDB == nil, "loaded for another addon")
        dispatch("ADDON_LOADED", "TavernSigns")
        dispatch("PLAYER_LOGIN")
    """, name="login")
    return lua


TEST = r"""
local L = addon.L
local function find(kind, match)
    for _, f in ipairs(frames) do
        if f.kind == kind and (not match or match(f)) then return f end
    end
    error("Missing " .. kind)
end
local function label(value)
    return find("FontString", function(f) return f.value == value and f:IsVisible() end)
end
local function button(value)
    for _, f in ipairs(frames) do
        if f.kind == "Button" and f.text and f.text.value == value and not f.clickTypes then return f end
    end
    error("Missing button " .. value)
end
local function click(f, mouse)
    if type(f) == "string" then f = button(f) end
    assert(f:IsVisible() and f.scripts.OnClick, "inactive button")
    f:fire("OnClick", mouse or "LeftButton")
end
local function row(token)
    return find("Button", function(f) return f.entry and f.entry.token == token and f:IsVisible() end)
end
local function checkResult(token)
    local f = row(token)
    assert(f.text.value == f.entry.command and f.icon.texture == f.entry.icon, token)
    return f
end
local function expectSend(token, action, ...)
    local n = #sent
    action(...)
    assert(sent[n+1] == token and #sent == n+1, "expected exactly one " .. token)
end

assert(L.journal == (locale == "deDE" and "Gestenbuch" or "Gesture Journal"), "locale")
assert(BINDING_HEADER_EMOTER == "Tavern Signs" and BINDING_NAME_EMOTER_JOURNAL == L.journal)
assert(SLASH_EMOTER1 == "/tavernsigns" and SLASH_EMOTER2 == "/emoter", "slash commands")
assert(#addon.entries == 22 and addon.byToken.NEW and addon.byToken.WAVE.command == EMOTE1_CMD1)
for i = 2, #addon.entries do
    assert(addon.entries[i-1].label <= addon.entries[i].label, "catalog sort order")
end
local retail = interface >= 100000
assert((addon.byToken.READ.animation ~= nil) == retail, "edition-specific READ")
assert(addon.byToken.INCOMING.animation == (retail and 84 or 81), "edition-specific INCOMING")
assert(EmoterMinimapButton and not EmoterDB.showHotbar, "minimap at login")
EmoterMinimapButton:fire("OnEnter")
assert(GameTooltip:IsShown() and GameTooltip.line == L.minimapTip)
EmoterMinimapButton:fire("OnLeave")
assert(not GameTooltip:IsShown())
click(EmoterMinimapButton)

local journal = EmoterJournal
local model, search = find("PlayerModel"), find("EditBox")
assert(journal:IsVisible() and tContains(UISpecialFrames, journal.name), "journal ESC handling")
UIParent:SetSize(640, 480)
dispatch("DISPLAY_SIZE_CHANGED")
assert(journal.scale * journal.width <= 640 and journal.scale * journal.height <= 480, "small display")
UIParent:SetSize(1280, 720)
dispatch("UI_SCALE_CHANGED")
assert(journal.scale == 1, "restore journal scale")
assert(model.unit == "player" and model.camDistanceScale == 1.30 and model.wheel, "model init")
model:fire("OnMouseWheel", 100)
assert(model.camDistanceScale == 0.85, "zoom in limit")
model:fire("OnMouseWheel", -100)
assert(model.camDistanceScale == 2.10, "zoom out limit")
local first = checkResult("CHEER")
local function changeTarget(value, expected)
    target = value
    dispatch("PLAYER_TARGET_CHANGED")
    assert(first.entry.token == expected, "target-specific suggestions")
end
for _, query in ipairs({"  ", "  /  "}) do
    search:SetText(query)
    changeTarget({name="Mira"}, "BOW")
    changeTarget(nil, "CHEER")
end
search:SetText("")
changeTarget({name="Mira"}, "BOW")
changeTarget({name="Khara", self=true, player=true}, "CHEER")
if issecretvalue then
    changeTarget({name=secret, player=secret}, "BOW")
    label(L.target:format(L.hiddenTarget))
end
changeTarget({name="Aysa", player=true}, "WAVE")
click(first)
label(locale == "deDE" and "Khara winkt Aysa zu." or "Khara waves at Aysa.")
click(L.animate)
assert(model.animation == 67 and #sent == 0, "local preview must not send")
click(L.favorite)
assert(first.star:IsVisible() and EmoterDB.favorites.WAVE)
click(L.favorites)
assert(#addon:List("favorites", "") == 1 and row("WAVE").active:IsVisible())
expectSend("WAVE", click, L.play)
click(L.unfavorite)
assert(not EmoterDB.favorites.WAVE and not button(L.play):IsVisible(), "empty favorites")
label(L.noResults)

click(L.suggested)
click(L.types.animated)
assert(button(L.all).active:IsVisible() and button(L.types.animated).active:IsVisible())
checkResult("BOW")
click(L.types.text)
for _, f in ipairs(frames) do
    if f.entry and f:IsVisible() then assert(not f.entry.animation, "text filter") end
end
click(row("HUG"))
assert(not button(L.animate):IsVisible())
label(L.noAnimation)
click(L.types.all)
click(L.voice)
for _, token in ipairs({"INCOMING", "OOM", "FOLLOW"}) do checkResult(token) end
click(L.all)
local list, original = first.parent, first.entry
local pages = 1
while button(">"):IsVisible() do
    click(">")
    pages = pages + 1
    assert(first.entry ~= original and pages <= #addon.entries, "page navigation")
end
assert(pages > 1, "expected multiple pages")
for i = 2, pages do click("<") end
assert(list.wheel and first.entry == original)
list:fire("OnMouseWheel", -1)
assert(first.entry ~= original)
list:fire("OnMouseWheel", 1)
assert(first.entry == original and not button("<"):IsVisible(), "first page")

for _, query in ipairs({EMOTE1_CMD1, "  /TeStAliAs  ", "WAVE"}) do
    search:SetText(query)
    assert(first == checkResult("WAVE") and not button(">"):IsVisible(), query)
end
for _, key in ipairs({"OnEscapePressed", "OnEnterPressed"}) do
    search:SetFocus()
    search:fire(key)
    assert(not search.focus, "search focus")
end
search:SetText("%[")
label(L.noResults)
search:SetText("/salute")
local salute = checkResult("SALUTE")
click(salute)
click(L.favorite)
click(EmoterMinimapButton, "RightButton")
assert(EmoterDB.showHotbar and journal.scale * journal.height <= UIParent.height - 100)
local quick, bar = {}, {}
for _, f in ipairs(frames) do
    if f.clickTypes and f ~= EmoterMinimapButton then
        local slots = f.parent.parent == UIParent and bar or quick
        assert(tContains(f.clickTypes, "RightButtonUp") and f:IsVisible())
        slots[#slots+1] = f
    end
end
assert(#quick == 8 and #bar == 8, "eight slots on both surfaces")
quick[1]:fire("OnEnter")
assert(GameTooltip.value:find("F1", 1, true), "keybind in slot tooltip")
quick[1]:fire("OnLeave")
click(quick[2], "RightButton")
assert(EmoterDB.slots[2] == "SALUTE" and bar[2].icon.texture == salute.entry.icon)
expectSend("SALUTE", click, quick[2])

local function drag(destination, overlap)
    assert(tContains(salute.dragTypes, "LeftButton"))
    salute:fire("OnDragStart")
    local cursor = find("Frame", function(f) return f.scripts.OnUpdate end)
    assert(cursor:IsVisible())
    cursor:fire("OnUpdate")
    hovered, coveredBy = destination, overlap
    salute:fire("OnDragStop")
    hovered, coveredBy = nil, nil
    assert(not cursor:IsShown() and not cursor.scripts.OnUpdate, "release cursor")
end
drag(bar[1], journal)
assert(EmoterDB.slots[1] == "WAVE", "ignore a hotbar slot covered by the journal")
drag(bar[1], quick[6])
assert(EmoterDB.slots[1] == "WAVE" and EmoterDB.slots[6] == "SALUTE", "journal slots take precedence")
drag(quick[7])
drag(bar[8])
assert(EmoterDB.slots[7] == "SALUTE" and quick[8].text.value == salute.entry.command)
expectSend("SALUTE", click, bar[8])
shift = true
click(bar[8], "RightButton")
click(quick[2], "RightButton")
shift = false
assert(quick[8].text.value == L.empty and not bar[2].icon.texture)
local n = #sent
bindings.EMOTER_SLOT2()
assert(#sent == n, "empty keybind")
local handle, hotbar = button("="), bar[1].parent
handle:fire("OnDragStart")
assert(hotbar.moving)
hotbar.x, hotbar.y = 710, 280
handle:fire("OnDragStop")
assert(not hotbar.moving and EmoterDB.hotbarX == 70 and EmoterDB.hotbarY == -80)
click(EmoterMinimapButton, "RightButton")
assert(not EmoterDB.showHotbar and not bar[1]:IsVisible())
drag(bar[1])
assert(EmoterDB.slots[1] == "WAVE", "ignore hidden drop target")
SlashCmdList.EMOTER(" bar ")
assert(EmoterDB.showHotbar and bar[1]:IsVisible())

salute:fire("OnDragStart")
bindings.EMOTER_JOURNAL()
assert(not journal:IsVisible() and not model.unit and not journal.events.PLAYER_TARGET_CHANGED)
hovered = bar[1]
salute:fire("OnDragStop")
assert(EmoterDB.slots[1] == "WAVE", "closing the journal cancels a drag")
hovered = nil
blocked = true
expectSend("WAVE", bindings.EMOTER_SLOT1)
assert(#messages == 1 and messages[1]:find(L.blocked, 1, true), "restriction feedback")
blocked = false
addon:Load()
assert(EmoterDB.slots[2] == false and EmoterDB.slots[7] == "SALUTE" and EmoterDB.favorites.SALUTE,
    "preserve saved data and cleared defaults")
for i = 1, 8 do
    local name, token = "EMOTER_SLOT"..i, addon.entries[i].token
    assert(_G["BINDING_NAME_"..name] == L.slot:format(i))
    EmoterDB.slots[i] = token
    expectSend(token, bindings[name])
end
SlashCmdList.EMOTER("")
assert(journal:IsVisible() and model.unit == "player", "reopen by slash command")
click("×")
assert(not journal:IsVisible() and not journal.events.UI_SCALE_CHANGED and not journal.events.DISPLAY_SIZE_CHANGED,
    "close button unregisters resize handlers")
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", nargs="?", type=Path, default=SOURCE)
    path = parser.parse_args().path
    if (path / "TavernSigns").is_dir():
        path = path / "TavernSigns"
    interfaces, _ = manifest(path)
    if path.resolve() == SOURCE and {i >= 100000 for i in interfaces} != {False, True}:
        raise ValueError("The source manifest must include both editions")
    for interface in interfaces:
        edition = "Retail" if interface >= 100000 else "Forever"
        for locale in ("deDE", "enUS", "enGB"):
            print(f"{edition} {interface} {locale} (mock)", end=" ... ", flush=True)
            lua = load_addon(path, locale, interface)
            lua.execute(TEST, name="smoke")
            for f in lua.globals().frames.values():
                check_asset(path, f.texture)
                if f.font:
                    check_asset(path, f.font[1])
            print("OK")


if __name__ == "__main__":
    main()
