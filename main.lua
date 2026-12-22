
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



local ebullets, pickups, trails, hazards = {}, {}, {}, {}
local combo, comboTimer, hitstop, runCoins = 0, 0, 0, 0
local mapId = 1
local sfx = {}

local sprites = {}
local function trySprite(path)
  local ok, img = pcall(love.graphics.newImage, path)
  if ok then
    img:setFilter("nearest", "nearest")
    return img
  end
  return nil
end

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


local function hurtPlayer(px, py)
  if p.hurt > 0 then return end
  p.hp = p.hp - 1
  p.hurt = 1.0
  combo = 0
  hitstop = 0.05
  shake = math.max(shake, 0.22)
  shakeMag = math.max(shakeMag, 8)
  boom(px, py, { 1, 0.25, 0.3 }, 14, 180)
  popup(px, py - 12, "-1 HP", { 1, 0.3, 0.35 })
  playSfx("hurt")
if p.hp <= 0 then
    stopTimers()
    meta.coins = meta.coins + runCoins
    saveMeta()
    saveBest()
    state = "gameover"
  end
end
local function killEnemy(e, index)
  local ex, ey = e.x + e.w / 2, e.y + e.h / 2
  combo = combo + 1
  comboTimer = 3.0
  local mult = 1 + math.floor(combo / 5) * 0.25
  local gained = math.floor(e.pts * mult)
  score = score + gained
local coinGain = (e.kind == "boss" and 25 or (e.kind == "tank" and 3 or 1)) + meta.greedLvl
  runCoins = runCoins + coinGain
popup(ex, ey, "+" .. gained, { 1, 0.92, 0.45 })
  boom(ex, ey, e.col, e.kind == "boss" and 24 or 10, 170)
if e.kind == "boss" then
    hitstop = 0.06
    shake = math.max(shake, 0.3)
    shakeMag = math.max(shakeMag, 8)
    spawnPickup(ex, ey)
  elseif love.math.random() < 0.11 then
    spawnPickup(ex, ey)
  end
if e.kind == "split" then
    for k = -1, 1, 2 do
      enemies[#enemies + 1] = {
        kind = "mini", x = e.x + k * 12, y = e.y,
        w = 13, h = 13, hp = 1, maxHp = 1,
        spd = 148 + wave * 4, xp = 1, pts = 12,
        col = { 1, 0.95, 0.5 }, flash = 0.08
      }
    end
  end
local drops = e.kind == "boss" and 6 or 1
  for _ = 1, drops do
    gems[#gems + 1] = {
      x = ex + love.math.random(-12, 12),
      y = ey + love.math.random(-12, 12),
      r = 6,
      val = math.max(1, math.floor(e.xp / drops))
    }
  end
  table.remove(enemies, index)
end

local shopItems = {
  {
    id = "hp", name = "Armor Plate", desc = "+1 Starting Max HP",
    cost = function() return 25 + meta.hpLvl * 20 end,
    owned = function() return meta.hpLvl >= 5 end,
    label = function() return "Lv " .. meta.hpLvl .. "/5" end,
    buy = function() meta.hpLvl = meta.hpLvl + 1 end
  },
  {
    id = "spd", name = "Thrusters", desc = "+15 Base Move Speed",
    cost = function() return 25 + meta.spdLvl * 20 end,
    owned = function() return meta.spdLvl >= 5 end,
    label = function() return "Lv " .. meta.spdLvl .. "/5" end,
    buy = function() meta.spdLvl = meta.spdLvl + 1 end
  },
  {
    id = "dmg", name = "Plasma Core", desc = "+1 Starting Damage",
    cost = function() return 40 + meta.dmgLvl * 35 end,
    owned = function() return meta.dmgLvl >= 3 end,
    label = function() return "Lv " .. meta.dmgLvl .. "/3" end,
    buy = function() meta.dmgLvl = meta.dmgLvl + 1 end
  },
  {
    id = "greed", name = "Coin Magnet", desc = "+1 Coin Per Kill",
    cost = function() return 30 + meta.greedLvl * 25 end,
    owned = function() return meta.greedLvl >= 4 end,
    label = function() return "Lv " .. meta.greedLvl .. "/4" end,
    buy = function() meta.greedLvl = meta.greedLvl + 1 end
  },
  {
    id = "shotgun", name = "Shotgun", desc = "Wide spread, short range",
    cost = function() return 60 end,
    owned = function() return meta.hasShotgun end,
    label = function() return meta.weapon == "shotgun" and "EQUIPPED" or (meta.hasShotgun and "EQUIP" or "60c") end,
    buy = function() meta.hasShotgun = true; meta.weapon = "shotgun" end,
    equip = function() meta.weapon = (meta.weapon == "shotgun") and "pulse" or "shotgun" end
  },
  {
    id = "burst", name = "Burst Rifle", desc = "3-shot rapid volley",
    cost = function() return 80 end,
    owned = function() return meta.hasBurst end,
    label = function() return meta.weapon == "burst" and "EQUIPPED" or (meta.hasBurst and "EQUIP" or "80c") end,
    buy = function() meta.hasBurst = true; meta.weapon = "burst" end,
    equip = function() meta.weapon = (meta.weapon == "burst") and "pulse" or "burst" end
  },
  {
    id = "orb", name = "Starter Drone", desc = "Begin run with 1 orb",
    cost = function() return 90 end,
    owned = function() return meta.hasOrb end,
    label = function() return meta.hasOrb and "ACTIVE" or "90c" end,
    buy = function() meta.hasOrb = true end
  },
}


