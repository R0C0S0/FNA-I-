local cupid = require("cupid")
local W, H = 800, 600
local NIGHT = 300

local names = {"LEFT", "RIGHT", "PUPPET"}
local images = {}
local sounds = {}
local selected = 1
local state = "menu"
local font, bigFont
local staticTime = 0
local t, ener, box, ptimer, doorL, doorR, camOn, cam, left, right, kill

local function loadSound(path, kind)
  if love.filesystem.getInfo(path) then
    return love.audio.newSource(path, kind)
  end
end

local function playSound(sound)
    if sound then
        sound:stop()
        sound:play()
    end
end

local function loopWhile(sound, active)
    if not sound then return end
    if active then
        if not sound:isPlaying() then sound:play() end
    else
        sound:stop()
    end
end

local function updateMusic()
    local watch = state == "play" and camOn
    loopWhile(sounds.static, watch)
    loopWhile(sounds.box, watch and cam == 5 and box > 0)
end

local function loadImage(i)
  local path = "anim" .. i .. ".img"
  if love.filesystem.getInfo(path) then
    local ok, img = pcall(function()
      return love.graphics.newImage(love.filesystem.newFileData(path))
        end)
      if ok then images[i] = img end
    end
  end

function love.filedropped(file)
  if state ~= "menu" then return end
  file:open("r")
  local contents = file:read()
  file:close()
  local ok = pcall(function()
      love.graphics.newImage(love.filesystem.newFileData(contents, "x"))
  end)
  if ok then
    love.filesystem.write("anim" .. selected .. ".img", contents)
    loadImage(selected)
  end
end

local function drawAnim(i, x, y, w, h)
  local img = images[i]
  if img then
    love.graphics.setColor(1, 1, 1)
    local s = math.min(w / img:getWidth(), h / img:getHeight())
    love.graphics.draw(img, x + (w - img:getWidth() * s) / 2,
      y + (h - img:getHeight() * s) / 2, 0, s, s)
  end
 love.graphics.setColor(1, 1, 1)
end

local function newAnimatronic(every, odds)
  return { pos = 1, timer = every, every = every, odds = odds}
end

local function startNight()
  state = "play"
  t, ener, box, ptimer = 0, 100, 100, 6
  doorL, doorR, camOn, cam = false, false, false, 1
  left = newAnimatronic(15, 1)
  right = newAnimatronic(5, 4)
end

local function jumpscare(i)
  state, kill = "jumpscare", i
  playSound(sounds.scare)
end

local function updateSide(a, closed, i, dt)
  a.timer = a.timer - dt
  if a.timer > 0 then return end
  a.timer = a.timer + a.every
  if love.math.random(a.odds) ~= 1 then return end
  if a.pos < 4 then
    a.pos = a.pos + 1
  elseif closed then
    a.pos = 1
  else
    jumpscare(i)
  end
end

function love.update(dt)
    updateMusic()
  if state ~= "play" then return end
  t = t + dt
  staticTime = math.max(0, staticTime - dt)
  if t >= NIGHT then state = "win" return end

  local use = 0.1
  if doorL then use = use + 0.5 end
  if doorR then use = use + 0.5 end
  if camOn then use = use + 0.2 end
  ener = math.max(0, ener - use * dt)
  if ener == 0 then doorL, doorR, camOn = false, false, false end

  if camOn and cam == 5 and love.keyboard.isDown("space") then
    box = math.min(100, box + 25 * dt)
  else
    box = math.max(0, box - 3 * dt)
  end
  if box == 0 then jumpscare(3) return end

  updateSide(left, doorL, 1, dt)
  if state == "play" then updateSide(right, doorR, 2, dt) end
end

function love.keypressed(key)
  if state == "menu" then
    if key == "1"  or key == "2" or key == "3" then selected = tonumber(key) end
    if key == "return" then startNight() end
  elseif state == "play" then
    if key == "w" and ener > 0 then
      camOn = not camOn
      staticTime = 0.25
    end
    if key == "a" and ener > 0 then doorL = not doorL
      if doorL then playSound(sounds.door) end
      end
    if key == "d" and ener > 0 then doorR = not doorR
      if doorR then playSound(sounds.door) end
      end
    local n = tonumber(key)
    if camOn and n and n >= 1 and n <= 5 then
      cam, staticTime = n, 0.25
    end
    elseif key == "return" then
    state = "menu"
  end
end
local function center(text, y, f)
  love.graphics.setFont(f or font)
  love.graphics.printf(text, 0, y, W, "center")
end

local camNames = { "Stage", "Main Room", "Right Hallway", "Left Hallway", "Music Box" }
local leftroute = { 1, 2, 4 }
local rightroute = { 1, 2, 3 }

