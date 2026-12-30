local function set(m, o, v) SKIN:Bang('!SetOption', m, o, v) end

function Update()
  local now = os.date('*t')
  local first = os.date('*t', os.time{year = now.year, month = now.month, day = 1, hour = 12}).wday
  local last = os.date('*t', os.time{year = now.year, month = now.month + 1, day = 0, hour = 12}).day

  set('Month', 'Text', os.date('%b'))
  set('Year', 'Text', tostring(now.year))

  for i = 1, 42 do
    local day = i - first + 1
    local colour = '#Text#'
    if day < now.day then colour = '#Dim#' end
    if day == now.day then
      colour = '#TodayText#'
      set('TodayCircle', 'Shape', SKIN:ReplaceVariables(string.format('Ellipse %d,%d,10 | Fill Color #Today# | StrokeWidth 0',
          20 + 25 * ((i - 1) % 7), 64 + 21 * math.floor((i - 1) / 7))))
    end
    set('D' .. i, 'FontColor', SKIN:ReplaceVariables(colour))
    set('D' .. i, 'Text', (day >= 1 and day <= last) and tostring(day) or ' ')
  end

  SKIN:Bang('!UpdateMeter', '*')
  SKIN:Bang('!Redraw')
  return now.day
end
