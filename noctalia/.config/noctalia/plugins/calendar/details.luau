--!nonstrict
-- Popup opened from the month widget. Shows either one event's details
-- ("event:<id>|<startMs>") or every event on a day ("day:<YYYY-MM-DD>"),
-- as published by month.luau through noctalia.state "selection".

local DAY = 86400
local view = nil      -- current selection string
local cameFromDay = nil

local function noonOf(t)
  local d = os.date("*t", t)
  return t + (12 - d.hour) * 3600 - d.min * 60 - d.sec
end

local function keyOf(t) return os.date("%Y-%m-%d", t) end

local function colorOf(ev)
  return (ev.colorHex ~= nil and ev.colorHex ~= "") and ev.colorHex or "primary"
end

local function eventKey(ev) return ev.id .. "|" .. tostring(ev.startMs) end

local function events() return noctalia.calendarEvents() or {} end

local function findEvent(key)
  for _, ev in ipairs(events()) do
    if eventKey(ev) == key then return ev end
  end
  return nil
end

local function eventsOn(dayKey)
  local out = {}
  for _, ev in ipairs(events()) do
    local s, e = ev.startMs // 1000, ev.endMs // 1000
    local lastKey = keyOf(noonOf((e > s) and (e - 1) or s))
    local cur = noonOf(s)
    for _ = 1, 62 do
      local k = keyOf(cur)
      if k == dayKey then table.insert(out, ev) break end
      if k == lastKey or k > dayKey then break end
      cur += DAY
    end
  end
  table.sort(out, function(a, b)
    if a.allDay ~= b.allDay then return a.allDay end
    return a.startMs < b.startMs
  end)
  return out
end

local function whenText(ev)
  local s, e = ev.startMs // 1000, ev.endMs // 1000
  if ev.allDay then
    local last = (e > s) and (e - 1) or s
    if keyOf(s) == keyOf(last) then return os.date("%A %d %B", s) .. "  ·  all day" end
    return os.date("%a %d %b", s) .. " → " .. os.date("%a %d %b", last) .. "  ·  all day"
  end
  if keyOf(s) == keyOf(e) or e <= s then
    return os.date("%A %d %B", s) .. "  ·  " .. os.date("%H:%M", s) .. "–" .. os.date("%H:%M", e)
  end
  return os.date("%a %d %b %H:%M", s) .. " → " .. os.date("%a %d %b %H:%M", e)
end

local function relativeText(ev)
  local now = os.time()
  local s, e = ev.startMs // 1000, ev.endMs // 1000
  if now >= s and now < e then return "happening now" end
  local days = math.floor((noonOf(s) - noonOf(now)) / DAY + 0.5)
  if e <= now then
    if days == 0 then return "earlier today" end
    if days == -1 then return "yesterday" end
    return `{-days} days ago`
  end
  if days == 0 then
    local mins = (s - now) // 60
    return mins < 60 and `in {mins} min` or `in {mins // 60} h {mins % 60} min`
  end
  if days == 1 then return "tomorrow" end
  return `in {days} days`
end

local function infoRow(glyph, text)
  return ui.row({ gap = 10, align = "center" }, {
    ui.glyph({ name = glyph, size = 15, color = "on_surface_variant" }),
    ui.label({ text = text, fontSize = 13, maxWidth = 300, maxLines = 3, flexGrow = 1 }),
  })
end

local render

local function select(sel)
  view = sel
  render()
end

