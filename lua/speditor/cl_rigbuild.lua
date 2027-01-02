--[[
GM:FM fork — bones for a model that has none (user's request: Utilities → Create a rig). The files of
the model (.mdl, .vvd, .dx90.vtx) are read, given a skeleton and weights, packed as an addon file in
data/speditor/rigmodels/<name>.dat and mounted: the result is an ordinary model for the game, so posing,
IK, keys, scenes, lights and the render need nothing of their own. The window: cl_rigmaker.lua.

  B.Load(path)                 the files of a model -> src, or nil, error key
  B.Volume(src, step)          the model as solid cells (what is inside counts too) -> vol
  B.Weights(src, vol, joints, soft, step)
  B.Build(src, joints, weights, name) -> model path, file of the data folder
joints = { { name, parent = number or nil, pos = Vector, tip = Vector or nil }, … }, a parent goes before
its children, in the space of the model as it stands. A model with a skeleton (src.old bones): B.OldJoints,
B.Reach, B.Extend, B.Paint (areas painted by hand). step() is called often: a place to yield.
]]
SPeditor.RigBuild = SPeditor.RigBuild or {}
local B = SPeditor.RigBuild

B.MAX_BONES = 48               -- one strip of the game holds 53
local DIR = "speditor/rigmodels"

---------------------------------------------------------------------
-- Binary strings
---------------------------------------------------------------------
local byte, char, floor = string.byte, string.char, math.floor

local function u8(s, o) return byte(s, o + 1) end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2) return a + b * 256 end
local function i32(s, o)
	local a, b, c, d = byte(s, o + 1, o + 4)
	local v = a + b * 256 + c * 65536 + d * 16777216
	return v >= 2147483648 and v - 4294967296 or v
end
local function f32(s, o)
	local a, b, c, d = byte(s, o + 1, o + 4)
	local sign = d >= 128 and -1 or 1
	local e = (d % 128) * 2 + floor(c / 128)
	local m = (c % 128) * 65536 + b * 256 + a
	if e == 0 then return sign * m * 2 ^ -149 end
	return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
local function w16(v) return char(v % 256, floor(v / 256) % 256) end
local function w32(v)
	v = v % 4294967296
	return char(v % 256, floor(v / 256) % 256, floor(v / 65536) % 256, floor(v / 16777216) % 256)
end
local function wf(v)
	if v == 0 or v ~= v then return "\0\0\0\0" end
	local sign = 0
	if v < 0 then sign, v = 128, -v end
	local m, e = math.frexp(v)
	e = e + 126
	if e <= 0 then return "\0\0\0\0" end
	m = floor((m * 2 - 1) * 8388608 + 0.5)
	if m >= 8388608 then m, e = 0, e + 1 end
	return char(m % 256, floor(m / 256) % 256, floor(m / 65536) + (e % 2) * 128, sign + floor(e / 2))
end

