ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Prop Disguise"
ENT.Author = "snortthisperc"
ENT.Spawnable = false
ENT.AdminOnly = false

function ENT:SetupDataTables()
    self:NetworkVar("Int", 0, "RotAmount")
end
