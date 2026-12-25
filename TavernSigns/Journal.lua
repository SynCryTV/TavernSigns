local addonName, addon = ...
local L = addon.L
local frame, search, targetText, previewText, previewTitle, model, animationButton, animationNote, favoriteButton, playButton
local pageText, previous, nextPage, emptyText
local categories, buttons, slots = {}, {}, {}
local typeTabs, barSlots = {}, {}
local hotbar, dragIcon, draggedEntry
local kind = "all"
local group, page, selected = "suggested", 1, nil
local results = {}
local PAGE_SIZE = 11
local JOURNAL_WIDTH, JOURNAL_HEIGHT = 764, 686
local BODY_HEIGHT = 486
local DEFAULT_CAMERA_DISTANCE = 1.30
local gold = {0.91, 0.76, 0.51}
local ivory = {0.91, 0.88, 0.83}
local muted = {0.74, 0.70, 0.65}
local art = "Interface\\AddOns\\TavernSigns\\Art\\"
local solid = "Interface\\Buttons\\WHITE8X8"
local backdrop = {
    bgFile = solid, edgeFile = solid, edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
local locale = GetLocale()
local useFonts = not ({koKR=true, zhCN=true, zhTW=true, ruRU=true})[locale]
local icons = {}
for _, category in ipairs(addon.groups) do
    icons[category.id] = "Interface\\Icons\\" .. category.icon
end

local function bookFont(region, size, serif)
    if useFonts then
        region:SetFont(art .. (serif and "AlegreyaSC-Bold.ttf" or "Lato-Bold.ttf"), size, "")
    end
    region:SetShadowColor(.018, .013, .02, .75)
    region:SetShadowOffset(1, -1)
end

local function label(parent, font, value, color, size, serif)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    bookFont(text, size or (font:find("Small") and 12 or 13), serif)
    text:SetTextColor(unpack(color or ivory))
    text:SetText(value)
    return text
end

local function gradient(parent, layer, left, right, direction, depth)
    local texture = parent:CreateTexture(nil, layer, nil, depth or 0)
    texture:SetAllPoints()
    texture:SetTexture(solid)
    texture:SetGradient(direction or "HORIZONTAL", CreateColor(unpack(left)), CreateColor(unpack(right)))
    return texture
end

-- Keep the bindings and the corner engraving at their original proportions.
local function bind(frame)
    local cut = {0, .215, .785, 1}
    local x = {0, 54, JOURNAL_WIDTH-54, JOURNAL_WIDTH}
    local y = {0, 54, JOURNAL_HEIGHT-54, JOURNAL_HEIGHT}
    for i = 1, 3 do
        for j = 1, 3 do
            local piece = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
            piece:SetPoint("TOPLEFT", x[i], -y[j])
            piece:SetSize(x[i+1]-x[i], y[j+1]-y[j])
            piece:SetTexture(art .. "Binding")
            piece:SetTexCoord(cut[i], cut[i+1], cut[j], cut[j+1])
            piece:SetVertexColor(.75, .70, .64)
        end
    end
    local jewel = frame:CreateTexture(nil, "BORDER")
    jewel:SetPoint("BOTTOM", 0, 1)
    jewel:SetSize(14, 14)
    jewel:SetTexture(art .. "Binding")
    jewel:SetTexCoord(.006, .079, .006, .079)
    jewel:SetVertexColor(.82, .76, .68)
end

local function panel(parent, width, height, x, y, border)
    local container = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    container:SetSize(width, height)
    container:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    container:SetBackdrop(backdrop)
    container:SetBackdropColor(.084, .062, .069, .99)
    container:SetBackdropBorderColor(unpack(border or {.51, .38, .23, .62}))
    return container
end

local function line(parent, x, y, width)
    local rule = parent:CreateTexture(nil, "ARTWORK")
    rule:SetSize(width, 1)
    rule:SetPoint("TOPLEFT", x, y)
    rule:SetColorTexture(0.74, 0.53, 0.24, 0.44)
end

local function control(parent, width, height, x, y, value, handler, leftAligned, accented)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    button:SetPoint("TOPLEFT", x, y)

    local base = accented and {.38,.20,.083,1} or {.15,.107,.099,1}
    local fill = accented and {.24,.115,.052,1} or {.108,.079,.082,1}
    button.background = gradient(button, "BACKGROUND", fill, base, "VERTICAL")
    button.active = gradient(button, "ARTWORK", {.35,.211,.106,1}, {.19,.111,.089,1})
    button.active:Hide()
    local tick = button:CreateTexture(nil, "ARTWORK", nil, 1)
    tick:SetPoint("TOPLEFT", 0, 0)
    tick:SetSize(2, height)
    tick:SetColorTexture(unpack(gold))
    tick:Hide()
    function button:SetSelected(on)
        self.active:SetShown(on)
        tick:SetShown(on)
        self.text:SetTextColor(unpack(on and gold or ivory))
    end
    if accented then
        line(button, 0, 0, width)
        line(button, 0, 1-height, width)
    end
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, .77, .44, .09)
    button.text = label(button, "GameFontNormal", value, accented and gold or ivory,
        accented and 16 or 13, accented)
    if leftAligned then
        button.text:SetPoint("LEFT", 31, 0)
        button.text:SetPoint("RIGHT", -16, 0)
        button.text:SetJustifyH("LEFT")
    else
        button.text:SetPoint("CENTER")
    end
    button.text:SetWordWrap(false)
    button:SetScript("OnClick", handler)
    return button
