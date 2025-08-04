-- Prop Hunt SWEP Initialization
if SERVER then
    AddCSLuaFile("prophunt/cl_prophunt.lua")
    include("prophunt/sv_prophunt.lua")
    
    -- Network strings
    util.AddNetworkString("PropHunt_RequestProps")
    util.AddNetworkString("PropHunt_SendProps")
    util.AddNetworkString("PropHunt_AddProp")
    util.AddNetworkString("PropHunt_TransformPlayer")
    util.AddNetworkString("PropHunt_ResetPlayer")
    util.AddNetworkString("PropHunt_UpdateLockState")
    util.AddNetworkString("PropHunt_SetPropEntity")
    util.AddNetworkString("PropHunt_ResetPropEntity")
    util.AddNetworkString("PropHunt_UpdateRotation")
    util.AddNetworkString("PropHunt_UpdateCooldown")
else
    include("prophunt/cl_prophunt.lua")
end

-- Shared prop list storage
PropHunt = PropHunt or {}
PropHunt.Props = PropHunt.Props or {}
