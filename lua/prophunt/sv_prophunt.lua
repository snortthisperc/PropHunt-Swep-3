-- Server-side Prop Hunt functionality
PropHunt = PropHunt or {}
PropHunt.Props = PropHunt.Props or {}
PropHunt.TransformedPlayers = PropHunt.TransformedPlayers or {}
PropHunt.LockedPlayers = PropHunt.LockedPlayers or {}

PropHunt.TransformCooldowns = PropHunt.TransformCooldowns or {}
PropHunt.NORMAL_COOLDOWN = 5 -- 5 second normal cooldown
PropHunt.DAMAGE_COOLDOWN = 10 -- 10 second cooldown after damage

-- Helper function to disable player rotation
local function DisablePlayerRotation(ply, disable)
    if IsValid(ply) then
        ply:SetNWBool("PropHunt_DisableRotation", disable)
    end
end

-- Default props (using only standard GMod models)
local defaultProps = {
    "models/props_c17/oildrum001.mdl",
    "models/props_junk/watermelon01.mdl",
    "models/props_c17/chair_office01a.mdl",
    "models/props_c17/FurnitureTable001a.mdl",
    "models/props_junk/TrafficCone001a.mdl",
    "models/props_c17/FurnitureBathtub001a.mdl",
    "models/props_c17/FurnitureCouch001a.mdl",
    "models/props_c17/woodbarrel001.mdl"
}

-- Initialize default props if none exist
if table.IsEmpty(PropHunt.Props) then
    PropHunt.Props = table.Copy(defaultProps)
end

-- Send prop list to client
net.Receive("PropHunt_RequestProps", function(len, ply)
    net.Start("PropHunt_SendProps")
    net.WriteTable(PropHunt.Props)
    net.Send(ply)
end)

-- Add new prop (admin only)
net.Receive("PropHunt_AddProp", function(len, ply)
    if not ply:IsAdmin() then return end
    
    local propModel = net.ReadString()
    if propModel and propModel ~= "" then
        -- Check if model exists
        if util.IsValidModel(propModel) then
            table.insert(PropHunt.Props, propModel)
        end
    end
end)

-- Cache for model bounds
PropHunt.ModelBounds = PropHunt.ModelBounds or {}

-- Function to get model bounds
local function GetModelBounds(model)
    -- Check cache first
    if PropHunt.ModelBounds[model] then
        return PropHunt.ModelBounds[model].mins, PropHunt.ModelBounds[model].maxs
    end
    
    -- Create temporary entity to get bounds
    local tempEnt = ents.Create("prop_physics")
    tempEnt:SetModel(model)
    tempEnt:Spawn()
    
    local mins, maxs = tempEnt:GetModelBounds()
    
    -- Cache the results
    if mins and maxs then
        PropHunt.ModelBounds[model] = {
            mins = mins,
            maxs = maxs
        }
    end
    
    tempEnt:Remove()
    return mins, maxs
end

-- Hide all weapons for a player
local function HidePlayerWeapons(ply)
    for _, wep in pairs(ply:GetWeapons()) do
        wep:SetNoDraw(true)
    end
end

-- Show all weapons for a player
local function ShowPlayerWeapons(ply)
    for _, wep in pairs(ply:GetWeapons()) do
        wep:SetNoDraw(false)
    end
end

-- Function to snap angle to nearest 90 degrees
local function SnapToAngle(angle)
    -- Normalize angle to 0-360
    angle = angle % 360
    if angle < 0 then angle = angle + 360 end
    
    -- Find nearest 45-degree increment
    local snapped = math.floor((angle + 22.5) / 45) * 45
    if snapped >= 360 then snapped = snapped - 360 end
    
    return snapped
end

-- Add transition effect when transforming
local function AddTransformEffect(ply)
    local effectData = EffectData()
    effectData:SetOrigin(ply:GetPos())
    effectData:SetEntity(ply)
    effectData:SetScale(1)
    util.Effect("entity_remove", effectData)
    
    -- Play transformation sound
    ply:EmitSound("physics/flesh/flesh_squishy_impact_hard" .. math.random(1, 4) .. ".wav", 75, 150)