end

local function icon(button, size, texture, x)
    local image = button:CreateTexture(nil, "OVERLAY")
    image:SetSize(size, size)
    image:SetPoint("LEFT", x or 7, 0)
    image:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    image:SetTexture(texture)
    return image
end

local function tooltip(button, getContent)
    button:SetScript("OnEnter", function(self)
        local title, description = getContent(self)
        if not title then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(title, unpack(gold))
        if description then GameTooltip:AddLine(description, unpack(ivory)) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
end

local function refreshPreview()
    local target = addon:GetTarget()
    targetText:SetText(target and L.target:format(target) or L.noTarget)
    targetText:SetTextColor(unpack(target and gold or muted))
    previewTitle:SetText(selected and selected.command or L.noSelection)
    previewText:SetText(selected and addon:Preview(selected, target) or "")
    animationButton:SetShown(selected ~= nil and selected.animation ~= nil)
    animationNote:SetShown(selected ~= nil and selected.animation == nil)
    favoriteButton:SetShown(selected ~= nil)
    playButton:SetShown(selected ~= nil)
    favoriteButton.text:SetText(selected and addon.db.favorites[selected.token] and L.unfavorite or L.favorite)
end

local function resetModel()
    if model.ready then model:SetAnimation(0) end
end

local function updateSlots()
    for index, slot in ipairs(slots) do
        local entry = addon.byToken[addon.db.slots[index]]
        slot.icon:SetTexture(entry and entry.icon or icons.other)
        slot.icon:SetDesaturated(not entry)
        slot.text:SetText(entry and entry.command or L.empty)
        slot.text:SetTextColor(unpack(entry and ivory or muted))
    end
    for index, slot in ipairs(barSlots) do
        local entry = addon.byToken[addon.db.slots[index]]
        slot.icon:SetTexture(entry and entry.icon or nil)
    end
end

local function assignSlot(index, token)
    addon.db.slots[index] = token
    updateSlots()
end

local function followCursor(self)
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale + 14, y / scale - 14)
end

local function startEmoteDrag(self)
    if not self.entry then return end
    draggedEntry = self.entry
    if not dragIcon then
        dragIcon = CreateFrame("Frame", nil, UIParent)
        dragIcon:SetSize(24, 24)
        dragIcon:SetFrameStrata("TOOLTIP")
        dragIcon.texture = dragIcon:CreateTexture(nil, "ARTWORK")
        dragIcon.texture:SetAllPoints()
    end
    GameTooltip:Hide()
    dragIcon.texture:SetTexture(draggedEntry.icon)
    dragIcon:SetScript("OnUpdate", followCursor)
    followCursor(dragIcon)
    dragIcon:Show()
end

local function stopEmoteDrag(drop)
    local entry = draggedEntry
    if not entry then return end
    draggedEntry = nil
    dragIcon:SetScript("OnUpdate", nil)
    dragIcon:Hide()
    if not drop then return end

    for _, targets in ipairs({slots, barSlots}) do
        -- The journal sits above the floating bar. A covered slot is not a drop target.
        if targets == barSlots and frame:IsShown() and frame:IsMouseOver() then return end
        for index, slot in ipairs(targets) do
            if slot:IsVisible() and slot:IsMouseOver() then
                assignSlot(index, entry.token)
                return
            end
        end
    end