local function drawEffect()
  local now = love.timer.getTime()
  local dots = staticTime > 0 and 2500 or 350
  for _ = 1, dots do
    local g = love.math.random()
    love.graphics.setColor(g, g, g, staticTime > 0 and 0.8 or 0.25)
    love.graphics.rectangle("fill", love.math.random(0, W), love.math.random(0, H), 3, 2)
  end
  love.graphics.setColor(0, 0, 0, 0.3)
  for y = 0, H, 4 do
    love.graphics.rectangle("fill", 0, y, W, 2)
  end
  love.graphics.setColor(1, 1, 1, 0.06)
  love.graphics.rectangle("fill", 0, (now * 120) % (H + 80) - 80, W, 80)
  if math.floor(now * 2) % 2 == 0 then
    love.graphics.setColor(1, 0, 0)
    love.graphics.circle("fill", 30, 60, 8)
  end
  love.graphics.setColor(1, 1, 1)
end

local function drawMusicBox()
  local out = 1 - box / 100
  local top = 360
  love.graphics.setScissor(0, 0, W, top)
  drawAnim(3, 300, top - 260 * out, 200, 260)
  love.graphics.setScissor()
  love.graphics.setColor(0.45, 0.15, 0.2)
  love.graphics.rectangle("fill", 270, top, 260, 100)
  love.graphics.setColor(0.8, 0.65, 0.2)
  love.graphics.rectangle("line", 270, top, 260, 100)
  if out < 0.05 then
  love.graphics.rectangle("fill", 265, top - 15, 270, 15)
else
  love.graphics.rectangle("fill", 250, top - 200, 15, 200)
  end
  love.graphics.setColor(1, 1, 1)
  love.graphics.rectangle("line", 200, 480, 400, 25)
  love.graphics.rectangle("fill", 200, 480, 4 * box, 25)
end

local function drawCamera()
  love.graphics.clear(0.08, 0.12, 0.1)
  if cam == 5 then
    drawMusicBox()
  else
  local size = cam == 1 and 200 or cam == 2 and 260 or 340
  if leftroute[left.pos] == cam then
      drawAnim(1, 250 - size / 2, 300 - size / 2, size, size)
    end
    if rightroute[right.pos] == cam then
      drawAnim(2, 550 - size / 2, 300 - size / 2, size, size)
    end
  end
drawEffect()
center("CAM" .. cam .. " - "  .. camNames[cam], 40)
center(cam == 5 and "Maintain Space" or "1 to 5: change camera     W: close", 530)
end

local function drawOffice()
  love.graphics.clear(0.1, 0.08, 0.08)
  for i, side in ipairs({ { 0, doorL, left }, { 620,doorR, right } }) do
    local x, closed, a = side[1], side[2], side[3]
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", x, 100, 180, 420)
    if closed then
      love.graphics.setColor(0.45, 0.45, 0.5)
      love.graphics.rectangle("fill", x, 100, 180, 420)
    end
    love.graphics.setColor(1, 1, 1)
  end
  love.graphics.setColor(0.45, 0.15, 0.65)
  love.graphics.rectangle("fill", 250, 30, 300, 60)
  love.graphics.setColor(1, 0.9, 0.1)
  love.graphics.setFont(bigFont)
  love.graphics.printf("HAPPY 2027", 250, 36, 300, "center")
  love.graphics.setColor(1, 1, 1)
  center("A: Left Door    D: Right Door\nW: Cameras", 530)
end

function love.draw()
  love.graphics.setColor(1, 1, 1)
  if state == "menu" then
    center("Choose with 1, 2, 3 and drag an image to the game", 120)
    for i = 1, 3 do
      local x = 70 + (i - 1) * 230
      drawAnim(i, x, 190, 200, 260)
      love.graphics.setFont(font)
      love.graphics.printf((i == selected and "> " or "") .. names[i], x, 460, 200, "center")
    end
    center("Enter: Start night", 530)
  elseif state == "play" then
    if camOn then drawCamera() else drawOffice() end
    local hour = math.floor(t / (NIGHT / 6))
    love.graphics.setFont(font)
    love.graphics.print((hour == 0 and 12 or hour) .. " AM", 700, 10)
    love.graphics.print("Energy: " .. math.ceil(ener) .. "%", 10, 10)
  elseif state == "jumpscare" then
    local dx, dy = love.math.random(-20, 20), love.math.random(-20, 20)
    drawAnim(kill, 50 + dx, 20 + dy, 700, 560)
    center("Enter: Return to menu", 560)
  else
    center("6 AM\nYou survived!", 200, bigFont)
    center("Enter: Return to menu", 400)
  end
end

function love.load()
  font = love.graphics.newFont(20)
  bigFont = love.graphics.newFont(42)
  for i = 1, 3 do loadImage(i) end
  sounds.scare = loadSound("sounds/jumpscare.wav", "static")
  sounds.door = loadSound("sounds/door.wav", "static")
  sounds.box = loadSound("sounds/musicbox.wav", "stream")
  if sounds.box then sounds.box:setLooping(true) end
  sounds.static = loadSound("sounds/static.wav", "stream")
  if sounds.static then
    sounds.static:setLooping(true)
    sounds.static:setVolume(0.4)
    end
  end
