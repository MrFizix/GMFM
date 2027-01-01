--[[
GM:FM fork — models with bones made by the editor (cl_rigbuild.lua, cl_rigmaker.lua): their files lie in
data/speditor/rigmodels and are mounted when the game starts, so that saved scenes find them. An object
is given another model in its place: the same number (UID), name, keys, look and attachments.
]]
local S = SPeditor.Server
local DIR = "speditor/rigmodels"

for _, f in ipairs(file.Find(DIR .. "/*.dat", "DATA") or {}) do game.MountGMA("data/" .. DIR .. "/" .. f) end

-- the files are on the disk of the one who runs the game
local function isHost(ply) return game.SinglePlayer() or ply:IsListenServerHost() end

local kept = {}          -- [player] = { [uid .. model] = the object as it was with that model }

-- what a model was made from: the model, and whether bones were added to a skeleton
local function sourceOf(model)
	local n = string.match(model, "^models/gmfm_rigs/([%w_]+)%.mdl$")
	local t = n and util.JSONToTable(file.Read(DIR .. "/" .. n .. ".json", "DATA") or "")
	if istable(t) and isstring(t.model) then return string.lower(t.model), t.base ~= nil end
	return model, false
end

local function swap(ply, ent, model)
	local uid = ent.SPeditor_UID
	kept[ply] = kept[ply] or {}
	local was = S.Serialize(ent)
	was.uid = uid
	kept[ply][uid .. was.model] = was
	local it = kept[ply][uid .. model]
	if it then
		-- as it was posed with this model, where the object is now
		it = table.Copy(it)
		it.pos, it.ang, it.look, it.name = was.pos, was.ang, was.look, was.name
	else
		it = table.Copy(was)
		it.pose, it.nophys = nil, true
	end
	local from, added = sourceOf(string.lower(was.model))
	local to, adds = sourceOf(model)
	if from == to then
		-- the same model with other bones: the pose stays, by the names of the bones
		local pose = table.Copy(was.pose or {})
		pose.bones, pose.names = pose.bones or {}, pose.names or {}
		pose.names.bones = pose.names.bones or {}
		local old = it.pose
		local k = 1000
		for id, name in pairs(old and old.names and old.names.bones or {}) do
			-- and of the bones only the other one has
			if not ent:LookupBone(name) and old.bones and old.bones[id] then
				pose.bones[tostring(k)], pose.names.bones[tostring(k)] = old.bones[id], name
				k = k + 1
			end
		end
		it.pose = pose
		if added or adds then
			-- its own bones and bodies keep their numbers
			pose.names.phys = nil
			it.nophys = was.nophys
		end
	end
	it.model, it.uid = model, uid
	for _, k in ipairs({ "attachUID", "attachBone", "attachWear", "attachMode", "attachOff", "attachLost" }) do it[k] = was[k] end
	S.LoseAttached(ent)
	S.SetUID(ent, 0)          -- it is still there until the end of the tick
	ent:Remove()
	local new = S.RestoreItem(ply, it)
	if not IsValid(new) then new = S.RestoreItem(ply, was) S.Notice(ply, "#err_create", 1) end
	if IsValid(new) then S.SendSpawned(ply, new, true) end
	return new
end

S.Receive("RigSwap", function(ply)
	local ent = S.ReadOwned(ply)
	local model = string.lower(net.ReadString())
	if not ent or S.IsAux(ent) or (S.IsForeign and S.IsForeign(ent)) then return end
	if not isHost(ply) then S.Notice(ply, "#rgm_host", 1) return end
	local name = string.match(model, "^models/gmfm_rigs/([%w_]+)%.mdl$")
	if name and not file.Exists(model, "GAME") then
		if not file.Exists(DIR .. "/" .. name .. ".dat", "DATA") then return end
		game.MountGMA("data/" .. DIR .. "/" .. name .. ".dat")
	end
	if not string.EndsWith(model, ".mdl") or string.find(model, "..", 1, true) or not file.Exists(model, "GAME") then S.Notice(ply, "#err_model_missing|" .. model, 1) return end
	util.PrecacheModel(model)
	swap(ply, ent, model)
end)
SPeditor.Hook("PlayerDisconnected", "GMFM.RigMaker", function(ply) kept[ply] = nil end)
SPeditor.Hook("SPeditor_PlayerCleanup", "GMFM.RigMaker", function(ply) kept[ply] = nil end)
