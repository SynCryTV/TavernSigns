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
local gold = {0.95, 0.76, 0.44}
local ivory = {0.96, 0.88, 0.74}
local muted = {0.68, 0.60, 0.51}
local icons = {}
for _, category in ipairs(addon.groups) do
    icons[category.id] = "Interface\\Icons\\" .. category.icon
end

local function label(parent, font, value, color)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetTextColor(unpack(color or ivory))
    text:SetText(value)
    return text
end

local function gradient(parent, layer, left, right)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetAllPoints()
    texture:SetColorTexture(1, 1, 1)
    texture:SetGradient("HORIZONTAL", CreateColor(unpack(left)), CreateColor(unpack(right)))
    return texture
end

local function panel(parent, width, height, x, y, border)
    local container = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    container:SetSize(width, height)
    container:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    container:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 11,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    container:SetBackdropColor(0.065, 0.040, 0.025, 0.96)
    container:SetBackdropBorderColor(unpack(border or {0.43, 0.29, 0.14, 0.88}))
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

    local base = accented and {0.36, 0.21, 0.08, 0.96} or {0.18, 0.103, 0.057, 0.88}
    button.background = gradient(button, "BACKGROUND", base, {0.14, 0.079, 0.04, 0.72})
    button.active = gradient(button, "ARTWORK", {0.50, 0.29, 0.105, 0.92}, {0.21, 0.12, 0.055, 0.75})
    button.active:Hide()

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 0.76, 0.42, 0.12)
    button.text = label(button, "GameFontNormal", value, accented and gold or ivory)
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

    for _, targets in ipairs({barSlots, slots}) do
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
            button.active:SetShown(entry == selected)
        end
    end
    pageText:SetText(count > 0 and L.result:format(page, pageCount) or "")
    previous:SetShown(page > 1)
    nextPage:SetShown(page < pageCount)
    emptyText:SetShown(count == 0)
    for id, button in pairs(categories) do button.active:SetShown(id == group) end
    for id, button in pairs(typeTabs) do button.active:SetShown(id == kind) end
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
    local badge = header:CreateTexture(nil, "ARTWORK")
    badge:SetSize(40, 40)
    badge:SetPoint("LEFT", 14, 0)
    badge:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    local ring = header:CreateTexture(nil, "OVERLAY")
    ring:SetPoint("CENTER", badge)
    ring:SetSize(54, 54)
    ring:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    ring:SetVertexColor(0.87, 0.64, 0.35)
    local title = label(header, "GameFontNormalLarge", addon.title, gold)
    title:SetPoint("LEFT", badge, "RIGHT", 13, 0)
    local face = title:GetFont()
    title:SetFont(face, 25, "OUTLINE")

    search = CreateFrame("EditBox", nil, header, "InputBoxTemplate")
    search:SetSize(222, 26)
    search:SetPoint("RIGHT", -54, 0)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    local placeholder = label(search, "GameFontHighlightSmall", L.search, muted)
    placeholder:SetPoint("LEFT", 5, 0)
    search:SetScript("OnTextChanged", function(self)
        placeholder:SetShown(self:GetText() == "")
        page = 1
        refreshList()
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    close:SetPoint("RIGHT", -7, 0)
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
    for index, id in ipairs({"all", "animated", "text"}) do
        typeTabs[id] = control(list, 69, 27, 10 + (index - 1) * 71, -10, L.types[id], function()
            kind, page = id, 1
            if group == "suggested" and id ~= "all" then group = "all" end
            search:ClearFocus()
            refreshList()
        end)
        typeTabs[id].text:SetFontObject(GameFontNormalSmall)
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
    local heading = label(pane, "GameFontNormalSmall", L.preview, gold)
    heading:SetPoint("TOPLEFT", 15, -14)
    previewTitle = label(pane, "GameFontNormalLarge", "", ivory)
    previewTitle:SetPoint("TOPLEFT", 15, -34)
    previewTitle:SetPoint("RIGHT", -15, 0)
    previewTitle:SetJustifyH("LEFT")
    previewTitle:SetWordWrap(false)

    local stage = panel(pane, 314, 255, 14, -62)
    local light = gradient(stage, "BACKGROUND", {0.08, 0.052, 0.032, 1}, {0.22, 0.125, 0.070, 1})
    light:ClearAllPoints()
    light:SetPoint("TOPLEFT", 3, -3)
    light:SetPoint("BOTTOMRIGHT", -3, 3)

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
    previewText:SetSpacing(4)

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
    local title = label(strip, "GameFontNormal", L.quick, gold)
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
        local digit = label(slot, "GameFontNormalSmall", tostring(index), ivory)
        digit:SetPoint("BOTTOMRIGHT", -3, 2)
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
    local badge = icon(button, 22, icons.all, 4)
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
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", edgeSize = 25,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    frame:SetBackdropColor(0.27, 0.18, 0.11, 1)
    frame:SetBackdropBorderColor(0.84, 0.65, 0.38, 1)
    UISpecialFrames[#UISpecialFrames + 1] = "EmoterJournal"

    makeHeader()
    makeCategories()
    makeList()
    makePreview()
    makeSlots()

    frame:SetScript("OnShow", function(self)
        fitJournal()
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        model.ready = false
        model:SetUnit("player")
        updateSlots()
        refreshList()
    end)
    frame:SetScript("OnHide", function(self)
        stopEmoteDrag(false)
        self:UnregisterEvent("PLAYER_TARGET_CHANGED")
        search:ClearFocus()
        model:ClearModel()
        model.ready = false
    end)
    frame:SetScript("OnEvent", function()
        if group == "suggested" and search:GetText() == "" then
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
