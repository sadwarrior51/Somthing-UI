local current = 'About'
local themes = {
  dark  = { ThemeMode='dark',  GlassColor='30,31,34',    TextColor='255,255,255', FadedColor='255,255,255,60', EdgeColor='255,255,255,35' },
  light = { ThemeMode='light', GlassColor='255,255,255', TextColor='35,35,35',    FadedColor='35,35,35,70',    EdgeColor='255,255,255,140' },
}
local accents = { '226,32,31', '232,137,12', '245,197,24', '46,170,90', '40,120,255', '140,90,230' }

local function file() return SKIN:GetVariable('@') .. 'Variables.inc' end
local function write(key, value) SKIN:Bang('!WriteKeyValue', 'Variables', key, tostring(value), file()) end
local function set(m, o, v) SKIN:Bang('!SetOption', m, o, v) end

local function group(action, name) SKIN:Bang(action, name) end

function Show(page)
  for _, g in ipairs({ 'About', 'Settings', 'Wallpaper', 'Nav' }) do group('!HideMeterGroup', g) end
  group('!ShowMeterGroup', page)
  if page ~= 'About' then
    group('!ShowMeterGroup', 'Nav')
    local mode = themes[SKIN:GetVariable('ThemeMode') or 'dark']
    for _, t in ipairs({ 'Settings', 'Wallpaper' }) do
      local on = t == page
      set(t .. 'Tab', 'Shape', string.format('Rectangle %s,28,14 | Fill Color %s | StrokeWidth 0',
          t == 'Settings' and '24,18,96' or '126,18,112', on and mode.TextColor or mode.FadedColor))
      set(t .. 'TabLabel', 'FontColor', on and mode.GlassColor or mode.TextColor)
    end
  end
  current = page
  SKIN:Bang('!UpdateMeter', '*'); SKIN:Bang('!Redraw')
  if page == 'Wallpaper' then OpenWallpapers() end
end

function Cross()
  if current == 'About' then Show('Settings') else SKIN:Bang('!DeactivateConfig') end
end

local function exists(path)
  local f = io.open(path, 'rb')
  if f then f:close() return true end
  return false
end

local ROW, VIEW_TOP, BAR_H = 76, 62, 142
local pos, target, count = 0, 0, 0
local function wallpaper(n) return SKIN:GetVariable('@') .. 'Wallpapers\\' .. n .. '.jpg' end

local function rows() return math.max(2, math.ceil(count / 3)) end
local function maxScroll() return math.max(0, (rows() - 2) * ROW) end
local function clamp(v) return math.max(0, math.min(maxScroll(), v)) end
local function handle()
  if maxScroll() == 0 then return BAR_H end
  return math.max(24, BAR_H * 2 / rows())
end

-- nine recycled slots slide inside the clipped view
local function place()
  pos = clamp(pos)
  local first = math.floor(pos / ROW)
  local shift = pos - first * ROW
  for k = 1, 9 do
    local n = first * 3 + k
    local x = ((k - 1) % 3) * 118
    -- FIXED: added VIEW_TOP so row 1 starts at the top of the visible window instead of being cut off above it
    local y = VIEW_TOP + math.floor(math.floor((k - 1) / 3) * ROW - shift + 0.5)
    local valid = n >= 1 and n <= count
    if not valid then y = 500 end
    local path = wallpaper(n)
    set('Slot' .. k, 'X', x); set('Slot' .. k, 'Y', y)
    set('SlotLabel' .. k, 'X', x + 53); set('SlotLabel' .. k, 'Y', y + 33)
    set('SlotLabel' .. k, 'Text', valid and (n .. '.JPG') or '')
    set('Thumb' .. k, 'X', x); set('Thumb' .. k, 'Y', y)
    set('Thumb' .. k, 'ImageName', valid and path or '')
  end
  local h = handle()
  local travel = BAR_H - h
  local top = VIEW_TOP + (maxScroll() > 0 and travel * pos / maxScroll() or 0)
  set('BarHandle', 'Shape', string.format('Rectangle 373,%.1f,6,%.1f,3 | Fill Color %s | StrokeWidth 0',
      top, h, SKIN:GetVariable('FillColor') or '226,32,31'))
  SKIN:Bang('!UpdateMeterGroup', 'Wallpaper'); SKIN:Bang('!Redraw')
