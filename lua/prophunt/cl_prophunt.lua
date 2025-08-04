-- Client-side Prop Hunt functionality
PropHunt = PropHunt or {}
PropHunt.Props = PropHunt.Props or {}
PropHunt.IsLocked = false
PropHunt.MenuOpen = false
PropHunt.MenuInstance = nil

PropHunt.CurrentPropModel = nil
PropHunt.CurrentPropRotation = 0
PropHunt.CooldownEndTime = 0 -- When the cooldown ends

-- Create custom fonts with Montserrat
surface.CreateFont("PropHunt_Title", {
    font = "Montserrat",
    size = 34,
    weight = 800,
    antialias = true,
    shadow = true
})

surface.CreateFont("PropHunt_Button", {
    font = "Montserrat",
    size = 18,
    weight = 600,
    antialias = true
})

surface.CreateFont("PropHunt_Text", {
    font = "Montserrat",
    size = 16,
    weight = 500,
    antialias = true
})

surface.CreateFont("PropHunt_PropName", {
    font = "Montserrat",
    size = 18,
    weight = 600,
    antialias = true
})

-- Clean, simple color scheme
local COLORS = {
    BACKGROUND = Color(10, 10, 15, 230),
    PANEL_BG = Color(20, 20, 25, 255),
    PANEL_HOVER = Color(30, 30, 40, 255),
    ACCENT = Color(0, 180, 240),
    ACCENT_LIGHT = Color(40, 200, 255),
    ACCENT_DARK = Color(0, 120, 180),
    TEXT = Color(240, 240, 255),
    TEXT_DARK = Color(180, 180, 200),
    BORDER = Color(40, 40, 60)
}

