-- Tag Switch Planner: tests of the pure logic in eu4-harmony/lua/core.lua,
-- run on small fixtures without a game.

local plan = require("core")

local function fixture()
  local core = {
    stats = {
      { id = "annex", key = "diplomatic_annexation_cost", zh = "外交合并花费", en = "Diplomatic Annexation Cost", dir = -1, unit = "pct" },
    },
    templates = {
      { id = "t_annex", stat = "annex", target = -0.985, zh = "秒吞流", desc_zh = "压到 -98.5%", en = "Annexation", desc_en = "Push it below -98.5%" },
    },
    routes = {
      { id = "r", zh = "路线一", en = "Route one", tags = { "AAA", "BBB", "CCC" }, note_zh = "备注", note_en = "note" },
    },
    units = { global_trade_power = "pct", merchants = "flat", administrative_efficiency = "pct" },
    fxnames = {
      global_trade_power = { "全球贸易竞争力", "Global Trade Power" },
      merchants = { "商人团", "Merchants" },
    },
    reqnames = { latin = { "拉丁", "Latin" }, italy_region = { "意大利", "Italy" } },
    provnames = { ["118"] = { "罗马", "Roma" }, ["101"] = { "热那亚", "Genoa" } },
  }
  local catalog = {
    tags = {
      AAA = { zh = "甲国", en = "Land A", egt = 0 },
      BBB = { zh = "乙国", en = "Land B", egt = 1, ni = { diplomatic_annexation_cost = -0.1 } },
      CCC = { zh = "丙国", en = "Land C", egt = 0 },
    },
    mods = {
      mod_held = { zh = "已得之利", en = "Held Boon", fx = { global_trade_power = 0.05, merchants = 1 }, src = { { t = "m", id = "m_done", tags = { "AAA" } } } },
      mod_live = { zh = "眼前之利", en = "Live Boon", fx = { diplomatic_annexation_cost = -0.1 }, src = { { t = "m", id = "m_live", tags = { "AAA" } } } },
      mod_tagb = { zh = "乙国之利", en = "B Boon", fx = { diplomatic_annexation_cost = -0.2 }, src = { { t = "m", id = "m_b", tags = { "BBB" } } } },
      mod_event = { zh = "事件之利", en = "Event Boon", fx = { diplomatic_annexation_cost = -0.05 }, src = { { t = "e", id = "1234", tags = {} } } },
      mod_bad = { zh = "反向之利", en = "Bad Boon", fx = { diplomatic_annexation_cost = 0.1 }, src = { { t = "m", id = "m_bad", tags = { "CCC" } } } },
    },
    missions = {
      m_done = { zh = "已完成任务", en = "Done Mission", tags = { "AAA" }, perm = { "mod_held" }, res = {} },
      m_live = { zh = "可做任务", en = "Live Mission", tags = { "AAA" }, perm = { "mod_live" }, res = { prestige = 1 }, temp = { { "t_mod", 3650 }, { "t_mod", 3650 } } },
      m_b = { zh = "乙国任务", en = "B Mission", tags = { "BBB" }, perm = { "mod_tagb" }, res = {} },
      m_hard = { zh = "困难任务", en = "Hard Mission", tags = { "AAA" }, perm = { "mod_event" }, res = {} },
      m_plain = { zh = "普通任务", en = "Plain Mission", tags = { "AAA" }, perm = {}, res = { claim = 1 } },
    },
    decisions = {
      d_form = { zh = "成立乙国", en = "Form B", tags = { "AAA" }, perm = {}, res = {}, form = "BBB" },
      d_small = { zh = "小决议", en = "Small Decision", tags = {}, perm = {}, res = { stability = 1 } },
    },
    formables = {
      BBB = {
        { decision = "d_form", zh = "成立乙国", en = "Form B", tags = { "AAA", "BBB" }, major = true, req = {
          cultures = { "latin" }, cgroups = {}, religions = {}, rgroups = {}, tech = { adm_tech = 10 },
          core = { 118, 101 }, own = {}, regions = { { v = 20, region = "italy_region", neg = false } },
          cities = 15, not_tags = { "CCC" }, need_tags = { "AAA" }, egt = true,
        } },
      },
    },
    tmods = { t_mod = { zh = "限时之利", en = "Timed Boon" } },
    egt = { "BBB" },
  }
  local systems = {
    policies = { p_annex = { zh = "合并法案", en = "Annex Act", fx = { diplomatic_annexation_cost = -0.05 } } },
    reforms = {}, idea_groups = {}, ages = {}, privileges = {}, triggered = {}, monuments = {},
  }
  return core, catalog, systems