end

function OpenWallpapers()
  count = 0
  while exists(wallpaper(count + 1)) do count = count + 1 end
  target = 0; pos = 0
  place()
end

function Scroll(step)
  if current == 'Wallpaper' then target = clamp(target + step * ROW) end
end

-- click or drag on the scroll bar
function Bar(y)
  if current ~= 'Wallpaper' or maxScroll() == 0 then return end
  local h = handle()
  local denom = BAR_H - h
  if denom <= 0 then return end
  local part = math.max(0, math.min(1, (y - VIEW_TOP - h / 2) / denom))
  target = clamp(part * maxScroll())
end

function Update()
  if current ~= 'Wallpaper' or pos == target then return 0 end
  pos = pos + (target - pos) * 0.25
  if math.abs(target - pos) < 0.5 then pos = target end
  place()
  return pos
end

function Wall(k)
  local first = math.floor(pos / ROW)
  local n = first * 3 + k
  if n >= 1 and n <= count then SKIN:Bang('!SetWallpaper', wallpaper(n), 'Fill') end
end

function Picked()
  local path = SKIN:GetMeasure('mPick'):GetStringValue():gsub('[\r\n]+$', '')
  if path ~= '' then SKIN:Bang('!SetWallpaper', path, 'Fill') end
end

function Initialize()
  -- first run: add any missing settings, keeping everything else in the file
  local mode, alpha, fill = SKIN:GetVariable('ThemeMode'), SKIN:GetVariable('GlassAlpha'), SKIN:GetVariable('FillColor')
  if not (mode and alpha and fill) then
    local f = io.open(file(), 'r')
    if f then f:close() else
      f = io.open(file(), 'w')
      if not f then return end
      f:write('[Variables]\n'); f:close()
    end
    for k, v in pairs(themes[mode or 'dark']) do write(k, v) end
    write('GlassAlpha', alpha or 185)
    write('FillColor', fill or accents[1])
    SKIN:Bang('!Refresh')
    return
  end

  local text = themes[mode].TextColor
  for name, m in pairs({ Dark = 'dark', Light = 'light' }) do
    local on = mode == m
    set(name .. 'Pill', 'Shape', string.format('Rectangle %d,88,166,36,18 | Fill Color %s | StrokeWidth 0',
        m == 'dark' and 24 or 200, on and text or themes[mode].FadedColor))
    set(name .. 'Label', 'FontColor', on and themes[mode].GlassColor or text)
  end
  for i, colour in ipairs(accents) do
    local ring = colour == fill and text or '0,0,0,0'
    set('Accent' .. i, 'Shape2', string.format('Ellipse %d,174,19 | Fill Color 0,0,0,0 | StrokeWidth 2 | Stroke Color %s', 42 + (i - 1) * 61, ring))
  end
  local lit = math.floor(tonumber(alpha) / 255 * 20 + 0.5)
  for i = 1, 20 do
    set('Slider', i == 1 and 'Shape' or 'Shape' .. i, string.format('Ellipse %.1f,244,5.5 | Fill Color %s | StrokeWidth 0',
        31.5 + (i - 1) * 17.2, i <= lit and fill or themes[mode].FadedColor))
  end
  set('Percent', 'Text', math.floor(tonumber(alpha) / 255 * 100 + 0.5) .. '%')
  -- About shows only the very first time; afterwards use the i button
  local page = SKIN:GetVariable('AboutSeen') == '1' and 'Settings' or 'About'
  write('AboutSeen', 1)
  Show(page)
end

function Mode(mode)
  for k, v in pairs(themes[mode]) do write(k, v) end
  SKIN:Bang('!RefreshApp')
end

function Accent(i)
  write('FillColor', accents[i])
  SKIN:Bang('!RefreshApp')
end

function Glass(percent)
  local p = math.max(8, math.min(100, tonumber(percent) or 70))
  write('GlassAlpha', math.floor(p * 2.55 + 0.5))
  SKIN:Bang('!RefreshApp')
end