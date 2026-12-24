-- XC no pulso: sends XCSoar's readings to the bridge app on this phone and
-- runs the arm command the watch asks for. Goes in XCSoarData/lua/init.lua.
local URL = "http://127.0.0.1:4353/x"

local event = nil      -- task event not sent yet
local done = nil       -- command run, not reported yet
local wait = 0         -- turns to skip while the bridge is not answering

local function add(parts, name, value)
  if value ~= nil then
    parts[#parts + 1] = string.format("%s=%.2f", name, value)
  end
end

local function send()
  local b = xcsoar.blackboard
  local t = xcsoar.task
  local parts = {}
  local here = b.location
  if here then
    parts[#parts + 1] = string.format("lat=%.6f&lon=%.6f", here.latitude, here.longitude)
  end
  add(parts, "alt", b.altitude)
  add(parts, "agl", b.altitude_agl)
  add(parts, "gs", b.ground_speed)
  add(parts, "trk", b.track)
  add(parts, "vario", b.total_energy_vario or b.noncomp_vario)
  add(parts, "wdir", xcsoar.wind.wind_bearing)
  add(parts, "wspd", xcsoar.wind.wind_speed)
  add(parts, "brg", t.bearing)
  add(parts, "dist", t.next_distance)
  add(parts, "arr", t.next_altitude_diff)
  add(parts, "farr", t.final_altitude_diff)
  add(parts, "tspd", t.task_speed)
  add(parts, "aat", t.aat_time_delta)
  add(parts, "mc", xcsoar.settings.mc)
  add(parts, "safe", xcsoar.settings.arrivalheight)
  if event then parts[#parts + 1] = "ev=" .. event end
  if done then parts[#parts + 1] = "done=" .. done end

  local reply = xcsoar.http.Request:new(URL .. "?" .. table.concat(parts, "&")):perform()
  event = nil
  done = nil
  if reply.body == "arm" then
    xcsoar.fire_legacy_event("ArmAdvance", "on")
    done = "arm"
  elseif reply.body == "disarm" then
    xcsoar.fire_legacy_event("ArmAdvance", "off")
    done = "disarm"
  elseif reply.body and reply.body:sub(1, 5) == "load:" then
    -- The saved task picked on the watch replaces XCSoar's task.
    xcsoar.fire_legacy_event("TaskLoad", "tasks/" .. reply.body:sub(6) .. ".tsk")
    done = "load"
  end
end

-- An error here would open a dialog over the map every second, so none escapes.
-- Every 2 s: the request holds XCSoar's screen thread while it waits, and the
-- watch still treats readings up to 5 s old as current.
xcsoar.timer.new(2, function(timer)
  if wait > 0 then
    wait = wait - 1
    return
  end
  if not pcall(send) then
    wait = 5
  end
end)

xcsoar.input_event.new("gce_task_nextwaypoint", function() event = "next" end)
xcsoar.input_event.new("gce_task_start", function() event = "start" end)
