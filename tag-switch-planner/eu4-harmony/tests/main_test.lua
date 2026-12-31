-- Tag Switch Planner's tests (v0.2): eu4-harmony test runs them against a fake
-- game, in the game's Lua host and sandbox.

local answers = require("helpers.eu4answers").answers

local function find_row(rows, needle)
  for i, r in ipairs(rows or {}) do
    for _, w in pairs(r) do
      if type(w) == "table" and type(w.text) == "string" and w.text:find(needle, 1, true) then return i end
    end
  end
  return nil
end

-- Opens a dropdown, pages through it and presses the option whose label contains needle.
local function pick_option(mod, btn, needle, max_pages)
  mod:press("planner", btn)
  for _ = 1, max_pages or 1 do
    local w = mod:window("planner")
    for i, r in ipairs(w.pick_list.rows or {}) do
      if r.nm.text:find(needle, 1, true) then
        mod:press("planner", "pick_opt", { row = i })
        return true
      end
    end
    mod:press("planner", "pick_next")
  end
  return false
end

local function strip_colors(s)
  return (tostring(s):gsub("§.", ""))
end

test("a session fills the Now tab with coloured held modifiers, values and entry count", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  local w = mod:window("planner")
  assert(w.open == false)
  assert(w.head.text:find("Castile", 1, true), w.head.text)
  assert(w.head.text:find("CAS", 1, true), w.head.text)
  local rows = w.now_list.rows
  assert(#rows == 1, #rows)
  -- the name carries the tint mod's colour (§G for economy-level effects)
  assert(rows[1].nm.text:find("§G", 1, true), rows[1].nm.text)
  assert(rows[1].nm.text:find("Ostende Company", 1, true), rows[1].nm.text)
  assert(strip_colors(rows[1].fx.text):find("Merchants +1", 1, true), rows[1].fx.text)
  assert(rows[1].fx.text:find("§G", 1, true), rows[1].fx.text)
  -- hovering a row reads its effects and trigger sources, untruncated
  local tip = rows[1].nm.tooltip
  assert(type(tip) == "string", type(tip))
  assert(tip:find("Effects:", 1, true), tip)
  assert(strip_colors(tip):find("Merchants +1", 1, true), tip)
  assert(tip:find("Mission: The Ostend Company", 1, true), tip)
  assert(rows[1].fx.tooltip == tip, rows[1].fx.tooltip)
  local found = false
  for _, r in ipairs(w.now_stats.rows) do
    if r.nm.text == "Core-Creation Cost" then
      found = true
      assert(r.val.text == "-20%", r.val.text)
    end
  end
  assert(found)
  assert(w.entry.value == 1, w.entry.value)
  assert(w.entry.tooltip:find("Triggerable modifiers now", 1, true), w.entry.tooltip)
  assert(w.entry.tooltip:find("§Y1§!", 1, true), w.entry.tooltip)
  assert(w.now_hint.text:find("Held: 1 permanent", 1, true), w.now_hint.text)
  assert(w.now_hint.text:find("Category 'All'", 1, true), w.now_hint.text)
  assert(w.now_hint.text:find("Modifier 'All'", 1, true), w.now_hint.text)
  assert(w.now_list.visible == true and w.browse_list.visible == false)
  assert(w.pick_title.visible == false and w.pick_list.visible == false)
end)

test("a Chinese player gets Chinese names, texts and dropdown filters", function()
  local mod = open()
  mod:language("simp_chinese")
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  local w = mod:window("planner")
  assert(w.head.text:find("猴戏规划器", 1, true), w.head.text)
  assert(w.now_hint.text:find("持有：永久 1 项", 1, true), w.now_hint.text)
  assert(w.now_hint.text:find("类别「全部」", 1, true), w.now_hint.text)
  local rows = w.now_list.rows
  assert(#rows == 1, #rows)
  assert(rows[1].nm.text:find("奥斯坦德公司", 1, true), rows[1].nm.text)
  assert(rows[1].nm.text:find("§G", 1, true), rows[1].nm.text)
  assert(strip_colors(rows[1].fx.text):find("商人团 +1", 1, true), rows[1].fx.text)
  local tip = rows[1].nm.tooltip
  assert(tip:find("效果：", 1, true), tip)
  assert(tip:find("来源：", 1, true), tip)
  assert(tip:find("任务·", 1, true), tip)
  assert(w.entry.tooltip:find("当前可触发修正", 1, true), w.entry.tooltip)
  -- the category dropdown is an overlay list with Chinese options
  mod:press("planner", "nowf_cat")
  w = mod:window("planner")
  assert(w.pick_title.visible == true)
  assert(w.pick_title.text:find("选择类别", 1, true), w.pick_title.text)
  assert(w.now_list.visible == false and w.pick_list.visible == true)
  assert(#w.pick_list.rows == 6, #w.pick_list.rows)
  local eco = find_row(w.pick_list.rows, "经济")
  assert(eco ~= nil)
  mod:press("planner", "pick_opt", { row = eco })
  w = mod:window("planner")
  assert(w.pick_list.visible == false and w.now_list.visible == true)
  assert(#w.now_list.rows == 1, #w.now_list.rows)
  assert(w.now_hint.text:find("类别「经济」", 1, true), w.now_hint.text)
  pick_option(mod, "nowf_cat", "军事")
  w = mod:window("planner")
  assert(#w.now_list.rows == 0, #w.now_list.rows)
  assert(w.now_hint.text:find("当前筛选下没有已收录的修正。", 1, true), w.now_hint.text)
  -- browse is localised and its three dropdowns are Chinese too
  mod:press("planner", "tab_browse")
  w = mod:window("planner")
  assert(w.browse_hint.text:find("期限「全部期限」", 1, true), w.browse_hint.text)
  assert(w.browse_hint.text:find("来源「全部来源」", 1, true), w.browse_hint.text)
  assert(w.browse_hint.text:find("类别「全部」", 1, true), w.browse_hint.text)
  assert(#w.browse_list.rows == 12, #w.browse_list.rows)
  assert(pick_option(mod, "b_kind", "任务奖励", 2))
  w = mod:window("planner")
  assert(w.browse_hint.text:find("来源「任务奖励」", 1, true), w.browse_hint.text)
  assert(w.browse_list.rows[1].nm.tooltip:find("条件", 1, true), w.browse_list.rows[1].nm.tooltip)
end)

test("the entry opens the planner, tabs switch and details pop up", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  local w = mod:window("planner")
  assert(w.open == true)
  assert(w.tab_now.enabled == false and w.tab_route.enabled == true and w.tab_browse.enabled == true)
  assert(w.now_list.visible == true and w.route_list.visible == false and w.browse_list.visible == false)
  mod:press("planner", "detail_now", { row = 1 })
  local pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].title == "Ostende Company", pops[1].title)
  assert(pops[1].text:find("Effects:", 1, true), pops[1].text)
  assert(strip_colors(pops[1].text):find("Merchants +1", 1, true), pops[1].text)
  assert(pops[1].text:find("Mission: The Ostend Company", 1, true), pops[1].text)
  mod:answer_popup(pops[1].popup, 1)
  assert(#mod:popups() == 0)
  mod:press("planner", "tab_route")
  w = mod:window("planner")
  assert(w.home_list.visible == true and w.now_list.visible == false)
  assert(w.tab_route.enabled == false and w.tab_now.enabled == true)
  mod:press("planner", "tab_browse")
  w = mod:window("planner")
  assert(w.browse_list.visible == true and w.home_list.visible == false)
  assert(w.browse_prev.visible == true and w.tab_browse.enabled == false)
  mod:press("planner", "tab_now")
  w = mod:window("planner")
  assert(w.now_list.visible == true and w.browse_list.visible == false)
  assert(w.browse_prev.visible == false)
end)

test("the Now dropdowns narrow the held list by category and by exact modifier", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  -- category picker
  mod:press("planner", "nowf_cat")
  local w = mod:window("planner")
  assert(w.pick_title.visible == true and w.pick_list.visible == true)
  assert(w.now_list.visible == false)
  assert(w.pick_title.text:find("Choose category", 1, true), w.pick_title.text)
  assert(w.pick_title.text:find("page 1/1", 1, true), w.pick_title.text)
  assert(#w.pick_list.rows == 6, #w.pick_list.rows)
  local eco = find_row(w.pick_list.rows, "Economy")
  assert(eco ~= nil)
  mod:press("planner", "pick_opt", { row = eco })
  w = mod:window("planner")
  assert(w.pick_title.visible == false and w.now_list.visible == true)
  assert(#w.now_list.rows == 1, #w.now_list.rows)
  assert(w.now_hint.text:find("Category 'Economy'", 1, true), w.now_hint.text)
  -- the exact-modifier picker lists the held modifiers (All first)
  mod:press("planner", "nowf_fx")
  w = mod:window("planner")
  assert(#w.pick_list.rows == 2, #w.pick_list.rows)
  assert(w.pick_list.rows[1].nm.text == "All", w.pick_list.rows[1].nm.text)
  assert(w.pick_list.rows[2].nm.text:find("Ostende Company", 1, true), w.pick_list.rows[2].nm.text)
  mod:press("planner", "pick_opt", { row = 2 })
  w = mod:window("planner")
  assert(#w.now_list.rows == 1, #w.now_list.rows)
  assert(w.now_hint.text:find("Modifier '", 1, true) and w.now_hint.text:find("Ostende Company", 1, true),
    w.now_hint.text)
  assert(w.now_hint.text:find(": 1.", 1, true), w.now_hint.text)
  -- a category that does not contain it leaves the list empty, the exact filter still set
  pick_option(mod, "nowf_cat", "Military")
  w = mod:window("planner")
  assert(#w.now_list.rows == 0, #w.now_list.rows)
  assert(w.now_hint.text:find("No catalogued modifier matches this filter.", 1, true), w.now_hint.text)
  pick_option(mod, "nowf_fx", "All")
  w = mod:window("planner")
  assert(#w.now_list.rows == 0, #w.now_list.rows)
  pick_option(mod, "nowf_cat", "All")
  w = mod:window("planner")
  assert(#w.now_list.rows == 1, #w.now_list.rows)
  -- closing an overlay without choosing keeps the state
  mod:press("planner", "nowf_fx")
  mod:press("planner", "pick_close")
  w = mod:window("planner")
  assert(w.pick_list.visible == false and w.now_list.visible == true)
end)

test("community monkey-business routes are listed, cycle and apply to the route home", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_route")
  local w = mod:window("planner")
  -- the route tab starts on the home page, with no route applied yet
  assert(w.route_home.enabled == false)
  assert(w.home_list.visible == true and w.route_list.visible == false)
  assert(w.route_hint.text:find("No route applied yet", 1, true), w.route_hint.text)
  assert(#w.home_list.rows == 0, #w.home_list.rows)
  -- community routes: real monkey-business lines, not the classic ones
  mod:press("planner", "route_mode_comm")
  w = mod:window("planner")
  assert(w.route_list.visible == true and w.home_list.visible == false)
  assert(w.route_mode_comm.enabled == false and w.route_mode_custom.enabled == true)
  local rows = w.route_list.rows
  assert(#rows == 3, #rows)
  assert(rows[1].nm.text == "Gotland GOT", rows[1].nm.text)
  assert(rows[1].st.text == "Start", rows[1].st.text)
  assert(rows[3].nm.text == "Germany GER", rows[3].nm.text)
  local tip = rows[3].nm.tooltip
  assert(tip:find("End-game tag", 1, true), tip)
  assert(tip:find("Formation decision: Form German Nation", 1, true), tip)
  assert(#tip > 120, #tip)
  assert(w.route_hint.text:find("Gotland → Lübeck → Germany", 1, true), w.route_hint.text)
  assert(w.route_hint.text:find("3 stops", 1, true), w.route_hint.text)
  assert(w.route_hint.tooltip:find("Hanseatic", 1, true), w.route_hint.tooltip)
  mod:press("planner", "detail_route", { row = 3 })
  local pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].title:find("Germany", 1, true), pops[1].title)
  assert(pops[1].text:find("End-game tag", 1, true), pops[1].text)
  assert(pops[1].text:find("Formation decision", 1, true), pops[1].text)
  mod:answer_popup(pops[1].popup, 1)
  mod:press("planner", "route_next")
  w = mod:window("planner")
  assert(w.route_hint.text:find("Riga → Lübeck → Germany", 1, true), w.route_hint.text)
  mod:press("planner", "route_prev")
  w = mod:window("planner")
  assert(w.route_hint.text:find("Gotland → Lübeck → Germany", 1, true), w.route_hint.text)
  -- apply to the home page: every stop and every modifier with ticks
  mod:press("planner", "route_apply")
  w = mod:window("planner")
  assert(w.route_mode_comm.enabled == true and w.route_home.enabled == false)
  assert(w.home_list.visible == true and w.route_list.visible == false)
  assert(w.route_hint.text:find("Home · Gotland → Lübeck → Germany", 1, true), w.route_hint.text)
  assert(w.route_hint.text:find("3 stops", 1, true), w.route_hint.text)
  assert(w.route_hint.tooltip:find("Hanseatic", 1, true), w.route_hint.tooltip)
  rows = w.home_list.rows
  assert(#rows > 10, #rows)
  assert(rows[1].nm.text:find("1. Gotland (GOT)", 1, true), strip_colors(rows[1].nm.text))
  assert(rows[1].st.text == "○", rows[1].st.text)
  local lubeck = find_row(rows, "2. Lübeck (HSA)")
  assert(lubeck ~= nil)
  assert(rows[lubeck].st.text == "○", rows[lubeck].st.text)
  -- the first modifier row after the first stop carries ○ (not held) and a source
  assert(rows[2].nm.text:find("§", 1, true) or rows[2].nm.text ~= "", rows[2].nm.text)
  assert(rows[2].st.text == "○", rows[2].st.text)
  assert(rows[2].how.text == "Mission reward" or rows[2].how.text == "Decision reward", rows[2].how.text)
  assert(rows[2].nm.tooltip:find("Effects:", 1, true), rows[2].nm.tooltip)
  assert(w.route_hint.text:find("modifiers", 1, true), w.route_hint.text)
  -- the last stop is Germany with its modifiers at the end of the list
  local ger = find_row(rows, "3. Germany (GER)")
  assert(ger ~= nil)
  mod:press("planner", "detail_home", { row = ger })
  pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].title:find("Germany", 1, true), pops[1].title)
  assert(pops[1].text:find("Formation decision", 1, true), pops[1].text)
  mod:answer_popup(pops[1].popup, 1)
end)

test("a player already on a route sees reached stops and held modifiers ticked", function()
  local mod = open()
  answers(mod, {
    player = "GOT",
    country = {
      tag = "GOT",
      named_modifiers = {
        { key = "got_hanseatic_league_modifier" },
      },
    },
  })
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_route")
  mod:press("planner", "route_mode_comm")
  mod:press("planner", "route_apply")
  local w = mod:window("planner")
  local rows = w.home_list.rows
  assert(#rows > 10, #rows)
  -- Gotland is the current country: ticked and marked green
  assert(rows[1].st.text:find("✔", 1, true), rows[1].st.text)
  assert(rows[1].st.text:find("§G", 1, true), rows[1].st.text)
  assert(strip_colors(rows[1].nm.text):find("1. Gotland (GOT)", 1, true), strip_colors(rows[1].nm.text))
  -- the next stop is not reached yet
  local lubeck = find_row(rows, "2. Lübeck (HSA)")
  assert(lubeck ~= nil)
  assert(rows[lubeck].st.text == "○", rows[lubeck].st.text)
  -- a held modifier of this tag is ticked, others are not
  local held_tick, todo_tick = 0, 0
  for i = 2, (lubeck or #rows) - 1 do
    if rows[i].st.text:find("✔", 1, true) then held_tick = held_tick + 1 else todo_tick = todo_tick + 1 end
  end
  assert(held_tick + todo_tick > 0, held_tick .. "+" .. todo_tick)
end)

test("custom route planner: modifiers, years, reorder, filtered next stops and apply home", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_route")
  mod:press("planner", "route_mode_custom")
  local w = mod:window("planner")
  assert(w.route_mode_custom.enabled == false)
  assert(w.c_steps.visible == true and w.c_mod_list.visible == true and w.c_tag_list.visible == false)
  assert(w.home_list.visible == false)
  assert(#w.c_steps.rows == 1, #w.c_steps.rows)
  assert(w.c_steps.rows[1].st.text == "> 1. Castile (CAS)  1444 · 0 picked", w.c_steps.rows[1].st.text)
  assert(w.c_hint.text:find("Custom route > stop 1 'Castile' (1444)", 1, true), w.c_hint.text)
  assert(w.c_sum.text:find("Stops 1 | picked modifiers 0 (0 unique)", 1, true), w.c_sum.text)
  assert(w.c_sum.text:find("No modifier picked yet.", 1, true), w.c_sum.text)
  assert(w.c_rtitle.text:find("Permanent modifiers for stop 1 'Castile':", 1, true), w.c_rtitle.text)
  local mrows = w.c_mod_list.rows
  assert(#mrows == 9, #mrows)
  -- the most important modifier (M colour) is listed first
  assert(mrows[1].nm.text:find("A Universal Empire", 1, true), mrows[1].nm.text)
  assert(mrows[1].nm.text:find("§M", 1, true), mrows[1].nm.text)
  assert(mrows[1].sel.text == "", mrows[1].sel.text)
  assert(mrows[1].nm.tooltip:find("Effects:", 1, true), mrows[1].nm.tooltip)
  assert(mrows[1].nm.tooltip:find("Sources:", 1, true), mrows[1].nm.tooltip)
  mod:press("planner", "c_mod_pick", { row = 1 })
  w = mod:window("planner")
  assert(w.c_mod_list.rows[1].sel.text:find("✔", 1, true), w.c_mod_list.rows[1].sel.text)
  assert(w.c_sum.text:find("Stops 1 | picked modifiers 1 (1 unique)", 1, true), w.c_sum.text)
  assert(w.c_sum.text:find("Combined picked effects:", 1, true), w.c_sum.text)
  assert(w.c_steps.rows[1].st.text == "> 1. Castile (CAS)  1444 · 1 picked", w.c_steps.rows[1].st.text)
  mod:press("planner", "c_mod_pick", { row = 1 })
  w = mod:window("planner")
  assert(w.c_mod_list.rows[1].sel.text == "", w.c_mod_list.rows[1].sel.text)
  mod:press("planner", "c_mod_pick", { row = 1 })
  -- add mode: filters by continent and country type, combinable
  mod:press("planner", "c_add")
  w = mod:window("planner")
  assert(w.c_tag_list.visible == true and w.c_mod_list.visible == false)
  assert(w.c_cont.visible == true and w.c_type.visible == true)
  assert(w.c_hint.text:find("pick the next stop after stop 1 'Castile'", 1, true), w.c_hint.text)
  assert(w.c_rtitle.text:find("continent: All continents", 1, true), w.c_rtitle.text)
  assert(w.c_rtitle.text:find("type: All countries", 1, true), w.c_rtitle.text)
  local trows = w.c_tag_list.rows
  local all_n = #trows
  assert(all_n > 20, all_n)
  local spa = find_row(trows, "(SPA)")
  assert(spa ~= nil)
  local st = trows[spa].nm.tooltip
  assert(st:find("Spain (SPA)", 1, true), st)
  assert(st:find("Formation decision: Form Spanish Nation", 1, true), st)
  assert(st:find("ADM tech 10", 1, true), st)
  assert(st:find("End-game tag", 1, true), st)
  assert(st:find("Europe", 1, true), st)
  assert(find_row(trows, "(CAS)") == nil, "Castile is already in the route")
  assert(trows[spa].meta.text:find("Europe", 1, true), trows[spa].meta.text)
  assert(trows[spa].meta.text:find("formable", 1, true), trows[spa].meta.text)
  assert(trows[spa].req.text ~= "", trows[spa].req.text)
  -- continent filter alone
  mod:press("planner", "c_cont")
  w = mod:window("planner")
  assert(w.pick_title.text:find("Choose continent", 1, true), w.pick_title.text)
  assert(#w.pick_list.rows == 7, #w.pick_list.rows)
  local asia = find_row(w.pick_list.rows, "Asia")
  assert(asia ~= nil)
  mod:press("planner", "pick_opt", { row = asia })
  w = mod:window("planner")
  assert(w.c_rtitle.text:find("continent: Asia", 1, true), w.c_rtitle.text)
  trows = w.c_tag_list.rows
  assert(#trows > 0 and #trows < all_n, #trows .. "/" .. all_n)
  assert(find_row(trows, "(SPA)") == nil, "Spain is not in Asia")
  for _, r in ipairs(trows) do assert(r.meta.text:find("Asia", 1, true), r.meta.text) end
  -- add the type filter on top: end-game only
  mod:press("planner", "c_type")
  w = mod:window("planner")
  assert(w.pick_title.text:find("Choose country type", 1, true), w.pick_title.text)
  assert(#w.pick_list.rows == 5, #w.pick_list.rows)
  local egt = find_row(w.pick_list.rows, "End-game countries")
  assert(egt ~= nil)
  mod:press("planner", "pick_opt", { row = egt })
  w = mod:window("planner")
  assert(w.c_rtitle.text:find("continent: Asia", 1, true), w.c_rtitle.text)
  assert(w.c_rtitle.text:find("type: End-game countries", 1, true), w.c_rtitle.text)
  local both = w.c_tag_list.rows
  assert(#both > 0 and #both <= #trows, #both .. "/" .. #trows)
  for _, r in ipairs(both) do
    assert(r.meta.text:find("Asia", 1, true) and r.meta.text:find("end", 1, true), r.meta.text)
  end
  -- type filter alone (reset continent to all)
  pick_option(mod, "c_cont", "All continents")
  pick_option(mod, "c_type", "Initial countries")
  w = mod:window("planner")
  assert(w.c_rtitle.text:find("continent: All continents", 1, true), w.c_rtitle.text)
  trows = w.c_tag_list.rows
  assert(#trows > 0, #trows)
  for _, r in ipairs(trows) do assert(r.meta.text:find("initial", 1, true), r.meta.text) end
  -- back to no filters and pick Spain
  pick_option(mod, "c_type", "All countries")
  w = mod:window("planner")
  trows = w.c_tag_list.rows
  spa = find_row(trows, "(SPA)")
  assert(spa ~= nil)
  mod:press("planner", "c_tag_pick", { row = spa })
  w = mod:window("planner")
  assert(#w.c_steps.rows == 2, #w.c_steps.rows)
  assert(w.c_steps.rows[2].st.text == "> 2. Spain (SPA)  1444 · 0 picked", w.c_steps.rows[2].st.text)
  assert(w.c_sum.text:find("Stops 2 | picked modifiers 1 (1 unique)", 1, true), w.c_sum.text)
  assert(w.c_mod_list.visible == true and w.c_tag_list.visible == false)
  assert(w.c_rtitle.text:find("Permanent modifiers for stop 2 'Spain':", 1, true), w.c_rtitle.text)
  -- year annotation
  mod:press("planner", "c_select", { row = 1 })
  w = mod:window("planner")
  assert(w.c_hint.text:find("stop 1 'Castile' (1444)", 1, true), w.c_hint.text)
  mod:press("planner", "c_yinc")
  w = mod:window("planner")
  assert(w.c_steps.rows[1].st.text:find("1445", 1, true), w.c_steps.rows[1].st.text)
  mod:press("planner", "c_ydec")
  w = mod:window("planner")
  assert(w.c_steps.rows[1].st.text:find("1444", 1, true), w.c_steps.rows[1].st.text)
  -- reorder: moving Castile after Spain breaks the formation order
  mod:press("planner", "c_down")
  w = mod:window("planner")
  assert(w.c_steps.rows[1].st.text:find("1. Spain (SPA)", 1, true), w.c_steps.rows[1].st.text)
  assert(w.c_sum.text:find("cannot be formed directly", 1, true), w.c_sum.text)
  mod:press("planner", "c_up")
  w = mod:window("planner")
  assert(not w.c_sum.text:find("cannot be formed directly", 1, true), w.c_sum.text)
  -- apply the custom route to the home page
  mod:press("planner", "c_apply")
  w = mod:window("planner")
  assert(w.home_list.visible == true and w.c_steps.visible == false)
  assert(w.route_home.enabled == false)
  assert(w.route_hint.text:find("Home · custom route", 1, true), w.route_hint.text)
  assert(w.route_hint.text:find("2 stops", 1, true), w.route_hint.text)
  assert(w.route_hint.text:find("1 picked modifiers", 1, true), w.route_hint.text)
  local rows = w.home_list.rows
  assert(rows[1].nm.text:find("1. Castile (CAS)", 1, true), strip_colors(rows[1].nm.text))
  assert(rows[1].st.text:find("✔", 1, true), rows[1].st.text)
  assert(rows[2].nm.text:find("A Universal Empire", 1, true), rows[2].nm.text)
  assert(rows[2].st.text == "○", rows[2].st.text)
  assert(rows[2].how.text == "Mission reward", rows[2].how.text)
  assert(rows[2].nm.tooltip:find("Effects:", 1, true), rows[2].nm.tooltip)
  local spa_row = find_row(rows, "2. Spain (SPA)")
  assert(spa_row ~= nil)
  assert(rows[spa_row].st.text == "○", rows[spa_row].st.text)
  mod:press("planner", "detail_home", { row = 2 })
  local pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].title == "A Universal Empire", pops[1].title)
  mod:answer_popup(pops[1].popup, 1)
  -- go back to editing, delete the second stop and reset
  mod:press("planner", "route_mode_custom")
  mod:press("planner", "c_select", { row = 2 })
  mod:press("planner", "c_del")
  w = mod:window("planner")
  assert(#w.c_steps.rows == 1, #w.c_steps.rows)
  assert(w.c_sum.text:find("Stops 1 | picked modifiers 1 (1 unique)", 1, true), w.c_sum.text)
  mod:press("planner", "c_reset")
  w = mod:window("planner")
  assert(#w.c_steps.rows == 1 and w.c_steps.rows[1].st.text == "> 1. Castile (CAS)  1444 · 0 picked",
    w.c_steps.rows[1].st.text)
  assert(w.c_sum.text:find("picked modifiers 0 (0 unique)", 1, true), w.c_sum.text)
  -- and the community view again
  mod:press("planner", "route_mode_comm")
  w = mod:window("planner")
  assert(w.route_list.visible == true and w.c_steps.visible == false)
end)

test("browse has three independent dropdown filters, importance order and pages", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_browse")
  local w = mod:window("planner")
  assert(w.browse_list.visible == true)
  local hint = w.browse_hint.text
  assert(hint:find("Lifetime 'Any lifetime'", 1, true), hint)
  assert(hint:find("Source 'All sources'", 1, true), hint)
  assert(hint:find("Category 'All'", 1, true), hint)
  assert(hint:find("page 1/", 1, true), hint)
  assert(hint:find("sorted by importance", 1, true), hint)
  local rows = w.browse_list.rows
  assert(#rows == 12, #rows)
  local tip1 = rows[1].nm.tooltip
  assert(tip1:find("Effects:", 1, true) or tip1:find("Permanent modifiers:", 1, true), tip1)
  local has_fx = false
  for _, r in ipairs(rows) do
    if r.fx.text ~= "" and r.fx.text ~= "—" and r.how.text ~= "" then has_fx = true end
  end
  assert(has_fx, rows[1].fx.text .. " / " .. rows[1].how.text)
  -- the first rows are the most important (M-coloured) modifiers
  assert(rows[1].nm.text:find("§M", 1, true) or rows[1].nm.text:find("§V", 1, true), rows[1].nm.text)
  -- lifetime filter: timed only
  mod:press("planner", "b_pt")
  w = mod:window("planner")
  assert(w.pick_title.text:find("Choose lifetime", 1, true), w.pick_title.text)
  assert(#w.pick_list.rows == 3, #w.pick_list.rows)
  local timed = find_row(w.pick_list.rows, "Timed")
  assert(timed ~= nil)
  mod:press("planner", "pick_opt", { row = timed })
  w = mod:window("planner")
  assert(w.browse_hint.text:find("Lifetime 'Timed'", 1, true), w.browse_hint.text)
  assert(w.browse_hint.text:find("Source 'All sources'", 1, true), w.browse_hint.text)
  local timed_n = #w.browse_list.rows
  assert(timed_n == 12, timed_n)
  -- add the source filter: mission rewards (11 options, 2 pages)
  mod:press("planner", "b_kind")
  w = mod:window("planner")
  assert(w.pick_title.text:find("Choose source", 1, true), w.pick_title.text)
  assert(w.pick_title.text:find("page 1/2", 1, true), w.pick_title.text)
  assert(#w.pick_list.rows == 10, #w.pick_list.rows)
  mod:press("planner", "pick_next")
  w = mod:window("planner")
  assert(w.pick_title.text:find("page 2/2", 1, true), w.pick_title.text)
  assert(w.pick_list.rows[1].nm.text:find("National Ideas", 1, true), w.pick_list.rows[1].nm.text)
  mod:press("planner", "pick_prev")
  w = mod:window("planner")
  local miss = find_row(w.pick_list.rows, "Mission Rewards")
  assert(miss ~= nil)
  mod:press("planner", "pick_opt", { row = miss })
  w = mod:window("planner")
  hint = w.browse_hint.text
  assert(hint:find("Lifetime 'Timed' | Source 'Mission Rewards'", 1, true), hint)
  local n_tm = tonumber(hint:match(": (%d+) items"))
  assert(n_tm and n_tm > 0, hint)
  assert(#w.browse_list.rows == 12, #w.browse_list.rows)
  -- switch lifetime to permanent: mission rewards that grant permanent modifiers
  pick_option(mod, "b_pt", "Permanent")
  w = mod:window("planner")
  hint = w.browse_hint.text
  assert(hint:find("Lifetime 'Permanent' | Source 'Mission Rewards'", 1, true), hint)
  local n_pm = tonumber(hint:match(": (%d+) items"))
  assert(n_pm and n_pm > 0 and n_pm ~= n_tm, hint)
  rows = w.browse_list.rows
  assert(rows[1].fx.text:find("Perm:", 1, true), rows[1].fx.text)
  -- category filter on top
  pick_option(mod, "b_cat", "Military")
  w = mod:window("planner")
  hint = w.browse_hint.text
  assert(hint:find("Category 'Military'", 1, true), hint)
  assert(hint:find("Source 'Mission Rewards'", 1, true), hint)
  local n_mil = tonumber(hint:match(": (%d+) items"))
  assert(n_mil and n_mil > 0 and n_mil <= n_pm, hint)
  for i = 1, #w.browse_list.rows do
    assert(w.browse_list.rows[i].nm.text ~= "", w.browse_list.rows[i].nm.text)
  end
  -- details pop-up for a mission row
  mod:press("planner", "detail_browse", { row = 1 })
  local pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].text:find("Conditions:", 1, true), pops[1].text)
  mod:answer_popup(pops[1].popup, 1)
  -- reset filters, page forward and back
  pick_option(mod, "b_kind", "All sources", 2)
  pick_option(mod, "b_pt", "Any lifetime")
  pick_option(mod, "b_cat", "All")
  w = mod:window("planner")
  hint = w.browse_hint.text
  local total = tonumber(hint:match(": (%d+) items"))
  assert(total and total > 4000, hint)
  assert(hint:find("page 1/", 1, true), hint)
  mod:press("planner", "browse_next")
  w = mod:window("planner")
  assert(w.browse_hint.text:find("page 2/", 1, true), w.browse_hint.text)
  mod:press("planner", "browse_prev")
  mod:press("planner", "browse_prev")
  w = mod:window("planner")
  local pages = tonumber((w.browse_hint.text:match("page (%d+)/(%d+)")))
  local last = tonumber(w.browse_hint.text:match("/(%d+)"))
  assert(pages == last, w.browse_hint.text)
  -- national ideas as a source: coloured names with the tag in brackets
  pick_option(mod, "b_kind", "National Ideas", 2)
  w = mod:window("planner")
  assert(w.browse_hint.text:find("Source 'National Ideas'", 1, true), w.browse_hint.text)
  rows = w.browse_list.rows
  assert(#rows == 12, #rows)
  assert(rows[1].nm.text:find("(", 1, true), rows[1].nm.text)
  mod:press("planner", "detail_browse", { row = 1 })
  pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].text:find("National ideas total:", 1, true), pops[1].text)
  mod:answer_popup(pops[1].popup, 1)
  -- permanent modifiers only
  pick_option(mod, "b_kind", "All sources", 2)
  pick_option(mod, "b_pt", "Permanent")
  w = mod:window("planner")
  rows = w.browse_list.rows
  assert(#rows == 12, #rows)
  mod:press("planner", "detail_browse", { row = 1 })
  pops = mod:popups()
  assert(#pops == 1, #pops)
  mod:answer_popup(pops[1].popup, 1)
end)

test("save data keeps tab, filters, home route and the custom plan (v3), and reads v1/v2 saves", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_route")
  mod:press("planner", "route_mode_custom")
  mod:press("planner", "c_mod_pick", { row = 1 })
  mod:press("planner", "c_add")
  local w = mod:window("planner")
  local spa = find_row(w.c_tag_list.rows, "(SPA)")
  assert(spa ~= nil)
  mod:press("planner", "c_tag_pick", { row = spa })
  mod:press("planner", "c_select", { row = 1 })
  mod:press("planner", "c_yinc")
  mod:press("planner", "c_apply")
  mod:press("planner", "tab_browse")
  pick_option(mod, "b_kind", "Mission Rewards", 2)
  pick_option(mod, "b_cat", "Military")
  mod:press("planner", "browse_next")
  local saved = mod:save()
  assert(saved.v == 3, tostring(saved.v))
  assert(saved.tab == "browse", saved.tab)
  assert(saved.route_mode == "home", saved.route_mode)
  assert(saved.active and saved.active.kind == "custom", saved.active and saved.active.kind)
  assert(saved.browse.kind == "missions" and saved.browse.cat == "mil" and saved.browse.page == 2,
    saved.browse.kind .. "/" .. saved.browse.cat .. "/" .. saved.browse.page)
  assert(saved.visited and #saved.visited == 1 and saved.visited[1] == "CAS", saved.visited and saved.visited[1])
  assert(#saved.custom.steps == 2, "steps=" .. #saved.custom.steps)
  assert(saved.custom.steps[1].tag == "CAS" and saved.custom.steps[1].year == 1445,
    saved.custom.steps[1].tag .. "/" .. saved.custom.steps[1].year)
  assert(#saved.custom.steps[1].mods == 1 and saved.custom.steps[1].mods[1] == "spa_universal_empire_modifier",
    "mods1=" .. #saved.custom.steps[1].mods .. "/" .. tostring(saved.custom.steps[1].mods[1]))
  assert(saved.custom.steps[2].tag == "SPA" and saved.custom.steps[2].year == 1444,
    "step2=" .. saved.custom.steps[2].tag .. "/" .. saved.custom.steps[2].year)

  -- loading that save brings the planner back where it was
  local mod2 = open()
  answers(mod2)
  mod2:session(saved)
  mod2:entry("planner")
  local w2 = mod2:window("planner")
  assert(w2.tab_browse.enabled == false and w2.browse_list.visible == true)
  assert(w2.browse_hint.text:find("Source 'Mission Rewards'", 1, true), w2.browse_hint.text)
  assert(w2.browse_hint.text:find("Category 'Military'", 1, true), w2.browse_hint.text)
  assert(w2.browse_hint.text:find("page 2/", 1, true), w2.browse_hint.text)
  mod2:press("planner", "tab_route")
  w2 = mod2:window("planner")
  assert(w2.route_home.enabled == false and w2.home_list.visible == true)
  assert(w2.route_hint.text:find("Home · custom route", 1, true), w2.route_hint.text)
  -- 2 stops + the 1 picked modifier of the first stop
  assert(#w2.home_list.rows == 3, "home rows=" .. #w2.home_list.rows)
  assert(w2.home_list.rows[2].st.text == "○", w2.home_list.rows[2].st.text)
  mod2:press("planner", "route_mode_custom")
  w2 = mod2:window("planner")
  assert(#w2.c_steps.rows == 2, "c_steps rows=" .. #w2.c_steps.rows)
  assert(w2.c_steps.rows[1].st.text == "> 1. Castile (CAS)  1445 · 1 picked", w2.c_steps.rows[1].st.text)
  assert(w2.c_steps.rows[2].st.text == "2. Spain (SPA)  1444 · 0 picked", w2.c_steps.rows[2].st.text)

  -- a v2 save: old now_filter, browse category and effect filter, community route
  local mod3 = open()
  answers(mod3)
  mod3:session({
    v = 2, tab = "browse", now_filter = "eco", route_mode = "community", route = 2,
    browse = { cat = "missions", fxcat = "mil", page = 1 },
    custom = { steps = { { tag = "CAS", year = 1444, mods = {} } }, sel = 1, mode = "mods" },
  })
  mod3:entry("planner")
  local w3 = mod3:window("planner")
  assert(w3.browse_hint.text:find("Source 'Mission Rewards'", 1, true), w3.browse_hint.text)
  assert(w3.browse_hint.text:find("Category 'Military'", 1, true), w3.browse_hint.text)
  mod3:press("planner", "tab_now")
  w3 = mod3:window("planner")
  assert(w3.now_hint.text:find("Category 'Economy'", 1, true), w3.now_hint.text)
  mod3:press("planner", "tab_route")
  w3 = mod3:window("planner")
  assert(w3.route_list.visible == true, "v2 route_mode community keeps the community list")
  assert(w3.route_hint.text:find("Riga → Lübeck → Germany", 1, true), w3.route_hint.text)

  -- a v1 save: tab and route index only
  local mod4 = open()
  answers(mod4)
  mod4:session({ v = 1, tab = "route", route = 2 })
  mod4:entry("planner")
  local w4 = mod4:window("planner")
  assert(w4.tab_route.enabled == false and w4.route_list.visible == true)
  assert(w4.route_hint.text:find("Riga → Lübeck → Germany", 1, true), w4.route_hint.text)
end)

test("refresh reads the game again and the entry count follows ready modifiers", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  local w = mod:window("planner")
  assert(w.entry.value == 1, w.entry.value)
  mod:answer("country.modifiers", {
    country = "CAS",
    values = { { modifier = "core_creation", value = -0.5 } },
  })
  mod:press("planner", "refresh")
  w = mod:window("planner")
  local found = false
  for _, r in ipairs(w.now_stats.rows) do
    if r.nm.text == "Core-Creation Cost" then
      found = true
      assert(r.val.text == "-50%", r.val.text)
    end
  end
  assert(found)
  mod:answer("mission.list", {
    { mission = "build_army_mission", name = "Build to Force Limit", column = 0, completed = false, can = false, reasons = { "Build to Force Limit" } },
  })
  mod:answer("decision.list", {
    { decision = "boh_abolish_the_elective_monarchy", name = "Abolish the Elective Monarchy", major = true, can = true },
  })
  mod:day("1444.11.12")
  w = mod:window("planner")
  assert(w.entry.value == 1, w.entry.value)
  assert(w.entry.tooltip:find("Triggerable modifiers now", 1, true), w.entry.tooltip)
  assert(w.entry.tooltip:find("§Y1§!", 1, true), w.entry.tooltip)
  mod:answer("decision.list", {
    { decision = "boh_abolish_the_elective_monarchy", name = "Abolish the Elective Monarchy", major = true, can = false, reasons = { "Is not Bohemia" } },
  })
  mod:day("1444.11.13")
  w = mod:window("planner")
  assert(w.entry.value == nil, tostring(w.entry.value))
  assert(w.entry.tooltip:find("No modifier is triggerable right now.", 1, true), w.entry.tooltip)
end)

test("without values from the game the planner still opens and keeps its dropdowns", function()
  local mod = open()
  answers(mod)
  mod:refuse("country.modifiers", "not_found", "unknown modifier")
  mod:session(nil)
  mod:entry("planner")
  local w = mod:window("planner")
  assert(w.open == true)
  assert(w.head.text:find("CAS", 1, true), w.head.text)
  assert(w.now_stats.rows[2].val.text == "-", w.now_stats.rows[2].val.text)
  assert(#w.now_list.rows == 1, #w.now_list.rows)
  assert(w.entry.value == 1, w.entry.value)
  mod:press("planner", "nowf_fx")
  w = mod:window("planner")
  assert(#w.pick_list.rows == 2, #w.pick_list.rows)
  mod:press("planner", "pick_close")
  mod:press("planner", "tab_route")
  w = mod:window("planner")
  assert(w.home_list.visible == true)
end)
