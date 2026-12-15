-- Parameters

local radius = 8 -- Node search radius around player

local allsounds = {
	["env_sounds_water"] = {
		trigger = {"default:water_flowing", "default:river_water_flowing"},
		base_volume = 0.04,
		max_volume = 0.4,
		per_node = 0.004,
	},
	["env_sounds_lava"] = {
		trigger = {"default:lava_source", "default:lava_flowing"},
		base_volume = 0,
		max_volume = 0.6,
		per_node = {
			["default:lava_source"] = 0.008,
			["default:lava_flowing"] = 0.002,
		},
	},
}

if core.settings:get_bool("river_source_sounds") then
	table.insert(allsounds["env_sounds_water"].trigger, "default:river_water_source")
end

-- Cache the union of all trigger nodes

local cache_triggers = {}

for sound, def in pairs(allsounds) do
	for _, name in ipairs(def.trigger) do
		table.insert(cache_triggers, name)
	end
end

-- Update sound for player

local function update_sound(player)
	local player_name = player:get_player_name()
	local ppos = player:get_pos()
	ppos = vector.add(ppos, player:get_properties().eye_height)
	local areamin = vector.subtract(ppos, radius)
	local areamax = vector.add(ppos, radius)

	local pos = core.find_nodes_in_area(areamin, areamax, cache_triggers, true)
	if not next(pos) then -- If table empty
		return
	end
	for sound, def in pairs(allsounds) do
		-- Calculate average position, count and gain in one pass
		local sx, sy, sz = 0, 0, 0
		local count = 0
		local gain = def.base_volume
		for _, name in ipairs(def.trigger) do
			local nodes = pos[name]
			if nodes then
				local node_count = #nodes
				local multiplier
				if type(def.per_node) == "table" then
					multiplier = def.per_node[name] or 0
				else
					multiplier = def.per_node
				end
				for i = 1, node_count do
					local p = nodes[i]
					sx = sx + p.x
					sy = sy + p.y
					sz = sz + p.z
				end
				count = count + node_count
				gain = gain + multiplier * node_count
			end
		end

		if count > 0 then
			local posav = vector.new(sx / count, sy / count, sz / count)
			gain = math.min(gain, def.max_volume)
			core.sound_play(sound, {
				pos = posav,
				to_player = player_name,
				gain = gain
			}, true)
		end
	end
end

-- Update sound when player joins

core.register_on_joinplayer(function(player)
	update_sound(player)
end)

-- Cyclic sound update

local function cyclic_update()
	for _, player in pairs(core.get_connected_players()) do
		update_sound(player)
	end
	core.after(3.5, cyclic_update)
end

core.after(0, cyclic_update)