end

local function updatePage()
    local count = #results
    local pageCount = math.max(1, math.ceil(count / PAGE_SIZE))
    page = math.min(page, pageCount)
    local offset = (page - 1) * PAGE_SIZE
    for index, button in ipairs(buttons) do
        local entry = results[offset + index]
        button.entry = entry
        button:SetShown(entry ~= nil)
        if entry then
            button.icon:SetTexture(entry.icon)
            button.text:SetText(entry.command)
            button.star:SetShown(addon.db.favorites[entry.token] == true)
            button:SetSelected(entry == selected)
        end
    end
    pageText:SetText(count > 0 and L.result:format(page, pageCount) or "")
    previous:SetShown(page > 1)
    nextPage:SetShown(page < pageCount)
    emptyText:SetShown(count == 0)
    for id, button in pairs(categories) do button:SetSelected(id == group) end
    for id, button in pairs(typeTabs) do button:SetSelected(id == kind) end
end

local function refreshList()
    results = addon:List(group, search:GetText(), kind)
    if not selected or not tContains(results, selected) then
        selected = results[1]
        resetModel()
    end
    updatePage()
    refreshPreview()
end

local function makeHeader()
    local header = panel(frame, JOURNAL_WIDTH - 22, 63, 11, -11, {0.65, 0.42, 0.21, 1})
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    local scene = header:CreateTexture(nil, "ARTWORK")
    scene:SetPoint("TOPLEFT", 1, -1)
    scene:SetPoint("BOTTOMRIGHT", -1, 1)
    scene:SetTexture(art .. "Tavern")
    scene:SetTexCoord(0, 1, .29, .414)
    scene:SetVertexColor(.73, .67, .70)
    gradient(header, "ARTWORK", {.045,.029,.045,.98}, {.05,.031,.044,.08}, nil, 1)
    local badge = header:CreateTexture(nil, "OVERLAY")
    badge:SetSize(48, 48)
    badge:SetPoint("LEFT", 11, 0)
    badge:SetTexture(art .. "Sign")
    local title = label(header, "GameFontNormalLarge", addon.title, gold, 27, true)
    title:SetPoint("LEFT", badge, "RIGHT", 12, 8)
    local subtitle = label(header, "GameFontHighlightSmall", L.journal, ivory, 12)
    subtitle:SetPoint("LEFT", badge, "RIGHT", 13, -13)

    search = CreateFrame("EditBox", nil, header, "BackdropTemplate")
    search:SetBackdrop(backdrop)
    search:SetBackdropColor(.045, .031, .039, .96)
    search:SetBackdropBorderColor(.61, .46, .26, .86)
    search:SetFontObject(GameFontHighlight)
    bookFont(search, 13)
    search:SetTextColor(unpack(ivory))
    search:SetTextInsets(10, 10, 0, 0)
    search:SetSize(222, 28)
    search:SetPoint("RIGHT", -52, 0)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    local placeholder = label(search, "GameFontHighlightSmall", L.search, muted)
    placeholder:SetPoint("LEFT", 10, 0)
    search:SetScript("OnTextChanged", function(self)
        placeholder:SetShown(self:GetText() == "")
        page = 1
        refreshList()
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    local close = control(header, 26, 26, header:GetWidth()-38, -18, "×", nil)
    bookFont(close.text, 20)
    close.text:SetTextColor(unpack(gold))
    close:SetHitRectInsets(-3, -3, -3, -3)
    close:SetScript("OnClick", function() frame:Hide() end)
end

local function makeCategories()
    local sidebar = panel(frame, 151, BODY_HEIGHT, 11, -83)
    for index, category in ipairs(addon.groups) do
        local id = category.id
        local y = -11 - (index - 1) * 40
        if index > 3 then y = y - 11 end
        local button = control(sidebar, 133, 35, 9, y, L[id], function()
            group, page, selected = id, 1, nil
            search:ClearFocus()
            search:SetText("")
            refreshList()
        end, true)
        button.text:SetPoint("RIGHT", -5, 0)
        bookFont(button.text, 12)
        icon(button, 18, icons[id])
        categories[id] = button
    end
    line(sidebar, 14, -135, 121)
end

local function makeList()
    local list = panel(frame, 231, BODY_HEIGHT, 171, -83)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        if delta > 0 then page = math.max(1, page - 1) else page = page + 1 end
        updatePage()
    end)
    local tabX, tabWidth = {10, 55, 139}, {43, 82, 82}
    for index, id in ipairs({"all", "animated", "text"}) do
        typeTabs[id] = control(list, tabWidth[index], 27, tabX[index], -10, L.types[id], function()
            kind, page = id, 1
            if group == "suggested" and id ~= "all" then group = "all" end
            search:ClearFocus()
            refreshList()
        end)
        typeTabs[id].text:SetFontObject(GameFontNormalSmall)
        bookFont(typeTabs[id].text, 12)
    end
    for index = 1, PAGE_SIZE do
        local button = control(list, 211, 32, 10, -44 - (index - 1) * 35, "", function(self)
            selected = self.entry
            search:ClearFocus()
            resetModel()
            updatePage()
            refreshPreview()
        end, true)
        button:RegisterForDrag("LeftButton")
        button:SetScript("OnDragStart", startEmoteDrag)
        button:SetScript("OnDragStop", function() stopEmoteDrag(true) end)
        tooltip(button, function(self)
            if self.entry and not draggedEntry then return self.entry.command, L.dragTip end
        end)
        button.icon = icon(button, 16)
        button.star = button:CreateTexture(nil, "OVERLAY")
        button.star:SetSize(10, 10)
        button.star:SetPoint("RIGHT", -8, 0)
        button.star:SetTexture("Interface\\COMMON\\ReputationStar")
        button.star:SetVertexColor(unpack(gold))
        buttons[index] = button
    end

    emptyText = label(list, "GameFontHighlight", L.noResults, muted)
    emptyText:SetPoint("CENTER")
    previous = control(list, 30, 25, 10, -451, "<", function()
        page = page - 1
        updatePage()
    end)
    nextPage = control(list, 30, 25, 191, -451, ">", function()
        page = page + 1
        updatePage()
    end)
    tooltip(previous, function() return L.previous end)
    tooltip(nextPage, function() return L.next end)
    pageText = label(list, "GameFontHighlightSmall", "", muted)
    pageText:SetPoint("BOTTOM", 0, 19)
