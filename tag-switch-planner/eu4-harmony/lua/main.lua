-- Tag Switch Planner (猴戏规划器): a read-only helper for EU4 1.37.5 tag switching.
--
-- Three tabs:
--   Now    -- permanent / timed modifiers the country carries, with a category
--             filter; hover a row or press Details for effects and the exact
--             trigger conditions of its sources.
--   Route  -- community routes (verified for 1.37.5 end-game tag rules) and a
--             free-form custom planner that records stops, their year and the
--             permanent modifiers to pick up along the way.
--   Browse -- the whole 1.37.5 effect catalogue, filterable by category, with
--             effects and trigger conditions for every entry.
--
-- The entry icon shows the number of modifiers that can be triggered right now
-- (missions / decisions the game reports as ready).
--
-- It only reads the game and shows advice: it never takes decisions, completes
-- missions or edits saves. Data: eu4-harmony/data/*.json (parsed from the
-- local 1.37.5 scripts). Logic: eu4-harmony/lua/core.lua.

local plan = require("core")

local D = nil   -- data bundle, loaded once at startup
local S = nil   -- per-session state
local L = "en"  -- data language: "zh" when the player language is Chinese
local WIN = "planner"

local TABS = { now = true, route = true, browse = true }
local NOW_FILTERS = { "all", "mil", "eco", "adm", "dip", "other" }
local FX_FILTERS = { "all", "mil", "eco", "adm", "dip", "other" }
local BROWSE_PAGE = 10

local NOW_FILTER_SET, FX_FILTER_SET, CAT_SET = {}, {}, {}
for _, f in ipairs(NOW_FILTERS) do NOW_FILTER_SET[f] = true end
for _, f in ipairs(FX_FILTERS) do FX_FILTER_SET[f] = true end
for _, c in ipairs(plan.BROWSE_CATS) do CAT_SET[c] = true end

-- Widgets that belong to each tab (visibility is toggled per render).
local TAB_WIDGETS = {
  now = { "nowf_all", "nowf_mil", "nowf_eco", "nowf_adm", "nowf_dip", "nowf_other",
          "now_hint", "now_list", "now_stats" },
  route = { "route_mode_comm", "route_mode_custom", "route_prev", "route_next", "route_hint", "route_list",
            "c_hint", "c_add", "c_up", "c_down", "c_del", "c_ydec", "c_yinc", "c_reset",
            "c_steps", "c_sum", "c_rtitle", "c_mod_list", "c_tag_list" },
  browse = { "bcat_mods", "bcat_missions", "bcat_decisions", "bcat_ideas", "bcat_policies", "bcat_reforms",
             "bcat_ages", "bcat_privileges", "bcat_triggered", "bcat_monuments", "bcat_ni", "bcat_tmods",
             "bf_all", "bf_mil", "bf_eco", "bf_adm", "bf_dip", "bf_other",
             "browse_prev", "browse_next", "browse_hint", "browse_list" },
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
  return { catalog = D.catalog, systems = D.systems, core = D.core, lang = L }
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
  S = {
    tag = tag, date = sess.date, country = country,
    values = values, held = plan.held_map(d.catalog, country.named_modifiers),
    missions = missions, decisions = decisions, live_m = live_m, live_d = live_d,
    tab = (prev and TABS[prev.tab] and prev.tab) or "now",
    now_filter = (prev and NOW_FILTER_SET[prev.now_filter] and prev.now_filter) or "all",
    route_mode = (prev and (prev.route_mode == "custom" or prev.route_mode == "community") and prev.route_mode) or "community",
    route_idx = (prev and prev.route_idx) or 1,
    browse = (prev and prev.browse) or { cat = "mods", fxcat = "all", page = 1 },
    custom = custom,
    pool = {}, targets = {},
    detail = { now = {}, route = {}, browse = {} },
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
local render_now, render_route, render_browse
local render_route_custom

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
  update_entry(game)
end

render_now = function(game, win)
  local filter = S.now_filter
  if not NOW_FILTER_SET[filter] then filter = "all"; S.now_filter = filter end
  for _, f in ipairs(NOW_FILTERS) do
    win["nowf_" .. f].enabled = (f ~= filter)
  end
  local rows = plan.now_rows(D.catalog, D.core, L, S.held, filter)
  local perm, timed = plan.held_counts(S.held)
  local flabel = plan.t(L, "cat_" .. filter)
  local hint = plan.t(L, "now_sum_f", perm, timed, flabel, #rows)
  if #rows == 0 then hint = hint .. "\n" .. plan.t(L, "now_empty_f") end
  win.now_hint.text = { text = hint }
  local c = ctx()
  local wrows, detail = {}, {}
  for i, r in ipairs(rows) do
    local nm = r.name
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
  local custom_mode = (S.route_mode == "custom")
  win.route_mode_comm.enabled = custom_mode
  win.route_mode_custom.enabled = not custom_mode
  local comm_widgets = { "route_prev", "route_next", "route_hint", "route_list" }
  local custom_widgets = { "c_hint", "c_add", "c_up", "c_down", "c_del", "c_ydec", "c_yinc", "c_reset",
                           "c_steps", "c_sum", "c_rtitle" }
  for _, nm in ipairs(comm_widgets) do win[nm].visible = not custom_mode end
  for _, nm in ipairs(custom_widgets) do win[nm].visible = custom_mode end
  win.c_mod_list.visible = custom_mode and S.custom.mode == "mods"
  win.c_tag_list.visible = custom_mode and S.custom.mode == "add"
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
  win.route_hint.text = { text = plan.route_hint_full(L, route, D.tag_index) }
  local c = ctx()
  local wrows, detail = {}, {}
  for i, r in ipairs(rows) do
    local nm = r.name
    if r.tag and r.tag ~= "" then nm = nm .. " " .. r.tag end
    local tip = plan.route_tooltip(r, c, D.tag_index, S.tag, S.held)
    wrows[i] = {
      nm = { text = nm, tooltip = { text = tip } },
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

render_route_custom = function(game, win)
  local c = ctx()
  local custom = S.custom
  local cat = D.catalog
  local step, sel = plan.custom_step(custom)
  local nsteps = #custom.steps
  -- operation buttons
  win.c_up.enabled = step ~= nil and sel > 1
  win.c_down.enabled = step ~= nil and sel < nsteps
  win.c_del.enabled = step ~= nil
  win.c_ydec.enabled = step ~= nil
  win.c_yinc.enabled = step ~= nil
  win.c_add.enabled = true
  win.c_reset.enabled = true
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
  -- summary panel (the side window: total stops / picked modifiers / effects)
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
    local targets = plan.custom_targets(step.tag, c, plan.custom_used(custom))
    S.targets = targets
    local title = plan.t(L, "custom_right_add", nsteps, plan.tag_name(cat, step.tag, L))
    if #targets == 0 then title = title .. "\n" .. plan.t(L, "custom_no_targets") end
    win.c_rtitle.text = { text = title }
    local trows = {}
    for i, t in ipairs(targets) do
      local tip = plan.custom_target_tip(t, c)
      trows[i] = {
        nm = { text = t.name .. " (" .. t.tag .. ")", tooltip = { text = tip } },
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
        sel = { text = chosen and "✔" or "" },
        nm = { text = m.name, tooltip = { text = tip } },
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
  if not CAT_SET[b.cat] then b.cat = "mods" end
  if not FX_FILTER_SET[b.fxcat] then b.fxcat = "all" end
  for _, cid in ipairs(plan.BROWSE_CATS) do
    win["bcat_" .. cid].enabled = (cid ~= b.cat)
  end
  for _, f in ipairs(FX_FILTERS) do
    win["bf_" .. f].enabled = (f ~= b.fxcat)
  end
  local keys = plan.browse_keys(D.catalog, D.systems, b.cat, b.fxcat, L)
  local n = #keys
  local pages = math.max(1, math.ceil(n / BROWSE_PAGE))
  local page = math.floor(tonumber(b.page) or 1)
  if page < 1 then page = 1 end
  if page > pages then page = pages end
  b.page = page
  local label = plan.browse_cat_label(L, b.cat)
  local flabel = plan.t(L, "cat_" .. b.fxcat)
  local hint = plan.t(L, "browse_hint", label, flabel, n, page, pages)
  if n == 0 then hint = hint .. "\n" .. plan.t(L, "browse_empty") end
  win.browse_hint.text = { text = hint }
  local c = ctx()
  local wrows, detail = {}, {}
  local from = (page - 1) * BROWSE_PAGE
  for i = 1, BROWSE_PAGE do
    local k = keys[from + i]
    if not k then break end
    local r = plan.browse_row(k.id, c, S.held)
    wrows[i] = {
      nm = { text = r.name, tooltip = { text = r.tip } },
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
  local b = S.browse
  return #plan.browse_keys(D.catalog, D.systems, b.cat, b.fxcat, L)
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
  if action == "tab_now" or action == "tab_route" or action == "tab_browse" then
    local t = action:sub(5)
    if TABS[t] then
      S.tab = t
      render(game)
    end
    return
  end
  -- Now tab: category filter
  local nf = action:match("^nowf_(.+)$")
  if nf then
    if NOW_FILTER_SET[nf] then
      S.now_filter = nf
      S.tab = "now"
      render(game)
    end
    return
  end
  -- Route tab: mode toggle
  if action == "route_mode_comm" or action == "route_mode_custom" then
    S.tab = "route"
    S.route_mode = action == "route_mode_custom" and "custom" or "community"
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
  -- Route tab: custom planner operations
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
  -- Browse tab: category, effect filter, paging
  local bc = action:match("^bcat_(.+)$")
  if bc then
    if CAT_SET[bc] then
      S.browse.cat = bc
      S.browse.page = 1
      S.tab = "browse"
      render(game)
    end
    return
  end
  local bf = action:match("^bf_(.+)$")
  if bf then
    if FX_FILTER_SET[bf] then
      S.browse.fxcat = bf
      S.browse.page = 1
      S.tab = "browse"
      render(game)
    end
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
  if saved.v ~= 1 and saved.v ~= 2 then return end
  if type(saved.tab) == "string" and TABS[saved.tab] then S.tab = saved.tab end
  if type(saved.route) == "number" and saved.route >= 1 then S.route_idx = math.floor(saved.route) end
  if saved.v ~= 2 then return end
  if type(saved.now_filter) == "string" and NOW_FILTER_SET[saved.now_filter] then S.now_filter = saved.now_filter end
  if saved.route_mode == "custom" or saved.route_mode == "community" then S.route_mode = saved.route_mode end
  if type(saved.browse) == "table" then
    if type(saved.browse.cat) == "string" and CAT_SET[saved.browse.cat] then S.browse.cat = saved.browse.cat end
    if type(saved.browse.fxcat) == "string" and FX_FILTER_SET[saved.browse.fxcat] then S.browse.fxcat = saved.browse.fxcat end
    if type(saved.browse.page) == "number" and saved.browse.page >= 1 then S.browse.page = math.floor(saved.browse.page) end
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
  return {
    v = 2, tab = S.tab, now_filter = S.now_filter, route_mode = S.route_mode, route = S.route_idx,
    custom = { steps = steps, sel = S.custom.sel, mode = S.custom.mode },
    browse = { cat = S.browse.cat, fxcat = S.browse.fxcat, page = S.browse.page },
  }
end

-- Read the data now, at startup, while the player waits for the main menu.
load_data()

---@type eu4.Handlers
return {
  windows = {
    planner = {
      size = { 1000, 640 },
      title = { key = "TAG_SWITCH_PLANNER_TITLE" },
      moveable = true,
      close = true,
      entry = { image = "gfx/interface/tsp_entry.tga", tooltip = { key = "TAG_SWITCH_PLANNER_ENTRY" } },
      items = {
        { type = "text", name = "head", size = { 952, 22 }, at = { 24, 44 }, text = { key = "TAG_SWITCH_PLANNER_HEAD" } },
        { type = "row", at = { 24, 72 }, spacing = 8, items = {
          { type = "button", name = "tab_now", text = { key = "TAG_SWITCH_PLANNER_TAB_NOW" } },
          { type = "button", name = "tab_route", text = { key = "TAG_SWITCH_PLANNER_TAB_ROUTE" } },
          { type = "button", name = "tab_browse", text = { key = "TAG_SWITCH_PLANNER_TAB_BROWSE" } },
          { type = "button", name = "refresh", text = { key = "TAG_SWITCH_PLANNER_REFRESH" } },
          { type = "button", name = "browse_prev", text = { key = "TAG_SWITCH_PLANNER_PAGE_PREV" } },
          { type = "button", name = "browse_next", text = { key = "TAG_SWITCH_PLANNER_PAGE_NEXT" } },
        } },

        -- Now tab
        { type = "row", at = { 24, 106 }, spacing = 6, items = {
          { type = "button", name = "nowf_all", text = { key = "TAG_SWITCH_PLANNER_NOW_F_ALL" } },
          { type = "button", name = "nowf_mil", text = { key = "TAG_SWITCH_PLANNER_NOW_F_MIL" } },
          { type = "button", name = "nowf_eco", text = { key = "TAG_SWITCH_PLANNER_NOW_F_ECO" } },
          { type = "button", name = "nowf_adm", text = { key = "TAG_SWITCH_PLANNER_NOW_F_ADM" } },
          { type = "button", name = "nowf_dip", text = { key = "TAG_SWITCH_PLANNER_NOW_F_DIP" } },
          { type = "button", name = "nowf_other", text = { key = "TAG_SWITCH_PLANNER_NOW_F_OTHER" } },
        } },
        { type = "text", name = "now_hint", size = { 952, 34 }, at = { 24, 142 }, text = { key = "TAG_SWITCH_PLANNER_HINT_NOW" } },
        { type = "list", name = "now_list", size = { 608, 396 }, at = { 24, 180 }, row = { size = { 592, 38 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 215, 20 } },
            { type = "text", name = "fx", size = { 200, 20 } },
            { type = "button", name = "detail_now", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },
        { type = "list", name = "now_stats", size = { 316, 396 }, at = { 644, 180 }, row = { size = { 300, 24 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 224, 20 } },
            { type = "text", name = "val", size = { 64, 20 } },
          } },
        } } },

        -- Route tab: mode toggle and community route controls
        { type = "row", at = { 24, 106 }, spacing = 6, items = {
          { type = "button", name = "route_mode_comm", text = { key = "TAG_SWITCH_PLANNER_ROUTE_MODE_COMM" } },
          { type = "button", name = "route_mode_custom", text = { key = "TAG_SWITCH_PLANNER_ROUTE_MODE_CUSTOM" } },
          { type = "button", name = "route_prev", text = { key = "TAG_SWITCH_PLANNER_ROUTE_PREV" } },
          { type = "button", name = "route_next", text = { key = "TAG_SWITCH_PLANNER_ROUTE_NEXT" } },
        } },
        { type = "text", name = "route_hint", size = { 952, 54 }, at = { 24, 142 }, text = { key = "TAG_SWITCH_PLANNER_HINT_ROUTE" } },
        { type = "list", name = "route_list", size = { 952, 376 }, at = { 24, 200 }, row = { size = { 936, 40 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 170, 20 } },
            { type = "text", name = "bench", size = { 120, 20 } },
            { type = "text", name = "req", size = { 360, 20 } },
            { type = "text", name = "st", size = { 96, 20 } },
            { type = "button", name = "detail_route", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },

        -- Route tab: custom planner controls
        { type = "row", at = { 24, 142 }, spacing = 6, items = {
          { type = "button", name = "c_add", text = { key = "TAG_SWITCH_PLANNER_C_ADD" } },
          { type = "button", name = "c_up", text = { key = "TAG_SWITCH_PLANNER_C_UP" } },
          { type = "button", name = "c_down", text = { key = "TAG_SWITCH_PLANNER_C_DOWN" } },
          { type = "button", name = "c_del", text = { key = "TAG_SWITCH_PLANNER_C_DEL" } },
        } },
        { type = "row", at = { 24, 176 }, spacing = 6, items = {
          { type = "button", name = "c_ydec", text = { key = "TAG_SWITCH_PLANNER_C_YDEC" } },
          { type = "button", name = "c_yinc", text = { key = "TAG_SWITCH_PLANNER_C_YINC" } },
          { type = "button", name = "c_reset", text = { key = "TAG_SWITCH_PLANNER_C_RESET" } },
        } },
        { type = "text", name = "c_hint", size = { 464, 32 }, at = { 24, 212 }, text = { key = "TAG_SWITCH_PLANNER_C_HINT" } },
        { type = "list", name = "c_steps", size = { 464, 148 }, at = { 24, 248 }, row = { size = { 448, 34 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "st", size = { 288, 20 } },
            { type = "button", name = "c_select", text = { key = "TAG_SWITCH_PLANNER_C_SELECT" } },
          } },
        } } },
        { type = "text", name = "c_sum", size = { 464, 178 }, at = { 24, 400 }, text = { key = "TAG_SWITCH_PLANNER_C_SUM" } },
        { type = "text", name = "c_rtitle", size = { 476, 32 }, at = { 500, 212 }, text = { key = "TAG_SWITCH_PLANNER_C_RTITLE" } },
        { type = "list", name = "c_mod_list", size = { 476, 330 }, at = { 500, 248 }, row = { size = { 460, 36 }, items = {
          { type = "row", spacing = 4, items = {
            { type = "text", name = "sel", size = { 20, 20 } },
            { type = "text", name = "nm", size = { 146, 20 } },
            { type = "text", name = "fx", size = { 130, 20 } },
            { type = "button", name = "c_mod_pick", text = { key = "TAG_SWITCH_PLANNER_PICK" } },
          } },
        } } },
        { type = "list", name = "c_tag_list", size = { 476, 330 }, at = { 500, 248 }, row = { size = { 460, 36 }, items = {
          { type = "row", spacing = 4, items = {
            { type = "text", name = "nm", size = { 140, 20 } },
            { type = "text", name = "req", size = { 158, 20 } },
            { type = "button", name = "c_tag_pick", text = { key = "TAG_SWITCH_PLANNER_PICK" } },
          } },
        } } },

        -- Browse tab: categories, filters, pager, list
        { type = "row", at = { 24, 106 }, spacing = 6, items = {
          { type = "button", name = "bcat_mods", text = { key = "TAG_SWITCH_PLANNER_BK_MODS" } },
          { type = "button", name = "bcat_missions", text = { key = "TAG_SWITCH_PLANNER_BK_MISSIONS" } },
          { type = "button", name = "bcat_decisions", text = { key = "TAG_SWITCH_PLANNER_BK_DECISIONS" } },
          { type = "button", name = "bcat_ideas", text = { key = "TAG_SWITCH_PLANNER_BK_IDEAS" } },
          { type = "button", name = "bcat_policies", text = { key = "TAG_SWITCH_PLANNER_BK_POLICIES" } },
          { type = "button", name = "bcat_reforms", text = { key = "TAG_SWITCH_PLANNER_BK_REFORMS" } },
        } },
        { type = "row", at = { 24, 142 }, spacing = 6, items = {
          { type = "button", name = "bcat_ages", text = { key = "TAG_SWITCH_PLANNER_BK_AGES" } },
          { type = "button", name = "bcat_privileges", text = { key = "TAG_SWITCH_PLANNER_BK_PRIVILEGES" } },
          { type = "button", name = "bcat_triggered", text = { key = "TAG_SWITCH_PLANNER_BK_TRIGGERED" } },
          { type = "button", name = "bcat_monuments", text = { key = "TAG_SWITCH_PLANNER_BK_MONUMENTS" } },
          { type = "button", name = "bcat_ni", text = { key = "TAG_SWITCH_PLANNER_BK_NI" } },
          { type = "button", name = "bcat_tmods", text = { key = "TAG_SWITCH_PLANNER_BK_TMODS" } },
        } },
        { type = "row", at = { 24, 178 }, spacing = 6, items = {
          { type = "button", name = "bf_all", text = { key = "TAG_SWITCH_PLANNER_BF_ALL" } },
          { type = "button", name = "bf_mil", text = { key = "TAG_SWITCH_PLANNER_BF_MIL" } },
          { type = "button", name = "bf_eco", text = { key = "TAG_SWITCH_PLANNER_BF_ECO" } },
          { type = "button", name = "bf_adm", text = { key = "TAG_SWITCH_PLANNER_BF_ADM" } },
          { type = "button", name = "bf_dip", text = { key = "TAG_SWITCH_PLANNER_BF_DIP" } },
          { type = "button", name = "bf_other", text = { key = "TAG_SWITCH_PLANNER_BF_OTHER" } },
        } },
        { type = "text", name = "browse_hint", size = { 952, 36 }, at = { 24, 214 }, text = { key = "TAG_SWITCH_PLANNER_HINT_BROWSE" } },
        { type = "list", name = "browse_list", size = { 952, 322 }, at = { 24, 256 }, row = { size = { 936, 34 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 250, 20 } },
            { type = "text", name = "fx", size = { 380, 20 } },
            { type = "text", name = "how", size = { 130, 20 } },
            { type = "button", name = "detail_browse", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },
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