end

-- Transform player into prop
net.Receive("PropHunt_TransformPlayer", function(len, ply)
    local propIndex = net.ReadInt(16)
    local propModel = PropHunt.Props[propIndex]
    
    if not propModel then return end
    
    -- Check for cooldown
    local currentTime = CurTime()
    local cooldownEnd = PropHunt.TransformCooldowns[ply] or 0
    
    if currentTime < cooldownEnd then
        -- Player is on cooldown, notify them
        local remainingTime = math.ceil(cooldownEnd - currentTime)
        ply:ChatPrint("You must wait " .. remainingTime .. " seconds before transforming again.")
        
        -- Send cooldown info to client
        net.Start("PropHunt_UpdateCooldown")
        net.WriteFloat(cooldownEnd)
        net.Send(ply)
        
        return
    end
    
    -- If player is already transformed, reset them first
    if PropHunt.TransformedPlayers[ply] then
        PropHunt.ResetPlayer(ply)
    end
    
    -- Set normal cooldown
    PropHunt.TransformCooldowns[ply] = currentTime + PropHunt.NORMAL_COOLDOWN
    
    -- Send cooldown info to client
    net.Start("PropHunt_UpdateCooldown")
    net.WriteFloat(PropHunt.TransformCooldowns[ply])
    net.Send(ply)
    
    -- Add effect before transformation
    AddTransformEffect(ply)
    
    -- If player is already transformed, reset them first
    if PropHunt.TransformedPlayers[ply] then
        PropHunt.ResetPlayer(ply)
    end
    
    -- Add effect before transformation
    AddTransformEffect(ply)
    
    -- Store original player data
    local originalHullMin, originalHullMax = ply:GetHull()
    PropHunt.TransformedPlayers[ply] = {
        model = ply:GetModel(),
        color = ply:GetColor(),
        material = ply:GetMaterial(),
        walkSpeed = ply:GetWalkSpeed(),
        runSpeed = ply:GetRunSpeed(),
        drawViewModel = ply:DrawViewModel(),
        hullMin = originalHullMin,
        hullMax = originalHullMax
    }
    
    -- Hide the player's viewmodel and weapons
    ply:DrawViewModel(false)
    HidePlayerWeapons(ply)
    
    -- Get model bounds for positioning and collision
    local mins, maxs = GetModelBounds(propModel)
    if not mins or not maxs then
        -- Fallback if model bounds are invalid
        PropHunt.ResetPlayer(ply)
        return
    end
    
    -- Store model bounds for later use
    PropHunt.TransformedPlayers[ply].modelMins = mins
    PropHunt.TransformedPlayers[ply].modelMaxs = maxs
    
    -- Make player invisible
    ply:SetNoDraw(true)
    
    -- Create the prop entity
    local prop = ents.Create("prop_disguise")
    prop:SetModel(propModel)
    prop:SetParent(ply)
    prop:SetPos(ply:GetPos())
    prop:Spawn()
    
    -- Always set initial rotation to 0 degrees
    prop:SetRotAmount(0)
    PropHunt.TransformedPlayers[ply].propRotation = 0
    
    -- Store the prop entity
    PropHunt.TransformedPlayers[ply].propEntity = prop
    
    -- Set player to ghost mode initially
    ply:SetColor(Color(255, 255, 255, 0)) -- Fully invisible
    ply:SetRenderMode(RENDERMODE_TRANSALPHA)
    ply:SetCollisionGroup(COLLISION_GROUP_PASSABLE_DOOR)
    
    -- Calculate proper position to place the prop
    local playerPos = ply:GetPos()
    
    -- First, check if player is stuck in something
    local unstuckPos = FindUnstuckPosition(ply, playerPos, mins, maxs)
    if unstuckPos then
        ply:SetPos(unstuckPos)
        playerPos = unstuckPos
    end
    
    -- Now place the prop on the ground
    local groundTrace = util.TraceLine({
        start = playerPos + Vector(0, 0, 10),
        endpos = playerPos - Vector(0, 0, 100),
        filter = ply,
        mask = MASK_SOLID_BRUSHONLY
    })
    
    if groundTrace.Hit then
        -- Calculate the correct height offset to place prop on ground
        -- We want the bottom of the prop to touch the ground
        local groundPos = groundTrace.HitPos
        local heightOffset = mins.z -- This is the distance from prop origin to bottom
        
        -- Set the position so the bottom of the prop is on the ground
        ply:SetPos(groundPos - Vector(0, 0, heightOffset))
    else
        -- If no ground found, just lift the player a bit to avoid clipping
        ply:SetPos(playerPos + Vector(0, 0, -mins.z + 5))
    end
    
    -- Disable rotation with player view
    DisablePlayerRotation(ply, true)
    
    -- Send the prop model to the client for HUD display
    net.Start("PropHunt_SetPropEntity")
    net.WriteString(propModel)
    net.Send(ply)
    
    -- Notify client of initial lock state
    net.Start("PropHunt_UpdateLockState")
    net.WriteBool(false) -- Start unlocked
    net.Send(ply)
    
    -- Send initial rotation to client (always 0 degrees)
    net.Start("PropHunt_UpdateRotation")
    net.WriteFloat(0)
    net.Send(ply)
end)

