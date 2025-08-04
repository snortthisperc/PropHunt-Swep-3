SWEP.PrintName = "Prop Hunt Disguiser"
SWEP.Author = "snortthisperc"
SWEP.Instructions = "Right click: Open menu | E: Lock/Unlock | Left click: Rotate 45° | R: Reset form"
SWEP.Category = "Fun"

SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false

SWEP.Slot = 1
SWEP.SlotPos = 2
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

SWEP.ViewModel = "models/weapons/c_slam.mdl"
SWEP.WorldModel = "models/weapons/w_slam.mdl"
SWEP.UseHands = true

function SWEP:Initialize()
    self:SetHoldType("normal")
end

function SWEP:PrimaryAttack()
    -- Rotate prop
    if SERVER then
        local owner = self:GetOwner()
        if IsValid(owner) and PropHunt.TransformedPlayers[owner] then
            local propEntity = PropHunt.TransformedPlayers[owner].propEntity
            
            if IsValid(propEntity) then
                -- Rotate by 45 degrees
                local newRotation = (propEntity:GetRotAmount() + 45) % 360
                propEntity:SetRotAmount(newRotation)
                
                -- Play rotation sound for feedback
                owner:EmitSound("physics/metal/metal_box_impact_soft" .. math.random(1, 3) .. ".wav", 75, 150)
                
                -- Notify client about rotation
                net.Start("PropHunt_UpdateRotation")
                net.WriteFloat(newRotation)
                net.Send(owner)
            end
        end
    end
    
    self:SetNextPrimaryFire(CurTime() + 0.2) -- Even faster rotation for 45-degree increments
end

function SWEP:SecondaryAttack()
    if CLIENT then
        PropHunt.OpenMenu()
    end
    self:SetNextSecondaryFire(CurTime() + 0.5)
end

function SWEP:Reload()
    -- Reset transformation on R key
    if SERVER then
        PropHunt.ResetPlayer(self:GetOwner())
    end
    self:SetNextPrimaryFire(CurTime() + 1)
end

function SWEP:Think()
    -- Handle R key for reset
    local owner = self:GetOwner()
    if IsValid(owner) and owner:KeyPressed(IN_RELOAD) then
        self:Reload()
    end
    
    -- Handle E key for lock/unlock
    if SERVER and IsValid(owner) then
        -- Check if E key was just pressed
        if owner:KeyPressed(IN_USE) then
            -- Only process if player is transformed
            if PropHunt.TransformedPlayers[owner] then
                local propEntity = PropHunt.TransformedPlayers[owner].propEntity
                
                if PropHunt.LockedPlayers[owner] then
                    -- Unlock player
                    owner:SetMoveType(MOVETYPE_WALK)
                    PropHunt.LockedPlayers[owner] = nil
                    
                    -- Set to ghost mode
                    owner:SetCollisionGroup(COLLISION_GROUP_PASSABLE_DOOR)
                    
                    -- Make prop semi-transparent
                    if IsValid(propEntity) then
                        propEntity:SetRenderMode(RENDERMODE_TRANSALPHA)
                        propEntity:SetColor(Color(255, 255, 255, 180))
                    end
                    
                    -- Play unlock sound
                    owner:EmitSound("buttons/button6.wav", 75, 150)
                    
                    -- Notify client
                    net.Start("PropHunt_UpdateLockState")
                    net.WriteBool(false)
                    net.Send(owner)
                else
                    -- Lock player
                    owner:SetMoveType(MOVETYPE_NONE)
                    PropHunt.LockedPlayers[owner] = true
                    
                    -- Set to solid mode
                    owner:SetCollisionGroup(COLLISION_GROUP_INTERACTIVE)
                    
                    -- Make prop fully opaque
                    if IsValid(propEntity) then
                        propEntity:SetRenderMode(RENDERMODE_NORMAL)
                        propEntity:SetColor(Color(255, 255, 255, 255))
                    end
                    
                    -- Play lock sound
                    owner:EmitSound("buttons/button3.wav", 75, 150)
                    
                    -- Notify client
                    net.Start("PropHunt_UpdateLockState")
                    net.WriteBool(true)
                    net.Send(owner)
                end
            end
        end
    end
end

function SWEP:CanPrimaryAttack()
    return true
end

function SWEP:CanSecondaryAttack()
    return true
end

function SWEP:OnRemove()
    if SERVER and IsValid(self:GetOwner()) then
        PropHunt.ResetPlayer(self:GetOwner())
    end
    
    -- Force cleanup cursor on weapon removal
    if CLIENT then
        PropHunt.CloseMenu()
    end
end

function SWEP:Holster()
    if SERVER and IsValid(self:GetOwner()) then
        PropHunt.ResetPlayer(self:GetOwner())
    end
    
    -- Force cleanup cursor on holster
    if CLIENT then
        PropHunt.CloseMenu()
    end
    
    return true
end

function SWEP:DrawHUD()
    if CLIENT then
        local x, y = ScrW() / 2, ScrH() - 80
        
        -- Clean HUD
        draw.RoundedBox(4, x - 205, y - 10, 410, 30, Color(0, 0, 0, 150))
        surface.SetDrawColor(0, 255, 255, 100)
        surface.DrawOutlinedRect(x - 205, y - 10, 410, 30, 1)
        
        draw.SimpleText("Right Click: Menu | E: Lock/Unlock | Left Click: Snap to 45° | R: Reset", 
            "PropHunt_Text", x, y + 5, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

-- Hide weapon when player is transformed
function SWEP:DrawWorldModel()
    local owner = self:GetOwner()
    if IsValid(owner) and PropHunt and PropHunt.TransformedPlayers and PropHunt.TransformedPlayers[owner] then
        return false
    end
    
    self:DrawModel()
end
