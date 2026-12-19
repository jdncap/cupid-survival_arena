
local cupid = require("cupid")

local w, h = 800, 600
local state = "title"

local bestScore, bestTime, bestWave = 0, 0, 1
local walls = {}
local p = {}
local bullets, enemies, gems, sparks, texts = {}, {}, {}, {}, {}

local score, timer, wave = 0, 0, 1
local shake, shakeMag = 0, 0
local choices = {}
local spawnTimer, bossTimer = nil, nil

local ui = {
  titleY = -120,
  cardY = 180,
  bannerA = 0,
  banner = ""
}


local playBtn = { x = 300, y = 340, w = 200, h = 56 }
local retryBtn = { x = 300, y = 390, w = 200, h = 56 }


local upgrades = {
  { id = "rate", name = "Rapid", desc = "+20% fire rate" },
  { id = "dmg", name = "Heavy Core", desc = "+1 damage" },
  { id = "multi", name = "Spread Shot", desc = "+1 bullet" },
  { id = "spd",   name = "Turbo Boots", desc = "+25 speed" },
  { id = "mag",   name = "XP Magnet",   desc = "+45 pickup range" },
  { id = "hp",    name = "Repair Kit",  desc = "+2 HP, +1 max HP" },
  { id = "dash",  name = "Blink Drive", desc = "faster dash" },
}


local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end
local function dist(x1, y1, x2, y2)
  local dx, dy = x2 - x1, y2 - y1
  return math.sqrt(dx * dx + dy * dy)
end


local function boom(x, y, col, n, spd)
  for _ = 1, n do
    local a = love.math.random() * math.pi * 2
    local s = (spd or 120) * (0.4 + love.math.random() * 0.8)
    sparks[#sparks + 1] = {
      x = x, y = y,
      vx = math.cos(a) * s, vy = math.sin(a) * s,
      life = 0.25 + love.math.random() * 0.25,
      max = 0.5,
      r = 2 + love.math.random() * 3,
      col = col
    }
  end
end


local function banner(msg)
  ui.banner = msg
  ui.bannerA = 1
  cupid.after(1.3, function()
    cupid.tween(ui, 0.5, { bannerA = 0 }, "outQuad")
    end)
end
local function makeWalls()
  walls = {
    { x = 0, y = 0, w = w, h = 18 },
    { x = 0, y = h - 18, w = w, h = 18 },
    { x = 0, y = 0, w = 18, h = h },
    { x = w - 18, y = 0, w = 18, h = h },
    -- cover blocks
    { x = w * 0.25 - 24, y = h * 0.28 - 24, w = 48, h = 48 },
    { x = w * 0.75 - 24, y = h * 0.28 - 24, w = 48, h = 48 },
    { x = w * 0.25 - 24, y = h * 0.72 - 24, w = 48, h = 48 },
    { x = w * 0.75 - 24, y = h * 0.72 - 24, w = 48, h = 48 },
  }
end
local function stopTimers()
  cupid.cancel(spawnTimer)
  cupid.cancel(bossTimer)
  spawnTimer, bossTimer = nil, nil
end
local function saveBest()
  if score > bestScore then
    bestScore = score
    cupid.save("best_score", bestScore)
  end
  if math.floor(timer) > bestTime then
    bestTime = math.floor(timer)
    cupid.save("best_time", bestTime)
  end
  if wave > bestWave then
    bestWave = wave
    cupid.save("best_wave", bestWave)
  end
end
local function spawnEnemy(kind)
  if state ~= "playing" then return end
local side = love.math.random(1, 4)
  local x, y = "tab"
  if side == 1 then x, y = love.math.random(40, w - 40), 34
  elseif side == 2 then x, y = love.math.random(40, w - 40), h - 54
  elseif side == 3 then x, y = 34, love.math.random(40, h - 40)
  else x, y = w - 54, love.math.random(40, h - 40) end

  