-- Reset player transformation
function PropHunt.ResetPlayer(ply)
    if PropHunt.TransformedPlayers[ply] then
        local data = PropHunt.TransformedPlayers[ply]
        
        -- Remove prop entity if it exists
        if IsValid(data.propEntity) then
            data.propEntity:Remove()
        end
        
        -- Make player visible again
        ply:SetNoDraw(false)
        
        -- Restore player model and collision hull
        ply:SetModel(data.model)
        ply:SetHull(data.hullMin, data.hullMax)
        ply:SetHullDuck(data.hullMin, data.hullMax)
        
        -- Restore player properties
        ply:SetColor(data.color or Color(255, 255, 255, 255))
        ply:SetRenderMode(RENDERMODE_NORMAL)
        ply:SetMaterial(data.material or "")
        ply:SetWalkSpeed(data.walkSpeed)
        ply:SetRunSpeed(data.runSpeed)
        ply:SetMoveType(MOVETYPE_WALK)
        ply:SetCollisionGroup(COLLISION_GROUP_PLAYER)
        
        -- Re-enable normal rotation
        DisablePlayerRotation(ply, false)
        
        -- Restore weapon visibility
        ply:DrawViewModel(data.drawViewModel ~= false)
        ShowPlayerWeapons(ply)
        
        -- Notify client to remove prop info and reset rotation
        net.Start("PropHunt_ResetPropEntity")
        net.Send(ply)
        
        PropHunt.TransformedPlayers[ply] = nil
        PropHunt.LockedPlayers[ply] = nil
        
        -- Note: We don't reset the cooldown here, as it should persist even after resetting
    end
end

-- Function to find a position where the player won't be stuck
function FindUnstuckPosition(ply, startPos, mins, maxs)
    -- First check if current position is already good
    if not IsPlayerStuck(ply, startPos, mins, maxs) then
        return nil -- No change needed
    end
    
    -- Try positions in increasing radius
    for radius = 10, 50, 10 do
        for angle = 0, 360, 45 do
            local rad = math.rad(angle)
            local testPos = startPos + Vector(math.cos(rad) * radius, math.sin(rad) * radius, 0)
            
            if not IsPlayerStuck(ply, testPos, mins, maxs) then
                return testPos
            end
        end
    end
    
    -- If all else fails, try moving up
    local upPos = startPos + Vector(0, 0, 50)
    if not IsPlayerStuck(ply, upPos, mins, maxs) then
        return upPos
    end
    
    return nil -- Couldn't find a good position