end

local function makePreview()
    local pane = panel(frame, 342, BODY_HEIGHT, 411, -83, {0.65, 0.42, 0.21, 1})
    local heading = label(pane, "GameFontNormalSmall", L.preview, gold, 15, true)
    heading:SetPoint("TOPLEFT", 15, -14)
    previewTitle = label(pane, "GameFontNormalLarge", "", ivory, 19)
    previewTitle:SetPoint("TOPLEFT", 15, -34)
    previewTitle:SetPoint("RIGHT", -15, 0)
    previewTitle:SetJustifyH("LEFT")
    previewTitle:SetWordWrap(false)

    local stage = panel(pane, 314, 255, 14, -62)
    local light = stage:CreateTexture(nil, "ARTWORK")
    light:SetPoint("TOPLEFT", 1, -1)
    light:SetPoint("BOTTOMRIGHT", -1, 1)
    light:SetTexture(art .. "Tavern")
    light:SetTexCoord(.09, .91, 0, 1)
    light:SetVertexColor(.49, .43, .49)

    model = CreateFrame("PlayerModel", nil, stage)
    model:SetPoint("TOPLEFT", 5, -5)
    model:SetPoint("BOTTOMRIGHT", -5, 7)
    model:SetScript("OnModelLoaded", function(self)
        self.ready = true
        self:SetPortraitZoom(0)
        self.cameraDistance = DEFAULT_CAMERA_DISTANCE
        self:SetCamDistanceScale(self.cameraDistance)
        self:SetRotation(0.17)
        self:SetAnimation(0)
    end)
    model:EnableMouseWheel(true)
    model:SetScript("OnMouseWheel", function(self, delta)
        if not self.ready then return end
        self.cameraDistance = math.max(0.85, math.min(2.10, self.cameraDistance - delta * 0.10))
        self:SetCamDistanceScale(self.cameraDistance)
    end)
    local zoomHint = label(pane, "GameFontHighlightSmall", L.zoom, muted)
    zoomHint:SetPoint("TOPLEFT", 15, -329)

    animationButton = control(pane, 144, 23, 184, -322, L.animate, function()
        if model.ready and selected and selected.animation then
            model:SetAnimation(selected.animation)
        end
    end)
    animationButton:SetFrameLevel(model:GetFrameLevel() + 1)
    local caption = CreateFrame("Frame", nil, pane)
    caption:SetFrameLevel(animationButton:GetFrameLevel())
    caption:SetSize(144, 23)
    caption:SetPoint("TOPRIGHT", -14, -322)
    animationNote = label(caption, "GameFontHighlightSmall", L.noAnimation, muted)
    animationNote:SetPoint("RIGHT", -5, 0)

    targetText = label(pane, "GameFontNormalSmall", "", gold)
    targetText:SetPoint("TOPLEFT", 15, -353)
    targetText:SetPoint("RIGHT", -15, 0)
    targetText:SetJustifyH("LEFT")
    targetText:SetWordWrap(false)
    previewText = label(pane, "GameFontHighlight", "", ivory)
    previewText:SetPoint("TOPLEFT", 15, -373)
    previewText:SetWidth(312)
    previewText:SetJustifyH("LEFT")
    previewText:SetSpacing(3)
    previewText:SetMaxLines(2)

    favoriteButton = control(pane, 312, 24, 15, -417, L.favorite, function()
        if not selected then return end
        local token = selected.token
        addon.db.favorites[token] = not addon.db.favorites[token] or nil
        refreshList()
    end)
    playButton = control(pane, 312, 28, 15, -447, L.play, function()
        addon:Perform(selected)
    end, false, true)
