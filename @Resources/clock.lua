-- 3 x 5 tiles per digit. S solid, h/v stripes, 7 9 1 3 rounded corner (numpad position)
local T, MAX = 20, 40
local G = {
 ['0']={'7S9','S.S','S.S','S.S','1S3'}, ['1']={'hS.','.S.','.S.','.S.','vSv'},
 ['2']={'hS9','..S','7S3','S..','Shh'}, ['3']={'hS9','..S','.SS','..S','hS3'},
 ['4']={'S.S','S.S','1SS','..S','..v'}, ['5']={'SSh','S..','SS9','..S','hS3'},
 ['6']={'7Sh','S..','SS9','S.S','1S3'}, ['7']={'hSS','..S','..S','..v','..v'},
 ['8']={'7S9','S.S','SSS','S.S','1S3'}, ['9']={'7S9','S.S','1SS','..S','hS3'},
}
local shown = ''

local function draw(meter, char, colour)
  local n = 0
  local function set(option, value) SKIN:Bang('!SetOption', meter, option, value) end
  local function add(shape)
    n = n + 1
    set(n == 1 and 'Shape' or 'Shape' .. n, shape)
  end
  local paint = ' | Fill Color ' .. colour .. ' | StrokeWidth 0'

  for r, line in ipairs(G[char]) do
    for c = 1, 3 do
      local k = line:sub(c, c)
      local x, y = (c - 1) * T, (r - 1) * T
      local X, Y = x + T, y + T
      if k == 'S' then
        add(string.format('Rectangle %d,%d,%d,%d', x, y, T, T) .. paint)
      elseif k == 'h' then
        for i = 0, 3 do add(string.format('Rectangle %d,%d,%d,2', x, y + 1 + i * 5, T) .. paint) end
      elseif k == 'v' then
        for i = 0, 3 do add(string.format('Rectangle %d,%d,2,%d', x + 1 + i * 5, y, T) .. paint) end
      elseif k ~= '.' then
        local p
        if k == '7' then p = {X, y, 'LineTo', X, Y, 'LineTo', x, Y, X, y}
        elseif k == '9' then p = {x, y, X, Y, 'LineTo', x, Y}
        elseif k == '3' then p = {X, y, x, Y, 'LineTo', x, y}
        else p = {X, Y, x, y, 'LineTo', X, y} end
        local path
        if k == '7' then
          path = string.format('%d,%d | LineTo %d,%d | LineTo %d,%d | ArcTo %d,%d,%d,%d,0,0 | ClosePath 1', X, y, X, Y, x, Y, X, y, T, T)
        else
          path = string.format('%d,%d | ArcTo %d,%d,%d,%d,0,0 | LineTo %d,%d | ClosePath 1', p[1], p[2], p[3], p[4], T, T, p[6], p[7])
        end
        local name = 'P' .. r .. c
        set(name, path)
        add('Path ' .. name .. paint)
      end
    end
  end

  for i = n + 1, MAX do set('Shape' .. i, 'Rectangle 0,0,0,0 | StrokeWidth 0') end
end

function Update()
  local now = os.date('%I%M')
  if now == shown then return 0 end
  shown = now
  local red, other = SKIN:GetVariable('Red'), SKIN:GetVariable('MinuteColor')
  for i = 1, 4 do draw('Digit' .. i, now:sub(i, i), i <= 2 and red or other) end
  SKIN:Bang('!UpdateMeter', '*')
  SKIN:Bang('!Redraw')
  return 0
end
