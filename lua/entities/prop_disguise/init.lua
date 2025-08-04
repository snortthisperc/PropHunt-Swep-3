AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include('shared.lua')

function ENT:Initialize()
    -- Don't set a default model here, we'll set it explicitly when spawning
    self.Entity:PhysicsInit(SOLID_VPHYSICS)
    self.Entity:SetMoveType(MOVETYPE_NONE) -- Changed to NONE to prevent physics issues
    self.Entity:SetSolid(SOLID_VPHYSICS)
    self.Entity:DrawShadow(false) -- Disable shadows
    self.Entity:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    self:SetRotAmount(0)
    
    -- Make sure the prop is visible
    self:SetRenderMode(RENDERMODE_NORMAL)
    self:SetColor(Color(255, 255, 255, 255))
    
    -- Freeze the physics object
    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
    end
end

function ENT:Think()
    local owner = self:GetParent()
    if IsValid(owner) and owner:IsPlayer() then
        -- Update position to follow player
        self:SetPos(owner:GetPos())
        
        -- Ensure shadows remain disabled
        if self:DrawShadow() then
            self:DrawShadow(false)
        end
    else
        -- Remove if no valid parent
        self:Remove()
    end
    
    self:NextThink(CurTime() + 0.01)
    return true
end
