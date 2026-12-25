local _, addon = ...
local german = GetLocale() == "deDE"

addon.title = "Tavern Signs"

addon.L = german and {
    journal = "Gestenbuch", search = "Emote suchen...", suggested = "Für den Moment",
    favorites = "Favoriten", all = "Alle Emotes", social = "Begegnung",
    feeling = "Gefühle", action = "Bewegung", voice = "Rufe", other = "Sonstige",
    preview = "Vorschau", play = "Emote ausführen", animate = "Animation abspielen",
    noAnimation = "Textvorschau", zoom = "Mausrad: Zoom", noSelection = "Kein Emote ausgewählt",
    noResults = "Keine passenden Emotes.", target = "Ziel: %s",
    hiddenTarget = "Aktuelles Ziel", noTarget = "Kein Ziel", player = "Dein Charakter",
    favorite = "Favorit hinzufügen", unfavorite = "Favorit entfernen",
    types = { all = "Alle", animated = "Animationen", text = "Textemotes" },
    dragTip = "Auf einen Schnellplatz oder die Hotbar ziehen.",
    minimapTip = "Linksklick: Gestenbuch öffnen\nRechtsklick: Hotbar ein-/ausblenden",
    barTip = "Griff ziehen: Hotbar verschieben",
    barSlotTip = "Linksklick: ausführen\nEmote hier ablegen\nUmschalt + Rechtsklick: leeren",
    quick = "Schnellplätze", slot = "Schnellplatz %d", empty = "Leer",
    slotTip = "Linksklick: ausführen\nRechtsklick: Auswahl zuweisen\nUmschalt + Rechtsklick: leeren",
    bindingTip = "Tastenbelegung > AddOns > " .. addon.title, blocked = "Dieses Emote ist gerade nicht verfügbar.",
    generic = "%s führt %s aus.", genericTarget = "%s führt %s mit %s im Ziel aus.",
    result = "%d von %d", previous = "Vorherige Seite", next = "Nächste Seite",
} or {
    journal = "Gesture Journal", search = "Search emotes...", suggested = "For the moment",
    favorites = "Favorites", all = "All emotes", social = "Greetings",
    feeling = "Feelings", action = "Actions", voice = "Calls", other = "Other",
    preview = "Preview", play = "Perform emote", animate = "Play animation",
    noAnimation = "Text preview", zoom = "Mouse wheel: zoom", noSelection = "No emote selected",
    noResults = "No matching emotes.", target = "Target: %s",
    hiddenTarget = "Current target", noTarget = "No target", player = "Your character",
    favorite = "Add to favorites", unfavorite = "Remove from favorites",
    types = { all = "All", animated = "Animations", text = "Text emotes" },
    dragTip = "Drag onto a quick slot or the hotbar.",
    minimapTip = "Left-click: open journal\nRight-click: toggle hotbar",
    barTip = "Drag the handle to move the hotbar",
    barSlotTip = "Left-click: perform\nDrop an emote here\nShift-right-click: clear",
    quick = "Quick slots", slot = "Quick slot %d", empty = "Empty",
    slotTip = "Left-click: perform\nRight-click: assign selection\nShift-right-click: clear",
    bindingTip = "Keybindings > AddOns > " .. addon.title, blocked = "This emote is unavailable right now.",
    generic = "%s performs %s.", genericTarget = "%s performs %s with %s targeted.",
    result = "%d of %d", previous = "Previous page", next = "Next page",
}
local L = addon.L

addon.QUICK_SLOT_COUNT = 8

BINDING_HEADER_EMOTER = addon.title
BINDING_NAME_EMOTER_JOURNAL = L.journal
for slot = 1, addon.QUICK_SLOT_COUNT do
    _G["BINDING_NAME_EMOTER_SLOT" .. slot] = L.slot:format(slot)
end

addon.groups = {
    { id = "suggested", icon = "inv_misc_spyglass_03" },
    { id = "favorites", icon = "INV_Misc_Gem_Pearl_05" },
    { id = "all", icon = "INV_Misc_Book_09" },
    { id = "social", icon = "inv_misc_flower_02" },
    { id = "feeling", icon = "INV_ValentinesChocolate01" },
    { id = "action", icon = "Ability_Rogue_Sprint" },
    { id = "voice", icon = "Ability_Warrior_BattleShout" },
    { id = "other", icon = "inv_misc_note_01" },
}

