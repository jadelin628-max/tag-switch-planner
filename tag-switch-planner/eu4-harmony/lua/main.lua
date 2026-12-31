-- Tag Switch Planner (猴戏规划器): a read-only helper for EU4 1.37.5 tag switching.
--
-- It lists the permanent modifiers a country carries, the mission and decision
-- rewards within reach, seed tag-switch routes with formation requirements,
-- and what buffs are still missing for a target value. It only reads the game
-- and shows advice: it never takes decisions, completes missions or edits saves.
--
-- Data: eu4-harmony/data/{core,catalog,systems}.json (parsed from the local
-- 1.37.5 scripts). Texts: eu4-harmony/localisation/ (English and Simplified
-- Chinese). Logic: eu4-harmony/lua/core.lua.

local plan = require("core")

-- The data bundle is about 1.7 MB of JSON: it is read once while the game
-- starts (main.lua runs a single time), so that starting or loading a session
-- does not pay for the parse.
local D = nil   -- data bundle, loaded once at startup
local S = nil   -- per-session state
local L = "en"  -- data language: "zh" when the player language is Chinese
local WIN = "planner"
local TABS = { "now", "opp", "route", "goal" }

local TAB_ITEMS = {
  now = { "now_hint", "now_list", "now_stats" },
  opp = { "opp_hint", "opp_list" },
  route = { "route_prev", "route_next", "route_hint", "route_list" },
  goal = { "goal_prev", "goal_next", "goal_hint", "goal_list" },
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
  local d = {
    core = core, catalog = catalog, systems = systems,
    stat_by_id = {}, stat_by_key = {}, tpl_by_id = {}, stat_keys = {},
    cand_raw = {},
  }
  for _, st in ipairs(core.stats or {}) do
    d.stat_by_id[st.id] = st
    d.stat_by_key[st.key] = st
    d.stat_keys[#d.stat_keys + 1] = st.key
  end
  for _, tpl in ipairs(core.templates or {}) do d.tpl_by_id[tpl.id] = tpl end
  d.tag_index = plan.tag_index(catalog)
  D = d
  return D
end

local function cur_lang()
  local ok, lang = pcall(text.language)
  if ok and (lang == "simp_chinese" or lang == "trad_chinese") then return "zh" end
  return "en"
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
  local missions = game.mission.list() or {}
  local decisions = game.decision.list() or {}
  local live_m, live_d = {}, {}
  for _, m in ipairs(missions) do if m.mission then live_m[m.mission] = m end end
  for _, dd in ipairs(decisions) do if dd.decision then live_d[dd.decision] = dd end end
  local prev_tab = S and S.tab or "now"
  local prev_route = S and S.route_idx or 1
  local prev_goal = S and S.goal_idx or 1
  S = {
    tag = tag, date = sess.date, country = country,
    values = values, held = plan.held_map(d.catalog, country.named_modifiers),
    missions = missions, decisions = decisions, live_m = live_m, live_d = live_d,
    tab = prev_tab, route_idx = prev_route, goal_idx = prev_goal,
    extras = nil,
    detail = { now = {}, opp = {}, route = {}, goal = {} },
  }
end

-- Extra reads used by the Goal tab: what the country already has or could take.
local function load_extras(game)
  if not S then return end
  local extras = { ideas = {}, policies = {}, reforms = {}, abilities = {}, privs = {}, age = nil }
  for _, it in ipairs(game.idea.list() or {}) do
    if it.group then
      extras.ideas[it.group] = { taken = it.taken == true, ideas = it.ideas or 0, of = it.of or 0, can = it.can == true }
    end
  end
  for _, p in ipairs(game.policy.list() or {}) do
    if p.policy then extras.policies[p.policy] = { enabled = p.enabled == true, can = p.can == true } end
  end
  for _, tier in ipairs(game.government.reforms() or {}) do
    for _, rf in ipairs(tier.reforms or {}) do
      if rf.reform then
        extras.reforms[rf.reform] = { adopted = rf.adopted == true, can = rf.can == true, reached = tier.reached == true }
      end
    end
  end
  local age = game.age.get()
  if age and age.age then extras.age = age.age end
  for _, ab in ipairs(game.age.abilities() or {}) do
    if ab.ability then extras.abilities[ab.ability] = { taken = ab.taken == true, can = ab.can == true } end
  end
  for _, es in ipairs(game.estate.list() or {}) do
    for _, pr in ipairs(es.privileges or {}) do
      if pr.privilege then extras.privs[pr.privilege] = { granted = pr.granted == true, can = pr.can == true } end
    end
  end
  S.extras = extras
end

-- ---------------------------------------------------------------------------
-- Drawing the window
-- ---------------------------------------------------------------------------
local render_now, render_opp, render_route, render_goal

local function render(game)
  if not S or not D then return end
  local win = game.window.planner
  for _, t in ipairs(TABS) do
    local on = (S.tab == t)
    for _, nm in ipairs(TAB_ITEMS[t]) do win[nm].visible = on end
    win["tab_" .. t].enabled = not on
  end
  local name = plan.tag_name(D.catalog, S.tag, L)
  win.head.text = { text = plan.t(L, "hdr_now", name, S.tag, plan.fmt_date(S.date)) }
  if S.tab == "now" then
    render_now(game, win)
  elseif S.tab == "opp" then
    render_opp(game, win)
  elseif S.tab == "route" then
    render_route(game, win)
  else
    render_goal(game, win)
  end
  local perm = plan.held_counts(S.held)
  win.entry.value = perm > 0 and perm or nil
end

render_now = function(game, win)
  local rows = plan.now_rows(D.catalog, D.core, L, S.held)
  local perm, timed = plan.held_counts(S.held)
  local hint = plan.t(L, "now_sum", perm, timed)
  if #rows == 0 then hint = hint .. "\n" .. plan.t(L, "now_empty") end
  win.now_hint.text = { text = hint }
  local wrows, detail = {}, {}
  for i, r in ipairs(rows) do
    local nm = r.name
    if not r.permanent then nm = plan.t(L, "timed_short") .. " " .. nm end
    wrows[i] = { nm = { text = nm }, fx = { text = r.fx_short }, detail_now = true }
    detail[i] = plan.now_detail(r, D.catalog, D.core, L, S.held)
  end
  win.now_list.rows = wrows
  S.detail.now = detail
  local srows, svals = plan.stats_rows(D.core, L, S.values), {}
  for i, r in ipairs(srows) do
    svals[i] = { nm = { text = r.name }, val = { text = r.text } }
  end
  win.now_stats.rows = svals
end

render_opp = function(game, win)
  local rows = plan.opps(D.catalog, D.core, L, S.missions, S.decisions)
  local ready, near, rest = plan.opp_counts(rows)
  win.opp_hint.text = { text = plan.t(L, "opp_sum", ready, near, rest) }
  local wrows, detail = {}, {}
  for i, r in ipairs(rows) do
    wrows[i] = {
      nm = { text = r.name }, rwd = { text = r.reward },
      st = { text = r.status }, detail_opp = true,
    }
    detail[i] = plan.opp_detail(r, D.catalog, D.core, L, S.held)
  end
  win.opp_list.rows = wrows
  S.detail.opp = detail
end

render_route = function(game, win)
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
  win.route_hint.text = { text = plan.route_hint(L, route) }
  local wrows, detail = {}, {}
  for i, r in ipairs(rows) do
    local nm = r.name
    if r.tag and r.tag ~= "" then nm = nm .. " " .. r.tag end
    wrows[i] = {
      nm = { text = nm }, bench = { text = r.bench },
      req = { text = r.req_short }, st = { text = r.status }, detail_route = true,
    }
    detail[i] = plan.route_detail(r, D.catalog, D.core, L, D.tag_index, S.tag, S.held)
  end
  win.route_list.rows = wrows
  S.detail.route = detail
end

render_goal = function(game, win)
  local templates = D.core.templates or {}
  if #templates == 0 then
    win.goal_hint.text = { text = plan.t(L, "dash") }
    win.goal_list.rows = {}
    S.detail.goal = {}
    return
  end
  S.goal_idx = ((S.goal_idx - 1) % #templates) + 1
  local tpl = templates[S.goal_idx]
  local stat = D.stat_by_id[tpl.stat]
  if not stat then
    win.goal_hint.text = { text = plan.t(L, "dash") }
    win.goal_list.rows = {}
    S.detail.goal = {}
    return
  end
  if not S.extras then load_extras(game) end
  local raw = D.cand_raw[stat.key]
  if not raw then
    raw = plan.goal_candidates(D.catalog, D.systems, D.core, stat.key, L)
    D.cand_raw[stat.key] = raw
  end
  local current = S.values and S.values[stat.key] or nil
  local ctx = {
    catalog = D.catalog, systems = D.systems, core = D.core, lang = L,
    tpl = tpl, stat = stat, current = current,
    held = S.held, live_m = S.live_m, live_d = S.live_d,
    extras = S.extras, cur_tag = S.tag, raw = raw,
  }
  local view = plan.goal_view(ctx)
  win.goal_hint.text = {
    text = plan.goal_title(L, S.goal_idx, #templates, tpl) .. "\n" .. plan.goal_hint(L, stat, view),
  }
  local wrows, detail = {}, {}
  for i, r in ipairs(view.rows) do
    wrows[i] = {
      nm = { text = r.name }, val = { text = r.val },
      av = { text = r.av }, avd = { text = r.avd }, detail_goal = true,
    }
    detail[i] = plan.goal_detail(r, ctx)
  end
  win.goal_list.rows = wrows
  S.detail.goal = detail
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

local function on_button(game, name, click)
  local action = name and name:match("^" .. WIN .. "%.(.+)$")
  if not action then return end
  if action == "refresh" then
    refresh(game)
    if S then render(game) end
    return
  end
  if not S then
    refresh(game)
    if not S then return end
  end
  if action == "tab_now" or action == "tab_opp" or action == "tab_route" or action == "tab_goal" then
    S.tab = action:sub(5)
    render(game)
  elseif action == "route_prev" or action == "route_next" then
    local n = D and D.core.routes and #D.core.routes or 0
    if n > 0 then
      local step = action == "route_next" and 1 or -1
      S.route_idx = ((S.route_idx - 1 + step) % n) + 1
      S.tab = "route"
      render(game)
    end
  elseif action == "goal_prev" or action == "goal_next" then
    local n = D and D.core.templates and #D.core.templates or 0
    if n > 0 then
      local step = action == "goal_next" and 1 or -1
      S.goal_idx = ((S.goal_idx - 1 + step) % n) + 1
      S.tab = "goal"
      render(game)
    end
  elseif action == "detail_now" or action == "detail_opp" or action == "detail_route" or action == "detail_goal" then
    local row = click and click.row or 0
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

local function on_session(game, saved)
  S = nil
  L = cur_lang()
  if not load_data() then return end
  refresh(game)
  if not S then return end
  if type(saved) == "table" and saved.v == 1 then
    if type(saved.tab) == "string" and TAB_ITEMS[saved.tab] then S.tab = saved.tab end
    if type(saved.route) == "number" and saved.route >= 1 then S.route_idx = math.floor(saved.route) end
    if type(saved.goal) == "number" and saved.goal >= 1 then S.goal_idx = math.floor(saved.goal) end
  end
  render(game)
end

local function on_session_ended(game, reason)
  S = nil
end

local function save_data(game)
  if not S then return nil end
  return { v = 1, tab = S.tab, route = S.route_idx, goal = S.goal_idx }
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
          { type = "button", name = "tab_opp", text = { key = "TAG_SWITCH_PLANNER_TAB_OPP" } },
          { type = "button", name = "tab_route", text = { key = "TAG_SWITCH_PLANNER_TAB_ROUTE" } },
          { type = "button", name = "tab_goal", text = { key = "TAG_SWITCH_PLANNER_TAB_GOAL" } },
          { type = "button", name = "refresh", text = { key = "TAG_SWITCH_PLANNER_REFRESH" } },
        } },

        { type = "text", name = "now_hint", size = { 952, 32 }, at = { 24, 110 }, text = { key = "TAG_SWITCH_PLANNER_HINT_NOW" } },
        { type = "list", name = "now_list", size = { 608, 424 }, at = { 24, 148 }, row = { size = { 592, 40 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 200, 20 } },
            { type = "text", name = "fx", size = { 190, 20 } },
            { type = "button", name = "detail_now", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },
        { type = "list", name = "now_stats", size = { 316, 424 }, at = { 644, 148 }, row = { size = { 300, 24 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 224, 20 } },
            { type = "text", name = "val", size = { 70, 20 } },
          } },
        } } },

        { type = "text", name = "opp_hint", size = { 952, 32 }, at = { 24, 110 }, text = { key = "TAG_SWITCH_PLANNER_HINT_OPP" } },
        { type = "list", name = "opp_list", size = { 952, 424 }, at = { 24, 148 }, row = { size = { 936, 40 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 240, 20 } },
            { type = "text", name = "rwd", size = { 320, 20 } },
            { type = "text", name = "st", size = { 140, 20 } },
            { type = "button", name = "detail_opp", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },

        { type = "row", at = { 24, 108 }, spacing = 8, items = {
          { type = "button", name = "route_prev", text = { key = "TAG_SWITCH_PLANNER_ROUTE_PREV" } },
          { type = "button", name = "route_next", text = { key = "TAG_SWITCH_PLANNER_ROUTE_NEXT" } },
        } },
        { type = "text", name = "route_hint", size = { 952, 44 }, at = { 24, 144 }, text = { key = "TAG_SWITCH_PLANNER_HINT_ROUTE" } },
        { type = "list", name = "route_list", size = { 952, 382 }, at = { 24, 190 }, row = { size = { 936, 44 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 180, 20 } },
            { type = "text", name = "bench", size = { 120, 20 } },
            { type = "text", name = "req", size = { 300, 20 } },
            { type = "text", name = "st", size = { 96, 20 } },
            { type = "button", name = "detail_route", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },

        { type = "row", at = { 24, 108 }, spacing = 8, items = {
          { type = "button", name = "goal_prev", text = { key = "TAG_SWITCH_PLANNER_GOAL_PREV" } },
          { type = "button", name = "goal_next", text = { key = "TAG_SWITCH_PLANNER_GOAL_NEXT" } },
        } },
        { type = "text", name = "goal_hint", size = { 952, 44 }, at = { 24, 144 }, text = { key = "TAG_SWITCH_PLANNER_HINT_GOAL" } },
        { type = "list", name = "goal_list", size = { 952, 382 }, at = { 24, 190 }, row = { size = { 936, 40 }, items = {
          { type = "row", spacing = 6, items = {
            { type = "text", name = "nm", size = { 220, 20 } },
            { type = "text", name = "val", size = { 80, 20 } },
            { type = "text", name = "av", size = { 110, 20 } },
            { type = "text", name = "avd", size = { 230, 20 } },
            { type = "button", name = "detail_goal", text = { key = "TAG_SWITCH_PLANNER_DETAIL" } },
          } },
        } } },
      },
    },
  },

  on_session = on_session,
  on_session_ended = on_session_ended,
  on_window = on_window,
  on_button = on_button,
  save_data = save_data,
}