end

local function makeSlots()
    local strip = panel(frame, JOURNAL_WIDTH - 22, 97, 11, -578, {0.56, 0.36, 0.18, 1})
    local title = label(strip, "GameFontNormal", L.quick, gold, 16, true)
    title:SetPoint("LEFT", 13, 0)
    local columns = 4
    for index = 1, addon.QUICK_SLOT_COUNT do
        local column = (index - 1) % columns
        local row = math.floor((index - 1) / columns)
        local slot = control(strip, 143, 32, 143 + column * 147, -15 - row * 36, "", function(_, mouseButton)
            if mouseButton == "LeftButton" then
                Emoter_PlaySlot(index)
            elseif IsShiftKeyDown() then
                assignSlot(index, false)
            elseif selected then
                assignSlot(index, selected.token)
            end
            if GameTooltip:IsOwned(slots[index]) then
                slots[index]:GetScript("OnEnter")(slots[index])
            end
        end, true)
        slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        slot.icon = icon(slot, 18)
        local digit = label(slot, "GameFontNormalSmall", tostring(index), muted)
        digit:SetPoint("RIGHT", -6, 0)
        slots[index] = slot
        tooltip(slot, function()
            local key = GetBindingKey("EMOTER_SLOT" .. index)
            local suffix = key and ("  [" .. GetBindingText(key, "KEY_") .. "]") or ""
            return L.slot:format(index) .. suffix, L.slotTip .. "\n" .. L.bindingTip
        end)
    end
end

local function fitJournal()
    if not frame then return end
    local margin = addon.db.showHotbar and 124 or 24
    frame:SetScale(math.min(1, (UIParent:GetHeight() - margin) / JOURNAL_HEIGHT,
        (UIParent:GetWidth() - 24) / JOURNAL_WIDTH))
end