local e = { x = x, y = y, flash = 0, kind = kind }

  
if kind == "boss" then
    e.w, e.h = 42, 42
    e.hp = 18 + wave * 6
    e.maxHp = e.hp
    e.spd = 62 + wave * 3
    e.xp, e.pts = 8, 250
    e.col = { 0.96, 0.25, 0.42 }
    banner("BOSS INCOMING!")
  elseif kind == "tank" then
    e.w, e.h = 28, 28
    e.hp = 5 + math.floor(wave * 0.8)
    e.maxHp = e.hp
    e.spd = 58 + wave * 2
    e.xp, e.pts = 3, 40
    e.col = { 0.72, 0.35, 0.95 }
  elseif kind == "fast" then
    e.w, e.h = 16, 16
    e.hp, e.maxHp = 1, 1
    e.spd = 135 + wave * 5
    e.xp, e.pts = 1, 20
    e.col = { 1, 0.62, 0.18 }
  else
    e.w, e.h = 20, 20
    e.hp = 2 + math.floor(wave * 0.4)
    e.maxHp = e.hp
    e.spd = 86 + wave * 3
    e.xp, e.pts = 1, 15
    e.col = { 0.98, 0.32, 0.36 }
  end

  enemies[#enemies + 1] = e
end

function love.load()
  w, h = love.graphics.getDimensions()
  makeWalls()
  p = { x = w / 2 - 12, y = h / 2 - 12, w = 24, h = 24, spd = 215 }
end
function love.update(dt)
  cupid.update(dt)
  local dx = cupid.input.axis("left", "right") * p.spd * dt
  local dy = cupid.input.axis("up", "down") * p.spd * dt
  cupid.move(p, dx, dy, walls)
end
function love.draw()
  love.graphics.clear(0.08, 0.09, 0.14)

  
  love.graphics.setColor(0.13, 0.15, 0.22)
  for gx = 0, w, 40 do love.graphics.line(gx, 0, gx, h) end
  for gy = 0, h, 40 do love.graphics.line(0, gy, w, gy) end

  
  for _, wall in ipairs(walls) do
    love.graphics.setColor(0.20, 0.24, 0.35)
    love.graphics.rectangle("fill", wall.x, wall.y, wall.w, wall.h, 4, 4)
    love.graphics.setColor(0.32, 0.40, 0.58)
    love.graphics.rectangle("line", wall.x, wall.y, wall.w, wall.h, 4, 4)
  end

  
  love.graphics.setColor(0.22, 0.78, 1)
  love.graphics.rectangle("fill", p.x, p.y, p.w, p.h, 5, 5)
  love.graphics.setColor(1, 1, 1)
  love.graphics.rectangle("line", p.x, p.y, p.w, p.h, 5, 5)
end

local ebullets, pickups, trails, hazards = {}, {}, {}, {}
local combo, comboTimer, hitstop, runCoins = 0, 0, 0, 0
local mapId = 1
local sfx = {}
local meta = {
  coins = 0,
  hpLvl = 0,
  spdLvl = 0,
  dmgLvl = 0,
  greedLvl = 0,
  weapon = "pulse",
  hasShotgun = false,
  hasBurst = false,
  hasOrb = false,
}
local shopBtn = { x = 300, y = 410, w = 200, h = 44 }
local mapBtn  = { x = 300, y = 466, w = 200, h = 40 }
local backBtn = { x = 28,  y = 24,  w = 110, h = 38 }
local overShopBtn = { x = 300, y = 460, w = 200, h = 44 }
upgrades[#upgrades + 1] = { id = "orb", name = "Orbit Drone", desc = "+1 shield orb" }
local function popup(x, y, msg, col)
  local t = { x = x, y = y, msg = msg, col = col or {1, 1, 1}, a = 1 }
  texts[#texts + 1] = t
  cupid.tween(t, 0.7, { y = y - 32, a = 0 }, "outQuad", function()
    t.done = true
    end)
end
local function loadMeta()
  local saved = cupid.load("meta", nil)
  if type(saved) == "table" then
    for k, v in pairs(saved) do
      if meta[k] ~= nil then meta[k] = v end
    end
  end
end
local function saveMeta()
  cupid.save("meta", meta)
end
local function trySound(path)
  local ok, src = pcall(love.audio.newSource, path, "static")
  if ok then return src end
  return nil
end
local function playSfx(name, pitch)
  local src = sfx[name]
  if not src then return end
  local c = src:clone()
  if pitch then c:setPitch(pitch) end
  c:play()
end

local maps = {
  { name = "Classic Pillars", sx = 0.5, sy = 0.5 },
  { name = "Cross Bunker",    sx = 0.25, sy = 0.5 },
  { name = "Reactor Ring",    sx = 0.5, sy = 0.8 },
}
local function buildMap(id)
  hazards = {}
  if id == 1 then
    makeWalls()
  elseif id == 2 then
    walls = {
      { x = 0, y = 0, w = w, h = 18 },
      { x = 0, y = h - 18, w = w, h = 18 },
      { x = 0, y = 0, w = 18, h = h },
      { x = w - 18, y = 0, w = 18, h = h },
{ x = w * 0.5 - 80, y = h * 0.5 - 14, w = 160, h = 28 },
      { x = w * 0.5 - 14, y = h * 0.5 - 80, w = 28, h = 160 },
      { x = 110, y = 110, w = 36, h = 36 },
      { x = w - 146, y = h - 146, w = 36, h = 36 },
    }
  else
    walls = {
      { x = 0, y = 0, w = w, h = 18 },
      { x = 0, y = h - 18, w = w, h = 18 },
      { x = 0, y = 0, w = 18, h = h },
      { x = w - 18, y = 0, w = 18, h = h },
{ x = w * 0.30 - 20, y = h * 0.30 - 20, w = 40, h = 40 },
      { x = w * 0.70 - 20, y = h * 0.30 - 20, w = 40, h = 40 },
      { x = w * 0.30 - 20, y = h * 0.70 - 20, w = 40, h = 40 },
      { x = w * 0.70 - 20, y = h * 0.70 - 20, w = 40, h = 40 },
    }
    hazards[1] = {
      x = w * 0.5, y = h * 0.5, r = 82,
      phase = "idle", t = 3.2
    }
  end
end
local function spawnPickup(x, y)
  local r = love.math.random()
  local kind = "heal"
  if r < 0.36 then kind = "heal"
  elseif r < 0.70 then kind = "magnet"
  else kind = "frenzy" end
  pickups[#pickups + 1] = { x = x, y = y, r = 9, kind = kind, life = 12 }
end
local function startRun()
  w, h = love.graphics.getDimensions()
  buildMap(mapId)
bullets, ebullets, enemies, gems = {}, {}, {}, {}
  pickups, sparks, texts, trails = {}, {}, {}, {}
score, timer, wave = 0, 0, 1
  combo, comboTimer, hitstop, runCoins = 0, 0, 0, 0
  shake, shakeMag = 0, 0
local m = maps[mapId]
  local maxHp = 5 + meta.hpLvl
  p = {
    x = w * m.sx - 12, y = h * m.sy - 12, w = 24, h = 24,
    spd = 215 + meta.spdLvl * 15,
    hp = maxHp, maxHp = maxHp,
    xp = 0, need = 8, lvl = 1,
    rate = 0.42, cd = 0,
    dmg = 1 + meta.dmgLvl,
    multi = 1, mag = 85,
    hurt = 0, dashMax = 1.6, dashCd = 0, dashLeft = 0,
    dvx = 0, dvy = 0, lx = 1, ly = 0,
    frenzy = 0,
    orbs = meta.hasOrb and 1 or 0,
    orbAng = 0,
  }
state = "playing"
  stopTimers()
spawnTimer = cupid.every(1.35, function()
    if state ~= "playing" then return true end
    for _ = 1, 1 + math.floor(wave / 3) do
      local r = love.math.random()
      if wave >= 3 and r < 0.16 then spawnEnemy("split")
        elseif wave >= 2 and r < 0.32 then spawnEnemy("shooter")
        elseif wave >= 2 and r < 0.48 then spawnEnemy("tank")
        elseif r < 0.70 then spawnEnemy("fast")
        else spawnEnemy("basic") end
      end
    return true
    end)
bossTimer = cupid.every(35, function()
    if state == "playing" then spawnEnemy("boss") end
    return true
    end)
banner("WAVE 1 - " .. m.name:upper())
end

local function openLevelUp()
  state = "levelup"
  choices = {}
  local bag = {}
  for i = 1, #upgrades do bag[i] = upgrades[i] end
  for i = #bag, 2, -1 do
    local j = love.math.random(1, i)
    bag[i], bag[j] = bag[j], bag[i]
  end
  choices[1], choices[2], choices[3] = bag[1], bag[2], bag[3]
ui.cardY = 180
  cupid.tween(ui, 0.35, { cardY = 0 }, "outBack")
  playSfx("levelup")
end
local function pickUpgrade(c)
  if not c then return end
  if c.id == "rate" then p.rate = math.max(0.10, p.rate * 0.80)
  elseif c.id == "dmg" then p.dmg = p.dmg + 1
  elseif c.id == "multi" then p.multi = math.min(5, p.multi + 1)
  elseif c.id == "spd" then p.spd = p.spd + 25
  elseif c.id == "mag" then p.mag = p.mag + 45
  elseif c.id == "hp" then
    p.maxHp = p.maxHp + 1
    p.hp = math.min(p.maxHp, p.hp + 2)
  elseif c.id == "dash" then
    p.dashMax = math.max(0.55, p.dashMax * 0.80)
  elseif c.id == "orb" then
    p.orbs = math.min(4, p.orbs + 1)
  end
popup(p.x + 12, p.y - 8, c.name .. "!", { 0.35, 0.95, 0.72 })
  state = "playing"
end
local function cardBox(i)
  local cw, ch, gap = 190, 145, 22
  local startX = (w - (cw * 3 + gap * 2)) / 2
  return {
    x = startX + (i - 1) * (cw + gap),
    y = h / 2 - ch / 2 + 20 + ui.cardY,
    w = cw, h = ch
  }
end
local function fireVolley(px, py, ang, count, spread, spd, life, dmg)
  for i = 1, count do
    local a = ang + (i - (count + 1) / 2) * spread
    bullets[#bullets + 1] = {
      x = px, y = py,
      vx = math.cos(a) * spd, vy = math.sin(a) * spd,
      r = 5, dmg = dmg, life = life
    }
  end
end
local function shoot()
  local px, py = p.x + p.w / 2, p.y + p.h / 2
  local tx, ty
if cupid.input.down("shoot") then
    tx, ty = love.mouse.getPosition()
  else
    local best = math.huge
    for _, e in ipairs(enemies) do
      local ex, ey = e.x + e.w / 2, e.y + e.h / 2
      local d = dist(px, py, ex, ey)
      if d < best then best, tx, ty = d, ex, ey end
    end
  end
if not tx then return end
  local ang = math.atan2(ty - py, tx - px)
if meta.weapon == "shotgun" then
    fireVolley(px, py, ang, p.multi + 2, 0.14, 430, 0.55, p.dmg)
    playSfx("shoot", 0.75)
  elseif meta.weapon == "burst" then
    fireVolley(px, py, ang, p.multi, 0.12, 540, 1.3, p.dmg)
    playSfx("shoot", 1.15)
    for k = 1, 2 do
      cupid.after(0.07 * k, function()
        if state == "playing" and p.hp and p.hp > 0 then
          fireVolley(p.x + p.w / 2, p.y + p.h / 2, ang, p.multi, 0.12, 540, 1.3, p.dmg)
          end
        end)
    end
  else
    fireVolley(px, py, ang, p.multi, 0.16, 480, 1.4, p.dmg)
    playSfx("shoot", 0.95 + love.math.random() * 0.12)
  end
end

local function spawnEnemy(kind)
  if state ~= "playing" then return end
local side = love.math.random(1, 4)
  local x, y
  if side == 1 then x, y = love.math.random(40, w - 40), 34
  elseif side == 2 then x, y = love.math.random(40, w - 40), h - 54
  elseif side == 3 then x, y = 34, love.math.random(40, h - 40)
  else x, y = w - 54, love.math.random(40, h - 40) end
local e = { x = x, y = y, flash = 0, kind = kind }
if kind == "boss" then
    e.w, e.h = 42, 42
    e.hp = 18 + wave * 6
    e.maxHp = e.hp
    e.spd = 62 + wave * 3
    e.xp, e.pts = 8, 250
    e.col = { 0.96, 0.25, 0.42 }
    e.shootCd = 2.8
    banner("BOSS INCOMING!")
  elseif kind == "tank" then
    e.w, e.h = 28, 28
    e.hp = 5 + math.floor(wave * 0.8)
    e.maxHp = e.hp
    e.spd = 58 + wave * 2
    e.xp, e.pts = 3, 40
    e.col = { 0.72, 0.35, 0.95 }
  elseif kind == "fast" then
    e.w, e.h = 16, 16
    e.hp, e.maxHp = 1, 1
    e.spd = 135 + wave * 5
    e.xp, e.pts = 1, 20
    e.col = { 1, 0.62, 0.18 }
  elseif kind == "shooter" then
    e.w, e.h = 22, 22
    e.hp = 3 + math.floor(wave * 0.5)
    e.maxHp = e.hp
    e.spd = 65 + wave * 2
    e.xp, e.pts = 2, 35
    e.col = { 0.25, 0.85, 0.45 }
    e.shootCd = 1.6
  elseif kind == "split" then
    e.w, e.h = 26, 26
    e.hp = 4 + math.floor(wave * 0.6)
    e.maxHp = e.hp
    e.spd = 72 + wave * 2
    e.xp, e.pts = 2, 45
    e.col = { 0.95, 0.85, 0.25 }
  elseif kind == "mini" then
    e.w, e.h = 13, 13
    e.hp, e.maxHp = 1, 1
    e.spd = 148 + wave * 4
    e.xp, e.pts = 1, 12
    e.col = { 1, 0.95, 0.5 }
  else
    e.w, e.h = 20, 20
    e.hp = 2 + math.floor(wave * 0.4)
    e.maxHp = e.hp
    e.spd = 86 + wave * 3
    e.xp, e.pts = 1, 15
    e.col = { 0.98, 0.32, 0.36 }
  end
enemies[#enemies + 1] = e
end







