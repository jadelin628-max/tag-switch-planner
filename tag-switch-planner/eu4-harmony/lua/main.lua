-- Tag Switch Planner (猴戏规划器) v0.2: a read-only helper for EU4 1.37.5 tag switching.
--
-- Three tabs:
--   Now    -- permanent / timed modifiers the country carries. Two dropdown
--             filters (category, exact modifier); names are coloured with the
--             modifier-tint mod's palette and listed most important first.
--   Route  -- the route home page: a community monkey-business route or the
--             custom route is applied to the home page, which lists every stop
--             and every modifier with completion ticks (✔ done, ○ not yet).
--             Community routes can be cycled and applied; the custom planner
--             filters next stops by continent and country type (independent,
--             combinable) and can be applied the same way.
--   Browse -- the whole 1.37.5 catalogue with three independent dropdown
--             filters (lifetime, source, category), most important first.
--
-- The entry icon shows the number of modifiers that can be triggered right now.
-- It only reads the game and shows advice; Logic lives in eu4-harmony/lua/core.lua.

local plan = require("core")

local D = nil   -- data bundle, loaded once at startup
local S = nil   -- per-session state
local L = "en"  -- data language: "zh" when the player language is Chinese
local WIN = "planner"

local TABS = { now = true, route = true, browse = true }
local BROWSE_PAGE = 12
local PICK_PAGE = 10

local CAT_SET, KIND_SET, PT_SET, CONT_SET, CTYPE_SET, ROUTE_MODES = {}, {}, {}, {}, {}, {}
for _, c in ipairs(plan.CAT_FILTERS) do CAT_SET[c] = true end
for _, k in ipairs(plan.BROWSE_KINDS) do KIND_SET[k] = true end
KIND_SET["all"] = true
for _, k in ipairs(plan.PT_FILTERS) do PT_SET[k] = true end
CONT_SET["all"] = true
for _, c in ipairs(plan.CONTINENTS) do CONT_SET[c] = true end
for _, c in ipairs(plan.CTYPE_FILTERS) do CTYPE_SET[c] = true end
for _, m in ipairs({ "home", "community", "custom" }) do ROUTE_MODES[m] = true end

-- Widgets that belong to each tab (visibility is toggled per render).
local TAB_WIDGETS = {
  now = { "nowf_cat", "nowf_fx", "now_hint", "now_list", "now_stats" },
  route = { "route_home", "route_mode_comm", "route_mode_custom", "route_prev", "route_next", "route_apply",
            "c_add", "c_up", "c_down", "c_del", "c_ydec", "c_yinc", "c_reset", "c_apply",
            "route_hint", "route_list", "home_list",
            "c_hint", "c_steps", "c_sum", "c_rtitle", "c_cont", "c_type", "c_mod_list", "c_tag_list" },
  browse = { "b_pt", "b_kind", "b_cat", "browse_hint", "browse_list", "browse_prev", "browse_next" },
}
-- Widgets hidden while a dropdown overlay is open (the overlay takes their place).
local PICK_HIDE = {
  now = { "now_list", "now_stats" },
  route = { "route_list", "home_list", "route_hint", "c_hint", "c_steps", "c_sum", "c_rtitle", "c_cont", "c_type",
            "c_mod_list", "c_tag_list" },
  browse = { "browse_list", "browse_hint" },
}
local PICK_WIDGETS = { "pick_title", "pick_list", "pick_prev", "pick_next", "pick_close" }

local CONT_SHORT = {
  zh = { europe = "欧洲", asia = "亚洲", africa = "非洲", north_america = "北美", south_america = "南美", oceania = "大洋洲" },
  en = { europe = "Europe", asia = "Asia", africa = "Africa", north_america = "N. America", south_america = "S. America", oceania = "Oceania" },
}

-- ---------------------------------------------------------------------------
-- Data and language
-- ---------------------------------------------------------------------------
local function read_json(path)
  local text, err = mod_files.read(path)
  if not text then
    log("tag-switch-planner: cannot read " .. path .. ": " .. tostring(err and (err.message or err.code) or err))
    return nil
  end
  local ok, value = pcall(json.decode, text)
  if not ok then
    log("tag-switch-planner: bad JSON in " .. path .. ": " .. tostring(value))
    return nil
  end
  return value
end