-- a string with pieces replaced in place and more appended at its end
local function patcher(s)
	local P = { at = {}, tail = {}, size = #s }
	function P.set(o, data) P.at[#P.at + 1] = { o, data } end
	-- aligned to 4 bytes; returns the offset
	function P.add(data)
		local pad = -P.size % 4
		if pad > 0 then P.tail[#P.tail + 1] = string.rep("\0", pad) end
		local o = P.size + pad
		P.tail[#P.tail + 1] = data
		P.size = o + #data
		return o
	end
	function P.done()
		table.sort(P.at, function(a, b) return a[1] < b[1] end)
		local out, pos = {}, 0
		for _, p in ipairs(P.at) do
			out[#out + 1] = string.sub(s, pos + 1, p[1])
			out[#out + 1] = p[2]
			pos = p[1] + #p[2]
		end
		out[#out + 1] = string.sub(s, pos + 1)
		for _, t in ipairs(P.tail) do out[#out + 1] = t end
		return table.concat(out)
	end
	return P
end

local function rowMatrix(s, o)          -- a 3x4 matrix of the file
	local t = {}
	for r = 0, 2 do
		t[r + 1] = {}
		for c = 0, 3 do t[r + 1][c + 1] = f32(s, o + (r * 4 + c) * 4) end
	end
	t[4] = { 0, 0, 0, 1 }
	return Matrix(t)
end

---------------------------------------------------------------------
-- The source model
---------------------------------------------------------------------
function B.Load(path)
	path = string.lower(path or "")
	local base = string.StripExtension(path)
	local mdl = file.Read(path, "GAME")
	local vvd = file.Read(base .. ".vvd", "GAME")
	local vtx = file.Read(base .. ".dx90.vtx", "GAME")
	if not mdl or not vvd or not vtx then return nil, "rgm_no_files" end
	if #mdl < 408 or string.sub(mdl, 1, 4) ~= "IDST" or string.sub(vvd, 1, 4) ~= "IDSV" or i32(vtx, 0) ~= 7 then return nil, "rgm_bad_files" end
	local ver = i32(mdl, 4)
	local bones = i32(mdl, 156)
	if ver < 44 or ver > 49 or bones < 1 or bones > 126 then return nil, "rgm_bad_files" end

	local src = { path = path, mdl = mdl, vvd = vvd, vtx = vtx, old = bones > 1 and bones or nil }
	local bone = i32(mdl, 160)
	src.pose = rowMatrix(mdl, bone + 96)          -- from the vertices to the bone
	-- a static prop is drawn with its bone at the origin, whatever the bone says
	src.static = floor(i32(mdl, 152) / 16) % 2 == 1
	src.bone0 = Matrix()
	if not src.static and not src.old then
		local e = ClientsideModel(path, RENDERGROUP_OTHER)
		if IsValid(e) then
			e:SetNoDraw(true)
			e:SetPos(vector_origin)
			e:SetAngles(angle_zero)
			e:SetupBones()
			local m = e:GetBoneMatrix(0)
			if m then src.bone0 = Matrix(m) end
			e:Remove()
		end
	end
	src.toModel = src.old and Matrix() or src.bone0 * src.pose

	-- the vertices, where the model is seen
	local start, tang = i32(vvd, 56), i32(vvd, 60)
	local n = floor(((tang > start and tang or #vvd) - start) / 48)
	local total = i32(vvd, 16)
	if i32(vvd, 48) == 0 then n = total end
	if n < 3 or start + n * 48 > #vvd then return nil, "rgm_bad_files" end
	src.n, src.start = n, start
	local X, Y, Z = {}, {}, {}
	local mn, mx = Vector(1e9, 1e9, 1e9), Vector(-1e9, -1e9, -1e9)
	for i = 0, n - 1 do
		local o = start + i * 48 + 16
		local v = src.toModel * Vector(f32(vvd, o), f32(vvd, o + 4), f32(vvd, o + 8))
		X[i], Y[i], Z[i] = v.x, v.y, v.z
		mn.x, mn.y, mn.z = math.min(mn.x, v.x), math.min(mn.y, v.y), math.min(mn.z, v.z)
		mx.x, mx.y, mx.z = math.max(mx.x, v.x), math.max(mx.y, v.y), math.max(mx.z, v.z)
	end
	src.X, src.Y, src.Z, src.mins, src.maxs = X, Y, Z, mn, mx

	-- a file with levels of detail keeps its vertices in another order than the meshes number them
	local map = {}
	local fix = i32(vvd, 48)
	if fix > 0 then
		local t, k = i32(vvd, 52), 0
		for f = 0, fix - 1 do
			local from, num = i32(vvd, t + f * 12 + 4), i32(vvd, t + f * 12 + 8)
			for j = 0, num - 1 do map[k] = from + j k = k + 1 end
		end
	else
		for i = 0, n - 1 do map[i] = i end
	end
	src.map = map

	-- every vertex of the strips, and the triangles of the finest level
	local strips, verts, tris, groups = {}, {}, {}, {}
	local ok, err = pcall(function()
		local bp, bpv = i32(mdl, 236), i32(vtx, 32)
		for b = 0, i32(mdl, 232) - 1 do
			local mb, vb = bp + b * 16, bpv + b * 8
			for m = 0, i32(mdl, mb + 4) - 1 do
				local mm, vm = mb + i32(mdl, mb + 12) + m * 148, vb + i32(vtx, vb + 4) + m * 8
				local first = i32(mdl, mm + 84) / 48
				for l = 0, i32(vtx, vm) - 1 do
					local vl = vm + i32(vtx, vm + 4) + l * 12
					for h = 0, i32(vtx, vl) - 1 do
						local base2 = first + i32(mdl, mm + i32(mdl, mm + 76) + h * 116 + 12)
						local vh = vl + i32(vtx, vl + 4) + h * 9
						for g = 0, i32(vtx, vh) - 1 do
							local sg = vh + i32(vtx, vh + 4) + g * 25
							local vo, io = sg + i32(vtx, sg + 4), sg + i32(vtx, sg + 12)
							local at, group = {}, { verts = {}, strips = {} }
							groups[#groups + 1] = group
							for v = 0, i32(vtx, sg) - 1 do
								local o = vo + v * 9
								local id = map[base2 + u16(vtx, o + 4)]
								at[v] = id
								verts[#verts + 1] = { o, id }
								group.verts[v + 1] = verts[#verts]
							end
							for st = 0, i32(vtx, sg + 16) - 1 do
								strips[#strips + 1] = sg + i32(vtx, sg + 20) + st * 27
								group.strips[st + 1] = strips[#strips]
							end
							if l == 0 and m == 0 then
								for st = 0, i32(vtx, sg + 16) - 1 do
									local so = sg + i32(vtx, sg + 20) + st * 27
									local cnt, off, list = i32(vtx, so), i32(vtx, so + 4), floor(u8(vtx, so + 18)) % 2 == 1
									local function idx(k) return at[u16(vtx, io + (off + k) * 2)] end
									if list then
										for k = 0, cnt - 3, 3 do tris[#tris + 1] = { idx(k), idx(k + 1), idx(k + 2) } end
									else
										for k = 0, cnt - 3 do tris[#tris + 1] = { idx(k), idx(k + 1), idx(k + 2) } end
									end
								end
							end
						end
					end
				end
			end
		end
	end)
	if not ok or #tris == 0 then return nil, "rgm_bad_files", err end
	src.strips, src.verts, src.tris, src.groups = strips, verts, tris, groups
	return src
end

---------------------------------------------------------------------
-- The model as solid cells: distances are measured inside of it, so that an arm hanging at the side
-- does not pull the hip, and the middle of a limb is known.
---------------------------------------------------------------------
local RES = 56

function B.Volume(src, step)
	step = step or function() end
	local size = src.maxs - src.mins
	local cell = math.max(size.x, size.y, size.z) / RES
	if cell <= 0 then return nil end
	local org = src.mins - Vector(1.5, 1.5, 1.5) * cell
	local nx, ny, nz = math.ceil(size.x / cell) + 3, math.ceil(size.y / cell) + 3, math.ceil(size.z / cell) + 3
	local sx, sy = 1, nx
	local sz = nx * ny
	local total = sz * nz
	local V = { cell = cell, org = org, nx = nx, ny = ny, nz = nz, total = total }
	local X, Y, Z = src.X, src.Y, src.Z
	local skin = {}
	local function put(x, y, z)
		skin[floor((x - org.x) / cell) + floor((y - org.y) / cell) * sy + floor((z - org.z) / cell) * sz] = true
	end
	for t, tri in ipairs(src.tris) do
		local a, b, c = tri[1], tri[2], tri[3]
		if a and b and c and X[a] and X[b] and X[c] then
			local ux, uy, uz = X[b] - X[a], Y[b] - Y[a], Z[b] - Z[a]
			local vx, vy, vz = X[c] - X[a], Y[c] - Y[a], Z[c] - Z[a]
			local wx, wy, wz = vx - ux, vy - uy, vz - uz
			local long = math.sqrt(math.max(ux * ux + uy * uy + uz * uz, vx * vx + vy * vy + vz * vz, wx * wx + wy * wy + wz * wz))
			local k = math.max(math.ceil(long / (cell * 0.6)), 1)
			for i = 0, k do
				for j = 0, k - i do
					local p, q = i / k, j / k
					put(X[a] + ux * p + vx * q, Y[a] + uy * p + vy * q, Z[a] + uz * p + vz * q)
				end
			end
			if k > 20 then step() end
		end
		if t % 200 == 0 then step(0.1) end
	end
	-- the air around, from a corner; what it does not reach is the model
	local air, queue, head = { [0] = true }, { 0 }, 1
	local around = { sx, -sx, sy, -sy, sz, -sz }
	while queue[head] do
		local c = queue[head]
		head = head + 1
		local x, y, z = c % nx, floor(c / nx) % ny, floor(c / sz)
		for d = 1, 6 do
			if not ((d == 1 and x == nx - 1) or (d == 2 and x == 0) or (d == 3 and y == ny - 1) or (d == 4 and y == 0) or (d == 5 and z == nz - 1) or (d == 6 and z == 0)) then
				local o = c + around[d]
				if not air[o] and not skin[o] then air[o] = true queue[#queue + 1] = o end
			end
		end
		if head % 2000 == 0 then step(0.3) end
	end
	-- how deep a cell lies under the surface, in cells
	local depth, list = {}, {}
	for c = 0, total - 1 do
		if not air[c] then
			list[#list + 1] = c
			if skin[c] then depth[c] = 1 end
		end
	end
	queue, head = {}, 1
	for c in pairs(depth) do queue[#queue + 1] = c end
	while queue[head] do
		local c = queue[head]
		head = head + 1
		for d = 1, 6 do
			local o = c + around[d]
			if not air[o] and not depth[o] and o >= 0 and o < total then depth[o] = depth[c] + 1 queue[#queue + 1] = o end
		end
		if head % 2000 == 0 then step(0.4) end
	end
	V.depth, V.list = depth, list
	-- the 26 cells around and how far they are
	V.near = {}
	for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do
		if x ~= 0 or y ~= 0 or z ~= 0 then V.near[#V.near + 1] = { x + y * sy + z * sz, math.sqrt(x * x + y * y + z * z) } end
	end end end
	function V.at(p) return floor((p.x - org.x) / cell) + floor((p.y - org.y) / cell) * sy + floor((p.z - org.z) / cell) * sz end
	function V.pos(c) return org + Vector(c % nx + 0.5, floor(c / nx) % ny + 0.5, floor(c / sz) + 0.5) * cell end
	-- the cell of the model nearest to a point
	function V.snap(p)
		local x = math.Clamp(floor((p.x - org.x) / cell), 0, nx - 1)
		local y = math.Clamp(floor((p.y - org.y) / cell), 0, ny - 1)
		local z = math.Clamp(floor((p.z - org.z) / cell), 0, nz - 1)
		local c = x + y * sy + z * sz
		if depth[c] then return c end
		for r = 1, 8 do
			local best, bd
			for dx = -r, r do for dy = -r, r do for dz = -r, r do
				if math.max(math.abs(dx), math.abs(dy), math.abs(dz)) == r then
					local ax, ay, az = x + dx, y + dy, z + dz
					if ax >= 0 and ay >= 0 and az >= 0 and ax < nx and ay < ny and az < nz then
						local o, d = ax + ay * sy + az * sz, dx * dx + dy * dy + dz * dz
						if depth[o] and (not bd or d < bd) then best, bd = o, d end
					end
				end
			end end end
			if best then return best end
		end
	end
	return V
end

-- distances through the model from the cells of seeds ({ [cell] = start }); cost(cell) — how dear a
-- cell is (nil: plain length). Returns the distances in cells and where each was reached from.
function B.Spread(V, seeds, cost, step)
	step = step or function() end
	local depth, near = V.depth, V.near
	local dist, from = {}, {}
	local heap, hk, n = {}, {}, 0
	local function push(c, k)
		n = n + 1
		local i = n
		while i > 1 do
			local p = floor(i / 2)
			if hk[p] <= k then break end
			heap[i], hk[i] = heap[p], hk[p]
			i = p
		end
		heap[i], hk[i] = c, k
	end
	local function pop()
		local c, k = heap[1], hk[1]
		local lc, lk = heap[n], hk[n]
		n = n - 1
		local i = 1
		while true do
			local j = i * 2
			if j > n then break end
			if j < n and hk[j + 1] < hk[j] then j = j + 1 end
			if hk[j] >= lk then break end
			heap[i], hk[i] = heap[j], hk[j]
			i = j
		end
		heap[i], hk[i] = lc, lk
		return c, k
	end
	for c, d in pairs(seeds) do
		if depth[c] then dist[c] = d push(c, d) end
	end
	local count = 0
	while n > 0 do
		local c, k = pop()
		if k <= dist[c] then
			for i = 1, 26 do
				local e = near[i]
				local o = c + e[1]
				if depth[o] then
					local d = k + e[2] * (cost and cost(o) or 1)
					if not dist[o] or d < dist[o] - 1e-9 then
						dist[o], from[o] = d, c
						push(o, d)
					end
				end
			end
		end
		count = count + 1
		if count % 500 == 0 then step() end
	end
	return dist, from
end

---------------------------------------------------------------------
-- Weights
---------------------------------------------------------------------
-- what a bone holds: the way from its joint to each child, or to its own tip
local function segments(joints, i)
	local j, out = joints[i], {}
	for _, k in ipairs(joints) do
		if k.parent == i then out[#out + 1] = { j.pos, k.pos } end
	end
	if j.tip then out[#out + 1] = { j.pos, j.tip } end
	if #out == 0 then out[1] = { j.pos, j.pos } end
	return out
end
B.Segments = segments

-- soft: 0 — sharp folds, 1 — wide ones. Returns { [vertex] = { bone, weight, bone, weight, … } }, up to 3
function B.Weights(src, V, joints, soft, step)
	step = step or function() end
	local cell = V.cell
	local fields = {}
	for i = 1, #joints do
		local seeds = {}
		for _, s in ipairs(segments(joints, i)) do
			local len = s[1]:Distance(s[2])
			local k = math.max(math.ceil(len / (cell * 0.5)), 1)
			for t = 0, k do
				local p = LerpVector(t / k, s[1], s[2])
				local c = V.snap(p)
				if c then seeds[c] = math.min(seeds[c] or 1e9, V.pos(c):Distance(p) / cell) end
			end
		end
		fields[i] = B.Spread(V, seeds, nil, step)
		step(i / #joints * 0.8)
	end
	local pow = Lerp(math.Clamp(soft or 0.5, 0, 1), 9, 2.5)
	local X, Y, Z = src.X, src.Y, src.Z
	local out = {}
	for v = 0, src.n - 1 do
		local p = Vector(X[v], Y[v], Z[v])
		local c = V.snap(p)
		local best = {}
		for i = 1, #joints do
			local d = c and fields[i][c]
			-- the real distance to the bone refines the one counted in cells
			local near = 1e9
			for _, s in ipairs(segments(joints, i)) do near = math.min(near, (util.DistanceToLine(s[1], s[2] == s[1] and s[1] + Vector(0, 0, 0.001) or s[2], p))) end
			near = near / cell
			d = d and math.max(d, near) * 0.5 + near * 0.5 or near * 3 + 40          -- a piece apart: the nearest bone
			if #best < 3 or d < best[3][1] then
				best[#best + 1] = { d, i }
				table.sort(best, function(a, b) return a[1] < b[1] end)
				best[4] = nil
			end
		end
		local d0 = math.max(best[1][1], 0.35)
		local sum, w = 0, {}
		for k, b in ipairs(best) do
			w[k] = (d0 / math.max(b[1], 0.35)) ^ pow
			if w[k] < 0.03 then w[k] = 0 end
			sum = sum + w[k]
		end
		local r = {}
		for k, b in ipairs(best) do
			if w[k] > 0 then r[#r + 1] = b[2] r[#r + 1] = w[k] / sum end
		end
		out[v] = r
		if v % 100 == 0 then step(0.8 + 0.2 * v / src.n) end
	end
	return out
end

---------------------------------------------------------------------
-- The new files
---------------------------------------------------------------------
-- where a bone stands: its X axis along the bone, as the game's own skeletons
local function frames(joints)
	local out = {}
	for i, j in ipairs(joints) do
		local to = j.tip
		local kids = {}
		for _, k in ipairs(joints) do if k.parent == i then kids[#kids + 1] = k end end
		if #kids > 0 then
			to = Vector()
			for _, k in ipairs(kids) do to = to + k.pos / #kids end
		end
		local dir = to and to - j.pos or Vector()
		if dir:LengthSqr() < 0.0001 and j.parent then dir = j.pos - joints[j.parent].pos end
		if dir:LengthSqr() < 0.0001 then dir = Vector(0, 0, 1) end
		local m = Matrix()
		m:SetTranslation(j.pos)
		m:SetAngles(dir:Angle())
		out[i] = m
	end
	return out
end

local function quat(a)
	local p, y, r = math.rad(a.p) / 2, math.rad(a.y) / 2, math.rad(a.r) / 2
	local sp, cp, sy, cy, sr, cr = math.sin(p), math.cos(p), math.sin(y), math.cos(y), math.sin(r), math.cos(r)
	return sr * cp * cy - cr * sp * sy, cr * sp * cy + sr * cp * sy, cr * cp * sy - sr * sp * cy, cr * cp * cy + sr * sp * sy
end

-- o: the offset of the bone in the file, strings of it lie at absolute offsets
local function boneData(o, nameAt, propAt, parent, localM, poseM, body)
	local p, a = localM:GetTranslation(), localM:GetAngles()
	local t = { w32(nameAt - o), w32(parent), string.rep("\255", 24), wf(p.x), wf(p.y), wf(p.z) }
	local qx, qy, qz, qw = quat(a)
	t[#t + 1] = wf(qx) .. wf(qy) .. wf(qz) .. wf(qw)
	t[#t + 1] = wf(math.rad(a.r)) .. wf(math.rad(a.p)) .. wf(math.rad(a.y))
	t[#t + 1] = string.rep("\0", 24)
	for r = 1, 3 do for c = 1, 4 do t[#t + 1] = wf(poseM:GetField(r, c)) end end
	t[#t + 1] = wf(0) .. wf(0) .. wf(0) .. wf(1)
	t[#t + 1] = w32(0x0007FF00) .. w32(0) .. w32(0) .. w32(body or 0) .. w32(propAt - o) .. w32(1) .. string.rep("\0", 32)
	return table.concat(t)
end

local function buildMdl(src, joints, name)
	local s = src.mdl
	local P = patcher(s)
	local n = #joints + 1                  -- the model's own bone stays the first one and carries the rest
	local bone0 = i32(s, 160)
	local first = bone0 + i32(s, bone0)
	local own = string.match(s, "^[^%z]*", first + 1)
	local names = { own }
	for i, j in ipairs(joints) do names[i + 1] = j.name end
	local nameAt = {}
	for i, t in ipairs(names) do nameAt[i] = P.add(t .. "\0") end
	local prop = P.add("default\0")
	local world = frames(joints)
	local o = P.add("")
	local data = {}
	data[1] = boneData(o, nameAt[1], prop, -1, src.bone0, src.pose)
	for i, j in ipairs(joints) do
		local up = j.parent and world[j.parent] or src.bone0
		data[i + 1] = boneData(o + i * 216, nameAt[i + 1], prop, j.parent or 0, up:GetInverseTR() * world[i], world[i]:GetInverseTR() * src.toModel)
	end
	P.add(table.concat(data))
	-- the bones sorted by their names: the game looks them up in this table
	local order = {}
	for i = 1, n do order[i] = i end
	table.sort(order, function(a, b) return string.lower(names[a]) < string.lower(names[b]) end)
	local tab = {}
	for i = 1, n do tab[i] = char(order[i] - 1) end
	local table0 = P.add(table.concat(tab))

	local file0 = "gmfm_rigs/" .. name .. ".mdl"
	P.set(12, file0 .. string.rep("\0", 64 - #file0))
	local flags = i32(s, 152)
	if src.static then flags = flags - 16 end
	P.set(152, w32(flags))
	P.set(156, w32(n) .. w32(o))
	P.set(364, w32(table0))
	-- the animations say nothing of the bones: all of them stand as the skeleton does
	local none = P.add("\255\0\0\0")
	for a = 0, i32(s, 180) - 1 do
		local d = i32(s, 184) + a * 100
		P.set(d + 52, w32(0) .. w32(none - d))
		P.set(d + 80, w32(0) .. w32(0) .. w32(0) .. w32(0))
	end
	local weights = P.add(string.rep(wf(1), n))
	for q = 0, i32(s, 188) - 1 do
		local d = i32(s, 192) + q * 212
		P.set(d + 156, w32(weights - d))
	end
	-- the same bones in another layout: left out, the game does without
	local h2 = i32(s, 400)
	if h2 > 0 and h2 + 20 <= #s then P.set(h2 + 16, w32(0)) end
	P.set(76, w32(P.size))
	return P.done()
end

local function buildVvd(src, weights)
	local P = patcher(src.vvd)
	for v = 0, src.n - 1 do
		local r = weights[v]
		local k = #r / 2
		P.set(src.start + v * 48, wf(r[2] or 0) .. wf(r[4] or 0) .. wf(r[6] or 0) .. char(r[1] or 0, r[3] or 0, r[5] or 0, k))
	end
	return P.done()
end

local function buildVtx(src, joints, weights)
	local P = patcher(src.vtx)
	local n = #joints + 1
	P.set(8, w16(53) .. w16(9) .. w32(3))
	for _, v in ipairs(src.verts) do
		local r = weights[v[2]]
		P.set(v[1], char(0, 1, 2, #r / 2))
		P.set(v[1] + 6, char(r[1] or 0, r[3] or 0, r[5] or 0))
	end
	local t = {}
	for i = 0, n - 1 do t[#t + 1] = w32(i) .. w32(i) end
	local change = P.add(table.concat(t))
	for _, o in ipairs(src.strips) do
		P.set(o + 16, w16(3))
		P.set(o + 19, w32(n) .. w32(change - o))
	end
	return P.done()
end

local function gma(title, files)
	local t = { "GMAD\3", string.rep("\0", 8), w32(os.time()), string.rep("\0", 4), "\0", title, "\0", "{}\0", "GM:FM\0", w32(1) }
	for i, f in ipairs(files) do t[#t + 1] = w32(i) .. f[1] .. "\0" .. w32(#f[2]) .. w32(0) .. w32(tonumber(util.CRC(f[2]))) end
	t[#t + 1] = w32(0)
	for _, f in ipairs(files) do t[#t + 1] = f[2] end
	local s = table.concat(t)
	return s .. w32(tonumber(util.CRC(s)))
end

function B.Build(src, joints, weights, name)
	local base = "models/gmfm_rigs/" .. name
	local w = {}
	-- the bones of the joints stand after the model's own one
	local vvd, vtx = buildVvd(src, weights), buildVtx(src, joints, weights)
	local out = gma("GM:FM rig " .. name, { { base .. ".mdl", buildMdl(src, joints, name) }, { base .. ".vvd", vvd }, { base .. ".dx90.vtx", vtx } })
	file.CreateDir("speditor")
	file.CreateDir(DIR)
	file.Write(DIR .. "/" .. name .. ".dat", out)
	return base .. ".mdl", DIR .. "/" .. name .. ".dat"
end

---------------------------------------------------------------------
-- Own bones in a model that has a skeleton (user's request): a tail, hair, a cloak. The first src.old of
-- joints are its own bones, they stay as they are, with the physics and the animations; the rest are new.
---------------------------------------------------------------------
-- how the vertices stand while the model has no pose, and the bones with them
function B.OldJoints(src)
	local out = {}
	for i = 0, src.old - 1 do
		local o = i32(src.mdl, 160) + i * 216
		local m = rowMatrix(src.mdl, o + 96):GetInverseTR()
		local up = i32(src.mdl, o + 4)
		out[i + 1] = { name = string.match(src.mdl, "^[^%z]*", o + i32(src.mdl, o) + 1), parent = up >= 0 and up + 1 or nil,
			pos = m:GetTranslation(), bind = m, old = true }
	end
	return out
end

-- what the new bones take along: { [vertex] = { share, bone, weight, bone, weight, … } }, bones as joints
-- are numbered, the weights of one vertex make 1. reach — how far from the bone, times the thickness there
function B.Reach(src, V, joints, reach, soft, step)
	step = step or function() end
	reach, soft = reach or 1, math.Clamp(soft or 0.5, 0, 1)
	local cell, list = V.cell, {}
	for i = src.old + 1, #joints do
		local j, seeds, deep = joints[i], {}, {}
		local segs = segments(joints, i)
		for _, s in ipairs(segs) do
			local k = math.max(math.ceil(s[1]:Distance(s[2]) / (cell * 0.5)), 1)
			for t = 0, k do
				local p = LerpVector(t / k, s[1], s[2])
				local c = V.snap(p)
				if c then
					seeds[c] = math.min(seeds[c] or 1e9, V.pos(c):Distance(p) / cell)
					deep[#deep + 1] = V.depth[c]
				end
			end
		end
		table.sort(deep)
		local r = ((deep[math.ceil(#deep / 2)] or 1) * 1.2 + 0.8) * cell * reach
		local dir
		if j.parent and joints[j.parent].old and segs[1][1]:DistToSqr(segs[1][2]) > 0.0001 then dir = (segs[1][2] - segs[1][1]):GetNormalized() end
		list[#list + 1] = { i = i, pos = j.pos, segs = segs, r = r, dir = dir, far = r * (1.25 + soft), field = B.Spread(V, seeds, nil, step) }
		step(#list / (#joints - src.old) * 0.6)
	end
	local pow = Lerp(soft, 9, 2.5)
	local X, Y, Z, out = src.X, src.Y, src.Z, {}
	for v = 0, src.n - 1 do
		local p, best, share, c, seen = Vector(X[v], Y[v], Z[v]), nil, 0, nil, false
		for _, b in ipairs(list) do
			local d = 1e9
			for _, s in ipairs(b.segs) do d = math.min(d, (util.DistanceToLine(s[1], s[2] == s[1] and s[1] + Vector(0, 0, 0.001) or s[2], p))) end
			if d < b.far then
				if not seen then c, seen = V.snap(p), true end
				-- near, but the way through the body is long: another part of it
				local g = c and b.field[c] and b.field[c] * cell
				if g and g > d * 1.5 + cell * 4 then d = g end
				local s = 1 - math.Clamp((d - b.r) / (b.r * (0.25 + soft)), 0, 1)
				s = s * s * (3 - 2 * s)
				-- what lies behind the beginning of the first bone stays with the body
				if b.dir then s = s * math.Clamp(1 + (p - b.pos):Dot(b.dir) / (b.r * 0.6), 0, 1) end
				if s > 0.01 then
					best = best or {}
					best[#best + 1] = { math.max(d / b.r, 0.05), b.i }
					share = math.max(share, s)
				end
			end
		end
		if best then
			table.sort(best, function(a, b) return a[1] < b[1] end)
			local sum, w = 0, {}
			for k = 1, math.min(#best, 3) do
				w[k] = (best[1][1] / best[k][1]) ^ pow
				if w[k] < 0.03 then w[k] = 0 end
				sum = sum + w[k]
			end
			local r = { share }
			for k = 1, #w do if w[k] > 0 then r[#r + 1] = best[k][2] r[#r + 1] = w[k] / sum end end
			out[v] = r
		end
		if v % 200 == 0 then step(0.6 + 0.4 * v / src.n) end
	end
	return out
end

---------------------------------------------------------------------
-- The painted areas (user's request): joint.area = { [vertex] = how much of it goes with the bone, 0…1 },
-- joint.only — the bone takes nothing but what is painted. What is not painted is worked out as before.
---------------------------------------------------------------------
-- the bones of a vertex as one row { bone, weight, … } of the sum 1; bone 0 — those the model had
function B.Row(src, auto, v)
	local t = auto and auto[v]
	if not src.old then return t or {} end
	if not t then return { 0, 1 } end
	local r = { 0, 1 - t[1] }
	for k = 2, #t, 2 do r[k + 1], r[k + 2] = t[k], t[k + 1] * t[1] end
	return r
end

function B.PaintedJoints(joints)
	local out = {}
	for i, j in ipairs(joints) do if not j.old and (j.only or j.area and next(j.area) ~= nil) then out[#out + 1] = i end end
	return out
end

-- row with the painted shares in it; the other bones keep their proportions in what is left
function B.Mix(src, joints, painted, row, v)
	local fixed, fs
	for _, i in ipairs(painted) do
		local j = joints[i]
		local a = j.area and j.area[v] or j.only and 0 or nil
		if a then
			fixed = fixed or {}
			fixed[i], fs = a, (fs or 0) + a
		end
	end
	if not fixed then return row end
	local out, rest, k0 = {}, 0, fs > 1 and 1 / fs or 1
	for i, a in pairs(fixed) do if a > 0.004 then out[#out + 1] = i out[#out + 1] = a * k0 end end
	local left = 1 - math.min(fs, 1)
	if left < 0.004 then return out end
	for k = 1, #row, 2 do if not fixed[row[k]] then rest = rest + row[k + 1] end end
	if rest > 0.004 then
		for k = 1, #row, 2 do if not fixed[row[k]] then out[#out + 1] = row[k] out[#out + 1] = row[k + 1] / rest * left end end
		return out
	end
	-- nobody else holds it: the bones of the model, or the nearest bone above that may take it
	local heir = src.old and 0 or nil
	if not heir then
		for k = 1, #row, 2 do
			local up = joints[row[k]] and joints[row[k]].parent
			while up and fixed[up] do up = joints[up].parent end
			if up then heir = up break end
		end
	end
	if not heir then for i in ipairs(joints) do if not fixed[i] then heir = i break end end end
	if heir then
		out[#out + 1] = heir
		out[#out + 1] = left
	elseif fs > 0.004 then
		for k = 2, #out, 2 do out[k] = out[k] / fs end
	else
		return row
	end
	return out
end

-- what B.Weights or B.Reach found, with the painted areas; the same kind of table
function B.Paint(src, auto, joints, step)
	local painted = B.PaintedJoints(joints)
	if #painted == 0 then return auto end
	local out = {}
	for v = 0, src.n - 1 do
		local row = B.Row(src, auto, v)
		local r = B.Mix(src, joints, painted, row, v)
		if r == row then
			out[v] = auto[v]
		else
			local all = {}
			for k = 1, #r, 2 do all[#all + 1] = { r[k], r[k + 1] } end
			table.sort(all, function(a, b) return a[2] > b[2] end)
			local t, sum = {}, 0
			if src.old then
				local own = 0
				for _, a in ipairs(all) do if a[1] ~= 0 and own < 3 then own, sum = own + 1, sum + a[2] t[#t + 1] = a end end
				if sum > 0.01 then
					local q = { math.min(sum, 1) }
					for _, a in ipairs(t) do q[#q + 1] = a[1] q[#q + 1] = a[2] / sum end
					out[v] = q
				end
			else
				for k = 1, math.min(#all, 3) do sum = sum + all[k][2] end
				for k = 1, math.min(#all, 3) do t[#t + 1] = all[k][1] t[#t + 1] = all[k][2] / sum end
				out[v] = t
			end
		end
		if step and v % 500 == 0 then step() end
	end
	return out
end

-- an area as a short text for the recipe, and back
function B.AreaText(j)
	local t = {}
	for v, a in SortedPairs(j.area or {}) do t[#t + 1] = v .. ":" .. math.Round(a * 100) end
	return #t > 0 and table.concat(t, " ") or nil
end
function B.AreaRead(s, n)
	if not isstring(s) then return nil end
	local t = {}
	for v, a in string.gmatch(s, "(%d+):(%d+)") do
		v = tonumber(v)
		if v < n then t[v] = math.Clamp(tonumber(a) / 100, 0, 1) end
	end
	return next(t) ~= nil and t or nil
end

-- the first triangle on a ray: how far it is, and its number
function B.Hit(src, o, d)
	local X, Y, Z, tris = src.X, src.Y, src.Z, src.tris
	local ox, oy, oz, dx, dy, dz = o.x, o.y, o.z, d.x, d.y, d.z
	local best, which
	for n = 1, #tris do
		local t = tris[n]
		local a, b, c = t[1], t[2], t[3]
		local ax, ay, az = X[a], Y[a], Z[a]
		local ux, uy, uz = X[b] - ax, Y[b] - ay, Z[b] - az
		local vx, vy, vz = X[c] - ax, Y[c] - ay, Z[c] - az
		local px, py, pz = dy * vz - dz * vy, dz * vx - dx * vz, dx * vy - dy * vx
		local det = ux * px + uy * py + uz * pz
		if det > 1e-9 or det < -1e-9 then
			local sx, sy, sz = ox - ax, oy - ay, oz - az
			local u = (sx * px + sy * py + sz * pz) / det
			if u >= 0 and u <= 1 then
				local qx, qy, qz = sy * uz - sz * uy, sz * ux - sx * uz, sx * uy - sy * ux
				local w = (dx * qx + dy * qy + dz * qz) / det
				if w >= 0 and u + w <= 1 then
					local f = (vx * qx + vy * qy + vz * qz) / det
					if f > 0 and (not best or f < best) then best, which = f, n end
				end
			end
		end
	end
	return best, which
end

-- the bones and weights of a vertex: { bone, weight, … } as the files number them
local function oldRow(src, v)
	local o, r = src.start + v * 48, {}
	for k = 0, math.Clamp(u8(src.vvd, o + 15), 1, 3) - 1 do r[#r + 1] = u8(src.vvd, o + 12 + k) r[#r + 1] = f32(src.vvd, o + k * 4) end
	return r
end

local function blend(old, take)
	local all = {}
	for k = 1, #old, 2 do all[#all + 1] = { old[k], old[k + 1] * (1 - take[1]) } end
	for k = 2, #take, 2 do all[#all + 1] = { take[k] - 1, take[k + 1] * take[1] } end
	table.sort(all, function(a, b) return a[2] > b[2] end)
	local sum, r = 0, {}
	for k = 1, math.min(#all, 3) do if all[k][2] > 0.005 then sum = sum + all[k][2] end end
	for k = 1, math.min(#all, 3) do if all[k][2] > 0.005 then r[#r + 1] = all[k][1] r[#r + 1] = all[k][2] / sum end end
	return r
end

local ANY = 0x0007FF00               -- a bone somebody uses: the game works out no other

local function extendMdl(src, joints, name)
	local s, n0, n = src.mdl, src.old, #joints
	local P = patcher(s)
	local o0 = i32(s, 160)
	local nameAt, root, used = {}, {}, {}
	for i = n0 + 1, n do
		nameAt[i] = P.add(joints[i].name .. "\0")
		local up = joints[i].parent
		root[i] = up <= n0 and up or root[up]
		local b, guard = root[i], 0
		while b and guard < 256 do used[b] = true b, guard = joints[b].parent, guard + 1 end
	end
	-- the frames of the new ones: along the bone; the children are all new
	local world = {}
	for i = 1, n0 do world[i] = joints[i].bind end
	for i = n0 + 1, n do
		local j, to, k = joints[i], Vector(), 0
		for q = i + 1, n do if joints[q].parent == i then to, k = to + joints[q].pos, k + 1 end end
		local dir = (k > 0 and to / k or j.tip or j.pos) - j.pos
		if dir:LengthSqr() < 0.0001 then dir = j.pos - joints[j.parent].pos end
		if dir:LengthSqr() < 0.0001 then dir = Vector(0, 0, 1) end
		local m = Matrix()
		m:SetTranslation(j.pos)
		m:SetAngles(dir:Angle())
		world[i] = m
	end
	local o = P.add("")
	local data, move = {}, o0 - o
	for i = 1, n0 do
		local b = o0 + (i - 1) * 216
		local raw = string.sub(s, b + 1, b + 216)
		-- what the bone points at stays where it was
		local function field(at, v) raw = string.sub(raw, 1, at) .. w32(v) .. string.sub(raw, at + 5) end
		for _, at in ipairs({ 0, 168, 176 }) do
			local v = i32(raw, at)
			if v ~= 0 then field(at, v + move) end
		end
		if used[i] then field(160, bit.bor(i32(raw, 160), ANY)) end
		data[i] = raw
	end
	for i = n0 + 1, n do
		local up = o0 + (root[i] - 1) * 216
		local prop = i32(s, up + 176)
		data[i] = boneData(o + (i - 1) * 216, nameAt[i], prop ~= 0 and up + prop or nameAt[i], joints[i].parent - 1,
			world[joints[i].parent]:GetInverseTR() * world[i], world[i]:GetInverseTR(), i32(s, up + 172))
	end
	P.add(table.concat(data))
	local order, tab = {}, {}
	for i = 1, n do order[i] = i end
	table.sort(order, function(a, b)
		local x, y = string.lower(joints[a].name), string.lower(joints[b].name)
		if x ~= y then return x < y end
		return a < b
	end)
	for i = 1, n do tab[i] = char(order[i] - 1) end
	local table0 = P.add(table.concat(tab))
	local file0 = "gmfm_rigs/" .. name .. ".mdl"
	P.set(12, file0 .. string.rep("\0", 64 - #file0))
	P.set(156, w32(n) .. w32(o))
	P.set(364, w32(table0))
	-- an animation of a part of the body has a share for every bone: a new one goes with its parent
	local lists = {}
	for q = 0, i32(s, 188) - 1 do
		local d = i32(s, 192) + q * 212
		local at = d + i32(s, d + 156)
		if not lists[at] then
			local t = { string.sub(s, at + 1, at + n0 * 4) }
			for i = n0 + 1, n do t[#t + 1] = string.sub(s, at + (root[i] - 1) * 4 + 1, at + root[i] * 4) end
			lists[at] = P.add(table.concat(t))
		end
		P.set(d + 156, w32(lists[at] - d))
	end
	local h2 = i32(s, 400)
	if h2 > 0 and h2 + 24 <= #s then
		P.set(h2 + 16, w32(0))
		if i32(s, h2 + 20) ~= 0 then P.set(h2 + 20, w32(P.add(file0 .. "\0") - h2)) end
	end
	P.set(76, w32(P.size))
	return P.done()
end

local STRIP_BONES = 53

local function extendVtx(src, rows)
	local P = patcher(src.vtx)
	for _, g in ipairs(src.groups) do
		local touched = false
		for _, v in ipairs(g.verts) do if rows[v[2]] then touched = true break end end
		if touched then
			-- each strip by itself when they share no vertices
			local parts, sum = {}, 0
			for _, so in ipairs(g.strips) do
				local num, off = i32(src.vtx, so + 8), i32(src.vtx, so + 12)
				sum = sum + num
				parts[#parts + 1] = { strips = { so }, from = off + 1, to = off + num }
			end
			if sum ~= #g.verts then parts = { { strips = g.strips, from = 1, to = #g.verts } } end
			for _, part in ipairs(parts) do
				local count, kinds, row = {}, 0, {}
				for k = part.from, part.to do
					local id = g.verts[k][2]
					local r = rows[id] or oldRow(src, id)
					row[k] = r
					for q = 1, #r, 2 do
						if not count[r[q]] then count[r[q]], kinds = 0, kinds + 1 end
						count[r[q]] = count[r[q]] + 1
					end
				end
				-- more bones than the card takes at once: the rarest go with the ones above them
				local instead = {}
				while kinds > STRIP_BONES do
					local rare
					for b, c in pairs(count) do
						if b < src.old and (not rare or c < count[rare]) then
							local up = i32(src.mdl, i32(src.mdl, 160) + b * 216 + 4)
							while up >= 0 and not count[up] do up = i32(src.mdl, i32(src.mdl, 160) + up * 216 + 4) end
							if up >= 0 then rare, instead[b] = b, up end
						end
					end
					if not rare then break end
					count[instead[rare]] = count[instead[rare]] + count[rare]
					count[rare], kinds = nil, kinds - 1
				end
				local slot, t, n = {}, {}, 0
				for b in SortedPairs(count) do slot[b] = n t[#t + 1] = w32(n) .. w32(b) n = n + 1 end
				local function slotOf(b)
					while b and not slot[b] do b = instead[b] end
					return slot[b or -1] or 0
				end
				for k = part.from, part.to do
					local r, o = row[k], g.verts[k][1]
					P.set(o, char(0, 1, 2, #r / 2))
					P.set(o + 6, char(slotOf(r[1]), r[3] and slotOf(r[3]) or 0, r[5] and slotOf(r[5]) or 0))
				end
				local change = P.add(table.concat(t))
				for _, so in ipairs(part.strips) do
					P.set(so + 16, w16(3))
					P.set(so + 19, w32(n) .. w32(change - so))
				end
			end
		end
	end
	return P.done()
end

function B.Extend(src, joints, take, name)
	local rows = {}
	local P = patcher(src.vvd)
	for v, t in pairs(take) do
		local r = blend(oldRow(src, v), t)
		rows[v] = r
		P.set(src.start + v * 48, wf(r[2] or 0) .. wf(r[4] or 0) .. wf(r[6] or 0) .. char(r[1] or 0, r[3] or 0, r[5] or 0, #r / 2))
	end
	local base = "models/gmfm_rigs/" .. name
	local files = { { base .. ".mdl", extendMdl(src, joints, name) }, { base .. ".vvd", P.done() }, { base .. ".dx90.vtx", extendVtx(src, rows) } }
	local phy = file.Read(string.StripExtension(src.path) .. ".phy", "GAME")
	if phy then files[#files + 1] = { base .. ".phy", phy } end
	file.CreateDir("speditor")
	file.CreateDir(DIR)
	file.Write(DIR .. "/" .. name .. ".dat", gma("GM:FM rig " .. name, files))
	return base .. ".mdl", DIR .. "/" .. name .. ".dat"
end

---------------------------------------------------------------------
-- A skeleton from the shape. From the thickest place the farthest tips are looked for one after
-- another, each way kept in the middle of the body; where the ways part are the joints of the trunk.
---------------------------------------------------------------------
local function ways(V, most, step)
	local depth = V.depth
	local mid, deep = Vector(), 1
	for _, c in ipairs(V.list) do
		mid = mid + V.pos(c)
		if depth[c] > deep then deep = depth[c] end
	end
	mid = mid / #V.list
	local root, rs
	for _, c in ipairs(V.list) do
		local s = depth[c] - V.pos(c):Distance(mid) / V.cell * 0.15
		if not rs or s > rs then root, rs = c, s end
	end
	local dear = function(c) return (deep / depth[c]) ^ 1.3 end
	local out, owner, longest = {}, { [root] = { 0, 1 } }, nil
	for k = 1, most do
		local seeds, seeds0 = {}, {}
		for c in pairs(owner) do seeds[c], seeds0[c] = -depth[c], 0 end
		local dist = B.Spread(V, seeds, nil, step)
		local tip, far
		for c, d in pairs(dist) do if not far or d > far then tip, far = c, d end end
		longest = longest or far
		if not tip or far < math.max(longest * 0.16, 3) then break end
		local _, from = B.Spread(V, seeds0, dear, step)
		local back, c = {}, tip
		while c do back[#back + 1] = c c = from[c] end
		local w = { from = owner[back[#back]], cells = {}, p = {}, len = { 0 }, thick = 0 }
		for i = #back, 1, -1 do w.cells[#w.cells + 1] = back[i] end
		for i, o in ipairs(w.cells) do
			owner[o] = owner[o] or { k, i }
			w.thick = w.thick + depth[o] / #w.cells
			local p, n = Vector(), 0
			for j = math.max(i - 2, 1), math.min(i + 2, #w.cells) do p, n = p + V.pos(w.cells[j]), n + 1 end
			w.p[i] = p / n
			if i > 1 then w.len[i] = w.len[i - 1] + w.p[i]:Distance(w.p[i - 1]) / V.cell end
		end
		w.p[#w.p] = V.pos(tip)
		out[k] = w
		step(k / most)
	end
	return out, V.pos(root), longest or 1, depth[root]
end

local function along(w, a)          -- the point at the length a of a way
	for i = 2, #w.p do
		if w.len[i] >= a then
			local d = w.len[i] - w.len[i - 1]
			return LerpVector(d > 0 and (a - w.len[i - 1]) / d or 1, w.p[i - 1], w.p[i])
		end
	end
	return w.p[#w.p]
end

function B.AutoShape(src, V, step)
	local W, root, longest, rootDeep = ways(V, 12, step or function() end)
	local joints, limbs, spine = { { name = "root", pos = root } }, 0, 0
	local function add(name, parent, pos, tip, ik)
		if #joints >= B.MAX_BONES then return parent end
		joints[#joints + 1] = { name = name, parent = parent, pos = pos, tip = tip, ik = ik }
		return #joints
	end
	local function go(k, parent)
		local w = W[k]
		local kids = {}
		for j = k + 1, #W do
			if W[j].from and W[j].from[1] == k then kids[#kids + 1] = j end
		end
		table.sort(kids, function(a, b) return W[a].from[2] < W[b].from[2] end)
		local cur, last = parent, 0
		for _, j in ipairs(kids) do
			local a = w.len[W[j].from[2]]
			if a - last > math.max(longest * 0.1, 3) and a < w.len[#w.len] * 0.9 then
				if a - last > longest * 0.45 then
					spine = spine + 1
					cur = add("spine" .. spine, cur, along(w, (a + last) / 2))
				end
				spine = spine + 1
				cur, last = add("spine" .. spine, cur, along(w, a)), a
			end
			go(j, cur)
		end
		-- the rest is a limb; it begins where it comes out of the body
		local all = w.len[#w.len] - last
		local at = math.min((V.depth[V.snap(along(w, last))] or 1) * 0.9, all * 0.35)
		local len = all - at
		limbs = limbs + 1
		local cuts
		if len < longest * 0.22 then cuts = { 0 } elseif len < longest * 0.42 then cuts = { 0, 0.55 }
		elseif len / math.max(w.thick, 1) > 16 then cuts = { 0, 0.2, 0.4, 0.6, 0.8 } else cuts = { 0, 0.46, 0.86 } end
		for i, t in ipairs(cuts) do
			cur = add("limb" .. limbs .. "_" .. i, cur, along(w, last + at + len * t), i == #cuts and w.p[#w.p] or nil, #cuts == 3 and i == 3 or nil)
		end
	end
	if W[1] then
		-- the ways that start at the very root
		for k = 2, #W do if W[k].from[1] == 0 then W[k].from = { 1, 1 } end end
		go(1, 1)
	end
	return joints
end

-- n joints one after another along the longest way through the model (a snake, a rope, a sword)
function B.AutoChain(src, V, n, step)
	local W = ways(V, 1, step or function() end)
	local tip = W[1] and V.snap(W[1].p[#W[1].p]) or V.list[1]
	local dist = B.Spread(V, { [tip] = 0 }, nil, step)
	local far, fd
	for c, d in pairs(dist) do if not fd or d > fd then far, fd = c, d end end
	local deep = 1
	for _, c in ipairs(V.list) do deep = math.max(deep, V.depth[c]) end
	local _, from = B.Spread(V, { [tip] = 0 }, function(c) return (deep / V.depth[c]) ^ 1.3 end, step)
	local w, c = { p = {}, len = { 0 } }, far
	local raw = {}
	while c do raw[#raw + 1] = V.pos(c) c = from[c] end
	-- from the lower end up
	if raw[1].z > raw[#raw].z then raw = table.Reverse(raw) end
	for i = 1, #raw do
		local p, k = Vector(), 0
		for j = math.max(i - 3, 1), math.min(i + 3, #raw) do p, k = p + raw[j], k + 1 end
		w.p[i] = (i == 1 or i == #raw) and raw[i] or p / k
		if i > 1 then w.len[i] = w.len[i - 1] + w.p[i]:Distance(w.p[i - 1]) end
	end
	local joints, all = {}, w.len[#w.len]
	n = math.Clamp(n, 2, B.MAX_BONES)
	for i = 1, n do
		joints[i] = { name = "chain" .. i, parent = i > 1 and i - 1 or nil, pos = along(w, all * (i - 1) / n), tip = i == n and w.p[#w.p] or nil }
	end
	return joints
end

-- a standing person: the names of a Half-Life 2 character, the places from the shape — to which side the
-- body is wide, where the legs part, where the neck is thin, where the hands end. It may face any way,
-- lack an arm and have the head of a doll.
function B.AutoHuman(src, V, step)
	step = step or function() end
	local W = ways(V, 9, step)
	local mn, mx = src.mins, src.maxs
	local H = mx.z - mn.z
	local function up(k) return mn.z + H * k end
	local P, deep = {}, 1
	for _, c in ipairs(V.list) do P[c] = V.pos(c) deep = math.max(deep, V.depth[c]) end
	-- the trunk: the thick cells of the middle; its wide way is the side
	local core = {}
	local function thick(k)
		core = {}
		for _, c in ipairs(V.list) do
			local z = (P[c].z - mn.z) / H
			if z > 0.42 and z < 0.72 and V.depth[c] >= k then core[#core + 1] = P[c] end
		end
		return #core
	end
	if thick(math.max(deep * 0.35, 2)) < 20 then thick(1) end
	local axis = Vector()
	for _, p in ipairs(core) do axis = axis + p / #core end
	if #core == 0 then axis = (mn + mx) / 2 end
	axis.z = 0
	local xx, yy, xy = 0, 0, 0
	for _, p in ipairs(core) do
		local x, y = p.x - axis.x, p.y - axis.y
		xx, yy, xy = xx + x * x, yy + y * y, xy + x * y
	end
	local t = 0.5 * math.atan2(2 * xy, xx - yy)
	local side = Vector(math.cos(t), math.sin(t), 0)
	-- nearly along an axis of the model: along it
	for _, a in ipairs({ Vector(1, 0, 0), Vector(0, 1, 0) }) do if math.abs(side:Dot(a)) > 0.97 then side = a end end

	-- what a height holds: fn(lateral) picks the cells; their middle
	local function slice(k0, k1, fn)
		step()
		local s, n = Vector(), 0
		for _, c in ipairs(V.list) do
			local p = P[c]
			if p.z >= up(k0) and p.z <= up(k1) and (not fn or fn((p - axis):Dot(side))) then s, n = s + p, n + 1 end
		end
		return n > 0 and s / n or nil, n
	end
	-- forward: the toes stick out past the shins
	local front = Vector(-side.y, side.x, 0)
	-- each leg by itself: one may be raised or stand behind the other
	local toes = 0
	for _, s in ipairs({ 1, -1 }) do
		local function own(l) return l * s > V.cell * 0.5 end
		local low
		for _, c in ipairs(V.list) do
			if own((P[c] - axis):Dot(side)) and (not low or P[c].z < low) then low = P[c].z end
		end
		local k = low and (low - mn.z) / H or 1
		local shin = k < 0.3 and slice(k + 0.09, k + 0.2, own)
		if shin then
			local fwd, back = 0, 0
			for _, c in ipairs(V.list) do
				if P[c].z < up(k + 0.06) and own((P[c] - axis):Dot(side)) then
					local d = (P[c] - shin):Dot(front)
					fwd, back = math.max(fwd, d), math.max(back, -d)
				end
			end
			toes = toes + fwd - back
		end
	end
	if toes < 0 then front = -front end
	local left = Vector(-front.y, front.x, 0)
	side = left

	-- where the legs part: the highest empty middle
	local crotch = 0.47
	for k = 0.6, 0.2, -0.02 do
		local _, n = slice(k - 0.01, k + 0.01, function(l) return math.abs(l) < V.cell * 1.2 end)
		if n == 0 then crotch = k break end
	end
	-- the neck: the thinnest place with a head over it
	local neck, least, wide = 0.84, nil, 0
	local near = H * 0.12
	for k = 0.94, 0.6, -0.02 do
		local _, n = slice(k - 0.012, k + 0.012, function(l) return math.abs(l) < near end)
		wide = math.max(wide, n)
		if n > 0 and k < 0.92 and n < wide * 0.75 and (not least or n < least) then neck, least = k, n end
	end

	local function center(k)
		local p = slice(k - 0.02, k + 0.02, function(l) return math.abs(l) < near end) or axis
		local q = axis + front * (p - axis):Dot(front)
		return Vector(q.x, q.y, up(k))
	end
	local J = {}
	local function add(name, parent, pos, tip, ik)
		J[#J + 1] = { name = "ValveBiped.Bip01_" .. name, parent = parent, pos = pos, tip = tip, ik = ik }
		return #J
	end
	local hipK = crotch + 0.05
	local function body(f) return center(Lerp(f, hipK, neck)) end
	local pelvis = add("Pelvis", nil, body(0))
	local sp = add("Spine", pelvis, body(0.17))
	local sp1 = add("Spine1", sp, body(0.4))
	local sp2 = add("Spine2", sp1, body(0.68))
	local nk = add("Neck1", sp2, body(1))
	local headAt = center(Lerp(0.18, neck, 1))
	add("Head1", nk, headAt, Vector(headAt.x, headAt.y, mx.z))

	-- the hands: the tips that stick out farthest to each side
	local hands = {}
	for _, w in ipairs(W) do
		local p = w.p[#w.p]
		local l = (p - axis):Dot(left)
		local s = l > 0 and 1 or -1
		if p.z > up(0.25) and math.abs(l) > H * 0.1 and p.z < up(0.98) and not (p.z > up(neck) and math.abs(l) < H * 0.25) then
			if not hands[s] or math.abs(l) > math.abs((hands[s] - axis):Dot(left)) then hands[s] = p end
		end
	end
	local none = not hands[1] and not hands[-1]
	local shK = neck - (neck - hipK) * 0.1
	local chest = H * 0.1
	for _, p in ipairs(core) do chest = math.max(chest, math.min(math.abs((p - axis):Dot(left)), H * 0.16)) end
	for _, s in ipairs({ 1, -1 }) do
		local S = s > 0 and "L_" or "R_"
		local hand = hands[s]
		-- arms grown together with the body have no tips: they go down its sides. One is lacking: no arm
		if none then
			local c = center(crotch)
			hand = Vector(c.x, c.y, up(crotch - 0.03)) + left * s * chest * 1.25
		end
		if hand then
			local sh = center(shK) + left * s * chest
			local cl = add(S .. "Clavicle", sp2, center(shK) + left * s * chest * 0.3)
			local a = add(S .. "UpperArm", cl, sh)
			-- the middle of the arm between the shoulder and the hand
			local function arm(f)
				step()
				local p = LerpVector(f, sh, hand)
				local r = H * 0.05
				local m, n = Vector(), 0
				for _, o in ipairs(V.list) do
					if P[o]:DistToSqr(p) < r * r then m, n = m + P[o], n + 1 end
				end
				local c = V.snap(p)
				return n > 3 and m / n or c and P[c] or p
			end
			local f = add(S .. "Forearm", a, arm(0.44) - front * H * 0.008)
			add(S .. "Hand", f, arm(0.8), hand, true)
		end
		local function leg(k)
			local p = slice(k - 0.025, k + 0.025, function(l) return l * s > V.cell * 0.5 and math.abs(l) < H * 0.25 end)
			p = p or axis + left * s * H * 0.06
			return Vector(p.x, p.y, up(k))
		end
		local hip = leg(crotch - 0.03)
		hip.z = up(crotch + 0.02)
		local knee, ankle = leg(crotch * 0.53), leg(0.09)
		ankle.z = up(0.06)
		local foot = leg(0.025)
		local th = add(S .. "Thigh", pelvis, hip)
		local cf = add(S .. "Calf", th, knee + front * H * 0.008)
		local toe = ankle + front * math.max((foot - ankle):Dot(front) * 2, H * 0.05)
		add(S .. "Foot", cf, ankle, Vector(toe.x, toe.y, up(0.02)), true)
	end
	return J, { at = axis, n = left }
end

-- the middle of a thick place under a ray. A hand hangs before a thigh, a leg before the other leg: with
-- near (the bone the new one grows from) the place close to it is taken, else the thickest one. The
-- places are told by their depth, not by the gaps between them: a hand that touches the thigh is apart too
function B.Through(V, from, dir, near)
	local best, score
	local span = (Vector(V.nx, V.ny, V.nz) * V.cell):Length()
	local start = math.max((V.org + Vector(V.nx, V.ny, V.nz) * V.cell / 2 - from):Dot(dir) - span, 0)
	local was, rise, a = 0, false, nil
	for t = start, start + span * 2, V.cell * 0.5 do
		local p = from + dir * t
		local q = (p - V.org) / V.cell
		local inn = q.x >= 0 and q.y >= 0 and q.z >= 0 and q.x < V.nx and q.y < V.ny and q.z < V.nz
		local d = inn and V.depth[V.at(p)] or 0
		if d > was then
			rise, a = true, t
		elseif d < was then
			if rise then
				local m = from + dir * ((a + t - V.cell * 0.5) / 2)
				local v = was * V.cell * 2 - (near and m:Distance(near) or 0)
				if not score or v > score then best, score = m, v end
			end
			rise = false
		end
		was = d
	end
	return best
end
