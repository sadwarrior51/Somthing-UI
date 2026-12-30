local STEP, PER, MAX = 30, 9, 120   -- 30 s per step, 9 degrees per step, 120 steps = 60 min
local CX, CY, R = 95, 86, 59
local angle, last = 90, 0             -- 90 degrees = 5 minutes
local total, left = 300, 300
local mode, running, endAt, tick = 'setup', false, 0, 0

local function set(m, o, v) SKIN:Bang('!SetOption', m, o, v) end
local function redraw() SKIN:Bang('!UpdateMeter', '*'); SKIN:Bang('!Redraw') end

local function pointer(x, y)
  return math.deg(math.atan2(x - CX, CY - y)) % 360
end

local function dial()
  local steps = math.floor(angle / PER + 0.5)
  total = steps * STEP
  local snapped = steps * PER
  local part = snapped - math.floor((snapped - 1) / 360) * 360
  local a = math.rad(part)
  set('Knob', 'Shape', string.format('Ellipse %.1f,%.1f,11 | Fill Color 225,228,242 | StrokeWidth 0',
      CX + R * math.sin(a), CY - R * math.cos(a)))
  set('TimeText', 'Text', string.format('%02d:%02d', math.floor(total / 60), total % 60))
end

-- hourglass dots: top drains row by row, bottom fills from the floor up
local dots = {}
local function row(width, y)
  for i = 1, width do dots[#dots + 1] = { 95 + (i - (width + 1) / 2) * 11, y } end
end
row(7, 26); row(7, 37); row(5, 48); row(3, 59)     -- dots 1-22: top
row(1, 70); row(1, 81)                             -- dots 23-24: falling sand
row(7, 125); row(7, 114); row(5, 103); row(3, 92)  -- dots 25-46: bottom

local function glass()
  local n = math.ceil(22 * left / total)
  local flash = left <= 0 and tick % 4 < 2
  for i, p in ipairs(dots) do
    local lit
    if i <= 22 then lit = i > 22 - n
    elseif i <= 24 then lit = running and (tick + i) % 2 == 0
    else lit = i - 24 <= 22 - n and not flash end
    set('Sand', i == 1 and 'Shape' or 'Shape' .. i,
        string.format('Ellipse %d,%d,4 | Fill Color %s | StrokeWidth 0',
                      math.floor(p[1]), p[2], lit and '215,25,33' or '52,52,56'))
  end
  SKIN:Bang(running and '!ShowMeter' or '!HideMeter', 'PauseIcon')
  SKIN:Bang(running and '!HideMeter' or '!ShowMeter', 'PlayIcon')
end

function Initialize() dial() end

function Grab(x, y) last = pointer(x, y) end

function Drag(x, y)
  if mode ~= 'setup' then return end
  local now = pointer(x, y)
  local delta = (now - last + 180) % 360 - 180
  last = now
  angle = math.max(PER, math.min(MAX * PER, angle + delta))
  dial(); redraw()
end

function Start()
  mode, left, running = 'run', total, true
  endAt = os.time() + left
  SKIN:Bang('!CommandMeasure', 'mMouse', 'Stop')
  SKIN:Bang('!Draggable', '1')
  SKIN:Bang('!HideMeterGroup', 'Setup')
  SKIN:Bang('!ShowMeterGroup', 'Run')
  glass(); redraw()
end

function Toggle()
  if running then
    left, running = math.max(0, endAt - os.time()), false
  else
    if left <= 0 then left = total end
    endAt, running = os.time() + left, true
  end
  glass(); redraw()
end

function Reset()
  left, running = total, false
  glass(); redraw()
end

function Back()
  mode, running = 'setup', false
  SKIN:Bang('!HideMeterGroup', 'Run')
  SKIN:Bang('!ShowMeterGroup', 'Setup')
  dial(); redraw()
end

function Update()
  if mode ~= 'run' then return total end
  tick = tick + 1
  if running then
    left = math.max(0, endAt - os.time())
    if left == 0 then
      running = false
      SKIN:Bang('Play', (os.getenv('WINDIR') or 'C:\\Windows') .. '\\Media\\Alarm01.wav')
    end
  end
  glass(); redraw()
  return left
end