local function load_data()
  if D then return D end
  local core = read_json("data/core.json")
  local catalog = read_json("data/catalog.json")
  local systems = read_json("data/systems.json")
  if not (core and catalog and systems) then return nil end
  local d = { core = core, catalog = catalog, systems = systems, stat_keys = {} }
  for _, st in ipairs(core.stats or {}) do d.stat_keys[#d.stat_keys + 1] = st.key end
  d.tag_index = plan.tag_index(catalog)
  D = d
  return D
end

local function cur_lang()
  local ok, lang = pcall(text.language)
  if ok and (lang == "simp_chinese" or lang == "trad_chinese") then return "zh" end
  return "en"
end

local function ctx()
  return { catalog = D.catalog, systems = D.systems, core = D.core, lang = L, idx = D.tag_index }
end

-- ---------------------------------------------------------------------------
-- Reading the live game
-- ---------------------------------------------------------------------------
local function fetch_values(game, tag)
  local res = game.country.modifiers(tag, D.stat_keys)
  if res and res.values then
    local values = {}
    for _, mv in ipairs(res.values) do
      if mv.modifier then values[mv.modifier] = mv.value end
    end
    return values
  end
  -- One key may be unknown to the game: ask key by key so the rest still work.
  local values, any = {}, false
  for _, key in ipairs(D.stat_keys) do
    local r = game.country.modifiers(tag, { key })
    if r and r.values and r.values[1] and r.values[1].modifier then
      values[r.values[1].modifier] = r.values[1].value
      any = true
    end
  end
  if any then return values end
  return nil
end

local function read_lists(game)
  local missions = game.mission.list() or {}
  local decisions = game.decision.list() or {}
  local live_m, live_d = {}, {}
  for _, m in ipairs(missions) do if m.mission then live_m[m.mission] = m end end
  for _, dd in ipairs(decisions) do if dd.decision then live_d[dd.decision] = dd end end
  return missions, decisions, live_m, live_d
end

local function fresh_browse(b)
  b = type(b) == "table" and b or {}
  if not PT_SET[b.pt] then b.pt = "all" end
  if not KIND_SET[b.kind] then b.kind = "all" end
  if not CAT_SET[b.cat] then b.cat = "all" end
  b.page = math.max(1, math.floor(tonumber(b.page) or 1))
  return { pt = b.pt, kind = b.kind, cat = b.cat, page = b.page }
end

local function refresh(game)
  local d = load_data()
  if not d then return end
  L = cur_lang()
  local sess = game.session.get()
  if not sess or not sess.player then
    S = nil
    return
  end
  local tag = sess.player
  local country = game.country.get(tag) or {}
  local values = fetch_values(game, tag)
  local missions, decisions, live_m, live_d = read_lists(game)
  local prev = S
  local custom = prev and prev.custom or nil
  if custom then
    plan.custom_init(custom, tag)
  else
    custom = plan.custom_init(nil, tag)
  end
  local visited = (prev and prev.visited) or {}
  visited[tag] = true
  local now_fx = (prev and prev.now_fx) or "all"
  if now_fx ~= "all" and not (d.catalog.mods and d.catalog.mods[now_fx]) then now_fx = "all" end
  S = {
    tag = tag, date = sess.date, country = country,
    values = values, held = plan.held_map(d.catalog, country.named_modifiers),
    missions = missions, decisions = decisions, live_m = live_m, live_d = live_d,
    visited = visited,
    tab = (prev and TABS[prev.tab] and prev.tab) or "now",
    now_cat = (prev and CAT_SET[prev.now_cat] and prev.now_cat) or "all",
    now_fx = now_fx,
    route_mode = (prev and ROUTE_MODES[prev.route_mode] and prev.route_mode) or "home",
    route_idx = (prev and prev.route_idx) or 1,
    active = prev and prev.active or nil,
    c_cont = (prev and CONT_SET[prev.c_cont] and prev.c_cont) or "all",
    c_type = (prev and CTYPE_SET[prev.c_type] and prev.c_type) or "all",
    browse = fresh_browse(prev and prev.browse),
    custom = custom,
    pick = nil,
    pool = {}, targets = {},
    detail = { now = {}, route = {}, home = {}, browse = {} },
  }
end

-- ---------------------------------------------------------------------------
-- Entry icon: count of modifiers that can be triggered right now
-- ---------------------------------------------------------------------------
local function update_entry(game)
  if not S or not D then return end
  local win = game.window[WIN]
  if not win then return end
  local rows = plan.opps(D.catalog, D.core, L, S.missions, S.decisions)
  local n = plan.triggerable_count(rows)
  S.triggerable = n
  win.entry.value = n > 0 and n or nil
  local tip = n > 0 and plan.t(L, "entry_tip", n) or plan.t(L, "entry_tip_zero")
  pcall(function() win.entry.tooltip = { text = tip } end)
end

-- ---------------------------------------------------------------------------
-- Drawing the window
-- ---------------------------------------------------------------------------
local render_now, render_route, render_browse, render_route_home, render_route_custom, render_picker

local function picker_state()
  return { now_cat = S.now_cat, c_cont = S.c_cont, c_type = S.c_type }
end

local function picker_current(id)
  local c = ctx()
  if id == "now_cat" then return plan.t(L, "cat_" .. S.now_cat) end
  if id == "now_fx" then
    if S.now_fx ~= "all" then
      local e = D.catalog.mods[S.now_fx]
      if e then return plan.colorize(plan.nm(e, L), e.col) end
    end
    return plan.t(L, "f_all")
  end
  if id == "b_pt" then return plan.t(L, S.browse.pt == "all" and "pt_all" or ("pt_" .. S.browse.pt)) end
  if id == "b_kind" then return S.browse.kind == "all" and plan.t(L, "kind_all") or plan.t(L, "bk_" .. S.browse.kind) end
  if id == "b_cat" then return plan.t(L, "cat_" .. S.browse.cat) end
  if id == "c_cont" then return plan.cont_label(L, S.c_cont) end
  if id == "c_type" then return plan.ctype_label(L, S.c_type) end
  return ""
end

local function picker_info()
  local p = S.pick
  if not p then return nil end
  return plan.picker(p.id, ctx(), S.held, picker_state())
end

local function picker_pages(info)
  return math.max(1, math.ceil(#(info and info.opts or {}) / PICK_PAGE))
end

local function picker_clamp()
  local p = S.pick
  if not p then return nil end
  local pages = picker_pages(picker_info())
  local page = math.floor(tonumber(p.page) or 1)
  if page < 1 then page = 1 end
  if page > pages then page = pages end
  p.page = page
  return p
end

local function picker_apply(p, opt)
  local id = p.id
  if id == "now_cat" then S.now_cat = opt.key
  elseif id == "now_fx" then S.now_fx = opt.key
  elseif id == "b_pt" then S.browse.pt = opt.key; S.browse.page = 1
  elseif id == "b_kind" then S.browse.kind = opt.key; S.browse.page = 1
  elseif id == "b_cat" then S.browse.cat = opt.key; S.browse.page = 1
  elseif id == "c_cont" then S.c_cont = opt.key
  elseif id == "c_type" then S.c_type = opt.key
  end
  S.pick = nil
end

render_picker = function(win)
  local p = picker_clamp()
  local info = picker_info()
  local opts = info.opts or {}
  local pages = picker_pages(info)
  local page = p.page
  win.pick_title.text = { text = plan.t(L, "pick_title", info.title, page, pages, picker_current(p.id)) }
  local rows = {}
  local from = (page - 1) * PICK_PAGE
  for i = 1, PICK_PAGE do
    local o = opts[from + i]
    if not o then break end
    rows[i] = { nm = { text = o.label }, pick_opt = true }
  end
  if #opts == 0 then win.pick_title.text = { text = info.title .. " ｜ " .. plan.t(L, "pick_empty") } end
  win.pick_list.rows = rows
  win.pick_prev.enabled = pages > 1
  win.pick_next.enabled = pages > 1
end

local function render(game)
  if not S or not D then return end
  local win = game.window[WIN]
  for t in pairs(TABS) do
    win["tab_" .. t].enabled = (S.tab ~= t)
  end
  for t, names in pairs(TAB_WIDGETS) do
    local on = (S.tab == t)
    for _, nm in ipairs(names) do win[nm].visible = on end
  end
  local name = plan.tag_name(D.catalog, S.tag, L)
  if S.tab == "now" then
    win.head.text = { text = plan.t(L, "hdr_now", name, S.tag, plan.fmt_date(S.date)) }
    render_now(game, win)
  elseif S.tab == "route" then
    win.head.text = { text = plan.t(L, "hdr_route", name, S.tag) }
    render_route(game, win)
  else
    win.head.text = { text = plan.t(L, "hdr_browse") }
    render_browse(game, win)
  end
  -- the dropdown overlay covers part of the active tab
  local picking = S.pick ~= nil
  for _, nm in ipairs(PICK_WIDGETS) do win[nm].visible = picking end
  if picking then
    for _, nm in ipairs(PICK_HIDE[S.tab] or {}) do win[nm].visible = false end
    render_picker(win)
  end
  update_entry(game)
end

render_now = function(game, win)
  if not CAT_SET[S.now_cat] then S.now_cat = "all" end
  local fxlabel
  if S.now_fx ~= "all" then
    local e = D.catalog.mods[S.now_fx]
    if e then fxlabel = plan.colorize(plan.nm(e, L), e.col) else S.now_fx = "all" end
  end
  if not fxlabel then fxlabel = plan.t(L, "f_all") end
  local rows = plan.now_rows(D.catalog, D.core, L, S.held, S.now_cat, S.now_fx)
  local perm, timed = plan.held_counts(S.held)
  local hint = plan.t(L, "now_sum_ff", perm, timed, plan.t(L, "cat_" .. S.now_cat), fxlabel, #rows)
  if #rows == 0 then hint = hint .. "\n" .. plan.t(L, "now_empty_f") end
  win.now_hint.text = { text = hint }
  local c = ctx()
  local wrows, detail = {}, {}
  for i, r in ipairs(rows) do
    local nm = r.cname or r.name
    if not r.permanent then nm = plan.t(L, "timed_short") .. " " .. nm end
    local prefix = r.permanent and plan.t(L, "perm") or plan.t(L, "timed", plan.fmt_date(r.expires))
    local tip = plan.mod_tooltip(c, r.key, S.held, prefix)
    wrows[i] = {
      nm = { text = nm, tooltip = { text = tip } },
      fx = { text = r.fx_short, tooltip = { text = tip } },
      detail_now = true,
    }
    detail[i] = plan.now_detail(r, D.catalog, D.core, L, S.held)
  end
  win.now_list.rows = wrows
  S.detail.now = detail
  local srows = plan.stats_rows(D.core, L, S.values)
  local svals = {}
  for i, r in ipairs(srows) do
    svals[i] = { nm = { text = r.name }, val = { text = r.text } }
  end
  win.now_stats.rows = svals
end

render_route = function(game, win)
  local mode = S.route_mode
  if not ROUTE_MODES[mode] then mode = "home"; S.route_mode = mode end
  local comm_mode = (mode == "community")
  local custom_mode = (mode == "custom")
  win.route_home.enabled = (mode ~= "home")
  win.route_mode_comm.enabled = not comm_mode
  win.route_mode_custom.enabled = not custom_mode
  for _, nm in ipairs({ "route_prev", "route_next", "route_apply" }) do win[nm].visible = comm_mode end
  for _, nm in ipairs({ "c_add", "c_up", "c_down", "c_del", "c_ydec", "c_yinc", "c_reset", "c_apply",
                        "c_hint", "c_steps", "c_sum", "c_rtitle" }) do win[nm].visible = custom_mode end
  win.route_hint.visible = not custom_mode
  win.route_list.visible = comm_mode
  win.home_list.visible = (mode == "home")
  win.c_mod_list.visible = custom_mode and S.custom.mode == "mods"
  win.c_tag_list.visible = custom_mode and S.custom.mode == "add"
  win.c_cont.visible = custom_mode and S.custom.mode == "add"
  win.c_type.visible = custom_mode and S.custom.mode == "add"
  if mode == "home" then
    render_route_home(game, win)
    return
  end
  if custom_mode then
    render_route_custom(game, win)
    return
  end
  local routes = D.core.routes or {}
  if #routes == 0 then
    win.route_hint.text = { text = plan.t(L, "dash") }
    win.route_list.rows = {}
    S.detail.route = {}
    return
  end
  S.route_idx = ((S.route_idx - 1) % #routes) + 1
  local route = routes[S.route_idx]
  local rows = plan.route_rows(route, D.catalog, D.core, L, S.tag, D.tag_index)
  local nm, nd = plan.route_reward_counts(route, D.tag_index)
  win.route_hint.text = { text = plan.nm(route, L) .. "\n" .. plan.t(L, "route_sum", #(route.tags or {}), nm, nd) }
  win.route_hint.tooltip = { text = route[L == "zh" and "note_zh" or "note_en"] or "" }
  local c = ctx()
  local wrows, detail = {}, {}
  for i, r in ipairs(rows) do
    local name = r.name
    if r.tag and r.tag ~= "" then name = name .. " " .. r.tag end
    local tip = plan.route_tooltip(r, c, D.tag_index, S.tag, S.held)
    wrows[i] = {
      nm = { text = name, tooltip = { text = tip } },
      bench = { text = r.bench, tooltip = { text = tip } },
      req = { text = r.req_short, tooltip = { text = tip } },
      st = { text = r.status, tooltip = { text = tip } },
      detail_route = true,
    }
    detail[i] = plan.route_detail(r, D.catalog, D.core, L, D.tag_index, S.tag, S.held)
  end
  win.route_list.rows = wrows
  S.detail.route = detail
end

render_route_home = function(game, win)
  local active = S.active
  if not active then
    win.route_hint.text = { text = plan.t(L, "home_empty") }
    win.route_hint.tooltip = nil
    win.home_list.rows = {}
    S.detail.home = {}
    return
  end
  local c = ctx()
  local rows, detail, stats, note, title
  if active.kind == "community" then
    local routes = D.core.routes or {}
    local route, ridx
    for i, r in ipairs(routes) do if r.id == active.id then route = r; ridx = i end end
    if not route then
      S.active = nil
      win.route_hint.text = { text = plan.t(L, "home_empty") }
      win.route_hint.tooltip = nil
      win.home_list.rows = {}
      S.detail.home = {}
      return
    end
    S.route_idx = ridx
    rows, detail, stats = plan.route_home_rows(route, c, D.tag_index, S.tag, S.held, S.visited)
    title = plan.nm(route, L)
    note = route[L == "zh" and "note_zh" or "note_en"] or ""
    win.route_hint.text = { text = plan.home_hint(L, title, stats) }
    win.route_hint.tooltip = { text = note }
  else
    rows, detail, stats = plan.custom_home_rows(S.custom, c, D.tag_index, S.tag, S.held, S.visited)
    local hint = plan.home_hint(L, "", stats, true)
    if stats.total == 0 then hint = hint .. "\n" .. plan.t(L, "custom_home_none") end
    win.route_hint.text = { text = hint }
    win.route_hint.tooltip = nil
  end
  local wrows = {}
  for i, r in ipairs(rows) do
    local tip
    if r.kind == "stop" then
      local info = plan.home_stop_detail(r.tag, c, D.tag_index, S.held)
      tip = plan.join_tip(info.lines, 40, 240)
    else
      tip = plan.mod_tooltip(c, r.key, S.held)
    end
    wrows[i] = {
      st = { text = r.mark, tooltip = { text = tip } },
      nm = { text = r.cname or r.name, tooltip = { text = tip } },
      fx = { text = r.fx or "", tooltip = { text = tip } },
      how = { text = r.how or "", tooltip = { text = tip } },
      detail_home = true,
    }
  end
  win.home_list.rows = wrows
  S.detail.home = detail
end

render_route_custom = function(game, win)
  local c = ctx()
  local custom = S.custom
  local cat = D.catalog
  local step, sel = plan.custom_step(custom)
  local nsteps = #custom.steps
  win.c_up.enabled = step ~= nil and sel > 1
  win.c_down.enabled = step ~= nil and sel < nsteps
  win.c_del.enabled = step ~= nil
  win.c_ydec.enabled = step ~= nil
  win.c_yinc.enabled = step ~= nil
  win.c_add.enabled = true
  win.c_reset.enabled = true
  win.c_apply.enabled = nsteps > 0
  -- filter buttons
  -- hint
  local hint
  if not step then
    hint = plan.t(L, "custom_hint_empty")
  elseif custom.mode == "add" then
    local last = custom.steps[nsteps]
    hint = plan.t(L, "custom_hint_add", nsteps, plan.tag_name(cat, last.tag, L))
  else
    hint = plan.t(L, "custom_hint_step", sel, plan.tag_name(cat, step.tag, L), step.year)
  end
  win.c_hint.text = { text = hint }
  -- steps list
  local srows = {}
  for i, st in ipairs(custom.steps) do
    local tip = plan.custom_step_tip(st, i, custom, c, D.tag_index)
    srows[i] = {
      st = { text = plan.custom_step_text(st, i, cat, L, i == sel), tooltip = { text = tip } },
      c_select = true,
    }
  end
  win.c_steps.rows = srows
  win.c_sum.text = { text = plan.custom_summary_text(custom, c, D.tag_index) }
  -- right panel
  S.pool, S.targets = {}, {}
  if not step then
    win.c_rtitle.text = { text = plan.t(L, "dash") }
    win.c_mod_list.rows = {}
    win.c_tag_list.rows = {}
    return
  end
  if custom.mode == "add" then
    local filter = { cont = S.c_cont, typ = S.c_type }
    local targets = plan.custom_targets(step.tag, c, plan.custom_used(custom), filter)
    S.targets = targets
    local title = plan.t(L, "custom_right_add_f", nsteps, plan.tag_name(cat, step.tag, L),
      plan.cont_label(L, S.c_cont), plan.ctype_label(L, S.c_type))
    if #targets == 0 then title = title .. "\n" .. plan.t(L, "custom_no_targets_f") end
    win.c_rtitle.text = { text = title }
    local trows = {}
    for i, t in ipairs(targets) do
      local tip = plan.custom_target_tip(t, c)
      local meta = (CONT_SHORT[L] and t.cont and CONT_SHORT[L][t.cont] or "—") .. " · " .. plan.ctype_short(L, t)
      trows[i] = {
        nm = { text = (t.cname or t.name) .. " (" .. t.tag .. ")", tooltip = { text = tip } },
        meta = { text = meta, tooltip = { text = tip } },
        req = { text = t.req_short, tooltip = { text = tip } },
        c_tag_pick = true,
      }
    end
    win.c_tag_list.rows = trows
    win.c_mod_list.rows = {}
  else
    local pool = plan.custom_mod_pool(step, c, D.tag_index)
    S.pool = pool
    local title = plan.t(L, "custom_right_mods", sel, plan.tag_name(cat, step.tag, L))
    if #pool == 0 then title = title .. "\n" .. plan.t(L, "custom_no_mods") end
    win.c_rtitle.text = { text = title }
    local mrows = {}
    for i, m in ipairs(pool) do
      local chosen = step.mods and step.mods[m.key]
      local tip = plan.mod_tooltip(c, m.key, S.held, m.name)
      mrows[i] = {
        sel = { text = chosen and plan.colorize("✔", "G") or "" },
        nm = { text = m.cname or m.name, tooltip = { text = tip } },
        fx = { text = m.fx_short, tooltip = { text = tip } },
        c_mod_pick = true,
      }
    end
    win.c_mod_list.rows = mrows
    win.c_tag_list.rows = {}
  end
end

render_browse = function(game, win)
  local b = S.browse
  local c = ctx()
  local keys = plan.browse_keys(c, b)
  local n = #keys
  local pages = math.max(1, math.ceil(n / BROWSE_PAGE))
  local page = math.floor(tonumber(b.page) or 1)
  if page < 1 then page = 1 end
  if page > pages then page = pages end
  b.page = page
  local hint = plan.browse_hint(L, b, n, page, pages)
  if n == 0 then hint = hint .. "\n" .. plan.t(L, "browse_empty") end
  win.browse_hint.text = { text = hint }
  local wrows, detail = {}, {}
  local from = (page - 1) * BROWSE_PAGE
  for i = 1, BROWSE_PAGE do
    local k = keys[from + i]
    if not k then break end
    local r = plan.browse_row(k.id, c, S.held)
    wrows[i] = {
      nm = { text = r.cname or r.name, tooltip = { text = r.tip } },
      fx = { text = r.fx_text, tooltip = { text = r.tip } },
      how = { text = r.how_text, tooltip = { text = r.tip } },
      detail_browse = true,
    }
    detail[i] = r.detail
  end
  win.browse_list.rows = wrows
  S.detail.browse = detail
end

-- ---------------------------------------------------------------------------
-- Handlers
-- ---------------------------------------------------------------------------
local function show_detail(game, info)
  if not info then return end
  game.popup {
    header = { key = "TAG_SWITCH_PLANNER_POPUP_HEADER" },
    title = { text = info.title },
    text = { text = table.concat(info.lines, "\n") },
    shields = { S.tag },
  }
end

local function browse_total()
  return #plan.browse_keys(ctx(), S.browse)
end

local function custom_stop_detail(i)
  local st = S.custom.steps[i]
  if not st then return nil end
  local c = ctx()
  local cat, core = D.catalog, D.core
  local lines = {}
  lines[#lines + 1] = plan.t(L, "custom_step_fmt", "", i, plan.tag_name(cat, st.tag, L), st.tag, st.year, 0)
  if i > 1 then
    local prev = S.custom.steps[i - 1]
    local form = plan.pick_formable(cat, st.tag, prev.tag)
    lines[#lines + 1] = plan.t(L, "custom_step_tip_req", plan.tag_name(cat, prev.tag, L))
    if form then
      lines[#lines + 1] = plan.t(L, "form_head", form[L == "zh" and "zh" or "en"] or form.decision)
      for _, l in ipairs(plan.req_lines(form.req, cat, core, L)) do lines[#lines + 1] = l end
    else
      lines[#lines + 1] = "• " .. plan.t(L, "form_none")
    end
  else
    lines[#lines + 1] = plan.t(L, "custom_step_tip_none")
  end
  local keys = {}
  for pk in pairs(st.mods or {}) do keys[#keys + 1] = pk end
  table.sort(keys)
  if #keys > 0 then
    lines[#lines + 1] = plan.t(L, "custom_step_tip_mods", #keys)
    for _, pk in ipairs(keys) do
      local e = cat.mods[pk]
      local nm = e and plan.colorize(plan.nm(e, L), e.col) or pk
      lines[#lines + 1] = "• " .. nm .. plan.t(L, "colon") .. plan.fx_summary(e and e.fx, core, L, 4)
        .. ((S.held[pk] and (" " .. plan.colorize("✔", "G"))) or "")
    end
  else
    lines[#lines + 1] = plan.t(L, "custom_step_tip_nomod")
  end
  return { title = plan.tag_name(cat, st.tag, L) .. " (" .. st.tag .. ")", lines = lines }
end

local function on_button(game, name, click)
  local action = name and name:match("^" .. WIN .. "%.(.+)$")
  if not action then return end
  local row = click and click.row or 0
  if action == "refresh" then
    refresh(game)
    if S then render(game) end
    return
  end
  if not S then
    refresh(game)
    if not S then return end
  end
  if not D then load_data() end
  if not D then return end

  -- dropdown overlay
  if action == "pick_close" then
    S.pick = nil
    render(game)
    return
  end
  if action == "pick_prev" or action == "pick_next" then
    local p = S.pick
    if p then
      local pages = picker_pages(picker_info())
      local step = action == "pick_next" and 1 or -1
      local page = math.floor(tonumber(p.page) or 1)
      p.page = ((math.max(1, page) - 1 + step) % pages) + 1
      render(game)
    end
    return
  end
  if action == "pick_opt" then
    local p = S.pick
    if p then
      local info = picker_info()
      local idx = ((p.page or 1) - 1) * PICK_PAGE + row
      local o = info and info.opts and info.opts[idx]
      if o then picker_apply(p, o) end
      render(game)
    end
    return
  end
  -- any other click closes an open dropdown
  if S.pick then S.pick = nil end

  if action == "tab_now" or action == "tab_route" or action == "tab_browse" then
    local t = action:sub(5)
    if TABS[t] then
      S.tab = t
      render(game)
    end
    return
  end
  -- Now dropdowns
  if action == "nowf_cat" or action == "nowf_fx" then
    S.tab = "now"
    S.pick = { id = action == "nowf_cat" and "now_cat" or "now_fx", page = 1 }
    render(game)
    return
  end
  -- Route: mode switch / apply to home
  if action == "route_home" or action == "route_mode_comm" or action == "route_mode_custom" then
    S.route_mode = (action == "route_home" and "home") or (action == "route_mode_comm" and "community") or "custom"
    S.pick = nil
    if S.route_mode == "custom" then plan.custom_init(S.custom, S.tag) end
    render(game)
    return
  end
  if action == "route_prev" or action == "route_next" then
    local n = D.core.routes and #D.core.routes or 0
    if n > 0 then
      local step = action == "route_next" and 1 or -1
      S.route_idx = ((S.route_idx - 1 + step) % n) + 1
      S.tab = "route"
      S.route_mode = "community"
      render(game)
    end
    return
  end
  if action == "route_apply" then
    local routes = D.core.routes or {}
    if #routes > 0 then
      local i = ((S.route_idx - 1) % #routes) + 1
      S.route_idx = i
      S.active = { kind = "community", id = routes[i].id }
      S.route_mode = "home"
      render(game)
    end
    return
  end
  if action == "c_apply" then
    S.active = { kind = "custom" }
    S.route_mode = "home"
    render(game)
    return
  end
  if action == "c_cont" or action == "c_type" then
    S.tab = "route"
    S.route_mode = "custom"
    S.custom.mode = "add"
    S.pick = { id = action == "c_cont" and "c_cont" or "c_type", page = 1 }
    render(game)
    return
  end
  if action == "c_add" then
    S.tab = "route"
    S.route_mode = "custom"
    if #S.custom.steps == 0 then plan.custom_init(S.custom, S.tag) end
    S.custom.mode = (S.custom.mode == "add") and "mods" or "add"
    render(game)
    return
  end
  if action == "c_up" or action == "c_down" then
    plan.custom_move(S.custom, action == "c_up" and -1 or 1)
    render(game)
    return
  end
  if action == "c_del" then
    plan.custom_delete(S.custom)
    render(game)
    return
  end
  if action == "c_ydec" or action == "c_yinc" then
    plan.custom_year(S.custom, action == "c_ydec" and -1 or 1)
    render(game)
    return
  end
  if action == "c_reset" then
    S.custom = plan.custom_init(nil, S.tag)
    render(game)
    return
  end
  if action == "c_select" then
    if S.custom.steps[row] then
      S.custom.sel = row
      S.custom.mode = "mods"
      render(game)
    end
    return
  end
  if action == "c_mod_pick" then
    local m = S.pool and S.pool[row]
    local step = plan.custom_step(S.custom)
    if m and step then
      plan.custom_toggle(S.custom, m.key)
      render(game)
    end
    return
  end
  if action == "c_tag_pick" then
    local t = S.targets and S.targets[row]
    if t then
      plan.custom_add(S.custom, t.tag)
      render(game)
    end
    return
  end
  -- Browse: three dropdowns and paging
  if action == "b_pt" or action == "b_kind" or action == "b_cat" then
    S.tab = "browse"
    S.pick = { id = action, page = 1 }
    render(game)
    return
  end
  if action == "browse_prev" or action == "browse_next" then
    local n = browse_total()
    local pages = math.max(1, math.ceil(n / BROWSE_PAGE))
    local step = action == "browse_next" and 1 or -1
    S.browse.page = ((math.max(1, S.browse.page) - 1 + step) % pages) + 1
    S.tab = "browse"
    render(game)
    return
  end
  -- Detail pop-ups
  if action == "detail_now" or action == "detail_route" or action == "detail_browse" then
    local info = S.detail[S.tab] and S.detail[S.tab][row]
    show_detail(game, info)
    return
  end
  if action == "detail_home" then
    local info = S.detail.home and S.detail.home[row]
    if not info then return end
    if info.key then
      show_detail(game, plan.now_detail({ key = info.key, permanent = true }, D.catalog, D.core, L, S.held))
    elseif info.stop then
      show_detail(game, plan.home_stop_detail(info.stop, ctx(), D.tag_index, S.held))
    elseif info.custom_stop then
      show_detail(game, custom_stop_detail(info.custom_stop))
    end
  end
end

local function on_window(game, name, open)
  if name ~= WIN or not open then return end
  if not D then load_data() end
  refresh(game)
  if S then render(game) end
end

local function restore(saved)
  if type(saved) ~= "table" then return end
  if saved.v ~= 1 and saved.v ~= 2 and saved.v ~= 3 then return end
  if not S then return end
  if type(saved.tab) == "string" and TABS[saved.tab] then S.tab = saved.tab end
  if type(saved.route) == "number" and saved.route >= 1 then S.route_idx = math.floor(saved.route) end
  -- v1: a route index on the route tab means the old list view -> community routes
  if saved.v == 1 then
    if saved.tab == "route" then S.route_mode = "community" end
    return
  end
  if type(saved.now_cat) == "string" and CAT_SET[saved.now_cat] then S.now_cat = saved.now_cat end
  -- v2 saved the Now category filter as now_filter
  if type(saved.now_filter) == "string" and CAT_SET[saved.now_filter] then S.now_cat = saved.now_filter end
  if type(saved.now_fx) == "string" then
    if saved.now_fx == "all" or (D and D.catalog.mods and D.catalog.mods[saved.now_fx]) then S.now_fx = saved.now_fx end
  end
  if ROUTE_MODES[saved.route_mode or ""] then S.route_mode = saved.route_mode end
  if type(saved.browse) == "table" then
    local sb = saved.browse
    if PT_SET[sb.pt or ""] then S.browse.pt = sb.pt end
    if KIND_SET[sb.kind or ""] then S.browse.kind = sb.kind end
    if CAT_SET[sb.cat or ""] then S.browse.cat = sb.cat end
    -- v2 saved the browse category as one of the 12 catalogue categories
    if type(sb.cat) == "string" and not CAT_SET[sb.cat] then
      if sb.cat == "mods" then S.browse.pt = "perm"; S.browse.kind = "all"
      elseif sb.cat == "tmods" then S.browse.pt = "timed"; S.browse.kind = "all"
      elseif KIND_SET[sb.cat] then S.browse.kind = sb.cat end
    end
    if type(sb.fxcat) == "string" and CAT_SET[sb.fxcat] and S.browse.cat == "all" then S.browse.cat = sb.fxcat end
    if type(sb.page) == "number" and sb.page >= 1 then S.browse.page = math.floor(sb.page) end
  end
  if type(saved.c_cont) == "string" and CONT_SET[saved.c_cont] then S.c_cont = saved.c_cont end
  if type(saved.c_type) == "string" and CTYPE_SET[saved.c_type] then S.c_type = saved.c_type end
  if type(saved.visited) == "table" then
    for _, t in ipairs(saved.visited) do
      if type(t) == "string" then S.visited[t] = true end
    end
  end
  if type(saved.active) == "table" then
    if saved.active.kind == "custom" then
      S.active = { kind = "custom" }
    elseif saved.active.kind == "community" and type(saved.active.id) == "string" and D then
      for _, r in ipairs(D.core.routes or {}) do
        if r.id == saved.active.id then S.active = { kind = "community", id = r.id } end
      end
    end
  end
  local sc = saved.custom
  if type(sc) == "table" and type(sc.steps) == "table" and #sc.steps > 0 then
    local steps = {}
    for _, st in ipairs(sc.steps) do
      if type(st) == "table" and type(st.tag) == "string" and st.tag ~= "" then
        local mods = {}
        if type(st.mods) == "table" then
          for _, k in ipairs(st.mods) do
            if type(k) == "string" then mods[k] = true end
          end
          for k, v in pairs(st.mods) do
            if type(k) == "string" and v then mods[k] = true end
          end
        end
        steps[#steps + 1] = { tag = st.tag, year = tonumber(st.year) or 1444, mods = mods }
      end
    end
    if #steps > 0 then
      S.custom = plan.custom_init({ steps = steps, sel = tonumber(sc.sel) or 1, mode = sc.mode }, S.tag)
    end
  end
end

local function on_session(game, saved)
  S = nil
  L = cur_lang()
  if not load_data() then return end
  refresh(game)
  if not S then return end
  restore(saved)
  if S.active and S.active.kind == "community" and S.route_mode == "home" then
    -- keep the applied community route in sync with the route list index
  end
  render(game)
end

local function on_session_ended(game, reason)
  S = nil
end

local function on_day(game, date)
  if not S or not D then return end
  L = cur_lang()
  if date then S.date = date end
  local missions, decisions, live_m, live_d = read_lists(game)
  S.missions, S.decisions, S.live_m, S.live_d = missions, decisions, live_m, live_d
  update_entry(game)
end

local function save_data(game)
  if not S then return nil end
  local steps = {}
  for i, st in ipairs(S.custom.steps) do
    local mods = {}
    for k in pairs(st.mods or {}) do mods[#mods + 1] = k end
    table.sort(mods)
    steps[i] = { tag = st.tag, year = st.year, mods = mods }
  end
  local visited = {}
  for t, v in pairs(S.visited or {}) do
    if v then visited[#visited + 1] = t end
  end
  table.sort(visited)
  local active
  if S.active then
    if S.active.kind == "custom" then
      active = { kind = "custom" }
    elseif S.active.kind == "community" then
      active = { kind = "community", id = S.active.id }
    end
  end
  return {
    v = 3, tab = S.tab,
    now_cat = S.now_cat, now_fx = S.now_fx,
    route_mode = S.route_mode, route = S.route_idx, active = active,
    c_cont = S.c_cont, c_type = S.c_type,
    custom = { steps = steps, sel = S.custom.sel, mode = S.custom.mode },
    browse = { pt = S.browse.pt, kind = S.browse.kind, cat = S.browse.cat, page = S.browse.page },
    visited = visited,
  }
end

-- Read the data now, at startup, while the player waits for the main menu.
load_data()

---@type eu4.Handlers
return {
  windows = {
    planner = {
      size = { 1280, 720 },
      title = { key = "TAG_SWITCH_PLANNER_TITLE" },
      moveable = true,
      close = true,
      entry = { image = "gfx/interface/tsp_entry.tga", tooltip = { key = "TAG_SWITCH_PLANNER_ENTRY" } },
      items = {
        { type = "text", name = "head", size = { 1232, 22 }, at = { 24, 44 }, text = { key = "TAG_SWITCH_PLANNER_HEAD" } },
        { type = "row", at = { 24, 72 }, spacing = 6, items = {
          { type = "button", name = "tab_now", text = { key = "TAG_SWITCH_PLANNER_TAB_NOW" } },
          { type = "button", name = "tab_route", text = { key = "TAG_SWITCH_PLANNER_TAB_ROUTE" } },
          { type = "button", name = "tab_browse", text = { key = "TAG_SWITCH_PLANNER_TAB_BROWSE" } },
          { type = "button", name = "refresh", text = { key = "TAG_SWITCH_PLANNER_REFRESH" } },
          { type = "button", name = "browse_prev", text = { key = "TAG_SWITCH_PLANNER_PAGE_PREV" } },
          { type = "button", name = "browse_next", text = { key = "TAG_SWITCH_PLANNER_PAGE_NEXT" } },
        } },

        -- Now tab: two dropdown filters, held list, current values
        { type = "row", at = { 24, 106 }, spacing = 6, items = {
          { type = "button", name = "nowf_cat", text = { key = "TAG_SWITCH_PLANNER_NOW_CAT" } },
          { type = "button", name = "nowf_fx", text = { key = "TAG_SWITCH_PLANNER_NOW_FX" } },
        } },
        { type = "text", name = "now_hint", size = { 1232, 36 }, at = { 24, 144 }, text = { key = "TAG_SWITCH_PLANNER_HINT_NOW" } },
        { type = "list", name = "now_list", size = { 900, 470 }, at = { 24, 186 }, row = { size = { 884, 38 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 300, 20 } },
            { type = "text", name = "fx", size = { 420, 20 } },
            { type = "button", name = "detail_now", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },
        { type = "list", name = "now_stats", size = { 316, 470 }, at = { 940, 186 }, row = { size = { 300, 24 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 214, 20 } },
            { type = "text", name = "val", size = { 80, 20 } },
          } },
        } } },

        -- Route tab: home / community / custom
        { type = "row", at = { 24, 106 }, spacing = 6, items = {
          { type = "button", name = "route_home", text = { key = "TAG_SWITCH_PLANNER_ROUTE_HOME" } },
          { type = "button", name = "route_mode_comm", text = { key = "TAG_SWITCH_PLANNER_ROUTE_MODE_COMM" } },
          { type = "button", name = "route_mode_custom", text = { key = "TAG_SWITCH_PLANNER_ROUTE_MODE_CUSTOM" } },
          { type = "button", name = "route_prev", text = { key = "TAG_SWITCH_PLANNER_ROUTE_PREV" } },
          { type = "button", name = "route_next", text = { key = "TAG_SWITCH_PLANNER_ROUTE_NEXT" } },
          { type = "button", name = "route_apply", text = { key = "TAG_SWITCH_PLANNER_ROUTE_APPLY" } },
        } },
        { type = "row", at = { 24, 140 }, spacing = 4, items = {
          { type = "button", name = "c_add", text = { key = "TAG_SWITCH_PLANNER_C_ADD" } },
          { type = "button", name = "c_up", text = { key = "TAG_SWITCH_PLANNER_C_UP" } },
          { type = "button", name = "c_down", text = { key = "TAG_SWITCH_PLANNER_C_DOWN" } },
          { type = "button", name = "c_del", text = { key = "TAG_SWITCH_PLANNER_C_DEL" } },
          { type = "button", name = "c_ydec", text = { key = "TAG_SWITCH_PLANNER_C_YDEC" } },
          { type = "button", name = "c_yinc", text = { key = "TAG_SWITCH_PLANNER_C_YINC" } },
          { type = "button", name = "c_reset", text = { key = "TAG_SWITCH_PLANNER_C_RESET" } },
          { type = "button", name = "c_apply", text = { key = "TAG_SWITCH_PLANNER_C_APPLY" } },
        } },
        { type = "text", name = "route_hint", size = { 1232, 48 }, at = { 24, 178 }, text = { key = "TAG_SWITCH_PLANNER_HINT_ROUTE" } },
        { type = "list", name = "route_list", size = { 1232, 426 }, at = { 24, 230 }, row = { size = { 1216, 40 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 190, 20 } },
            { type = "text", name = "bench", size = { 120, 20 } },
            { type = "text", name = "req", size = { 600, 20 } },
            { type = "text", name = "st", size = { 100, 20 } },
            { type = "button", name = "detail_route", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },
        { type = "list", name = "home_list", size = { 1232, 426 }, at = { 24, 230 }, row = { size = { 1216, 36 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "st", size = { 24, 20 } },
            { type = "text", name = "nm", size = { 380, 20 } },
            { type = "text", name = "fx", size = { 470, 20 } },
            { type = "text", name = "how", size = { 150, 20 } },
            { type = "button", name = "detail_home", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },

        -- Route tab: custom planner
        { type = "text", name = "c_hint", size = { 520, 32 }, at = { 24, 178 }, text = { key = "TAG_SWITCH_PLANNER_C_HINT" } },
        { type = "list", name = "c_steps", size = { 520, 214 }, at = { 24, 214 }, row = { size = { 504, 34 }, items = {
          { type = "row", spacing = 4, items = {
            { type = "text", name = "st", size = { 346, 20 } },
            { type = "button", name = "c_select", text = { key = "TAG_SWITCH_PLANNER_C_SELECT" } },
          } },
        } } },
        { type = "text", name = "c_sum", size = { 520, 220 }, at = { 24, 436 }, text = { key = "TAG_SWITCH_PLANNER_C_SUM" } },
        { type = "text", name = "c_rtitle", size = { 696, 24 }, at = { 560, 178 }, text = { key = "TAG_SWITCH_PLANNER_C_RTITLE" } },
        { type = "row", at = { 560, 206 }, spacing = 6, items = {
          { type = "button", name = "c_cont", text = { key = "TAG_SWITCH_PLANNER_C_CONT" } },
          { type = "button", name = "c_type", text = { key = "TAG_SWITCH_PLANNER_C_TYPE" } },
        } },
        { type = "list", name = "c_mod_list", size = { 696, 412 }, at = { 560, 244 }, row = { size = { 680, 38 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "sel", size = { 20, 20 } },
            { type = "text", name = "nm", size = { 204, 20 } },
            { type = "text", name = "fx", size = { 286, 20 } },
            { type = "button", name = "c_mod_pick", text = { key = "TAG_SWITCH_PLANNER_PICK" } },
          } },
        } } },
        { type = "list", name = "c_tag_list", size = { 696, 412 }, at = { 560, 244 }, row = { size = { 680, 38 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 148, 20 } },
            { type = "text", name = "meta", size = { 172, 20 } },
            { type = "text", name = "req", size = { 193, 20 } },
            { type = "button", name = "c_tag_pick", text = { key = "TAG_SWITCH_PLANNER_PICK" } },
          } },
        } } },

        -- Browse tab: three dropdown filters + list
        { type = "row", at = { 24, 106 }, spacing = 6, items = {
          { type = "button", name = "b_pt", text = { key = "TAG_SWITCH_PLANNER_B_PT" } },
          { type = "button", name = "b_kind", text = { key = "TAG_SWITCH_PLANNER_B_KIND" } },
          { type = "button", name = "b_cat", text = { key = "TAG_SWITCH_PLANNER_B_CAT" } },
        } },
        { type = "text", name = "browse_hint", size = { 1232, 36 }, at = { 24, 144 }, text = { key = "TAG_SWITCH_PLANNER_HINT_BROWSE" } },
        { type = "list", name = "browse_list", size = { 1232, 470 }, at = { 24, 186 }, row = { size = { 1216, 34 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 360, 20 } },
            { type = "text", name = "fx", size = { 470, 20 } },
            { type = "text", name = "how", size = { 200, 20 } },
            { type = "button", name = "detail_browse", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },

        -- Dropdown overlay (declared last so it draws above the tab content)
        { type = "text", name = "pick_title", size = { 1232, 24 }, at = { 24, 178 }, text = { key = "TAG_SWITCH_PLANNER_PICK_TITLE" } },
        { type = "list", name = "pick_list", size = { 1232, 406 }, at = { 24, 206 }, row = { size = { 1216, 36 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 1060, 20 } },
            { type = "button", name = "pick_opt", text = { key = "TAG_SWITCH_PLANNER_PICK" } },
          } },
        } } },
        { type = "row", at = { 24, 620 }, spacing = 6, items = {
          { type = "button", name = "pick_prev", text = { key = "TAG_SWITCH_PLANNER_PICK_PREV" } },
          { type = "button", name = "pick_next", text = { key = "TAG_SWITCH_PLANNER_PICK_NEXT" } },
          { type = "button", name = "pick_close", text = { key = "TAG_SWITCH_PLANNER_PICK_CLOSE" } },
        } },
      },
    },
  },

  on_session = on_session,
  on_session_ended = on_session_ended,
  on_window = on_window,
  on_button = on_button,
  on_day = on_day,
  save_data = save_data,
}
