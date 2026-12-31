-- Tag Switch Planner's tests: eu4-harmony test runs them against a fake game, in
-- the game's Lua host and sandbox. eu4-harmony skills testing says how.

local answers = require("helpers.eu4answers").answers

test("a session fills the Now tab with held modifiers and current values", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  local w = mod:window("planner")
  assert(w.open == false)
  assert(w.head.text:find("Castile", 1, true), w.head.text)
  assert(w.head.text:find("CAS", 1, true), w.head.text)
  local rows = w.now_list.rows
  assert(#rows == 1, #rows)
  assert(rows[1].nm.text == "Ostende Company", rows[1].nm.text)
  assert(rows[1].fx.text:find("Merchants +1", 1, true), rows[1].fx.text)
  -- the timed modifier is not in the catalog, so only the permanent one is listed
  local found = false
  for _, r in ipairs(w.now_stats.rows) do
    if r.nm.text == "Core-Creation Cost" then
      found = true
      assert(r.val.text == "-20%", r.val.text)
    end
  end
  assert(found)
  assert(w.entry.value == 1, w.entry.value)
end)

test("a Chinese player gets Chinese names and texts", function()
  local mod = open()
  mod:language("simp_chinese")
  answers(mod)
  mod:session(nil)
  local w = mod:window("planner")
  assert(w.head.text:find("猴戏规划器", 1, true), w.head.text)
  assert(w.now_hint.text:find("永久修正", 1, true), w.now_hint.text)
  local rows = w.now_list.rows
  assert(rows[1].nm.text == "奥斯坦德公司", rows[1].nm.text)
  assert(rows[1].fx.text:find("商人团 +1", 1, true), rows[1].fx.text)
end)

test("the entry opens the planner, tabs switch and details pop up", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  local w = mod:window("planner")
  assert(w.open == true)
  mod:press("planner", "tab_opp")
  w = mod:window("planner")
  assert(w.opp_list.visible == true and w.now_list.visible == false)
  assert(w.tab_opp.enabled == false and w.tab_now.enabled == true)
  local rows = w.opp_list.rows
  assert(#rows == 3, #rows)
  assert(rows[1].nm.text == "Build to Force Limit", rows[1].nm.text)
  assert(rows[1].st.text == "Ready", rows[1].st.text)
  assert(rows[2].nm.text == "Abolish the Elective Monarchy", rows[2].nm.text)
  assert(rows[2].st.text == "1 short", rows[2].st.text)
  assert(rows[3].nm.text == "Expand", rows[3].nm.text)
  assert(rows[3].st.text == "1 short", rows[3].st.text)
  mod:press("planner", "detail_opp", { row = 2 })
  local pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].title:find("Abolish", 1, true), pops[1].title)
  assert(pops[1].text:find("Is not Bohemia", 1, true), pops[1].text)
  assert(pops[1].text:find("Centralized Power", 1, true), pops[1].text)
  mod:answer_popup(pops[1].popup, 1)
  assert(#mod:popups() == 0)
end)

test("the route tab shows the seed route and cycles through routes", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_route")
  local w = mod:window("planner")
  assert(w.route_list.visible == true and w.opp_list.visible == false)
  local rows = w.route_list.rows
  assert(#rows == 7, #rows)
  assert(rows[1].nm.text:find("CAS", 1, true), rows[1].nm.text)
  assert(rows[1].st.text == "Here", rows[1].st.text)
  assert(rows[2].st.text == "Next", rows[2].st.text)
  assert(rows[1].bench.text:find("perm.", 1, true), rows[1].bench.text)
  assert(w.route_hint.text:find("Western Europe", 1, true), w.route_hint.text)
  mod:press("planner", "route_next")
  w = mod:window("planner")
  rows = w.route_list.rows
  assert(#rows == 6, #rows)
  assert(w.route_hint.text:find("Dithmarschen", 1, true), w.route_hint.text)
  assert(rows[1].st.text == "Start", rows[1].st.text)
  mod:press("planner", "detail_route", { row = 1 })
  local pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(pops[1].title:find("Dithmarschen", 1, true), pops[1].title)
  mod:answer_popup(pops[1].popup, 1)
  mod:press("planner", "route_prev")
  w = mod:window("planner")
  assert(#w.route_list.rows == 7, #w.route_list.rows)
end)

test("the goal tab computes the gap and lists buffs that close it", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_goal")
  local w = mod:window("planner")
  assert(w.goal_list.visible == true and w.route_list.visible == false)
  assert(w.goal_hint.text:find("Now -35%", 1, true), w.goal_hint.text)
  assert(w.goal_hint.text:find("Target -98.5%", 1, true), w.goal_hint.text)
  assert(w.goal_hint.text:find("Need -63.5%", 1, true), w.goal_hint.text)
  local rows = w.goal_list.rows
  assert(#rows > 0)
  for _, r in ipairs(rows) do
    assert(r.val.text:sub(1, 1) == "-", r.val.text)
  end
  mod:press("planner", "detail_goal", { row = 1 })
  local pops = mod:popups()
  assert(#pops == 1, #pops)
  assert(#pops[1].text > 0)
  mod:answer_popup(pops[1].popup, 1)
  mod:press("planner", "goal_next")
  w = mod:window("planner")
  assert(w.goal_hint.text:find("Goal 2/12: Coring", 1, true), w.goal_hint.text)
  mod:press("planner", "goal_prev")
  w = mod:window("planner")
  assert(w.goal_hint.text:find("Goal 1/12: Annexation", 1, true), w.goal_hint.text)
end)

test("refresh reads the game again", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:answer("country.modifiers", {
    country = "CAS",
    values = { { modifier = "core_creation", value = -0.5 } },
  })
  mod:press("planner", "refresh")
  local w = mod:window("planner")
  local found = false
  for _, r in ipairs(w.now_stats.rows) do
    if r.nm.text == "Core-Creation Cost" then
      found = true
      assert(r.val.text == "-50%", r.val.text)
    end
  end
  assert(found)
end)

test("the chosen tab, route and goal are kept in save data", function()
  local mod = open()
  answers(mod)
  mod:session(nil)
  mod:entry("planner")
  mod:press("planner", "tab_route")
  mod:press("planner", "route_next")
  local saved = mod:save()
  assert(saved and saved.v == 1 and saved.tab == "route" and saved.route == 2, saved)
  mod:press("planner", "tab_goal")
  mod:press("planner", "goal_next")
  saved = mod:save()
  assert(saved.goal == 2 and saved.tab == "goal", saved.goal)
end)

test("without values from the game the planner still opens", function()
  local mod = open()
  answers(mod)
  mod:refuse("country.modifiers", "not_found", "unknown modifier")
  mod:session(nil)
  mod:entry("planner")
  local w = mod:window("planner")
  assert(w.open == true)
  assert(w.head.text:find("CAS", 1, true), w.head.text)
  assert(w.now_stats.rows[2].val.text == "-", w.now_stats.rows[2].val.text)
  -- the held permanent modifier is still listed
  assert(#w.now_list.rows == 1)
end)