-- Circle drawing function
function draw.Circle(x, y, radius, segments, outline)
    local segments = segments or 30
    local points = {}
    
    for i = 0, segments do
        local angle = math.rad((i / segments) * 360)
        points[i+1] = {
            x = x + math.cos(angle) * radius,
            y = y + math.sin(angle) * radius
        }
    end
    
    if outline then
        for i = 1, #points - 1 do
            surface.DrawLine(points[i].x, points[i].y, points[i+1].x, points[i+1].y)
        end
        surface.DrawLine(points[#points].x, points[#points].y, points[1].x, points[1].y)
    else
        surface.DrawPoly(points)
    end
end

-- Main panel
local PANEL = {}

function PANEL:Init()
    -- Panel setup - full height left side of screen
    local panelWidth = 420
    local panelHeight = ScrH() -- Full screen height
    
    self:SetSize(panelWidth, panelHeight)
    self:SetPos(-panelWidth, 0) -- Start off-screen for animation
    self:SetTitle("")
    self:SetDraggable(false)
    self:ShowCloseButton(false)
    self:SetDeleteOnClose(false)
    
    -- Clean, simple background with subtle gradient
    self.Paint = function(_, w, h)
        -- Base background
        draw.RoundedBox(0, 0, 0, w, h, COLORS.BACKGROUND)
        
        -- Simple horizontal gradient
        for i = 0, w do
            local alpha = 200 * (1 - i/w)
            surface.SetDrawColor(0, 0, 0, alpha)
            surface.DrawLine(i, 0, i, h)
        end
        
        -- Simple accent at top and bottom
        surface.SetDrawColor(COLORS.ACCENT)
        surface.DrawRect(0, 0, w, 2) -- Top accent
        surface.DrawRect(0, h-2, w, 2) -- Bottom accent
        
        -- Left accent bar
        surface.SetDrawColor(COLORS.ACCENT)
        surface.DrawRect(0, 0, 3, h)
    end
    
    -- Clean header
    self.Header = vgui.Create("DPanel", self)
    self.Header:Dock(TOP)
    self.Header:SetHeight(70)
    self.Header.Paint = function(_, w, h)
        
        -- Title with subtle glow
        local time = CurTime()
        local glowIntensity = math.abs(math.sin(time * 0.7)) * 40
        
        draw.SimpleText("PROP DISGUISER", "PropHunt_Title", 20, h/2, Color(
            COLORS.ACCENT_LIGHT.r,
            COLORS.ACCENT_LIGHT.g,
            COLORS.ACCENT_LIGHT.b,
            255 + glowIntensity
        ), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    
    -- Simple close button
    self.CloseBtn = vgui.Create("DButton", self.Header)
    self.CloseBtn:SetSize(40, 40)
    self.CloseBtn:SetPos(self:GetWide() - 50, 15)
    self.CloseBtn:SetText("✕")
    self.CloseBtn:SetFont("PropHunt_Title")
    self.CloseBtn:SetTextColor(COLORS.TEXT)
    self.CloseBtn.Paint = function(btn, w, h)
        local btnColor = btn:IsHovered() and Color(200, 60, 60, 180) or Color(50, 50, 70, 100)
        draw.RoundedBox(4, 0, 0, w, h, btnColor)
        
        if btn:IsHovered() then
            surface.SetDrawColor(255, 100, 100, 100)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
        end
    end
    self.CloseBtn.DoClick = function()
        self:CloseMenu()
    end
    
    -- Clean scroll panel
    self.ScrollPanel = vgui.Create("DScrollPanel", self)
    self.ScrollPanel:Dock(FILL)
    self.ScrollPanel:DockMargin(10, 10, 10, 10)
    
    -- Simple scrollbar
    local scrollbar = self.ScrollPanel:GetVBar()
    scrollbar:SetWide(6)
    scrollbar:SetHideButtons(true)
    scrollbar.Paint = function() end
    scrollbar.btnGrip.Paint = function(_, w, h)
        draw.RoundedBox(3, 0, 0, w, h, COLORS.ACCENT)
    end
    
    -- Admin panel (if admin)
    if LocalPlayer():IsAdmin() then
        self.AdminPanel = vgui.Create("DPanel", self)
        self.AdminPanel:Dock(BOTTOM)
        self.AdminPanel:SetHeight(70)
        self.AdminPanel:DockMargin(10, 0, 10, 10)
        self.AdminPanel.Paint = function(_, w, h)
            -- Simple panel background
            draw.RoundedBox(6, 0, 0, w, h, COLORS.PANEL_BG)
            
            -- Border
            surface.SetDrawColor(COLORS.BORDER)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            
            -- Title
            draw.SimpleText("ADMIN: ADD PROP", "PropHunt_Button", 10, 10, COLORS.ACCENT)
        end
        
        -- Clean input field
        self.ModelInput = vgui.Create("DTextEntry", self.AdminPanel)
        self.ModelInput:SetPos(10, 35)
        self.ModelInput:SetSize(self:GetWide() - 110, 25)
        self.ModelInput:SetFont("PropHunt_Text")
        self.ModelInput:SetPlaceholderText("models/props/...")
        self.ModelInput.Paint = function(pnl, w, h)
            draw.RoundedBox(4, 0, 0, w, h, COLORS.PANEL_HOVER)
            
            -- Border with focus effect
            if pnl:HasFocus() then
                surface.SetDrawColor(COLORS.ACCENT)
            else
                surface.SetDrawColor(COLORS.BORDER)
            end
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            
            pnl:DrawTextEntryText(COLORS.TEXT, COLORS.ACCENT, COLORS.TEXT)
            
            if pnl:GetValue() == "" and not pnl:HasFocus() then
                draw.SimpleText(pnl:GetPlaceholderText(), pnl:GetFont(), 5, h/2, COLORS.TEXT_DARK, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end
        
        -- Clean add button
        self.AddBtn = vgui.Create("DButton", self.AdminPanel)
        self.AddBtn:SetPos(self:GetWide() - 90, 35)
        self.AddBtn:SetSize(70, 25)
        self.AddBtn:SetText("ADD")
        self.AddBtn:SetFont("PropHunt_Button")
        self.AddBtn:SetTextColor(COLORS.TEXT)
        self.AddBtn.Paint = function(btn, w, h)
            local btnColor = btn:IsHovered() and COLORS.ACCENT or COLORS.ACCENT_DARK
            draw.RoundedBox(4, 0, 0, w, h, btnColor)
            
            if btn:IsHovered() then
                surface.SetDrawColor(COLORS.TEXT)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
            end
        end
        self.AddBtn.DoClick = function()
            local model = self.ModelInput:GetValue()
            if model ~= "" then
                net.Start("PropHunt_AddProp")
                net.WriteString(model)
                net.SendToServer()
                self.ModelInput:SetValue("")
                
                timer.Simple(0.2, function()
                    if IsValid(self) then
                        self:RequestProps()
                    end
                end)
                
                surface.PlaySound("buttons/button14.wav")
            end
        end
    end
    
    -- Request props from server
    self:RequestProps()
    
    -- Register this as the active menu instance
    PropHunt.MenuInstance = self
end

function PANEL:RequestProps()
    net.Start("PropHunt_RequestProps")
    net.SendToServer()
end

function PANEL:PopulateProps()
    -- Clear existing items
    for k, v in pairs(self.ScrollPanel:GetChildren()) do
        if v.PropButton then
            v:Remove()
        end
    end
    
    -- Create clean, simple buttons for each prop
    local yPos = 0
    local buttonHeight = 80
    local buttonWidth = self:GetWide() - 40
    
    -- Check if on cooldown
    local onCooldown = CurTime() < (PropHunt.CooldownEndTime or 0)
    
    for i, propModel in ipairs(PropHunt.Props) do
        -- Get prop name
        local propName = string.GetFileFromFilename(propModel) or "Unknown"
        propName = string.gsub(propName, ".mdl", "")
        
        -- Create button panel
        local panel = vgui.Create("DPanel", self.ScrollPanel)
        panel.PropButton = true
        panel:SetPos(10, yPos)
        panel:SetSize(buttonWidth, buttonHeight)
        panel.Paint = function(self, w, h)
            local bgColor
            
            if onCooldown then
                -- Grayed out during cooldown
                bgColor = Color(40, 40, 50, 255)
            else
                bgColor = self:IsHovered() and COLORS.PANEL_HOVER or COLORS.PANEL_BG
            end
            
            draw.RoundedBox(6, 0, 0, w, h, bgColor)
            
            -- Draw prop name
            local textColor = onCooldown and Color(150, 150, 150) or COLORS.TEXT
            draw.SimpleText(propName, "PropHunt_PropName", 80, h/2, textColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            
            -- Simple border
            surface.SetDrawColor(COLORS.BORDER)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            
            -- Clean hover effect (only if not on cooldown)
            if self:IsHovered() and not onCooldown then
                surface.SetDrawColor(COLORS.ACCENT)
                surface.DrawOutlinedRect(0, 0, w, h, 2)
            end
            
            -- Cooldown indicator if needed
            if onCooldown then
                local remainingTime = math.ceil(PropHunt.CooldownEndTime - CurTime())
                draw.SimpleText("Cooldown: " .. remainingTime .. "s", "PropHunt_Text", 
                    w - 20, h/2, Color(255, 100, 100), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
        
        -- Clean model icon
        local iconSize = 60
        local icon = vgui.Create("SpawnIcon", panel)
        icon:SetPos(10, 10)
        icon:SetSize(iconSize, iconSize)
        icon:SetModel(propModel)
        icon:SetTooltip(false)
        
        -- Gray out icon during cooldown
        if onCooldown then
            icon:SetColor(Color(150, 150, 150, 255))
        end
        
        -- Disable default SpawnIcon behavior
        icon.DoClick = function() end
        icon.OpenMenu = function() end
        
        -- Make the whole panel clickable (only if not on cooldown)
        panel:SetMouseInputEnabled(true)
        panel.OnMousePressed = function()
            if onCooldown then
                -- Play error sound and show message
                surface.PlaySound("buttons/button10.wav")
                local remainingTime = math.ceil(PropHunt.CooldownEndTime - CurTime())
                chat.AddText(Color(255, 100, 100), "You must wait " .. remainingTime .. " seconds before transforming again.")
            else
                net.Start("PropHunt_TransformPlayer")
                net.WriteInt(i, 16)
                net.SendToServer()
                self:CloseMenu()
                surface.PlaySound("ui/buttonclick.wav")
            end
        end
        
        yPos = yPos + buttonHeight + 6
    end
end

function PANEL:OpenMenu()
    self:MakePopup()
    self:MoveTo(0, 0, 0.3, 0, 1)
    PropHunt.MenuOpen = true
    gui.EnableScreenClicker(true)
    surface.PlaySound("ui/buttonclick.wav")
end

function PANEL:CloseMenu()
    self:MoveTo(-self:GetWide(), 0, 0.3, 0, 1, function()
        -- Clean up cursor
        self:SetMouseInputEnabled(false)
        self:SetKeyboardInputEnabled(false)
        gui.EnableScreenClicker(false)
        PropHunt.MenuOpen = false
        
        -- Remove panel after animation
        if IsValid(self) then
            self:Remove()
        end
        
        -- Clear the menu instance reference
        if PropHunt.MenuInstance == self then
            PropHunt.MenuInstance = nil
        end
    end)
    
    -- Immediately disable input
    self:SetMouseInputEnabled(false)
    self:SetKeyboardInputEnabled(false)
    gui.EnableScreenClicker(false)
    PropHunt.MenuOpen = false
    surface.PlaySound("ui/buttonclickrelease.wav")
end

function PANEL:OnKeyCodePressed(key)
    if key == KEY_ESCAPE then
        self:CloseMenu()
        return true
    end
end

function PANEL:OnRemove()
    -- Ensure menu state is cleaned up if panel is removed
    PropHunt.MenuOpen = false
    gui.EnableScreenClicker(false)
    
    -- Clear the menu instance reference
    if PropHunt.MenuInstance == self then
        PropHunt.MenuInstance = nil
    end
end

vgui.Register("PropHuntMenu", PANEL, "DFrame")

-- Menu management with protection against multiple menus
function PropHunt.OpenMenu()
    PropHunt.CloseMenu()
    
    timer.Simple(0.1, function()
        -- Create new menu only if no menu exists
        if not IsValid(PropHunt.MenuInstance) and not PropHunt.MenuOpen then
            local newMenu = vgui.Create("PropHuntMenu")
            newMenu:OpenMenu()
        end
    end)
end

function PropHunt.CloseMenu()
    if IsValid(PropHunt.MenuInstance) then
        PropHunt.MenuInstance:CloseMenu()
    end
    
    PropHunt.MenuOpen = false
    gui.EnableScreenClicker(false)
    
    for _, panel in pairs(vgui.GetWorldPanel():GetChildren()) do
        if panel:GetClassName() == "PropHuntMenu" then
            panel:Remove()
        end
    end
end

net.Receive("PropHunt_SendProps", function()
    PropHunt.Props = net.ReadTable()
    
    if IsValid(PropHunt.MenuInstance) then
        PropHunt.MenuInstance:PopulateProps()
    end
end)

-- Receive prop model for HUD display
net.Receive("PropHunt_SetPropEntity", function()
    PropHunt.CurrentPropModel = net.ReadString()
end)

-- Reset prop info
net.Receive("PropHunt_ResetPropEntity", function()
    PropHunt.CurrentPropModel = nil
    PropHunt.CurrentPropRotation = 0 -- Reset to 0 explicitly
    PropHunt.IsLocked = false
end)

-- Receive lock state update
net.Receive("PropHunt_UpdateLockState", function()
    PropHunt.IsLocked = net.ReadBool()
end)

-- Receive update cooldown
net.Receive("PropHunt_UpdateCooldown", function()
    PropHunt.CooldownEndTime = net.ReadFloat()
end)

-- Receive rotation updates
net.Receive("PropHunt_UpdateRotation", function()
    local newRotation = net.ReadFloat()
    
    -- Visual feedback for rotation
    local effectData = EffectData()
    effectData:SetOrigin(LocalPlayer():GetPos())
    effectData:SetScale(1)
    util.Effect("cball_bounce", effectData)
    
    -- Update local rotation value
    PropHunt.CurrentPropRotation = newRotation
end)

-- Override player rotation on client - FIXED VERSION
hook.Add("CreateMove", "PropHunt_FixClientRotation", function(cmd)
    local ply = LocalPlayer()
    if ply:GetNWBool("PropHunt_DisableRotation", false) then
        -- Block rotation by returning true
        return true
    end
end)

-- Draw HUD indicator when transformed
hook.Add("HUDPaint", "PropHunt_TransformIndicator", function()
    -- Draw cooldown indicator if applicable
    local currentTime = CurTime()
    local cooldownEnd = PropHunt.CooldownEndTime or 0
    
    if cooldownEnd > currentTime then
        -- Calculate position (bottom right corner)
        local x, y = ScrW() - 50, ScrH() - 50
        local remainingTime = math.ceil(cooldownEnd - currentTime)
        local radius = 15
        
        -- Draw background circle
        surface.SetDrawColor(0, 0, 0, 150)
        draw.NoTexture()
        draw.Circle(x, y, radius + 2, 30)
        
        -- Draw colored circle based on cooldown
        local progress = (cooldownEnd - currentTime) / 10 -- Assuming max cooldown is 10 seconds
        progress = math.Clamp(progress, 0, 1)
        
        -- Color gradient from green (ready) to red (long cooldown)
        local r = 255 * progress
        local g = 255 * (1 - progress)
        surface.SetDrawColor(r, g, 0, 255)
        draw.NoTexture()
        draw.Circle(x, y, radius, 30)
        
        -- Draw time text
        draw.SimpleText(remainingTime, "PropHunt_Text", x, y, Color(255, 255, 255), 
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif PropHunt.CurrentPropModel then
        -- Draw ready indicator when not on cooldown and transformed
        local x, y = ScrW() - 50, ScrH() - 50
        local radius = 15
        
        -- Draw background circle
        surface.SetDrawColor(0, 0, 0, 150)
        draw.NoTexture()
        draw.Circle(x, y, radius + 2, 30)
        
        -- Draw green circle for ready
        surface.SetDrawColor(0, 255, 0, 255)
        draw.NoTexture()
        draw.Circle(x, y, radius, 30)
        
        -- Draw checkmark
        draw.SimpleText("✓", "PropHunt_Text", x, y, Color(255, 255, 255), 
            TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    if PropHunt.CurrentPropModel then
        local text = string.GetFileFromFilename(PropHunt.CurrentPropModel or "")
        text = string.gsub(text, ".mdl", "")
        
        local statusText = PropHunt.IsLocked and "LOCKED IN PLACE" or "UNLOCKED, FREE TO MOVE"
        local statusColor = PropHunt.IsLocked and Color(255, 100, 100) or Color(100, 255, 100)
        
        -- Fixed position to avoid overlap with weapon HUD
        local x, y = ScrW() / 2, ScrH() - 140
        
        -- Background
        draw.RoundedBox(4, x - 200, y - 30, 400, 60, Color(0, 0, 0, 150))
        surface.SetDrawColor(0, 180, 240, 100)
        surface.DrawOutlinedRect(x - 200, y - 30, 400, 60, 1)
        
        -- Text
        draw.SimpleText("You are disguised as: " .. text, "PropHunt_Text", x, y - 10, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(statusText, "PropHunt_Text", x, y + 10, statusColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        
        -- Draw rotation indicator if we have rotation info
         if PropHunt.CurrentPropModel then
            -- Ensure rotation is initialized
            PropHunt.CurrentPropRotation = PropHunt.CurrentPropRotation or 0
            
            local indicatorSize = 40
            local centerX, centerY = x, y - 80
            
            -- Background circle
            surface.SetDrawColor(0, 0, 0, 150)
            draw.NoTexture()
            draw.Circle(centerX, centerY, indicatorSize, 30)
            
            -- Border
            surface.SetDrawColor(COLORS.ACCENT)
            draw.NoTexture()
            draw.Circle(centerX, centerY, indicatorSize, 30, true)
            
            -- Draw 45-degree tick marks
            for i = 0, 7 do
                local angle = math.rad(i * 45)
                local innerRadius = indicatorSize - 8
                local outerRadius = indicatorSize - 2
                
                local innerX = centerX + math.cos(angle) * innerRadius
                local innerY = centerY - math.sin(angle) * innerRadius
                local outerX = centerX + math.cos(angle) * outerRadius
                local outerY = centerY - math.sin(angle) * outerRadius
                
                surface.SetDrawColor(150, 150, 150, 200)
                surface.DrawLine(innerX, innerY, outerX, outerY)
            end
            
            -- Direction indicator
            local angle = math.rad(PropHunt.CurrentPropRotation)
            local lineX = centerX + math.cos(angle) * (indicatorSize - 5)
            local lineY = centerY - math.sin(angle) * (indicatorSize - 5)
            
            surface.SetDrawColor(255, 255, 255, 255)
            surface.DrawLine(centerX, centerY, lineX, lineY)
            
            -- Draw angle text
            draw.SimpleText(math.floor(PropHunt.CurrentPropRotation) .. "°", "PropHunt_Text", 
                centerX, centerY + indicatorSize + 10, COLORS.TEXT, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end)

-- Improved first-person view for all prop sizes
hook.Add("CalcView", "PropHunt_FirstPersonView", function(ply, pos, angles, fov)
    if PropHunt.CurrentPropModel and ply:GetNoDraw() then
        -- Calculate a better camera position based on prop size
        local propMin, propMax = nil, nil
        
        -- Try to get bounds from the model directly
        local modelObj = util.GetModelInfo(PropHunt.CurrentPropModel)
        if modelObj then
            propMin = modelObj.hull_min
            propMax = modelObj.hull_max
        end
        
        if not propMin or not propMax then
            -- Fallback to approximate bounds
            propMin = Vector(-20, -20, 0)
            propMax = Vector(20, 20, 40)
        end
        
        -- Calculate prop dimensions
        local propSize = propMax - propMin
        local propHeight = propSize.z
        local propWidth = math.max(propSize.x, propSize.y)
        
        -- Calculate optimal camera distance based on prop size
        local cameraDistance = math.max(propWidth, propHeight) * 1.5
        
        -- Position camera above and behind the prop
        local viewOffset = Vector(
            -cameraDistance, 
            0,
            propHeight * 0.75
        )
        
        -- Rotate the offset based on player's view yaw
        local yaw = math.rad(angles.y)
        local rotatedOffset = Vector(
            viewOffset.x * math.cos(yaw) - viewOffset.y * math.sin(yaw),
            viewOffset.x * math.sin(yaw) + viewOffset.y * math.cos(yaw),
            viewOffset.z
        )
        
        -- Create a custom view
        local view = {
            origin = pos + rotatedOffset,
            angles = Angle(30, angles.y, 0), -- Fixed 30 degree downward angle
            fov = fov,
            drawviewer = false -- Don't need to draw the player since they're invisible
        }
        
        return view
    end
end)

hook.Add("OnGamemodeLoaded", "PropHunt_GamemodeCleanup", function()
    PropHunt.CloseMenu()
end)

hook.Add("ShutDown", "PropHunt_Shutdown", function()
    PropHunt.CloseMenu()
end)

hook.Add("Think", "PropHunt_CursorSafety", function()
    if not PropHunt.MenuOpen and gui.IsGameUIVisible() then
        gui.EnableScreenClicker(false)
    end
    
    if PropHunt.MenuOpen and not IsValid(PropHunt.MenuInstance) then
        PropHunt.CloseMenu()
    end
end)

concommand.Add("prophunt_fixmenu", function()
    PropHunt.CloseMenu()
    chat.AddText(Color(0, 255, 255), "Prop Hunt menu has been force-closed.")
end)
