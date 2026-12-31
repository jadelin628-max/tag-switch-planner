-- Tag Switch Planner: tests of the v0.1 redesign logic in core.lua
-- (filters, trigger atoms, tooltips, custom route, browse catalogue).

local plan = require("core")

local function rich()
  local core = {
    version = "1.37.5",
    stats = {},
    units = {
      discipline = "pct", merchants = "flat", global_trade_power = "pct",
      stability_cost_modifier = "pct", land_morale = "pct",
    },
    fxnames = {
      discipline = { "训练度", "Discipline" },
      merchants = { "商人团", "Merchants" },
      global_trade_power = { "全球贸易竞争力", "Global Trade Power" },
      stability_cost_modifier = { "稳定度花费", "Stability Cost" },
      land_morale = { "陆军士气", "Land Morale" },
    },
    reqnames = {
      latin = { "拉丁", "Latin" }, italy_region = { "意大利", "Italy" },
      catholic = { "天主教", "Catholic" }, protestant = { "新教", "Protestant" },
    },
    provnames = { ["118"] = { "罗马", "Roma" }, ["101"] = { "热那亚", "Genoa" }, ["41"] = { "柏林", "Berlin" } },
    trigloc = {
      tt_army = { "陆军达到兵力上限", "Army at force limit" },
      tt_navy = { "拥有强大海军", "Have a strong navy" },
    },
    routes = {
      { id = "r1", zh = "测试线", en = "Test line", tags = { "AAA", "BBB", "CCC" }, note_zh = "先乙后丙。", note_en = "B then C." },
    },
  }
  local catalog = {
    tags = {
      AAA = { zh = "甲国", en = "Land A", egt = 0, nicat = "adm", ni = { land_morale = 0.1 } },
      BBB = { zh = "乙国", en = "Land B", egt = 0, nicat = "mil", ni = { discipline = 0.05 } },
      CCC = { zh = "丙国", en = "Land C", egt = 1, nicat = "eco", ni = { merchants = 1 } },
      DDD = { zh = "丁国", en = "Land D", egt = 0 },
    },
    mods = {
      mod_army = { zh = "强军之利", en = "Army Boon", fx = { discipline = 0.05, land_morale = 0.1 }, cat = "mil",
        src = { { t = "m", id = "m_army", tags = { "AAA" } } } },
      mod_trade = { zh = "贸易之利", en = "Trade Boon", fx = { merchants = 1, global_trade_power = 0.1 }, cat = "eco",
        src = { { t = "d", id = "d_bbb", tags = { "BBB" } } } },
      mod_event = { zh = "事件之利", en = "Event Boon", fx = { stability_cost_modifier = -0.1 }, cat = "adm",
        src = { { t = "e", id = "ev_1", tags = {} } } },
      mod_other = { zh = "杂项之利", en = "Other Boon", fx = { merchants = 1 }, cat = "other",
        src = { { t = "m", id = "m_bbb", tags = { "BBB", "CCC" } } } },
      mod_rm = { zh = "会被移除", en = "Removed Boon", fx = { discipline = 0.02 }, cat = "mil", rm = 2, src = {} },
      mod_ccc = { zh = "丙国之利", en = "C Boon", fx = { global_trade_power = 0.05 }, cat = "eco",
        src = { { t = "m", id = "m_ccc", tags = { "CCC" } } } },
    },
    missions = {
      m_army = { zh = "强军任务", en = "Army Mission", tags = { "AAA" }, perm = { "mod_army" }, res = { prestige = 1 }, cat = "mil",
        req = { "m_pre" }, cond = { { "stat", "army_pct", 1, "ge" }, { "tt", "tt_army" } } },
      m_pre = { zh = "前置任务", en = "Prep Mission", tags = {}, perm = {}, res = {}, cat = "dip", cond = {} },
      m_bbb = { zh = "乙国任务", en = "B Mission", tags = { "BBB" }, perm = { "mod_other" }, res = {}, cat = "eco",
        cond = { { "tag", "BBB" } } },
      m_ccc = { zh = "丙国任务", en = "C Mission", tags = { "CCC" }, perm = { "mod_ccc" }, res = {}, cat = "eco", cond = {} },
    },
    decisions = {
      d_bbb = { zh = "乙国决议", en = "B Decision", tags = { "BBB" }, perm = { "mod_trade" }, res = { stability = 1 }, cat = "eco",
        cond = { { "or", { { { "stat", "stability", 2, "ge" }, { "stat", "crown_land", 60, "ge" } },
                          { { "stat", "absolutism", 30, "ge" }, { "reform", "r_x" } } } },
                { "not", { { "subject", true } } }, { "ownc", 118 }, { "tech", "adm", 10 } } },
      d_form_b = { zh = "成立乙国", en = "Form B", tags = { "AAA" }, perm = {}, res = {}, form = "BBB", cat = "adm",
        cond = { { "tag", "AAA" }, { "ideafull", "g_x" } } },
      d_form_c = { zh = "成立丙国", en = "Form C", tags = { "BBB" }, perm = {}, res = {}, form = "CCC", cat = "adm",
        cond = { { "year", 1500 }, { "stat", "prestige", 50, "ge" }, { "estate_loy", "nobles", 60 } } },
      d_small = { zh = "小决议", en = "Small Decision", tags = {}, perm = {}, res = { stability = 1 }, cat = "adm", cond = {} },
    },
    formables = {
      BBB = { { decision = "d_form_b", zh = "成立乙国", en = "Form B", tags = { "AAA", "BBB" }, req = {
        cultures = { "latin" }, cgroups = {}, religions = {}, rgroups = {}, tech = { adm_tech = 10 },
        core = { 118 }, own = {}, regions = { { v = 5, region = "italy_region", neg = false } },
        cities = 5, not_tags = { "CCC" }, need_tags = { "AAA" }, egt = false } } },
      CCC = { { decision = "d_form_c", zh = "成立丙国", en = "Form C", tags = { "BBB", "CCC" }, req = {
        cultures = {}, cgroups = {}, religions = { "catholic" }, rgroups = {}, tech = { adm_tech = 15 },
        core = { 101 }, own = {}, regions = {}, not_tags = {}, need_tags = { "BBB" }, egt = true } } },
      DDD = {
        { decision = "d_form_d", zh = "成立丁国", en = "Form D", tags = {}, req = {
          cultures = { "latin" }, cgroups = {}, religions = {}, rgroups = {}, tech = { adm_tech = 5 },
          core = {}, own = {}, regions = {}, not_tags = {}, need_tags = {}, egt = false } },
        { decision = "d_form_d2", zh = "成立丁国2", en = "Form D 2", tags = {}, req = {
          cultures = {}, cgroups = {}, religions = {}, rgroups = {}, tech = {},
          core = {}, own = {}, regions = {}, not_tags = {}, need_tags = { "ZZZ" }, egt = false } },
      },
    },
    events = { ev_1 = { zh = "测试事件", en = "Test Event", cond = { { "year", 1500 }, { "stat", "prestige", 50, "ge" } } } },
    tmods = { t_trade = { zh = "限时贸易", en = "Timed Trade", fx = { global_trade_power = 0.1 }, cat = "eco" } },
    egt = { "CCC" },
  }
  local systems = {
    idea_groups = {
      g_x = { zh = "测试理念组", en = "Test Ideas", cat = "ADM", bonus = { stability_cost_modifier = -0.1 },
        ideas = {
          { zh = "理念一", en = "Idea One", fx = { discipline = 0.02, global_trade_power = 0.05 } },
          { zh = "理念二", en = "Idea Two", fx = { merchants = 1 } },
        } },
    },
    policies = {
      p_trade = { zh = "贸易法案", en = "Trade Act", fx = { global_trade_power = 0.1 }, cat2 = "eco", req = { "g_x", "trade_ideas" } },
      p_plain = { zh = "无前置政策", en = "Plain Act", fx = { discipline = 0.01 }, cat2 = "mil", req = {} },
    },
    reforms = { r_x = { zh = "改革X", en = "Reform X", fx = { stability_cost_modifier = -0.05 }, cat = "adm" } },
    ages = { age_a = { zh = "测试时代", en = "Test Age", abilities = {
      ab_1 = { zh = "时代能力一", en = "Age Ability One", fx = { discipline = 0.02 }, cat = "mil" },
    } } },
    privileges = { priv_1 = { zh = "特权一", en = "Privilege One", fx = { merchants = 1 }, cat = "eco" } },
    triggered = { trig_1 = { zh = "触发修正一", en = "Triggered One", fx = { land_morale = 0.05 }, cat = "mil",
      cond = { { "stat", "army_pct", 1, "ge" }, { "tt", "tt_navy" } } } },
    monuments = { mon_1 = { zh = "测试奇观", en = "Test Monument", start = "1444.11.11", cat = "eco",
      tiers = { tier_1 = { merchants = 1 }, tier_2 = { merchants = 2 }, tier_3 = { merchants = 3, global_trade_power = 0.1 } } } },
  }
  return core, catalog, systems
