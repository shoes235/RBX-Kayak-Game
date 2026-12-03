local config = require(game.ReplicatedStorage.PaddlePanic.KayakConfig)
local Drive = {}

-- Both hands share a cadence limit per paddler. Teammates keep independent inputs.
function Drive.accept(boat, player, side, time)
 if boat.capsized or time - (boat.last[player] or -math.huge) < config.StrokeInterval then return nil end
 local alternate = boat.lastSide ~= nil and boat.lastSide ~= side and time - boat.lastStrokeAt <= config.AlternationWindow
 boat.last[player] = time
 boat.lastSide, boat.lastStrokeAt = side, time
 return alternate
end

function Drive.motion(look, velocity, angularY, side, alternate, multiplier, speedScale, thrustScale, turnScale)
 local flat = Vector3.new(look.X, 0, look.Z)
 if flat.Magnitude < 0.01 then return Vector3.zero, angularY end
 local forward = flat.Unit
 local thrust = config.StrokeSpeed * multiplier * thrustScale * (alternate and config.AlternatingThrust or 1)
 local gain = math.clamp(config.MaxSpeed * speedScale - velocity:Dot(forward), 0, thrust)
 local direction = side == "Left" and 1 or -1
 local turn = config.StrokeYaw*(turnScale or 1)
 if alternate then
  turn *= config.AlternatingTurn
  if math.abs(angularY) <= config.MaxPaddleYaw then angularY *= config.AlternatingYawRetention end
 end
 local yaw = math.clamp(config.MaxPaddleYaw - angularY * direction, 0, turn)
 return forward * gain, angularY + direction * yaw
end

return Drive
