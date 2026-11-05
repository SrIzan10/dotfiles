--!nonstrict
-- Month grid that shows every synced event inside its day cell, Google
-- Calendar style. Events come from the shell's calendar service
-- ([calendar.account.*] in desktop.toml), so there is no fetching here.

local CELL_W = 82
local CELL_H = 58
local CHIP_H = 13
local FONT = 9
local DAY = 86400
local WEEKDAYS = { "MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN" }
local LINE = "outline_variant/0.45"

local monthOffset = 0

-- All date math is done on local-noon timestamps, so stepping by 86400s
-- never lands on the wrong day across DST changes.
local function noonOf(t)
  local d = os.date("*t", t)
  return t + (12 - d.hour) * 3600 - d.min * 60 - d.sec
end

local function keyOf(t)
  return os.date("%Y-%m-%d", t)
end

local function firstOfMonth(t)
  return t - (os.date("*t", t).day - 1) * DAY
end

local function shiftMonths(first, n)
  for _ = 1, math.abs(n) do
    first = firstOfMonth(n > 0 and first + 32 * DAY or first - DAY)
  end
  return first
end

local function bucketEvents(events)
  local byDay = {}
  for _, ev in ipairs(events or {}) do
    local s = ev.startMs // 1000
    local e = ev.endMs // 1000
    local last = (e > s) and (e - 1) or s -- end is exclusive
    local lastKey = keyOf(noonOf(last))
    local cur = noonOf(s)
    for _ = 1, 62 do
      local k = keyOf(cur)
      byDay[k] = byDay[k] or {}
      table.insert(byDay[k], ev)
      if k == lastKey then break end
      cur += DAY
    end
  end
  for _, list in pairs(byDay) do
    table.sort(list, function(a, b)
      if a.allDay ~= b.allDay then return a.allDay end
      if a.startMs ~= b.startMs then return a.startMs < b.startMs end
      return a.title < b.title
    end)
  end
  return byDay
end

-- Opens the details popup (details.luau). panel-open, not toggle, so a click
-- while it is already showing just swaps its content.
local function showDetails(selection)
  noctalia.state.set("selection", selection)
  noctalia.runAsync("noctalia msg panel-open srizan/calendar:details '" .. selection:gsub("'", "") .. "'")
end

local function chip(ev, nowMs, idx)
  local color = (ev.colorHex ~= nil and ev.colorHex ~= "") and ev.colorHex or "primary"
  local past = ev.endMs < nowMs
  local onClick = function() showDetails("event:" .. ev.id .. "|" .. tostring(ev.startMs)) end

  if ev.allDay then
    return ui.row({
      key = ev.id .. idx, height = CHIP_H, paddingH = 4, align = "center",
      fill = color, opacity = past and 0.45 or 1, onClick = onClick,
    }, {
      ui.label({ text = ev.title, fontSize = FONT, color = "on_primary", maxLines = 1, maxWidth = CELL_W - 16 }),
    })
  end

  return ui.row({
    key = ev.id .. idx, height = CHIP_H, gap = 4, align = "center",
    opacity = past and 0.45 or 1, onClick = onClick,
  }, {
    ui.box({ width = 5, height = 5, fill = color }),
    ui.label({
      text = os.date("%H:%M", ev.startMs // 1000) .. " " .. ev.title,
      fontSize = FONT, maxLines = 1, maxWidth = CELL_W - 18,
    }),
  })
end

local function dayCell(t, inMonth, isToday, events, nowMs)
  local d = os.date("*t", t)
  local label = d.day == 1 and ("1 " .. os.date("%b", t)) or tostring(d.day)

  local number
  if isToday then
    number = ui.row({ fill = "primary", paddingH = 5 }, {
      ui.label({ text = label, fontSize = 10, fontWeight = "bold", color = "on_primary" }),
    })
  else
    number = ui.label({
      text = label, fontSize = 10, fontWeight = d.day == 1 and "bold" or "normal",
      color = inMonth and "on_surface" or "on_surface_variant",
    })
  end

  local children = { ui.row({ justify = "center", align = "center" }, { number }) }

  local fit = math.floor((CELL_H - 20) / (CHIP_H + 1))
  local list = events or {}
  local shown = (#list > fit) and (fit - 1) or #list
  for i = 1, shown do
    table.insert(children, chip(list[i], nowMs, i))
  end
  if #list > shown then
    table.insert(children, ui.label({
      text = `+{#list - shown} more`, fontSize = FONT, color = "on_surface_variant",
    }))
  end

  return ui.column({
    key = keyOf(t), width = CELL_W, height = CELL_H, padding = 3, gap = 1,
    opacity = inMonth and 1 or 0.5,
    onClick = function() showDetails("day:" .. keyOf(t)) end,
  }, children)
end

local function vline() return ui.separator({ orientation = "vertical", thickness = 1, color = LINE, spacing = 0 }) end
local function hline() return ui.separator({ orientation = "horizontal", thickness = 1, color = LINE, spacing = 0 }) end

local function navButton(glyph, fn)
  return ui.button({ glyph = glyph, variant = "ghost", controlSize = "sm", onClick = fn })
end

local function render()
  local now = os.time()
  local nowMs = now * 1000
  local todayKey = keyOf(now)

  local first = shiftMonths(firstOfMonth(noonOf(now)), monthOffset)
  local month = os.date("*t", first).month
  local lead = (os.date("*t", first).wday + 5) % 7 -- Monday-first
  local nextFirst = shiftMonths(first, 1)
  local daysInMonth = math.floor((nextFirst - first) / DAY + 0.5)
  local weeks = math.ceil((lead + daysInMonth) / 7)
  local start = first - lead * DAY

  local evs = noctalia.calendarEvents()
  local byDay = bucketEvents(evs)

  local header = ui.row({ align = "center", gap = 4, paddingH = 4 }, {
    ui.label({ text = os.date("%B", first), fontSize = 15, fontWeight = "bold", color = "primary" }),
    ui.label({ text = os.date("%Y", first), fontSize = 15, color = "on_surface_variant" }),
    ui.spacer({ flexGrow = 1 }),
    navButton("chevron-left", function() monthOffset -= 1; render() end),
    ui.button({
      text = "today", variant = "ghost", controlSize = "sm", enabled = monthOffset ~= 0,
      onClick = function() monthOffset = 0; render() end,
    }),
    navButton("chevron-right", function() monthOffset += 1; render() end),
  })

  local weekdayRow = {}
  for i, name in ipairs(WEEKDAYS) do
    if i > 1 then table.insert(weekdayRow, ui.box({ width = 1, height = 1 })) end
    table.insert(weekdayRow, ui.row({ width = CELL_W, justify = "center" }, {
      ui.label({ text = name, fontSize = 9, fontWeight = "bold", color = "on_surface_variant" }),
    }))
  end

  local grid = { hline() }
  for w = 0, weeks - 1 do
    local row = {}
    for dow = 0, 6 do
      local t = start + (w * 7 + dow) * DAY
      local k = keyOf(t)
      if dow > 0 then table.insert(row, vline()) end
      table.insert(row, dayCell(t, os.date("*t", t).month == month, k == todayKey, byDay[k], nowMs))
    end
    table.insert(grid, ui.row({ key = "w" .. w }, row))
    table.insert(grid, hline())
  end

  desktopWidget.render(ui.column({ gap = 4 }, {
    header,
    ui.row({}, weekdayRow),
    ui.column({ gap = 0 }, grid),
  }))
end

noctalia.setUpdateInterval(30000) -- pick up new syncs and midnight rollover

function update()
  render()
end

render()
