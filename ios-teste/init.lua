-- Teste do iPhone: diz se o XCSoar roda scripts e consegue enviar dados.
-- Troque o endereço se o computador mudar de rede.
local URL = "http://IP-DO-COMPUTADOR:8753/x"
local n = 0
local told = nil

local function say(text)
  pcall(function() xcsoar.fire_legacy_event("StatusMessage", text) end)
end

say("Teste XC: script carregado")

xcsoar.timer.new(5, function(timer)
  n = n + 1
  local ok, problem = pcall(function()
    local here = xcsoar.blackboard.location
    local query = "?n=" .. n
    if here then query = query .. "&gps=1" end
    xcsoar.http.Request:new(URL .. query):perform()
  end)
  if ok ~= told then
    told = ok
    say(ok and "Teste XC: envio funcionou" or ("Teste XC: falhou " .. tostring(problem)))
  end
  if n >= 120 then timer:cancel() end
end)