local categories = {
    social = "APOLOGIZE BECKON BOW BYE CURTSEY FAREWELL FLIRT GREET HAIL HELLO HI HIGHFIVE HUG INTRODUCE KISS LOVE NOD PAT SALUTE SHAKE_HAND SMILE SORRY THANK THANKS WAVE WELCOME",
    feeling = "AGREE AMAZE ANGRY APPLAUD BARK BASHFUL BEG BLUSH BORED BRAVO CACKLE CHEER CHUCKLE CLAP COMFORT CONGRATULATE CRY CUDDLE CURIOUS DOUBT EYE FROWN GASP GIGGLE GLARE GLOAT GRIN GROAN GUFFAW HAPPY LAUGH LICK MOAN MOURN NO PANIC PITY PLEAD PONDER POUT PUZZLE REGRET ROFL SAD SCARED SCOFF SCOLD SIGH SNARL SOB SULK SURPRISED TAUNT TEASE THANKFUL THINK THREATEN TICKLE TIRED WEEP WINK WONDER",
    action = "BITE BOGGLE BONK BROOD BURP CHICKEN COLD COUGH COWER CROSSARMS CRINGE DANCE DRINK DROOL DUCK EAT FACEPALM FLEX FLOP FLY FORTHEALLIANCE FORTHEHORDE FROLIC FUMBLE GOLFCLAP HANDSTAND HUNGRY JOKE KNEEL LAYDOWN LEAN LIE LIE_DOWN LISTEN MOCK PICK POINT POKE PRAY READ READY ROAR RUFFLE SCRATCH SHAKE SHIMMY SHIVER SHRUG SHUDDER SIT SLAP SLEEP SMELL SNEEZE SNICKER SNIFF SNORE SPIT STAND STARE STINK STRETCH STRUT TAP THIRSTY TRAIN TWIDDLE VICTORY VOLUNTEER WHISTLE WORK YAWN",
    voice = "ATTACKMYTARGET CHARGE CONGRATS FLEE FOLLOW FOLLOWME GOODBYE HEALME HELP HELPME INCOMING OPENFIRE OOM OUTOFMANA RASP WAIT YES",
}
local categoryByToken = {}
for group, tokens in pairs(categories) do
    for token in tokens:gmatch("%S+") do
        categoryByToken[token] = group
    end
end

local germanPreview = {
    WAVE = {"winkt.", "winkt %s zu."},
    HELLO = {"grüßt in die Runde.", "begrüßt %s."},
    BYE = {"winkt zum Abschied.", "verabschiedet sich von %s."},
    BOW = {"verbeugt sich.", "verbeugt sich vor %s."},
    SALUTE = {"salutiert.", "salutiert vor %s."},
    THANK = {"bedankt sich.", "bedankt sich bei %s."},
    SMILE = {"lächelt.", "lächelt %s an."},
    NOD = {"nickt.", "nickt %s zu."},
    CHEER = {"jubelt.", "jubelt %s zu."},
    LAUGH = {"lacht.", "lacht über %s."},
    HUG = {"braucht eine Umarmung.", "umarmt %s."},
    POINT = {"zeigt in die Ferne.", "zeigt auf %s."},
    DANCE = {"tanzt.", "tanzt mit %s."},
    SHRUG = {"zuckt mit den Schultern.", "zuckt vor %s mit den Schultern."},
    KNEEL = {"kniet nieder.", "kniet vor %s nieder."},
    READ = {"liest."},
    SLEEP = {"schläft ein."},
    SIT = {"setzt sich."},
    EAT = {"isst."},
    CRY = {"weint.", "weint an der Schulter von %s."},
    APPLAUD = {"applaudiert.", "applaudiert %s."},
}
local englishPreview = {
    WAVE = {"waves.", "waves at %s."},
    HELLO = {"greets everyone.", "greets %s."},
    BYE = {"waves goodbye.", "waves goodbye to %s."},
    BOW = {"bows.", "bows before %s."},
    SALUTE = {"salutes.", "salutes %s."},
    THANK = {"gives thanks.", "thanks %s."},
    SMILE = {"smiles.", "smiles at %s."},
    NOD = {"nods.", "nods at %s."},
    CHEER = {"cheers.", "cheers for %s."},
    LAUGH = {"laughs.", "laughs at %s."},
    HUG = {"needs a hug.", "hugs %s."},
    POINT = {"points into the distance.", "points at %s."},
    DANCE = {"dances.", "dances with %s."},
    SHRUG = {"shrugs.", "shrugs at %s."},
    KNEEL = {"kneels.", "kneels before %s."},
    READ = {"reads."},
    SLEEP = {"falls asleep."},
    SIT = {"sits down."},
    EAT = {"eats."},
    CRY = {"cries.", "cries on %s's shoulder."},
    APPLAUD = {"applauds.", "applauds %s."},
}
local preview = german and germanPreview or englishPreview