local function makeHotbar()
    hotbar = panel(UIParent, 384, 50, 0, 0, {0.72, 0.50, 0.26, 1})
    hotbar:ClearAllPoints()
    local x, y = addon.db.hotbarX, addon.db.hotbarY
    if type(x) == "number" and type(y) == "number" then
        hotbar:SetPoint("CENTER", UIParent, "CENTER", x, y)
    else
        hotbar:SetPoint("TOP", UIParent, "TOP", 0, -10)
    end
    hotbar:SetFrameStrata("HIGH")
    hotbar:SetMovable(true)
    hotbar:SetClampedToScreen(true)
    hotbar:EnableMouse(true)

    local handle = control(hotbar, 22, 34, 6, -8, "=", nil)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function() hotbar:StartMoving() end)
    handle:SetScript("OnDragStop", function()
        hotbar:StopMovingOrSizing()
        local barX, barY = hotbar:GetCenter()
        local screenX, screenY = UIParent:GetCenter()
        addon.db.hotbarX, addon.db.hotbarY = barX - screenX, barY - screenY
    end)
    tooltip(handle, function() return L.quick, L.barTip end)

    for index = 1, addon.QUICK_SLOT_COUNT do
        local slot = control(hotbar, 38, 38, 34 + (index - 1) * 43, -6, "", function(_, mouseButton)
            if mouseButton == "LeftButton" then
                Emoter_PlaySlot(index)
            elseif IsShiftKeyDown() then
                assignSlot(index, false)
            end
        end)
        slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        slot.icon = icon(slot, 34, nil, 2)
        slot.icon:SetDrawLayer("ARTWORK", 2)
        local counter = slot:CreateTexture(nil, "ARTWORK", nil, 3)
        counter:SetSize(14, 15)
        counter:SetPoint("BOTTOMRIGHT", -1, 1)
        counter:SetColorTexture(.045, .032, .043, .91)
        local digit = label(slot, "GameFontNormalSmall", tostring(index), ivory)
        digit:SetPoint("CENTER", counter, "CENTER", 0, 0)
        barSlots[index] = slot
        tooltip(slot, function()
            local entry = addon.byToken[addon.db.slots[index]]
            return entry and entry.command or L.slot:format(index), L.barSlotTip
        end)
    end
    updateSlots()
end

local function toggleHotbar()
    addon.db.showHotbar = not addon.db.showHotbar
    if not hotbar then makeHotbar() end
    hotbar:SetShown(addon.db.showHotbar)
    if frame and frame:IsShown() then fitJournal() end
end

local function makeMinimapButton()
    local button = CreateFrame("Button", "EmoterMinimapButton", Minimap)
    button:SetSize(30, 30)
    button:SetPoint("CENTER", Minimap, "LEFT", 0, -18)
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    local badge = icon(button, 22, art .. "Sign", 4)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetPoint("CENTER", badge)
    border:SetSize(36, 36)
    border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    border:SetVertexColor(unpack(gold))
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 0.76, 0.42, 0.12)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "RightButton" then toggleHotbar() else Emoter_Toggle() end
    end)
    tooltip(button, function() return addon.title, L.minimapTip end)
end

local function build()
    frame = CreateFrame("Frame", "EmoterJournal", UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetSize(JOURNAL_WIDTH, JOURNAL_HEIGHT)
    frame:SetPoint("CENTER")
    fitJournal()
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetFrameStrata("DIALOG")
    bind(frame)
    UISpecialFrames[#UISpecialFrames + 1] = "EmoterJournal"

    makeHeader()
    makeCategories()
    makeList()
    makePreview()
    makeSlots()

    frame:SetScript("OnShow", function(self)
        fitJournal()
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        self:RegisterEvent("UI_SCALE_CHANGED")
        self:RegisterEvent("DISPLAY_SIZE_CHANGED")
        model.ready = false
        model:SetUnit("player")
        updateSlots()
        refreshList()
    end)
    frame:SetScript("OnHide", function(self)
        stopEmoteDrag(false)
        self:UnregisterEvent("PLAYER_TARGET_CHANGED")
        self:UnregisterEvent("UI_SCALE_CHANGED")
        self:UnregisterEvent("DISPLAY_SIZE_CHANGED")
        search:ClearFocus()
        model:ClearModel()
        model.ready = false
    end)
    frame:SetScript("OnEvent", function(_, event)
        if event ~= "PLAYER_TARGET_CHANGED" then
            fitJournal()
            return
        end
        if group == "suggested" and addon:SearchTerm(search:GetText()) == "" then
            page = 1
            refreshList()
        else
            refreshPreview()
        end
    end)
end

function Emoter_Toggle()
    if not addon.db then return end
    if not frame then build() end
    frame:SetShown(not frame:IsShown())
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, loadedName)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        makeMinimapButton()
        if addon.db.showHotbar and not hotbar then makeHotbar() end
    elseif loadedName == addonName then
        self:UnregisterEvent(event)
        addon:Load()
        SLASH_EMOTER1 = "/tavernsigns"
        SLASH_EMOTER2 = "/emoter"
        SlashCmdList.EMOTER = function(message)
            if (message or ""):match("^%s*bar%s*$") then toggleHotbar() else Emoter_Toggle() end
        end
    end
end)