local function topBar(title, back)
  local kids = {}
  if back then
    table.insert(kids, ui.button({ glyph = "arrow-left", variant = "ghost", controlSize = "sm", onClick = back }))
  end
  table.insert(kids, ui.label({ text = title, fontSize = 11, fontWeight = "bold", color = "on_surface_variant", flexGrow = 1 }))
  table.insert(kids, ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", onClick = function() panel.close() end }))
  return ui.row({ align = "center", gap = 4 }, kids)
end

local function renderEvent(ev)
  local back = cameFromDay and function() select("day:" .. cameFromDay) end or nil
  local rows = {
    topBar(string.upper(ev.calendarName ~= "" and ev.calendarName or "event"), back),
    ui.row({ gap = 12 }, {
      ui.box({ width = 4, fill = colorOf(ev) }),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = ev.title, fontSize = 18, fontWeight = "bold", maxWidth = 300, maxLines = 4 }),
        ui.label({ text = relativeText(ev), fontSize = 12, color = "primary" }),
      }),
    }),
    ui.separator({ thickness = 1, color = "outline_variant/0.5" }),
    infoRow("clock", whenText(ev)),
  }
  if ev.location ~= nil and ev.location ~= "" then
    table.insert(rows, infoRow("map-pin", ev.location))
  end
  local actions = {
    ui.button({
      text = "Copy", glyph = "copy", variant = "outline", controlSize = "sm",
      onClick = function()
        noctalia.copyToClipboard(ev.title .. "\n" .. whenText(ev), "text/plain")
        panel.close()
      end,
    }),
  }
  if ev.url ~= nil and ev.url ~= "" then
    table.insert(actions, ui.button({
      text = "Open link", glyph = "external-link", variant = "primary", controlSize = "sm",
      onClick = function()
        noctalia.runAsync("xdg-open '" .. ev.url:gsub("'", "'\\''") .. "'")
        panel.close()
      end,
    }))
  end
  table.insert(rows, ui.row({ gap = 8, justify = "end" }, actions))
  panel.render(ui.column({ gap = 12 }, rows))
end

local function renderDay(dayKey)
  local y, m, d = dayKey:match("^(%d+)-(%d+)-(%d+)$")
  local t = os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 })
  local list = eventsOn(dayKey)
  local rows = {
    topBar(string.upper(os.date("%A", t))),
    ui.label({ text = os.date("%d %B %Y", t), fontSize = 18, fontWeight = "bold" }),
  }
  if #list == 0 then
    table.insert(rows, ui.label({ text = "Nothing scheduled.", fontSize = 13, color = "on_surface_variant" }))
  end
  local now = noctalia.nowMs()
  for _, ev in ipairs(list) do
    table.insert(rows, ui.row({
      key = eventKey(ev), gap = 10, align = "center", paddingV = 6, paddingH = 8,
      fill = "surface_container", opacity = ev.endMs < now and 0.5 or 1,
      onClick = function() cameFromDay = dayKey; select("event:" .. eventKey(ev)) end,
    }, {
      ui.box({ width = 4, height = 30, fill = colorOf(ev) }),
      ui.column({ gap = 1, flexGrow = 1 }, {
        ui.label({ text = ev.title, fontSize = 13, fontWeight = "bold", maxWidth = 280, maxLines = 1 }),
        ui.label({
          text = ev.allDay and "all day" or (os.date("%H:%M", ev.startMs // 1000) .. "–" .. os.date("%H:%M", ev.endMs // 1000)),
          fontSize = 11, color = "on_surface_variant",
        }),
      }),
      ui.glyph({ name = "chevron-right", size = 14, color = "on_surface_variant" }),
    }))
  end
  panel.render(ui.column({ gap = 10 }, rows))
end

render = function()
  if view == nil then return end
  local kind, arg = view:match("^(%a+):(.+)$")
  if kind == "event" then
    local ev = findEvent(arg)
    if ev then return renderEvent(ev) end
    panel.render(ui.label({ text = "Event no longer in the calendar.", color = "on_surface_variant" }))
  elseif kind == "day" then
    renderDay(arg)
  end
end

function onOpen(context)
  view = (context ~= nil and context ~= "") and context or noctalia.state.get("selection")
  cameFromDay = nil
  render()
end

noctalia.state.watch("selection", function(sel)
  view = sel
  cameFromDay = nil
  render()
end)