end

-- Function to check if player would be stuck at a position
function IsPlayerStuck(ply, pos, mins, maxs)
    -- Expand the bounds slightly for the test
    local expandedMins = mins * 0.9
    local expandedMaxs = maxs * 0.9
    
    -- Check if there are any entities or world geometry in the way
    local entities = ents.FindInBox(pos + expandedMins, pos + expandedMaxs)
    
    for _, ent in pairs(entities) do
        if ent ~= ply and (ent:IsWorld() or ent:GetSolid() == SOLID_VPHYSICS or ent:GetSolid() == SOLID_BSP) then
            return true -- Would be stuck
        end
    end
    
    return false -- Not stuck
end

-- Keep prop rotation fixed regardless of player's view
hook.Add("Think", "PropHunt_FixRotation", function()
    for ply, data in pairs(PropHunt.TransformedPlayers) do
        if IsValid(ply) then
            -- Force the render angles to stay at the fixed rotation
            local fixedAngle = Angle(0, data.propRotation, 0)
            ply:SetRenderAngles(fixedAngle)
            
            -- When locked, also set the entity angles to ensure proper rotation
            if PropHunt.LockedPlayers[ply] and IsValid(data.propEntity) then
                -- Only set angles, don't modify movement
                data.propEntity:SetAngles(Angle(0, data.propRotation, 0))
            end
        end
    end
end)

-- Improve rotation handling
hook.Add("SetupMove", "PropHunt_FixMovement", function(ply, mv, cmd)
    if PropHunt.TransformedPlayers[ply] then
        -- Allow movement in the direction the player is looking
        -- but keep the prop's rotation fixed
        local viewAngles = cmd:GetViewAngles()
        local moveDir = viewAngles:Forward()
        
        -- Apply movement based on view direction, not prop rotation
        if cmd:KeyDown(IN_FORWARD) then
            mv:SetForwardSpeed(ply:GetRunSpeed())
        elseif cmd:KeyDown(IN_BACK) then
            mv:SetForwardSpeed(-ply:GetRunSpeed())
        end
        
        if cmd:KeyDown(IN_MOVERIGHT) then
            mv:SetSideSpeed(ply:GetRunSpeed())
        elseif cmd:KeyDown(IN_MOVELEFT) then
            mv:SetSideSpeed(-ply:GetRunSpeed())
        end
    end
end)

-- Completely block rotation when transformed
hook.Add("PlayerSpawn", "PropHunt_InitRotationBlock", function(ply)
    ply:SetNWBool("PropHunt_DisableRotation", false)
end)

-- Improve collision handling for props
hook.Add("ShouldCollide", "PropHunt_ImproveCollision", function(ent1, ent2)
    -- Check if either entity is a transformed player
    local isEnt1Player = ent1:IsPlayer() and PropHunt.TransformedPlayers[ent1]
    local isEnt2Player = ent2:IsPlayer() and PropHunt.TransformedPlayers[ent2]
    
    -- If both are transformed players in ghost mode, don't collide
    if isEnt1Player and isEnt2Player then
        if not PropHunt.LockedPlayers[ent1] or not PropHunt.LockedPlayers[ent2] then
            return false
        end
    end
    
    -- If one is a transformed player in ghost mode
    if (isEnt1Player and not PropHunt.LockedPlayers[ent1]) or 
       (isEnt2Player and not PropHunt.LockedPlayers[ent2]) then
        -- Don't collide with other players
        if (ent1:IsPlayer() and ent2:IsPlayer()) then
            return false
        end
        
        -- Don't collide with weapons
        if (ent1:IsWeapon() or ent2:IsWeapon()) then
            return false
        end
    end
end)

-- Prevent damage from moving locked players
hook.Add("EntityTakeDamage", "PropHunt_PreventKnockback", function(target, dmginfo)
    if IsValid(target) and target:IsPlayer() and PropHunt.LockedPlayers[target] then
        -- Allow damage but prevent knockback
        dmginfo:SetDamageForce(Vector(0, 0, 0))
        return false
    end
end)