local function lowercase(value)
    return strlower(value)
end

local function memoryTable(value)
    return type(value) == "table" and value or {}
end

function addon:Load()
    EmoterDB = memoryTable(EmoterDB)
    EmoterDB.favorites = memoryTable(EmoterDB.favorites)
    EmoterDB.slots = memoryTable(EmoterDB.slots)
    self.db = EmoterDB
    self.entries = {}
    self.byToken = {}

    local animations, emoteIcons = self:LoadEmoteData()
    for index = 1, MAXEMOTEINDEX or 0 do
        local key = "EMOTE" .. index .. "_"
        local token = _G[key .. "TOKEN"]
        local command = _G[key .. "CMD1"]
        if token and command and not self.byToken[token] then
            local group = categoryByToken[token] or "other"
            local aliases = { lowercase(token) }
            local aliasIndex = 1
            while _G[key .. "CMD" .. aliasIndex] do
                aliases[#aliases + 1] = lowercase(_G[key .. "CMD" .. aliasIndex])
                aliasIndex = aliasIndex + 1
            end
            local animation = animations[token]
            local iconName = emoteIcons[token] or emoteIcons[group:upper()] or emoteIcons.OTHER
            local entry = {
                token = token, command = command, group = group,
                search = table.concat(aliases, " "), label = lowercase(command),
                animation = animation and animation >= 0 and animation or nil,
                icon = "Interface\\Icons\\" .. iconName,
            }
            self.entries[#self.entries + 1] = entry
            self.byToken[token] = entry
        end
    end
    table.sort(self.entries, function(a, b)
        if a.label == b.label then return a.token < b.token end
        return a.label < b.label
    end)

    local defaults = { "WAVE", "THANK", "BOW", "CHEER" }
    for slot, token in ipairs(defaults) do
        if self.db.slots[slot] == nil then
            self.db.slots[slot] = self.byToken[token] and token or false
        end
    end
end

local function public(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

function addon:GetTarget()
    if not public(UnitExists("target")) then return nil, false end
    if public(UnitIsUnit("player", "target")) then return nil, false end
    local name = public(UnitName("target"))
    return name or L.hiddenTarget, public(UnitIsPlayer("target")) == true
end

local suggestedForPlayer = { "WAVE", "HELLO", "BOW", "THANK", "SALUTE", "NOD", "SMILE", "CHEER" }
local suggestedForNPC = { "BOW", "SALUTE", "HELLO", "WAVE", "NOD", "POINT", "THANK" }
local suggestedSolo = { "CHEER", "DANCE", "READ", "SIT", "LAUGH", "STRETCH", "SHRUG", "YAWN" }

local function matchesType(entry, kind)
    if kind == "animated" then return entry.animation ~= nil end
    if kind == "text" then return entry.animation == nil end
    return true
end

function addon:SearchTerm(value)
    return lowercase(value):match("^%s*/?%s*(.-)%s*$")
end

function addon:List(group, query, kind)
    local results = {}
    query = self:SearchTerm(query)
    if group == "suggested" and query == "" then
        local name, isPlayer = self:GetTarget()
        local tokens = isPlayer and suggestedForPlayer or (name and suggestedForNPC or suggestedSolo)
        for _, token in ipairs(tokens) do
            local entry = self.byToken[token]
            if entry and matchesType(entry, kind) then results[#results + 1] = entry end
        end
        return results
    end
    for _, entry in ipairs(self.entries) do
        local isFavorite = self.db.favorites[entry.token]
        if (group == "all" or group == "suggested" or group == entry.group or (group == "favorites" and isFavorite))
            and matchesType(entry, kind) and entry.search:find(query, 1, true) then
            results[#results + 1] = entry
        end
    end
    return results
end

function addon:Preview(entry, target)
    local actor = public(UnitName("player")) or L.player
    local text = preview[entry.token]
    if text then
        local action = target and text[2] and text[2]:format(target) or text[1]
        return actor .. " " .. action
    end
    if target then return L.genericTarget:format(actor, entry.command, target) end
    return L.generic:format(actor, entry.command)
end

function addon:Perform(entry)
    if not entry then return end
    -- Omitting the explicit name uses the live target, just like Blizzard's emote menu.
    local restricted = C_ChatInfo.PerformEmote(entry.token)
    if restricted then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffbd65" .. addon.title .. "|r  " .. L.blocked)
    end
end

function Emoter_PlaySlot(slot)
    if addon.db then addon:Perform(addon.byToken[addon.db.slots[slot]]) end
end