end

test("formats percentages, flat modifiers and effect summaries", function()
  assert(plan.fmt_val("pct", 0.05) == "+5%")
  assert(plan.fmt_val("pct", -0.2) == "-20%")
  assert(plan.fmt_val("pct", -0.985) == "-98.5%")
  assert(plan.fmt_val("flat", 40) == "+40")
  assert(plan.fmt_val("flat", -1) == "-1")
  assert(plan.fmt_val("pct", 0) == "0%")
  local core, catalog = fixture()
  local s = plan.fx_summary(catalog.mods.mod_held.fx, core, "en", 2)
  assert(s == "Merchants +1, Global Trade Power +5%", s)
  local zh = plan.fx_summary(catalog.mods.mod_held.fx, core, "zh", 1)
  assert(zh == "商人团 +1 另 1 项", zh)
  assert(plan.fx_summary(nil, core, "en", 2) == "-", plan.fx_summary(nil, core, "en", 2))
end)

test("held modifiers come from named modifiers the catalog knows", function()
  local core, catalog = fixture()
  local held = plan.held_map(catalog, {
    { key = "mod_held" },
    { key = "unknown_mod" },
    { key = "mod_tagb", expires = { year = 1500, month = 1, day = 1 } },
  })
  assert(held.unknown_mod == nil)
  local perm, timed = plan.held_counts(held)
  assert(perm == 1 and timed == 1, perm, timed)
  local rows = plan.now_rows(catalog, core, "en", held)
  assert(#rows == 2, #rows)
  assert(rows[1].key == "mod_held" and rows[1].permanent and rows[2].key == "mod_tagb" and not rows[2].permanent)
  assert(rows[1].fx_short == "Merchants +1, Global Trade Power +5%", rows[1].fx_short)
  local info = plan.now_detail(rows[1], catalog, core, "en", held)
  assert(info.title == "Held Boon", info.title)
  local joined = table.concat(info.lines, "\n")
  assert(joined:find("Done Mission", 1, true), joined)
  assert(joined:find("Merchants +1", 1, true), joined)
  local stats = plan.stats_rows(core, "zh", { diplomatic_annexation_cost = -0.35 })
  assert(stats[1].name == "外交合并花费" and stats[1].text == "-35%", stats[1].text)
  assert(plan.stats_rows(core, "en", nil)[1].text == "-")
end)

test("opportunities are ranked by value then readiness", function()
  local core, catalog = fixture()
  local missions = {
    { mission = "m_hard", name = "Hard Mission", completed = false, can = false, reasons = { "reason a", "reason b", "reason c" } },
    { mission = "m_live", name = "Live Mission", completed = false, can = true, reasons = {} },
    { mission = "m_plain", name = "Plain Mission", completed = false, can = true, reasons = {} },
    { mission = "m_done", name = "Done Mission", completed = true, can = true, reasons = {} },
    { mission = "not_in_catalog", name = "Unknown", completed = false, can = true, reasons = {} },
  }
  local decisions = {
    { decision = "d_form", name = "Form B", can = false, reasons = { "needs stuff" } },
    { decision = "d_small", name = "Small Decision", can = true, reasons = {} },
    { decision = "unknown_dec", name = "Unknown", can = true, reasons = {} },
  }
  local rows = plan.opps(catalog, core, "en", missions, decisions)
  assert(#rows == 4, #rows)
  assert(rows[1].key == "m_live" and rows[1].status == "Ready")
  assert(rows[1].reward:find("Perm: Live Boon", 1, true), rows[1].reward)
  assert(rows[1].reward:find("Timed x1", 1, true), rows[1].reward)
  assert(rows[2].key == "d_form" and rows[2].status == "1 short", rows[2].status)
  assert(rows[2].reward:find("form Land B", 1, true), rows[2].reward)
  assert(rows[3].key == "m_hard" and rows[3].status == "3 short", rows[3].status)
  assert(rows[4].key == "m_plain" and rows[4].tier == 1)
  local ready, near, rest = plan.opp_counts(rows)
  assert(ready == 2 and near == 1 and rest == 1, ready, near, rest)
  local info = plan.opp_detail(rows[3], catalog, core, "en", {})
  local joined = table.concat(info.lines, "\n")
  assert(joined:find("reason a", 1, true), joined)
  assert(joined:find("Event Boon", 1, true), joined)
  local info2 = plan.opp_detail(rows[1], catalog, core, "en", { mod_live = true })
  local joined2 = table.concat(info2.lines, "\n")
  assert(joined2:find("Can be completed now.", 1, true), joined2)
  assert(joined2:find("(held)", 1, true), joined2)
  assert(joined2:find("Timed Boon", 1, true), joined2)
  local info3 = plan.opp_detail(rows[2], catalog, core, "en", {})
  local joined3 = table.concat(info3.lines, "\n")
  assert(joined3:find("Changes tag to: Land B", 1, true), joined3)
  assert(joined3:find("End-game tag", 1, true), joined3)
end)

test("route rows show status, benefits and formation requirements", function()
  local core, catalog = fixture()
  local idx = plan.tag_index(catalog)
  local rows, cur = plan.route_rows(core.routes[1], catalog, core, "en", "AAA", idx)
  assert(cur == 1 and #rows == 3, cur, #rows)
  assert(rows[1].status == "Here" and rows[2].status == "Next" and rows[3].status == "Later")
  assert(rows[2].bench == "1 perm.", rows[2].bench)
  assert(rows[2].egt == true)
  local reqs = rows[2].req_short
  assert(reqs:find("Culture: Latin", 1, true), reqs)
  assert(reqs:find("ADM tech 10", 1, true), reqs)
  assert(reqs:find("Core 2 provinces", 1, true), reqs)
  assert(reqs:find("20 provinces in Italy", 1, true), reqs)
  assert(reqs:find("(+3 more)", 1, true), reqs)
  local info = plan.route_detail(rows[2], catalog, core, "en", idx, "AAA", {})
  local joined = table.concat(info.lines, "\n")
  assert(joined:find("Form B", 1, true), joined)
  assert(joined:find("Roma", 1, true), joined)
  assert(joined:find("at least 15 cities", 1, true), joined)
  assert(joined:find("B Mission", 1, true), joined)
  assert(joined:find("End-game tag", 1, true), joined)
  local off, ocur = plan.route_rows(core.routes[1], catalog, core, "en", "ZZZ", idx)
  assert(ocur == nil and off[1].status == "Start" and off[2].status == "Later")
  local hint = plan.route_hint("zh", core.routes[1])
  assert(hint:find("路线一", 1, true) and hint:find("备注", 1, true), hint)
end)

local function goal_ctx(core, catalog, systems, current, extras)
  local held = { mod_held = { key = "mod_held", entry = catalog.mods.mod_held } }
  local live_m = {
    m_live = { mission = "m_live", name = "Live Mission", completed = false, can = true, reasons = {} },
    m_done = { mission = "m_done", name = "Done Mission", completed = true, can = true, reasons = {} },
  }
  if extras == nil then
    extras = {
      ideas = {}, policies = { p_annex = { enabled = false, can = true } }, reforms = {},
      abilities = {}, privs = {}, age = "age_of_discovery",
    }
  end
  return {
    catalog = catalog, systems = systems, core = core, lang = "en",
    tpl = core.templates[1], stat = core.stats[1], current = current,
    held = held, live_m = live_m, live_d = {}, extras = extras, cur_tag = "AAA",
  }
end

test("goal view ranks buffs and works out the remaining gap", function()
  local core, catalog, systems = fixture()
  local ctx = goal_ctx(core, catalog, systems, -0.35)
  local view = plan.goal_view(ctx)
  assert(view.reached == false)
  assert(math.abs(view.rem - (-0.635)) < 1e-9, view.rem)
  local keys = {}
  for i, r in ipairs(view.rows) do keys[i] = r.cand.kind .. ":" .. tostring(r.cand.key) end
  assert(#view.rows == 5, table.concat(keys, ","))
  assert(keys[1] == "mod:mod_live", keys[1])
  assert(keys[2] == "policy:p_annex", keys[2])
  assert(keys[3] == "mod:mod_tagb", keys[3])
  assert(keys[4] == "ni:BBB", keys[4])
  assert(keys[5] == "mod:mod_event", keys[5])
  assert(view.rows[1].av == "Mission", view.rows[1].av)
  assert(view.rows[1].avd:find("Live Mission", 1, true), view.rows[1].avd)
  assert(view.rows[2].av == "Available", view.rows[2].av)
  assert(view.rows[3].av == "Tag switch", view.rows[3].av)
  assert(view.rows[3].avd:find("Land B", 1, true), view.rows[3].avd)
  assert(view.rows[5].avd:find("event chain 1234", 1, true), view.rows[5].avd)
  for _, r in ipairs(view.rows) do assert(r.cand.key ~= "mod_bad") end
  assert(math.abs(view.gain - 0.15) < 1e-9, view.gain)
  assert(math.abs(view.reach - (-0.5)) < 1e-9, view.reach)
  assert(math.abs(view.left - (-0.485)) < 1e-9, view.left)
  local hint = plan.goal_hint("en", core.stats[1], view)
  assert(hint:find("Now -35%", 1, true), hint)
  assert(hint:find("Target -98.5%", 1, true), hint)
  assert(hint:find("Need -63.5%", 1, true), hint)
  assert(hint:find("Obtainable now about -15%", 1, true), hint)
  assert(hint:find("reaching -50%", 1, true), hint)
  assert(hint:find("still -48.5% short", 1, true), hint)
  local info = plan.goal_detail(view.rows[1], ctx)
  assert(info.title == "Live Boon", info.title)
  local joined = table.concat(info.lines, "\n")
  assert(joined:find("Live Mission", 1, true), joined)
  assert(joined:find("Permanent modifier", 1, true), joined)
end)

test("goal view handles reached targets, known holdings and unknown values", function()
  local core, catalog, systems = fixture()
  local extras = {
    ideas = {}, policies = { p_annex = { enabled = false, can = true } }, reforms = {},
    abilities = {}, privs = {}, age = "age_of_discovery",
  }
  local reached = plan.goal_view(goal_ctx(core, catalog, systems, -1.0, extras))
  assert(reached.reached == true and reached.rem == nil)
  assert(reached.left == nil)
  local hint = plan.goal_hint("en", core.stats[1], reached)
  assert(hint:find("Reached", 1, true), hint)
  assert(hint:find("enough for the target", 1, true), hint)
  local unknown = plan.goal_view(goal_ctx(core, catalog, systems, nil, extras))
  assert(unknown.reached == nil and unknown.rem == nil and unknown.reach == nil)
  assert(math.abs(unknown.gain - 0.15) < 1e-9, unknown.gain)
  local hint2 = plan.goal_hint("en", core.stats[1], unknown)
  assert(hint2:find("Current value unknown", 1, true), hint2)
  -- a candidate the country already holds is rank 0 and not counted as gain
  local ctx = goal_ctx(core, catalog, systems, -0.35, extras)
  ctx.held.mod_live = { key = "mod_live", entry = catalog.mods.mod_live }
  local view = plan.goal_view(ctx)
  assert(view.rows[1].cand.key == "mod_live" and view.rows[1].av == "Held", view.rows[1].av)
  assert(math.abs(view.gain - 0.05) < 1e-9, view.gain)
  -- without extras, system sources are shown as something to take now
  local noex = goal_ctx(core, catalog, systems, -0.35, false)
  local v2 = plan.goal_view(noex)
  local pol
  for _, r in ipairs(v2.rows) do if r.cand.kind == "policy" then pol = r end end
  assert(pol and pol.rank == 2, pol and pol.rank)
end)