end

test("trigger atoms render in the player language", function()
  local core, catalog, systems = rich()
  local ctx = { catalog = catalog, systems = systems, core = core, lang = "en" }
  local lines = plan.cond_lines(catalog.missions.m_army.cond, ctx)
  assert(#lines == 2, #lines)
  assert(lines[1] == "Army size ≥ 100% of force limit", lines[1])
  assert(lines[2] == "Army at force limit", lines[2])
  local dl = plan.cond_lines(catalog.decisions.d_bbb.cond, ctx)
  assert(#dl == 4, #dl)
  assert(dl[1] == "Stability ≥ 2 and Crown land ≥ 60 or Absolutism ≥ 30 and Reform: Reform X", dl[1])
  assert(dl[2] == "not (Is a subject)", dl[2])
  assert(dl[3] == "Core on Roma", dl[3])
  assert(dl[4] == "ADM tech ≥ 10", dl[4])
  local zh = { catalog = catalog, systems = systems, core = core, lang = "zh" }
  local zl = plan.cond_lines(catalog.decisions.d_bbb.cond, zh)
  assert(zl[1] == "稳定度 ≥ 2 且 王室领地 ≥ 60 或 专制度 ≥ 30 且 政体改革：改革X", zl[1])
  assert(zl[2] == "非（是附属国）", zl[2])
  assert(zl[3] == "核心持有 罗马", zl[3])
  assert(zl[4] == "行政科技 ≥ 10", zl[4])
  local c2 = plan.cond_lines(catalog.decisions.d_form_c.cond, ctx)
  assert(c2[1] == "Year ≥ 1500", c2[1])
  assert(c2[2] == "Prestige ≥ 50", c2[2])
  assert(c2[3] == "nobles loyalty ≥ 60", c2[3])
  assert(plan.cond_text(catalog.missions.m_army.cond, ctx) == "Army size ≥ 100% of force limit and Army at force limit")
  assert(#plan.cond_lines(catalog.missions.m_pre.cond, ctx) == 0)
  -- unknown atoms and unknown tooltip keys are dropped rather than shown raw
  assert(#plan.cond_lines({ { "stat", "nope", 1, "ge" }, { "tt", "nope" }, { "weird" } }, ctx) == 0)
end)

test("modifier details carry effects, sources and trigger conditions", function()
  local core, catalog, systems = rich()
  local ctx = { catalog = catalog, systems = systems, core = core, lang = "en" }
  local info = plan.mod_detail(ctx, "mod_army", {})
  assert(info.title == "Army Boon", info.title)
  local j = table.concat(info.lines, "\n")
  assert(j:find("Effects:", 1, true), j)
  assert(j:find("Discipline +5%", 1, true), j)
  assert(j:find("Mission: Army Mission", 1, true), j)
  assert(j:find("(1 prerequisite missions)", 1, true), j)
  assert(j:find("Army size ≥ 100% of force limit", 1, true), j)
  local jd = table.concat(plan.mod_detail(ctx, "mod_trade", {}).lines, "\n")
  assert(jd:find("Decision: B Decision", 1, true), jd)
  assert(jd:find("Core on Roma", 1, true), jd)
  local je = table.concat(plan.mod_detail(ctx, "mod_event", {}).lines, "\n")
  assert(je:find("Event: Test Event (ev_1)", 1, true), je)
  assert(je:find("Year ≥ 1500", 1, true), je)
  local jr = table.concat(plan.mod_detail(ctx, "mod_rm", {}).lines, "\n")
  assert(jr:find("Note: 2 script effects remove it.", 1, true), jr)
  local tip = plan.mod_tooltip(ctx, "mod_army", {}, "Permanent")
  assert(tip:sub(1, 9) == "Permanent", tip)
  assert(tip:find("Effects:", 1, true), tip)
  local lines = {}
  for i = 1, 30 do lines[i] = "line " .. i end
  local joined = plan.join_tip(lines, 5, 120)
  local n = 0
  for _ in joined:gmatch("\n") do n = n + 1 end
  assert(n == 5, n)             -- 5 lines plus the ellipsis line
  assert(plan.clip("abcdef", 3) == "abc…", plan.clip("abcdef", 3))
  assert(plan.clip("猴戏规划器", 3) == "猴戏规…", plan.clip("猴戏规划器", 3))
  local zh = { catalog = catalog, systems = systems, core = core, lang = "zh" }
  local zi = plan.mod_detail(zh, "mod_army", {})
  assert(zi.title == "强军之利", zi.title)
  local zj = table.concat(zi.lines, "\n")
  assert(zj:find("效果：", 1, true), zj)
  assert(zj:find("任务·强军任务（前置任务 1 个）", 1, true), zj)
  assert(zj:find("陆军规模 ≥ 兵力上限的 100% 且 陆军达到兵力上限", 1, true), zj)
  -- now_detail puts the permanent / timed marker first
  local row = { key = "mod_trade", permanent = false, expires = { year = 1500, month = 1, day = 1 } }
  local nd = plan.now_detail(row, catalog, core, "en", {})
  assert(nd.lines[1] == "Timed (until 1500.1.1)", nd.lines[1])
  assert(nd.title == "Trade Boon", nd.title)
  local perm = plan.now_detail({ key = "mod_army", permanent = true }, catalog, core, "zh", {})
  assert(perm.lines[1] == "永久", perm.lines[1])
end)

test("held rows can be filtered by category", function()
  local core, catalog = rich()
  local held = plan.held_map(catalog, {
    { key = "mod_army" }, { key = "mod_trade" }, { key = "mod_other" },
    { key = "mod_event", expires = { year = 1500, month = 1, day = 1 } },
    { key = "not_catalogued" },
  })
  local all = plan.now_rows(catalog, core, "en", held, "all")
  assert(#all == 4, #all)
  assert(all[1].key == "mod_army" and all[2].key == "mod_other" and all[3].key == "mod_trade", all[1].key)
  assert(all[4].key == "mod_event" and not all[4].permanent)
  assert(all[1].cat == "mil" and all[2].cat == "other" and all[3].cat == "eco")
  local function keys(filter)
    local rows = plan.now_rows(catalog, core, "en", held, filter)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.key end
    return out, rows
  end
  local k, mil = keys("mil")
  assert(#k == 1 and k[1] == "mod_army" and mil[1].entry == catalog.mods.mod_army)
  k = keys("eco"); assert(#k == 1 and k[1] == "mod_trade")
  k = keys("adm"); assert(#k == 1 and k[1] == "mod_event")
  k = keys("other"); assert(#k == 1 and k[1] == "mod_other")
  k = keys("dip"); assert(#k == 0)
  k = keys("unknown"); assert(#k == 0)
  local unfiltered = plan.now_rows(catalog, core, "en", held)
  assert(#unfiltered == 4)
end)

test("triggerable count only counts ready rows", function()
  assert(plan.triggerable_count({ { can = true }, { can = false }, { can = true }, {} }) == 2)
  assert(plan.triggerable_count(nil) == 0)
  assert(plan.triggerable_count({}) == 0)
end)

test("pick_formable prefers the formation that fits the previous tag", function()
  local core, catalog = rich()
  assert(plan.pick_formable(catalog, "BBB", "AAA").decision == "d_form_b")
  -- DDD has a generic form and one requiring ZZZ: from ZZZ the specific one wins
  assert(plan.pick_formable(catalog, "DDD", "ZZZ").decision == "d_form_d2")
  assert(plan.pick_formable(catalog, "DDD", "AAA").decision == "d_form_d")
  assert(plan.pick_formable(catalog, "AAA", "BBB") == nil)
  assert(plan.pick_formable(catalog, "DDD", nil).decision == "d_form_d")
end)

test("community route summaries and row tooltips", function()
  local core, catalog, systems = rich()
  local ctx = { catalog = catalog, systems = systems, core = core, lang = "en" }
  local idx = plan.tag_index(catalog)
  local route = core.routes[1]
  local rows = plan.route_rows(route, catalog, core, "en", "AAA", idx)
  assert(#rows == 3)
  assert(rows[1].status == "Here" and rows[2].status == "Next" and rows[3].egt == true)
  assert(rows[1].req_short == "no formable decision", rows[1].req_short)
  local hint = plan.route_hint_full("en", route, idx)
  assert(hint:find("Test line", 1, true), hint)
  assert(hint:find("B then C.", 1, true), hint)
  assert(hint:find("3 stops", 1, true), hint)
  assert(hint:find("3 missions, 1 decisions", 1, true), hint)
  local tip = plan.route_tooltip(rows[3], ctx, idx, "AAA", {})
  assert(tip:find("Formation decision: Form C", 1, true), tip)
  assert(tip:find("End-game tag", 1, true), tip)
  assert(tip:find("Religion: Catholic", 1, true), tip)
  assert(tip:find("C Mission", 1, true), tip)
  assert(tip:find("C Boon", 1, true), tip)
  local zh_hint = plan.route_hint_full("zh", route, idx)
  assert(zh_hint:find("测试线", 1, true) and zh_hint:find("先乙后丙。", 1, true), zh_hint)
end)

test("custom route: pick modifiers, add stops, reorder, years and summary", function()
  local core, catalog, systems = rich()
  local ctx = { catalog = catalog, systems = systems, core = core, lang = "en" }
  local idx = plan.tag_index(catalog)
  local custom = plan.custom_init(nil, "AAA")
  assert(#custom.steps == 1 and custom.steps[1].tag == "AAA" and custom.steps[1].year == 1444)
  assert(custom.sel == 1 and custom.mode == "mods")
  assert(plan.custom_summary_text(custom, ctx, idx):find("Stops 1 | picked modifiers 0 (0 unique)", 1, true))
  assert(plan.custom_summary_text(custom, ctx, idx):find("No modifier picked yet.", 1, true))

  local pool = plan.custom_mod_pool(custom.steps[1], ctx, idx)
  assert(#pool == 1 and pool[1].key == "mod_army" and pool[1].kind == "m" and pool[1].src == "Army Mission")
  assert(pool[1].fx_short == "Land Morale +10%, Discipline +5%", pool[1].fx_short)
  plan.custom_toggle(custom, "mod_army")
  local s = plan.custom_summary(custom, ctx, idx)
  assert(s.n == 1 and s.total == 1 and s.unique == 1, s.total)
  assert(s.fx_text:find("Discipline +5%", 1, true), s.fx_text)
  assert(#s.warns == 0)
  local txt = plan.custom_summary_text(custom, ctx, idx)
  assert(txt:find("Stops 1 | picked modifiers 1 (1 unique)", 1, true), txt)
  assert(txt:find("Stop 1: Land A (AAA) · year 1444", 1, true), txt)
  assert(txt:find("Combined picked effects:", 1, true), txt)
  assert(plan.custom_step_text(custom.steps[1], 1, catalog, "en", true) == "> 1. Land A (AAA)  1444 · 1 picked",
    plan.custom_step_text(custom.steps[1], 1, catalog, "en", true))
  assert(plan.custom_step_text(custom.steps[1], 1, catalog, "zh", false):find("1. 甲国（AAA）", 1, true))

  -- targets from AAA: BBB (needs AAA) and DDD (generic); CCC needs BBB so it is not offered yet
  local used = plan.custom_used(custom)
  local targets = plan.custom_targets("AAA", ctx, used)
  assert(#targets == 2, #targets)
  assert(targets[1].tag == "BBB" and targets[2].tag == "DDD", targets[1].tag)
  assert(targets[1].req_short:find("Culture: Latin", 1, true), targets[1].req_short)
  local ttip = plan.custom_target_tip(targets[1], ctx)
  assert(ttip:find("Formation decision: Form B", 1, true), ttip)
  assert(ttip:find("Culture: Latin", 1, true), ttip)
  assert(ttip:find("Core provinces: Roma", 1, true), ttip)
  assert(ttip:find("5 provinces in Italy", 1, true), ttip)
  assert(ttip:find("not Land C", 1, true), ttip)
  assert(#plan.custom_targets("CCC", ctx, {}) == 0)   -- end-game tags cannot switch further

  plan.custom_add(custom, "BBB")
  assert(#custom.steps == 2 and custom.sel == 2 and custom.mode == "mods")
  assert(custom.steps[2].year == 1444)
  local pool2 = plan.custom_mod_pool(custom.steps[2], ctx, idx)
  assert(#pool2 == 2 and pool2[1].key == "mod_other" and pool2[1].kind == "m" and pool2[1].src == "B Mission"
    and pool2[2].key == "mod_trade" and pool2[2].kind == "d", pool2[1].key)
  plan.custom_toggle(custom, "mod_other")
  s = plan.custom_summary(custom, ctx, idx)
  assert(s.n == 2 and s.total == 2 and s.unique == 2)
  assert(s.fx_text:find("Merchants +1", 1, true), s.fx_text)
  local tip2 = plan.custom_step_tip(custom.steps[2], 2, custom, ctx, idx)
  assert(tip2:find("Land B (BBB) · stop 2 · year 1444", 1, true), tip2)
  assert(tip2:find("Formation from Land A:", 1, true), tip2)
  assert(tip2:find("Formation decision: Form B", 1, true), tip2)
  assert(tip2:find("Picked modifiers (1):", 1, true), tip2)
  assert(tip2:find("Other Boon", 1, true), tip2)
  assert(tip2:find("2 possible next stops.", 1, true), tip2)

  plan.custom_add(custom, "CCC")
  assert(#custom.steps == 3 and custom.sel == 3)
  s = plan.custom_summary(custom, ctx, idx)
  assert(#s.warns == 0, #s.warns)
  -- moving CCC before BBB breaks the order and puts an end-game tag mid-route
  plan.custom_move(custom, -1)
  assert(custom.sel == 2 and custom.steps[2].tag == "CCC" and custom.steps[3].tag == "BBB")
  s = plan.custom_summary(custom, ctx, idx)
  local joined = table.concat(s.warns, "\n")
  assert(joined:find("end-game tag", 1, true), joined)
  assert(joined:find("needs Land B first", 1, true), joined)
  local wtxt = plan.custom_summary_text(custom, ctx, idx)
  assert(wtxt:find("end-game tag", 1, true), wtxt)
  plan.custom_move(custom, 1)
  assert(custom.sel == 3 and custom.steps[3].tag == "CCC")
  assert(#plan.custom_summary(custom, ctx, idx).warns == 0)

  -- years are clamped to 1444..1821
  plan.custom_year(custom, 1)
  assert(custom.steps[3].year == 1445)
  plan.custom_year(custom, -100)
  assert(custom.steps[3].year == 1444)
  plan.custom_year(custom, 1000)
  assert(custom.steps[3].year == 1821)
  plan.custom_year(custom, -1)
  assert(custom.steps[3].year == 1820)

  plan.custom_delete(custom)
  assert(#custom.steps == 2 and custom.sel == 2)
  plan.custom_delete(custom)
  plan.custom_delete(custom)
  assert(#custom.steps == 0)
  local empty_txt = plan.custom_summary_text(custom, ctx, idx)
  assert(empty_txt:find("Stops 0 | picked modifiers 0 (0 unique)", 1, true), empty_txt)
  assert(empty_txt:find("No modifier picked yet.", 1, true), empty_txt)
  local st, si = plan.custom_step(custom)
  assert(st == nil and si == 1)
  plan.custom_toggle(custom, "mod_army")     -- no selected stop: harmless
  assert(#plan.custom_targets(nil, ctx, {}) == 0)
  plan.custom_add(custom, "BBB")             -- adding to an empty route starts at 1444
  assert(#custom.steps == 1 and custom.steps[1].tag == "BBB" and custom.steps[1].year == 1444 and custom.sel == 1)

  -- restored data is sanitised
  local restored = plan.custom_init({
    steps = { { tag = "AAA", year = 1000, mods = { x = true } }, { tag = "BBB", year = 1900, mods = {} }, { tag = "" } },
    sel = 9, mode = "weird",
  }, "AAA")
  assert(#restored.steps == 2, #restored.steps)
  assert(restored.steps[1].year == 1444 and restored.steps[2].year == 1821)
  assert(restored.steps[1].mods.x == true)
  assert(restored.sel == 2 and restored.mode == "mods")
  local fresh = plan.custom_init({ steps = {} }, "ZZZ")
  assert(#fresh.steps == 1 and fresh.steps[1].tag == "ZZZ")
  -- Chinese step text uses the arrow and full names
  local zh_text = plan.custom_step_text(custom.steps[1], 1, catalog, "zh", true)
  assert(zh_text:find("▶ 1. 乙国（BBB）", 1, true), zh_text)
end)

test("browse lists every category and rows carry effects and conditions", function()
  local core, catalog, systems = rich()
  local ctx = { catalog = catalog, systems = systems, core = core, lang = "en" }

  local function keys(cat, fx)
    local ks = plan.browse_keys(catalog, systems, cat, fx or "all", "en")
    local out = {}
    for i, k in ipairs(ks) do out[i] = k.id end
    return out, ks
  end
  assert(#plan.BROWSE_CATS == 12, #plan.BROWSE_CATS)
  local expected = { mods = 6, missions = 4, decisions = 4, ideas = 3, policies = 2, reforms = 1,
                     ages = 1, privileges = 1, triggered = 1, monuments = 1, ni = 3, tmods = 1 }
  for _, cat in ipairs(plan.BROWSE_CATS) do
    local ks = plan.browse_keys(catalog, systems, cat, "all", "en")
    assert(#ks == expected[cat], cat .. ":" .. #ks)
    local prefix = nil
    for _, k in ipairs(ks) do
      local p = k.id:match("^(%a+):")
      if prefix then assert(p == prefix, cat .. " " .. k.id) else prefix = p end
      assert(type(k.name) == "string" and #k.name > 0)
    end
  end
  -- name order within a category
  local mod_ids = keys("mods")
  assert(mod_ids[1] == "mod:mod_army" and mod_ids[2] == "mod:mod_ccc", mod_ids[1] .. "," .. mod_ids[2])
  local mil = keys("mods", "mil")
  assert(#mil == 2 and mil[1] == "mod:mod_army" and mil[2] == "mod:mod_rm", #mil)
  assert(#keys("mods", "eco") == 2)
  assert(#keys("mods", "adm") == 1)
  assert(#keys("mods", "other") == 1)
  assert(#keys("mods", "dip") == 0)
  assert(plan.browse_cat_label("en", "mods") == "Permanent Modifiers")
  assert(plan.browse_cat_label("zh", "mods") == "永久修正")
  assert(plan.browse_cat_label("en", "tmods") == "Timed Modifiers")

  local r = plan.browse_row("mod:mod_army", ctx, {})
  assert(r.name == "Army Boon", r.name)
  assert(r.fx_text == "Land Morale +10%, Discipline +5%", r.fx_text)
  assert(r.how_text:find("Mission: Army Mission", 1, true), r.how_text)
  assert(r.tip:find("Effects:", 1, true), r.tip)
  assert(r.tip:find("Army size ≥ 100% of force limit", 1, true), r.tip)
  assert(r.detail.title == "Army Boon")

  r = plan.browse_row("mis:m_army", ctx, {})
  assert(r.name == "Army Mission", r.name)
  assert(r.fx_text:find("Perm: Army Boon", 1, true), r.fx_text)
  assert(r.how_text == "Mission · Land A", r.how_text)
  assert(r.tip:find("Conditions:", 1, true), r.tip)
  assert(r.tip:find("Army at force limit", 1, true), r.tip)
  local dj = table.concat(r.detail.lines, "\n")
  assert(dj:find("Prerequisites: Prep Mission", 1, true), dj)
  assert(dj:find("Countries: Land A", 1, true), dj)
  r = plan.browse_row("mis:m_pre", ctx, {})
  assert(r.fx_text == "-", r.fx_text)
  assert(r.how_text == "Generic mission tree", r.how_text)

  r = plan.browse_row("dec:d_form_b", ctx, {})
  assert(r.fx_text:find("→ form Land B", 1, true), r.fx_text)
  assert(r.how_text == "Decision → form Land B", r.how_text)
  assert(r.tip:find("Formation decision: Form B", 1, true), r.tip)
  assert(r.tip:find("Culture: Latin", 1, true), r.tip)
  r = plan.browse_row("dec:d_bbb", ctx, {})
  assert(r.fx_text:find("Perm: Trade Boon", 1, true), r.fx_text)
  assert(r.how_text == "Decision", r.how_text)
  assert(r.tip:find("Stability ≥ 2", 1, true), r.tip)
  assert(r.tip:find("Core on Roma", 1, true), r.tip)
  assert(r.tip:find("ADM tech ≥ 10", 1, true), r.tip)

  r = plan.browse_row("idea:g_x#0", ctx, {})
  assert(r.name == "Test Ideas · Idea group bonus", r.name)
  assert(r.fx_text == "Stability Cost -10%", r.fx_text)
  assert(r.how_text == "Complete Test Ideas", r.how_text)
  assert(r.tip:find("Earned by completing the whole idea group", 1, true), r.tip)
  r = plan.browse_row("idea:g_x#1", ctx, {})
  assert(r.name == "Idea One", r.name)
  assert(r.fx_text == "Global Trade Power +5%, Discipline +2%", r.fx_text)
  assert(r.how_text == "Test Ideas", r.how_text)
  assert(r.tip:find("Idea · Test Ideas", 1, true), r.tip)
  assert(table.concat(r.detail.lines, "\n"):find("Take the idea group and buy the idea", 1, true))

  r = plan.browse_row("pol:p_trade", ctx, {})
  assert(r.name == "Trade Act" and r.fx_text == "Global Trade Power +10%", r.fx_text)
  assert(r.how_text == "Needs: Test Ideas, trade_ideas", r.how_text)
  assert(r.tip:find("Enable in the Policies view", 1, true), r.tip)
  r = plan.browse_row("pol:p_plain", ctx, {})
  assert(r.how_text == "Policy", r.how_text)

  r = plan.browse_row("ref:r_x", ctx, {})
  assert(r.name == "Reform X" and r.fx_text == "Stability Cost -5%", r.fx_text)
  assert(r.tip:find("Government reform", 1, true), r.tip)
  assert(r.tip:find("Adopt in the Government view", 1, true), r.tip)

  r = plan.browse_row("age:age_a#ab_1", ctx, {})
  assert(r.name == "Age Ability One" and r.fx_text == "Discipline +2%", r.fx_text)
  assert(r.how_text == "Test Age", r.how_text)
  assert(r.tip:find("Age ability · Test Age", 1, true), r.tip)

  r = plan.browse_row("priv:priv_1", ctx, {})
  assert(r.name == "Privilege One" and r.fx_text == "Merchants +1", r.fx_text)
  assert(r.how_text == "Estate privilege", r.how_text)
  assert(r.tip:find("Grant it in the Estates view", 1, true), r.tip)

  r = plan.browse_row("trig:trig_1", ctx, {})
  assert(r.name == "Triggered One" and r.fx_text == "Land Morale +5%", r.fx_text)
  assert(r.how_text == "Triggered modifier", r.how_text)
  assert(r.tip:find("Conditions:", 1, true), r.tip)
  assert(r.tip:find("Army size ≥ 100% of force limit", 1, true), r.tip)
  assert(r.tip:find("Have a strong navy", 1, true), r.tip)

  r = plan.browse_row("mon:mon_1", ctx, {})
  assert(r.name == "Test Monument", r.name)
  assert(r.fx_text == "Merchants +3, Global Trade Power +10%", r.fx_text)
  assert(r.how_text == "Monument · from 1444.11.11", r.how_text)
  assert(r.tip:find("tier_3", 1, true), r.tip)

  r = plan.browse_row("ni:BBB", ctx, {})
  assert(r.name == "Land B (BBB)", r.name)
  assert(r.fx_text == "Discipline +5%", r.fx_text)
  assert(r.how_text == "National ideas of Land B", r.how_text)
  assert(r.tip:find("National ideas total:", 1, true), r.tip)
  r = plan.browse_row("ni:CCC", ctx, {})
  assert(r.tip:find("End-game tag", 1, true), r.tip)

  r = plan.browse_row("tmod:t_trade", ctx, {})
  assert(r.name == "Timed Trade" and r.fx_text == "Global Trade Power +10%", r.fx_text)
  assert(r.how_text == "Timed modifier (temporary, from missions/decisions)", r.how_text)

  r = plan.browse_row("mod:missing", ctx, {})
  assert(r.name == "?" and r.tip ~= nil)

  -- Chinese row texts
  local zctx = { catalog = catalog, systems = systems, core = core, lang = "zh" }
  local zr = plan.browse_row("mis:m_army", zctx, {})
  assert(zr.name == "强军任务", zr.name)
  assert(zr.how_text == "任务 · 甲国", zr.how_text)
  assert(zr.tip:find("条件：", 1, true) or zr.tip:find("触发/满足条件：", 1, true), zr.tip)
end)
