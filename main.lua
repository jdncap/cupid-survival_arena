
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












