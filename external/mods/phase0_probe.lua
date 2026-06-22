--[[============================================================================
  phase0_probe.lua  (revision 3 -- adds inter-fighter DISTANCE + MIDPOINT)

  For the hybrid plan we need to know how far apart the fighters get (to design
  highlight triggers) and how the engine's Fighting view frames them. This rev
  logs, each tick: camera x + zoom, both fighters (worldX/life/state), the
  inter-fighter DIST and MID, and the helper status.

  HOW TO READ IT against cam_helper_probe.zss rev 4:
    * PHASE A (first ~150 frames after roundState hits 2): the helper does
      Free-follow of P2 via enemynear. If CAM x tracks P2's worldX here, the
      OPPONENT read works. If CAM x sits near 0 / stuck, enemynear failed.
    * PHASE B (after that): engine Fighting view. Watch whether CAM x stays near
      MID and whether zoom shrinks below 1.000 as DIST grows -- that is the
      engine auto-framing + auto-zooming both fighters, the hybrid workhorse.
    * DIST across the whole fight tells us the spread range for trigger design.

  DEPLOY: external/mods/. Run from a terminal, 1v1 Watch.
============================================================================--]]

local frame          = 0
local LOG_EVERY      = 30
local lastRoundState = -1

local function f1(n) return string.format("%.1f", n) end

local function phase0_loop()
	frame = frame + 1

	local rs = roundState()
	if rs ~= lastRoundState then
		print(string.format("[phase0] >>> roundState -> %d (frame %d)", rs, frame))
		lastRoundState = rs
	end
	if frame % LOG_EVERY ~= 0 then return end

	local camx = cameraPosX()
	local camz = cameraZoom()

	-- both fighters (worldX = camera-relative posX() + camera x)
	local p = {}
	for i = 1, 2 do
		if player(i) then
			p[i] = { x = posX() + camx, life = life(), st = stateNo() }
		end
	end

	local line = string.format("[phase0] f=%d rs=%d | CAM x=%s zoom=%s",
		frame, rs, f1(camx), string.format("%.3f", camz))

	if p[1] and p[2] then
		local dist = math.abs(p[1].x - p[2].x)
		local mid  = (p[1].x + p[2].x) / 2
		line = line .. string.format(
			"\n   P1 x=%s life=%d st=%d | P2 x=%s life=%d st=%d | DIST=%s MID=%s",
			f1(p[1].x), p[1].life, p[1].st, f1(p[2].x), p[2].life, p[2].st, f1(dist), f1(mid))
	end

	-- camera helper status (player 1's helper, id 7400)
	if player(1) and helper(7400) then
		line = line .. string.format("\n   HELPER 7400: ALIVE state=%d", stateNo())
	else
		line = line .. "\n   HELPER 7400: NOT FOUND (normal before roundState 2)"
	end

	print(line)
end

hook.add("loop", "phase0_probe", phase0_loop)
print("[phase0] rev 3 loaded -- logging inter-fighter DIST and MID for trigger design.")