-- Set longer cooldown when player takes damage
hook.Add("EntityTakeDamage", "PropHunt_DamageCooldown", function(target, dmginfo)
    if IsValid(target) and target:IsPlayer() then
        local currentTime = CurTime()
        local currentCooldown = PropHunt.TransformCooldowns[target] or 0
        
        -- Set damage cooldown (longer of current cooldown or damage cooldown)
        local newCooldown = math.max(currentCooldown, currentTime + PropHunt.DAMAGE_COOLDOWN)
        PropHunt.TransformCooldowns[target] = newCooldown
        
        -- Notify player
        if PropHunt.TransformedPlayers[target] then
            target:ChatPrint("You've been damaged! Prop change cooldown: 10 seconds.")
            
            -- Send cooldown info to client
            net.Start("PropHunt_UpdateCooldown")
            net.WriteFloat(newCooldown)
            net.Send(target)
        end
    end
end)

-- Reset on weapon drop/change
hook.Add("PlayerDroppedWeapon", "PropHunt_ResetOnDrop", function(ply, wep)
    if wep:GetClass() == "weapon_prophunt" then
        PropHunt.ResetPlayer(ply)
    end
end)

-- Reset form on death
hook.Add("PlayerDeath", "PropHunt_ResetOnDeath", function(ply)
    PropHunt.ResetPlayer(ply)
end)

-- Reset form on disconnect
hook.Add("PlayerDisconnected", "PropHunt_ResetOnDisconnect", function(ply)
    PropHunt.ResetPlayer(ply)
end)

-- Reset cooldown on death
hook.Add("PlayerDeath", "PropHunt_ResetOnDeath", function(ply)
    PropHunt.ResetPlayer(ply)
    PropHunt.TransformCooldowns[ply] = nil -- Reset cooldown on death
end)

-- Reset cooldown on disconnect
hook.Add("PlayerDisconnected", "PropHunt_ResetOnDisconnect", function(ply)
    PropHunt.ResetPlayer(ply)
    PropHunt.TransformCooldowns[ply] = nil -- Reset cooldown on disconnect
end)

-- Hide weapons when player switches to them
hook.Add("PlayerSwitchWeapon", "PropHunt_HideWeaponOnSwitch", function(ply, oldWeapon, newWeapon)
    if PropHunt.TransformedPlayers[ply] and IsValid(newWeapon) then
        newWeapon:SetNoDraw(true)
    end
end)

hook.Add("PlayerBindPress", "PropHunt_AllowUseKey", function(ply, bind, pressed)
    if bind == "+use" and pressed and PropHunt.TransformedPlayers[ply] then
        -- Don't block the +use bind, let it pass through
        return false
    end
end)

-- Console command for admins to reset all transformations
concommand.Add("prophunt_reset_all", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    for p, _ in pairs(PropHunt.TransformedPlayers) do
        if IsValid(p) then
            PropHunt.ResetPlayer(p)
        end
    end
end)

concommand.Add("prophunt_debug", function(ply, cmd, args)
    if not ply:IsAdmin() then return end
    
    print("--- PropHunt Debug Info ---")
    print("Transformed Players:", table.Count(PropHunt.TransformedPlayers))
    
    for player, data in pairs(PropHunt.TransformedPlayers) do
        if IsValid(player) then
            print("Player:", player:Nick())
            print("  Original Model:", data.model)
            print("  Prop Entity Valid:", IsValid(data.propEntity))
            
            if IsValid(data.propEntity) then
                print("  Prop Model:", data.propEntity:GetModel())
                print("  Prop Visible:", not data.propEntity:GetNoDraw())
                print("  Prop Alpha:", data.propEntity:GetColor().a)
                print("  Prop Rotation:", data.propEntity:GetRotAmount())
            end
        end
    end
end)