local function shopCardRect(i)
  local cols = 4
  local cw, ch, gap = 165, 130, 16
  local row = math.floor((i - 1) / cols)
  local col = (i - 1) % cols
  local rowCount = (row == 0) and 4 or (#shopItems - 4)
  local startX = (w - (rowCount * cw + (rowCount - 1) * gap)) / 2
  return {
    x = startX + col * (cw + gap),
    y = 145 + row * (ch + 20) + (ui.shopY or 0),
    w = cw, h = ch
}
end
local function openShop()
  state = "shop"
  ui.shopY = 140
  cupid.tween(ui, 0.35, { shopY = 0 }, "outBack")
end


local function updatePlaying(dt)
  if hitstop > 0 then
    hitstop = math.max(0, hitstop - dt)
    return
  end
timer = timer + dt
  local newWave = 1 + math.floor(timer / 20)
  if newWave > wave then
    wave = newWave
    banner("WAVE " .. wave)
  end
if shake > 0 then shake = math.max(0, shake - dt) end
  if comboTimer > 0 then
    comboTimer = comboTimer - dt
    if comboTimer <= 0 then combo = 0 end
  end
local ix = cupid.input.axis("left", "right")
  local iy = cupid.input.axis("up", "down")
  local l = math.sqrt(ix * ix + iy * iy)
  if l > 0 then
    ix, iy = ix / l, iy / l
    p.lx, p.ly = ix, iy
  end
p.dashCd = math.max(0, p.dashCd - dt)
  p.hurt = math.max(0, p.hurt - dt)
  p.frenzy = math.max(0, p.frenzy - dt)
  p.orbAng = p.orbAng + dt * 3.8
if cupid.input.pressed("dash") and p.dashCd <= 0 then
    p.dashLeft = 0.14
    p.dashCd = p.dashMax
    p.hurt = math.max(p.hurt, 0.22)
    p.dvx, p.dvy = p.lx * 560, p.ly * 560
    boom(p.x + 12, p.y + 12, { 0.3, 0.9, 1 }, 8, 100)
    playSfx("dash")
  end
local dx, dy
  if p.dashLeft > 0 then
    p.dashLeft = p.dashLeft - dt
    dx, dy = p.dvx * dt, p.dvy * dt
    trails[#trails + 1] = { x = p.x, y = p.y, w = p.w, h = p.h, a = 0.55 }
  else
    dx, dy = ix * p.spd * dt, iy * p.spd * dt
  end
  cupid.move(p, dx, dy, walls)
local rateScale = (meta.weapon == "shotgun") and 1.35 or ((meta.weapon == "burst") and 1.45 or 1.0)
  if p.frenzy > 0 then rateScale = rateScale * 0.55 end
  p.cd = p.cd - dt
  if p.cd <= 0 then
    shoot()
    p.cd = p.rate * rateScale
  end
local px, py = p.x + p.w / 2, p.y + p.h / 2
for _, hz in ipairs(hazards) do
    hz.t = hz.t - dt
    if hz.t <= 0 then
      if hz.phase == "idle" then hz.phase, hz.t = "warn", 1.2
      elseif hz.phase == "warn" then hz.phase, hz.t = "active", 0.9; shake = 0.2; shakeMag = 5
      else hz.phase, hz.t = "idle", 3.5 end
    end
    if hz.phase == "active" then
      if dist(px, py, hz.x, hz.y) < hz.r then
        hurtPlayer(px, py)
        if state ~= "playing" then return end
      end
      for j = #enemies, 1, -1 do
        local e = enemies[j]
        if dist(e.x + e.w / 2, e.y + e.h / 2, hz.x, hz.y) < hz.r then
          e.hp = e.hp - 12 * dt
          e.flash = 0.06
          if e.hp <= 0 then killEnemy(e, j) end
        end
      end
    end
  end
for i = #bullets, 1, -1 do
    local b = bullets[i]
    b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
    b.life = b.life - dt
local kill = b.life <= 0
    if not kill then
      for _, wall in ipairs(walls) do
        if cupid.pointInside(wall, b.x, b.y) then
          boom(b.x, b.y, { 1, 0.95, 0.4 }, 4, 80)
          kill = true
          break
        end
      end
    end
if not kill then
      for j = #enemies, 1, -1 do
        local e = enemies[j]
        local ex, ey = e.x + e.w / 2, e.y + e.h / 2
        if cupid.circlesOverlap(b.x, b.y, b.r, ex, ey, e.w * 0.52) then
          e.hp = e.hp - b.dmg
          e.flash = 0.08
          boom(b.x, b.y, e.col, 5, 110)
          playSfx("hit", 0.9 + love.math.random() * 0.2)
          kill = true
          if e.hp <= 0 then killEnemy(e, j) end
          break
        end
      end
    end
    if kill then table.remove(bullets, i) end
  end
for i = #ebullets, 1, -1 do
    local b = ebullets[i]
    b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
    b.life = b.life - dt
    local kill = b.life <= 0
    if not kill then
      for _, wall in ipairs(walls) do
        if cupid.pointInside(wall, b.x, b.y) then kill = true; break end
      end
    end
    if not kill and cupid.circlesOverlap(b.x, b.y, b.r, px, py, p.w * 0.45) then
      kill = true
      hurtPlayer(px, py)
      if state ~= "playing" then return end
    end
    if kill then table.remove(ebullets, i) end
  end
  
if p.orbs > 0 then
    for k = 1, p.orbs do
      local a = p.orbAng + (k - 1) * (math.pi * 2 / p.orbs)
      local ox, oy = px + math.cos(a) * 52, py + math.sin(a) * 52
      for j = #enemies, 1, -1 do
        local e = enemies[j]
        local ex, ey = e.x + e.w / 2, e.y + e.h / 2
        if (e.orbCd or 0) <= 0 and cupid.circlesOverlap(ox, oy, 8, ex, ey, e.w * 0.5) then
          e.hp = e.hp - p.dmg
          e.orbCd = 0.35
          e.flash = 0.08
          boom(ox, oy, { 0.3, 0.95, 1 }, 4, 90)
          if e.hp <= 0 then killEnemy(e, j) end
        end
      end
    end
  end

  
for _, e in ipairs(enemies) do
    e.flash = math.max(0, e.flash - dt)
    if e.orbCd and e.orbCd > 0 then e.orbCd = e.orbCd - dt end
    local ex, ey = e.x + e.w / 2, e.y + e.h / 2
    local d = dist(ex, ey, px, py)
if e.kind == "shooter" then
      if d > 190 then
        cupid.move(e, (px - ex) / d * e.spd * dt, (py - ey) / d * e.spd * dt, walls)
      elseif d < 120 and d > 1 then
        cupid.move(e, -(px - ex) / d * e.spd * 0.6 * dt, -(py - ey) / d * e.spd * 0.6 * dt, walls)
      end
      e.shootCd = (e.shootCd or 2) - dt
      if e.shootCd <= 0 then
        e.shootCd = 2.1
        local a = math.atan2(py - ey, px - ex)
        ebullets[#ebullets + 1] = {
          x = ex, y = ey, vx = math.cos(a) * 210, vy = math.sin(a) * 210, r = 5, life = 3.2
        }
      end
    else
      if d > 1 then
        cupid.move(e, (px - ex) / d * e.spd * dt, (py - ey) / d * e.spd * dt, walls)
      end
      if e.kind == "boss" then
        e.shootCd = (e.shootCd or 3) - dt
        if e.shootCd <= 0 then
          e.shootCd = 3.2
          for k = 0, 7 do
            local a = k * (math.pi / 4) + timer
            ebullets[#ebullets + 1] = {
              x = ex, y = ey, vx = math.cos(a) * 190, vy = math.sin(a) * 190, r = 6, life = 3.5
            }
          end
        end
      end
    end
if cupid.overlaps(p, e) then
      hurtPlayer(px, py)
      if state ~= "playing" then return end
    end
  end
  
for i = #pickups, 1, -1 do
    local pk = pickups[i]
    pk.life = pk.life - dt
    if pk.life <= 0 then
      table.remove(pickups, i)
    elseif cupid.circlesOverlap(pk.x, pk.y, pk.r, px, py, p.w * 0.6) then
      if pk.kind == "heal" then
        p.hp = math.min(p.maxHp, p.hp + 1)
        popup(px, py - 10, "+1 HP", { 1, 0.35, 0.55 })
      elseif pk.kind == "magnet" then
        for _, g in ipairs(gems) do g.pullAll = true end
        popup(px, py - 10, "MAGNET!", { 0.3, 0.95, 0.8 })
      else
        p.frenzy = 4.5
        popup(px, py - 10, "FRENZY!", { 1, 0.85, 0.25 })
      end
      playSfx("levelup", 1.25)
      table.remove(pickups, i)
    end
  end
  
for i = #gems, 1, -1 do
    local g = gems[i]
    local d = dist(g.x, g.y, px, py)
    if g.pullAll or d < p.mag then
      local pull = g.pullAll and 520 or 290
      g.x = g.x + (px - g.x) / math.max(1, d) * pull * dt
      g.y = g.y + (py - g.y) / math.max(1, d) * pull * dt
    end
    if cupid.circlesOverlap(g.x, g.y, g.r, px, py, p.w * 0.55) then
      p.xp = p.xp + g.val
      score = score + 5
      table.remove(gems, i)
      if p.xp >= p.need then
        p.xp = p.xp - p.need
        p.lvl = p.lvl + 1
        p.need = math.floor(p.need * 1.35) + 4
        openLevelUp()
        return
      end
    end
  end
for i = #trails, 1, -1 do
    trails[i].a = trails[i].a - dt * 3.5
    if trails[i].a <= 0 then table.remove(trails, i) end
  end
  for i = #sparks, 1, -1 do
    local s = sparks[i]
    s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
    s.vx, s.vy = s.vx * 0.94, s.vy * 0.94
    s.life = s.life - dt
    if s.life <= 0 then table.remove(sparks, i) end
  end
  for i = #texts, 1, -1 do
    if texts[i].done then table.remove(texts, i) end
  end
end



local function drawWorld()
  love.graphics.clear(0.08, 0.09, 0.14)
  love.graphics.setColor(0.13, 0.15, 0.22)
  for gx = 0, w, 40 do love.graphics.line(gx, 0, gx, h) end
  for gy = 0, h, 40 do love.graphics.line(0, gy, w, gy) end
love.graphics.push()
  if shake > 0 then
    love.graphics.translate(
      (love.math.random() - 0.5) * shakeMag * 2,
      (love.math.random() - 0.5) * shakeMag * 2
    )
  end

  
for _, hz in ipairs(hazards) do
    if hz.phase == "idle" then
      love.graphics.setColor(0.25, 0.30, 0.42, 0.25)
    elseif hz.phase == "warn" then
      local a = 0.25 + math.abs(math.sin(love.timer.getTime() * 14)) * 0.35
      love.graphics.setColor(1, 0.85, 0.2, a)
    else
      love.graphics.setColor(1, 0.22, 0.35, 0.55)
    end
    love.graphics.circle("fill", hz.x, hz.y, hz.r)
    love.graphics.setColor(1, 1, 1, 0.25)
    love.graphics.circle("line", hz.x, hz.y, hz.r)
  end
  
for _, wall in ipairs(walls) do
    love.graphics.setColor(0.20, 0.24, 0.35)
    love.graphics.rectangle("fill", wall.x, wall.y, wall.w, wall.h, 4, 4)
    love.graphics.setColor(0.32, 0.40, 0.58)
    love.graphics.rectangle("line", wall.x, wall.y, wall.w, wall.h, 4, 4)
  end
  
for _, g in ipairs(gems) do
    love.graphics.setColor(0.25, 0.95, 0.72)
    love.graphics.circle("fill", g.x, g.y, g.r)
  end
  
  for _, pk in ipairs(pickups) do
    local col = pk.kind == "heal" and {1, 0.3, 0.55} or (pk.kind == "magnet" and {0.25, 0.9, 1} or {1, 0.82, 0.2})
    love.graphics.setColor(col)
    love.graphics.circle("fill", pk.x, pk.y, pk.r)
    love.graphics.setColor(1, 1, 1)
    love.graphics.circle("line", pk.x, pk.y, pk.r)
  end
  
for _, tr in ipairs(trails) do
    love.graphics.setColor(0.22, 0.78, 1, tr.a)
    love.graphics.rectangle("fill", tr.x, tr.y, tr.w, tr.h, 5, 5)
  end
  

for _, e in ipairs(enemies) do
    local img = sprites[e.kind]
    if img then
      love.graphics.setColor(e.flash > 0 and {1, 0.35, 0.35} or {1, 1, 1})
      love.graphics.draw(img, e.x, e.y, 0, e.w / img:getWidth(), e.h / img:getHeight())
    else
      love.graphics.setColor(e.flash > 0 and {1, 1, 1} or e.col)
      love.graphics.rectangle("fill", e.x, e.y, e.w, e.h, 4, 4)
    end
    if e.kind == "boss" then
      local pct = clamp(e.hp / e.maxHp, 0, 1)
      love.graphics.setColor(0, 0, 0, 0.7)
      love.graphics.rectangle("fill", e.x - 6, e.y - 12, e.w + 12, 6)
      love.graphics.setColor(1, 0.3, 0.4)
      love.graphics.rectangle("fill", e.x - 6, e.y - 12, (e.w + 12) * pct, 6)
    end
  end


    
love.graphics.setColor(1, 0.94, 0.38)
  for _, b in ipairs(bullets) do love.graphics.circle("fill", b.x, b.y, b.r) end
  love.graphics.setColor(1, 0.28, 0.42)
  for _, b in ipairs(ebullets) do love.graphics.circle("fill", b.x, b.y, b.r) end
if p.x then
    local blink = p.hurt > 0 and math.floor(love.timer.getTime() * 16) % 2 == 0

    if not blink then
      if sprites.player then
        love.graphics.setColor(p.frenzy > 0 and {1, 0.9, 0.4} or {1, 1, 1})
        love.graphics.draw(sprites.player, p.x, p.y, 0, p.w / sprites.player:getWidth(), p.h / sprites.player:getHeight())
      else
        love.graphics.setColor(p.frenzy > 0 and {1, 0.85, 0.25} or {0.22, 0.78, 1})
        love.graphics.rectangle("fill", p.x, p.y, p.w, p.h, 5, 5)
        love.graphics.setColor(1, 1, 1)
        love.graphics.rectangle("line", p.x, p.y, p.w, p.h, 5, 5)
      end
    end
    
    local px, py = p.x + p.w / 2, p.y + p.h / 2
    for k = 1, (p.orbs or 0) do
      local a = p.orbAng + (k - 1) * (math.pi * 2 / p.orbs)
      love.graphics.setColor(0.3, 0.95, 1)
      love.graphics.circle("fill", px + math.cos(a) * 52, py + math.sin(a) * 52, 7)
    end
  end
for _, s in ipairs(sparks) do
    love.graphics.setColor(s.col[1], s.col[2], s.col[3], s.life / s.max)
    love.graphics.circle("fill", s.x, s.y, s.r)
  end
  for _, t in ipairs(texts) do
    love.graphics.setColor(t.col[1], t.col[2], t.col[3], t.a)
    love.graphics.print(t.msg, t.x - 16, t.y)
  end
  love.graphics.pop()
end

local function layoutButtons()
  playBtn.x = w / 2 - playBtn.w / 2
  shopBtn.x = w / 2 - shopBtn.w / 2
  mapBtn.x  = w / 2 - mapBtn.w / 2
  retryBtn.x = w / 2 - retryBtn.w / 2
  overShopBtn.x = w / 2 - overShopBtn.w / 2
end

function love.load()
  w, h = love.graphics.getDimensions()
  loadMeta()
  buildMap(mapId)
  layoutButtons()
cupid.input.bind("dash", { "space", "lshift", "rshift", "pad:a" })
  cupid.input.bind("shoot", { "z", "mouse:1", "pad:x" })
  cupid.input.bind("pause", { "escape", "p", "pad:start" })
  cupid.input.bind("go", { "return", "space", "pad:a" })
  cupid.input.bind("pick1", "1")
  cupid.input.bind("pick2", "2")
  cupid.input.bind("pick3", "3")
bestScore = cupid.load("best_score", 0)
  bestTime = cupid.load("best_time", 0)
  bestWave = cupid.load("best_wave", 1)
sfx.shoot   = trySound("sfx/shoot.wav")
  sfx.hit     = trySound("sfx/hit.wav")
  sfx.dash    = trySound("sfx/dash.wav")
  sfx.hurt    = trySound("sfx/hurt.wav")
  sfx.levelup = trySound("sfx/levelup.wav")
  
  sprites.player  = trySprite("sprites/player.png")
  sprites.basic   = trySprite("sprites/basic.png")
  sprites.fast    = trySprite("sprites/fast.png")
  sprites.tank    = trySprite("sprites/tank.png")
  sprites.shooter = trySprite("sprites/shooter.png")
  sprites.split   = trySprite("sprites/split.png")
  sprites.boss    = trySprite("sprites/boss.png")
ui.shopY = 0
  cupid.tween(ui, 0.7, { titleY = 105 }, "outBack")
end

function love.resize(nw, nh)
  w, h = nw, nh
  buildMap(mapId)
  layoutButtons()
end

function love.mousepressed(x, y, btn)
  if btn ~= 1 then return end
if state == "title" then
    if cupid.pointInside(playBtn, x, y) then startRun()
    elseif cupid.pointInside(shopBtn, x, y) then openShop()
    elseif cupid.pointInside(mapBtn, x, y) then
      mapId = (mapId % #maps) + 1
      buildMap(mapId)
    end
  elseif state == "shop" then
    if cupid.pointInside(backBtn, x, y) then
      state = "title"
      return
    end
    for i, item in ipairs(shopItems) do
      if cupid.pointInside(shopCardRect(i), x, y) then
        if item.owned() then
          if item.equip then item.equip(); saveMeta() end
        else
          local price = item.cost()
          if meta.coins >= price then
            meta.coins = meta.coins - price
            item.buy()
            saveMeta()
            playSfx("levelup")
          end
        end
        return
      end
    end
  elseif state == "gameover" then
    if cupid.pointInside(retryBtn, x, y) then startRun()
    elseif cupid.pointInside(overShopBtn, x, y) then openShop() end
  elseif state == "levelup" then
    for i = 1, #choices do
      if cupid.pointInside(cardBox(i), x, y) then
        pickUpgrade(choices[i])
        return
      end
    end
  end
end


function love.update(dt)
  cupid.update(dt)
if state == "title" or state == "gameover" then
    if cupid.input.pressed("go") then startRun() end
    return
  end
  if state == "shop" then
    if cupid.input.pressed("pause") then state = "title" end
    return
  end
  if state == "levelup" then
    if cupid.input.pressed("pick1") then pickUpgrade(choices[1]) end
    if cupid.input.pressed("pick2") then pickUpgrade(choices[2]) end
    if cupid.input.pressed("pick3") then pickUpgrade(choices[3]) end
    return
  end
  if cupid.input.pressed("pause") then
    state = (state == "playing") and "paused" or "playing"
    return
  end
  if state == "paused" then return end
updatePlaying(dt)
end




local function drawHUD()
  if state ~= "title" and state ~= "shop" and p.hp then
    love.graphics.setColor(1, 1, 1)
    love.graphics.print(("SCORE: %d   WAVE: %d   TIME: %ds   COINS: +%d"):format(score, wave, math.floor(timer), runCoins), 28, 24)
    for i = 1, p.maxHp do
      love.graphics.setColor(i <= p.hp and {0.98, 0.30, 0.42} or {0.25, 0.25, 0.32})
      love.graphics.rectangle("fill", 28 + (i - 1) * 20, 46, 15, 10, 2, 2)
    end

    
    local xpPct = clamp(p.xp / p.need, 0, 1)
    love.graphics.setColor(0.18, 0.20, 0.28)
    love.graphics.rectangle("fill", 28, 64, 180, 7, 3, 3)
    love.graphics.setColor(0.25, 0.95, 0.72)
    love.graphics.rectangle("fill", 28, 64, 180 * xpPct, 7, 3, 3)
if combo >= 3 then
      love.graphics.setColor(1, 0.85, 0.3)
      love.graphics.print("COMBO x" .. combo, 220, 46)
    end
    
local ready = p.dashCd <= 0
    love.graphics.setColor(ready and {0.3, 0.9, 1} or {0.5, 0.55, 0.65})
    love.graphics.print(ready and "DASH [SPACE]: READY" or ("DASH: %.1fs"):format(p.dashCd), w - 180, 24)
  end
if ui.bannerA > 0.01 then
    love.graphics.setColor(1, 0.92, 0.4, ui.bannerA)
    love.graphics.printf(ui.banner, 0, 96, w, "center")
  end
end


local function drawTitle()
  love.graphics.setColor(0.05, 0.06, 0.10, 0.82)
  love.graphics.rectangle("fill", 0, 0, w, h)
  love.graphics.setColor(0.22, 0.82, 1)
  love.graphics.printf("SURVIVAL ARENA", 0, ui.titleY, w, "center")
  love.graphics.setColor(0.85, 0.88, 0.95)
  --Check error
  love.graphics.printf("WASD/Arrows: Move  |  Space/Shift: Dash  |  Hold Click: Aim", 0, ui.titleY + 42, w, "center")
  love.graphics.printf(("BEST: %d  |  TIME: %ds  |  WAVE: %d  |  COINS: %d"):format(bestScore, bestTime, bestWave, meta.coins), 0, ui.titleY + 76, w, "center")
  love.graphics.printf("WEAPON: " .. meta.weapon:upper(), 0, ui.titleY + 106, w, "center")
love.graphics.setColor(0.22, 0.78, 1)
  love.graphics.rectangle("fill", playBtn.x, playBtn.y, playBtn.w, playBtn.h, 8, 8)
  love.graphics.setColor(0.05, 0.08, 0.14)
  love.graphics.printf("PLAY", playBtn.x, playBtn.y + 20, playBtn.w, "center")
love.graphics.setColor(0.20, 0.26, 0.38)
  love.graphics.rectangle("fill", shopBtn.x, shopBtn.y, shopBtn.w, shopBtn.h, 8, 8)
  love.graphics.setColor(1, 0.88, 0.35)
  love.graphics.printf("SHOP (" .. meta.coins .. "c)", shopBtn.x, shopBtn.y + 14, shopBtn.w, "center")
love.graphics.setColor(0.16, 0.20, 0.30)
  love.graphics.rectangle("fill", mapBtn.x, mapBtn.y, mapBtn.w, mapBtn.h, 8, 8)
  love.graphics.setColor(0.85, 0.92, 1)
  love.graphics.printf("MAP: " .. maps[mapId].name, mapBtn.x, mapBtn.y + 12, mapBtn.w, "center")
end


local function drawShop()
  love.graphics.setColor(0.05, 0.06, 0.10, 0.88)
  love.graphics.rectangle("fill", 0, 0, w, h)
  love.graphics.setColor(0.22, 0.28, 0.40)
  love.graphics.rectangle("fill", backBtn.x, backBtn.y, backBtn.w, backBtn.h, 6, 6)
  love.graphics.setColor(1, 1, 1)
  love.graphics.printf("< BACK", backBtn.x, backBtn.y + 11, backBtn.w, "center")
love.graphics.setColor(1, 0.88, 0.35)
  love.graphics.printf("UPGRADE SHOP   |   COINS: " .. meta.coins, 0, 40, w, "center")
  love.graphics.setColor(0.75, 0.82, 0.92)
  love.graphics.printf("Click a card to buy or equip (saves automatically)", 0, 74, w, "center")
for i, item in ipairs(shopItems) do
    local r = shopCardRect(i)
    local owned = item.owned()
    local canAfford = meta.coins >= item.cost()
    love.graphics.setColor(0.14, 0.17, 0.26)
    love.graphics.rectangle("fill", r.x, r.y, r.w, r.h, 8, 8)
    love.graphics.setColor(owned and {0.25, 0.95, 0.72} or (canAfford and {1, 0.85, 0.3} or {0.32, 0.36, 0.46}))
    love.graphics.rectangle("line", r.x, r.y, r.w, r.h, 8, 8)
love.graphics.setColor(1, 1, 1)
    love.graphics.printf(item.name, r.x + 8, r.y + 18, r.w - 16, "center")
    love.graphics.setColor(0.76, 0.82, 0.92)
    love.graphics.printf(item.desc, r.x + 8, r.y + 48, r.w - 16, "center")
    love.graphics.setColor(owned and {0.25, 0.95, 0.72} or {1, 0.88, 0.35})
    love.graphics.printf(owned and item.label() or (item.label() .. " - " .. item.cost() .. "c"), r.x + 8, r.y + 94, r.w - 16, "center")
  end
end


local function drawOverlays()
  if state == "paused" then
    love.graphics.setColor(0, 0, 0, 0.65)
    love.graphics.rectangle("fill", 0, 0, w, h)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf("PAUSED\n\nESC or P to resume", 0, h / 2 - 30, w, "center")
  elseif state == "levelup" then
    love.graphics.setColor(0, 0, 0, 0.72)
    love.graphics.rectangle("fill", 0, 0, w, h)
    love.graphics.setColor(0.25, 0.95, 0.72)
    love.graphics.printf("LEVEL UP! Pick one (click or 1-3)", 0, h / 2 - 125, w, "center")
    for i, c in ipairs(choices) do
      local r = cardBox(i)
      love.graphics.setColor(0.15, 0.18, 0.28)
      love.graphics.rectangle("fill", r.x, r.y, r.w, r.h, 8, 8)
      love.graphics.setColor(0.25, 0.95, 0.72)
      love.graphics.rectangle("line", r.x, r.y, r.w, r.h, 8, 8)
      love.graphics.setColor(1, 1, 1)
      love.graphics.printf("[" .. i .. "] " .. c.name, r.x + 10, r.y + 38, r.w - 20, "center")
      love.graphics.setColor(0.78, 0.85, 0.95)
      love.graphics.printf(c.desc, r.x + 10, r.y + 82, r.w - 20, "center")
    end
  elseif state == "gameover" then
    love.graphics.setColor(0, 0, 0, 0.76)
    love.graphics.rectangle("fill", 0, 0, w, h)
    love.graphics.setColor(1, 0.32, 0.42)
    love.graphics.printf("GAME OVER", 0, 175, w, "center")
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(("SCORE: %d (BEST %d)\nTIME: %ds (BEST %ds)\nWAVE: %d (BEST %d)\nCOINS EARNED: +%d (TOTAL %d)"):format(
      score, bestScore, math.floor(timer), bestTime, wave, bestWave, runCoins, meta.coins
      ), 0, 220, w, "center")
love.graphics.setColor(0.25, 0.95, 0.72)
    love.graphics.rectangle("fill", retryBtn.x, retryBtn.y, retryBtn.w, retryBtn.h, 8, 8)
    love.graphics.setColor(0.05, 0.08, 0.14)
    love.graphics.printf("PLAY AGAIN", retryBtn.x, retryBtn.y + 20, retryBtn.w, "center")
love.graphics.setColor(0.20, 0.26, 0.38)
    love.graphics.rectangle("fill", overShopBtn.x, overShopBtn.y, overShopBtn.w, overShopBtn.h, 8, 8)
    love.graphics.setColor(1, 0.88, 0.35)
    love.graphics.printf("SHOP (" .. meta.coins .. "c)", overShopBtn.x, overShopBtn.y + 14, overShopBtn.w, "center")
  end
end

function love.draw()
  drawWorld()
  drawHUD()
  if state == "title" then drawTitle()
  elseif state == "shop" then drawShop()
  else drawOverlays() end
end







