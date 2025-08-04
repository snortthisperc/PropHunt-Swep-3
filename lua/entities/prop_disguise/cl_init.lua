include('shared.lua')

ENT.RenderGroup = RENDERGROUP_BOTH
local vmat = Matrix()

function ENT:Draw()
    -- Make sure we have a valid model
    if not self:GetModel() or self:GetModel() == "" then
        return
    end
    
    local min, max = self:GetModelBounds()
    if not min or not max then
        self:DrawModel()
        return
    end

    local angs = self:GetAngles()
    local rotamnt = self:GetRotAmount()
    
    -- Reset the matrix
    vmat:Identity()
    
    -- Apply transformations
    vmat:SetTranslation(Vector(0, 0, -math.abs(min[3])))
    vmat:SetAngles(angs)
    vmat:Invert()
    vmat:Rotate(Angle(0, rotamnt, 0))
    
    self:EnableMatrix("RenderMultiply", vmat)
    self:DrawModel()
end

function ENT:Think()
    -- Ensure the entity is visible
    if self:GetColor().a < 255 and not self:GetNoDraw() then
        self:SetColor(Color(255, 255, 255, 255))
    end
end
