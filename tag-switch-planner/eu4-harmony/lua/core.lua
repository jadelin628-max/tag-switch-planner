-- Tag Switch Planner: pure planning and text helpers.
-- Nothing here touches the game: eu4-harmony/tests can require it directly.
-- All game data comes in as plain tables loaded from eu4-harmony/data/*.json.

local M = {}

-- ---------------------------------------------------------------------------
-- Phrasebook. lang is "zh" (data and UI in Chinese) or "en".
-- ---------------------------------------------------------------------------
local P = {
  sep = { zh = " ｜ ", en = " | " },
  list_sep = { zh = "、", en = ", " },
  more = { zh = " 另 {1} 项", en = " (+{1} more)" },
  more_items = { zh = "另有 {1} 项", en = "and {1} more" },
  dash = { zh = "—", en = "-" },

  hdr_now = { zh = "猴戏规划器 · {1}（{2}） · {3}", en = "Tag Switch Planner · {1} ({2}) · {3}" },
  now_sum = { zh = "永久修正 {1} 项，限时 {2} 项。点「详情」看效果与来源。", en = "Permanent {1}, timed {2}. Press Details for effects and sources." },
  now_empty = { zh = "暂未持有已收录的永久修正，去看「机会」或「路线」。", en = "No catalogued permanent modifier held yet. Check Chances or Route." },
  perm = { zh = "永久", en = "Permanent" },
  perm_short = { zh = "永久", en = "perm" },
  timed_short = { zh = "限时", en = "timed" },
  timed = { zh = "限时（至 {1}）", en = "Timed (until {1})" },
  fx_head = { zh = "效果：", en = "Effects:" },
  src_head = { zh = "来源：", en = "Sources:" },
  src_mission = { zh = "任务·{1}", en = "Mission: {1}" },
  src_decision = { zh = "决议·{1}", en = "Decision: {1}" },
  src_event_short = { zh = "事件·{1}", en = "Event: {1}" },
  rm_note = { zh = "注意：有 {1} 处脚本效果会移除它。", en = "Note: {1} script effects remove it." },
  no_fx = { zh = "效果未收录", en = "effects not catalogued" },
  stat_head = { zh = "当前数值", en = "Current values" },
  among_tags = { zh = "相关 tag：{1}", en = "tags: {1}" },

  opp_sum = { zh = "可立刻完成 {1} 项，差一点 {2} 项，其余 {3} 项。点「详情」看条件。", en = "Ready now: {1}, nearly: {2}, others: {3}. Press Details for conditions." },
  st_can_m = { zh = "可完成", en = "Ready" },
  st_can_d = { zh = "可执行", en = "Ready" },
  st_miss = { zh = "差{1}条", en = "{1} short" },
  perm_tag = { zh = "永久：{1}", en = "Perm: {1}" },
  temp_tag = { zh = "限时×{1}", en = "Timed x{1}" },
  form_tag = { zh = "→成立{1}", en = "→ form {1}" },
  res_tag = { zh = "另得{1}", en = "also {1}" },
  kind_m = { zh = "任务", en = "Mission" },
  kind_d = { zh = "决议", en = "Decision" },
  why_head = { zh = "还缺的条件：", en = "Still missing:" },
  why_none = { zh = "条件未满足（游戏未给出原因）", en = "Conditions unmet (game gives no reason)" },
  can_now_m = { zh = "现在就可以完成。", en = "Can be completed now." },
  can_now_d = { zh = "现在就可以执行。", en = "Can be taken now." },
  perm_head = { zh = "永久修正：", en = "Permanent modifiers:" },
  temp_head = { zh = "限时修正：", en = "Timed modifiers:" },
  res_head = { zh = "附带收益：", en = "Also grants: " },
  form_head_one = { zh = "变为：{1}", en = "Changes tag to: {1}" },
  prereq_head = { zh = "前置任务：", en = "Prerequisites: " },
  days = { zh = "{1} 天", en = "{1} days" },
  egt_note = { zh = "终局 tag：成立后不能再变身。", en = "End-game tag: no further tag switch after forming." },
  held_mark = { zh = "（已持有）", en = " (held)" },
  unknown_fx = { zh = "效果未收录", en = "effects not catalogued" },

  st_cur = { zh = "当前", en = "Here" },
  st_passed = { zh = "已经过", en = "Done" },
  st_next = { zh = "下一站", en = "Next" },
  st_later = { zh = "后续", en = "Later" },
  st_start = { zh = "起点", en = "Start" },
  bench = { zh = "永久任务 {1}", en = "{1} perm." },
  bench_plus = { zh = "永久任务 {1}（决议 {2}）", en = "{1} perm. ({2} dec.)" },
  route_on = { zh = "当前在第 {1} 站，共 {2} 站。", en = "At stop {1} of {2}." },
  route_off = { zh = "当前 tag 不在此路线中，可作参考。", en = "Current tag is not on this route; for reference." },
  form_none_short = { zh = "无成立决议", en = "no formable decision" },
  form_none = { zh = "未收录该 tag 的成立决议。", en = "No formation decision catalogued for this tag." },
  form_head = { zh = "成立决议：{1}", en = "Formation decision: {1}" },
  ni_head = { zh = "国家理念合计：", en = "National ideas total: " },
  mis_head = { zh = "本 tag 的永久奖励任务：", en = "Missions with permanent rewards for this tag:" },
  mis_none = { zh = "没有收录到带永久修正的任务。", en = "No mission with a permanent modifier catalogued." },
  dec_head = { zh = "本 tag 的永久奖励决议：", en = "Decisions with permanent rewards for this tag:" },
  req_culture = { zh = "文化：{1}", en = "Culture: {1}" },
  req_cgroup = { zh = "文化组：{1}", en = "Culture group: {1}" },
  req_religion = { zh = "宗教：{1}", en = "Religion: {1}" },
  req_rgroup = { zh = "宗教组：{1}", en = "Religion group: {1}" },
  req_own = { zh = "拥有 {1} 省", en = "Own {1} provinces" },
  req_core = { zh = "核心 {1} 省", en = "Core {1} provinces" },
  req_region_named = { zh = "在{2}区域拥有 {1} 省", en = "{1} provinces in {2}" },
  req_region_plain = { zh = "拥有 {1} 省区域", en = "{1} provinces in region(s)" },
  req_cities = { zh = "至少 {1} 城", en = "at least {1} cities" },
  req_need = { zh = "需先有 {1}", en = "requires {1}" },
  req_not = { zh = "不能是 {1}", en = "not {1}" },
  tech_adm = { zh = "行政科技 {1}", en = "ADM tech {1}" },
  tech_dip = { zh = "外交科技 {1}", en = "DIP tech {1}" },
  tech_mil = { zh = "军事科技 {1}", en = "MIL tech {1}" },
  req_detail_own = { zh = "拥有省份：{1}", en = "Own provinces: {1}" },
  req_detail_core = { zh = "核心省份：{1}", en = "Core provinces: {1}" },
  req_detail_tech = { zh = "科技要求：{1}", en = "Technology: {1}" },
  req_detail_region = { zh = "区域要求：{1}", en = "Regions: {1}" },

  goal_head = { zh = "目标 {1}/{2}：{3} — {4}", en = "Goal {1}/{2}: {3} - {4}" },
  goal_vals = { zh = "当前 {1} ｜ 目标 {2} ｜ 还差 {3}", en = "Now {1} | Target {2} | Need {3}" },
  goal_done = { zh = "当前 {1} ｜ 目标 {2} ｜ 已达成", en = "Now {1} | Target {2} | Reached" },
  goal_unknown = { zh = "当前值未知（游戏未返回该修正）", en = "Current value unknown (game returned no such modifier)" },
  goal_gain = { zh = "本 tag 可拿增量约 {1}，累计可达 {2}{3}", en = "Obtainable now about {1}, reaching {2}{3}" },
  goal_gain_left = { zh = "，仍差 {1}", en = ", still {1} short" },
  goal_gain_ok = { zh = "，足够达标", en = ", enough for the target" },
  goal_none = { zh = "没有找到能推进该数值的已收录 buff。", en = "No catalogued buff pushes this value toward the target." },
  goal_no_current = { zh = "先把当前数值读出来", en = "current value unknown" },

  rank_held = { zh = "已持有", en = "Held" },
  rank_active = { zh = "已生效", en = "Active" },
  rank_mission = { zh = "当前任务", en = "Mission" },
  rank_decision = { zh = "当前决议", en = "Decision" },
  rank_sys = { zh = "当前可争取", en = "Available" },
  rank_need = { zh = "需换 tag", en = "Tag switch" },
  rank_other = { zh = "其它途径", en = "Other" },
  src_mod = { zh = "永久修正：{1}", en = "Permanent modifier: {1}" },
  src_mission_live = { zh = "任务：{1}（{2}）", en = "Mission: {1} ({2})" },
  src_decision_live = { zh = "决议：{1}（{2}）", en = "Decision: {1} ({2})" },
  src_taglist = { zh = "需经 {1}", en = "via {1}" },
  src_event = { zh = "事件链 {1}", en = "event chain {1}" },
  src_other = { zh = "其它脚本来源", en = "other script source" },
  src_ideas_taken = { zh = "理念组：{1}", en = "Idea group: {1}" },
  src_ideas_avail = { zh = "理念组：{1}（当前可选）", en = "Idea group: {1} (available)" },
  src_ideas_locked = { zh = "理念组：{1}（条件未满足）", en = "Idea group: {1} (locked)" },
  src_idea_taken = { zh = "理念：{1}（已点 {2}/{3}）", en = "Idea: {1} ({2}/{3})" },
  src_idea_avail = { zh = "理念：{1}（{2}/{3}）", en = "Idea: {1} ({2}/{3})" },
  src_policy_on = { zh = "政策：{1}", en = "Policy: {1}" },
  src_policy_off = { zh = "政策：{1}（可启用）", en = "Policy: {1} (can enable)" },
  src_policy_locked = { zh = "政策：{1}（需前置理念组）", en = "Policy: {1} (needs idea groups)" },
  src_reform_adopted = { zh = "政体改革：{1}", en = "Reform: {1}" },
  src_reform_avail = { zh = "政体改革：{1}（当前可改）", en = "Reform: {1} (available)" },
  src_reform_locked = { zh = "政体改革：{1}（未解锁）", en = "Reform: {1} (locked)" },
  src_age_taken = { zh = "时代能力：{1}", en = "Age ability: {1}" },
  src_age_now = { zh = "时代能力：{1}（本时代）", en = "Age ability: {1} (this age)" },
  src_age_other = { zh = "时代能力：{1}（其它时代）", en = "Age ability: {1} (other age)" },
  src_priv_on = { zh = "特权：{1}", en = "Privilege: {1}" },
  src_priv_off = { zh = "特权：{1}（可授予）", en = "Privilege: {1} (grantable)" },
  src_trig = { zh = "触发修正：{1}", en = "Triggered modifier: {1}" },
  src_mon = { zh = "奇观：{1}", en = "Monument: {1}" },
  src_ni_cur = { zh = "本国国家理念", en = "current national ideas" },
  src_ni_tag = { zh = "换 tag 国家理念：{1}", en = "national ideas of {1}" },
  src_sys_generic = { zh = "当前可争取", en = "available now" },

  sk_mod = { zh = "永久修正", en = "Permanent modifier" },
  sk_policy = { zh = "政策", en = "Policy" },
  sk_reform = { zh = "政体改革", en = "Government reform" },
  sk_idea = { zh = "理念", en = "Idea" },
  sk_ideabonus = { zh = "理念组奖励", en = "Idea group bonus" },
  sk_age = { zh = "时代能力", en = "Age ability" },
  sk_priv = { zh = "阶层特权", en = "Estate privilege" },
  sk_trig = { zh = "触发修正", en = "Triggered modifier" },
  sk_mon = { zh = "奇观", en = "Monument" },
  sk_ni = { zh = "国家理念", en = "National ideas" },

  effect_on = { zh = "对{1}的影响：{2}", en = "Effect on {1}: {2}" },
  how_policy = { zh = "在政策界面启用（需对应理念组与政策槽）。", en = "Enable in the Policies view (needs the idea groups and a slot)." },
  how_reform = { zh = "在政府改革界面采纳（需改革进度与已到达的层级）。", en = "Adopt in the Government view (needs reform progress and a reached tier)." },
  how_idea = { zh = "在理念界面选择该理念组并点出该理念。", en = "Take the idea group and buy the idea in the Ideas view." },
  how_ideabonus = { zh = "点满整个理念组后获得。", en = "Earned by completing the whole idea group." },
  how_age = { zh = "在时代界面用辉煌点数购买（仅本时代）。", en = "Buy with splendor in the Ages view (only in its age)." },
  how_priv = { zh = "在阶层界面授予特权（可能降低专制度或忠诚度）。", en = "Grant it in the Estates view (may cost absolutism or loyalty)." },
  how_trig = { zh = "满足条件时自动生效的触发修正。", en = "A triggered modifier: takes effect on its own once its conditions hold." },
  how_mon = { zh = "拥有并升级对应奇观后生效。", en = "Own and upgrade the great project." },
  how_ni = { zh = "换成该 tag 并采用其国家理念后生效。", en = "Switch to that tag and adopt its national ideas." },
  how_mod = { zh = "完成来源任务或决议、触发事件后获得永久国家修正。", en = "Earned as a permanent country modifier from its source mission, decision or event." },
}

function M.t(lang, key, ...)
  local e = P[key]
  local s = (lang == "zh" and e and e.zh) or (e and e.en) or key
  if select("#", ...) > 0 then
    local args = { ... }
    s = s:gsub("{(%d+)}", function(i)
      local v = args[tonumber(i)]
      return v ~= nil and tostring(v) or ""
    end)
  end
  return s
end

-- ---------------------------------------------------------------------------
-- Small helpers
-- ---------------------------------------------------------------------------
function M.is_zh(lang)
  return lang == "zh"
end

function M.nm(entry, lang)
  if not entry then return "?" end
  if lang == "zh" then return entry.zh or entry.en or "?" end
  return entry.en or entry.zh or "?"
end

-- pair = { zh, en } (arrays from core.json: fxnames, reqnames, provnames)
function M.pair(p, lang, fallback)
  if not p then return fallback or "?" end
  if lang == "zh" then return p[1] or p[2] or fallback or "?" end
  return p[2] or p[1] or fallback or "?"
end

function M.tag_name(catalog, tag, lang)
  local t = catalog.tags and catalog.tags[tag]
  if t then
    local n = M.nm(t, lang)
    if n and n ~= "" then return n end
  end
  return tag
end

function M.fmt_num(x)
  if x ~= x then return "?" end
  local neg = x < 0
  local a = math.abs(x)
  local r = math.floor(a * 100 + 0.5 + 1e-9) / 100
  local s
  if math.abs(r - math.floor(r + 0.5)) < 1e-9 then
    s = string.format("%d", math.floor(r + 0.5))
  elseif math.abs(r * 10 - math.floor(r * 10 + 0.5)) < 1e-9 then
    s = string.format("%.1f", r)
  else
    s = string.format("%.2f", r)
  end
  if neg and r ~= 0 then s = "-" .. s end
  return s
end

-- unit "pct": v is a fraction (0.05 -> +5%); unit "flat": plain number.
function M.fmt_val(unit, v, plus)
  if v == nil then return "?" end
  local s
  if unit == "flat" then
    s = M.fmt_num(v)
  else
    s = M.fmt_num(v * 100) .. "%"
  end
  if plus ~= false and v > 0 then s = "+" .. s end
  return s
end

function M.fmt_date(d)
  if not d then return "?" end
  local y = d.year or d[1] or "?"
  local m = d.month or d[2] or "?"
  local dd = d.day or d[3] or "?"
  return tostring(y) .. "." .. tostring(m) .. "." .. tostring(dd)
end

-- ---------------------------------------------------------------------------
-- Effects (fx) of a modifier definition
-- ---------------------------------------------------------------------------
function M.fx_parts(fx, core, lang)
  local parts = {}
  for k, v in pairs(fx or {}) do
    if type(v) == "number" and v ~= 0 then
      local nm = M.pair(core.fxnames and core.fxnames[k], lang, k)
      local unit = (core.units and core.units[k]) or "pct"
      parts[#parts + 1] = { key = k, name = nm, value = v, unit = unit, text = nm .. " " .. M.fmt_val(unit, v) }
    end
  end
  table.sort(parts, function(a, b)
    local aa, bb = math.abs(a.value), math.abs(b.value)
    if aa ~= bb then return aa > bb end
    return a.key < b.key
  end)
  return parts
end

function M.fx_summary(fx, core, lang, limit)
  limit = limit or 3
  local parts = M.fx_parts(fx, core, lang)
  local out = {}
  for i = 1, math.min(#parts, limit) do out[#out + 1] = parts[i].text end
  if #out == 0 then return M.t(lang, "dash") end
  local s = table.concat(out, lang == "zh" and "，" or ", ")
  if #parts > limit then s = s .. M.t(lang, "more", #parts - limit) end
  return s
end

function M.fx_lines(fx, core, lang)
  local parts = M.fx_parts(fx, core, lang)
  local lines = {}
  for _, p in ipairs(parts) do lines[#lines + 1] = "• " .. p.text end
  if #lines == 0 then lines[1] = "• " .. M.t(lang, "no_fx") end
  return lines
end

-- ---------------------------------------------------------------------------
-- Sources of a named modifier
-- ---------------------------------------------------------------------------
function M.src_list(entry, catalog, lang)
  local out = {}
  for _, s in ipairs((entry and entry.src) or {}) do
    local nm, kind
    if s.t == "m" then
      local e = catalog.missions[s.id]
      nm = e and M.nm(e, lang) or s.id
      kind = "m"
    elseif s.t == "d" then
      local e = catalog.decisions[s.id]
      nm = e and M.nm(e, lang) or s.id
      kind = "d"
    else
      nm = tostring(s.id)
      kind = "e"
    end
    out[#out + 1] = { kind = kind, id = s.id, name = nm, tags = s.tags or {} }
  end
  return out
end

function M.src_text(entry, catalog, lang)
  local out = {}
  for _, s in ipairs(M.src_list(entry, catalog, lang)) do
    if s.kind == "m" then
      out[#out + 1] = M.t(lang, "src_mission", s.name)
    elseif s.kind == "d" then
      out[#out + 1] = M.t(lang, "src_decision", s.name)
    else
      out[#out + 1] = M.t(lang, "src_event_short", s.name)
    end
  end
  return table.concat(out, M.t(lang, "sep"))
end

-- ---------------------------------------------------------------------------
-- Now: held permanent / timed modifiers and current stat values
-- ---------------------------------------------------------------------------
function M.held_map(catalog, named)
  local held = {}
  for _, m in ipairs(named or {}) do
    if m.key and catalog.mods[m.key] then
      held[m.key] = { key = m.key, expires = m.expires, entry = catalog.mods[m.key] }
    end
  end
  return held
end

function M.held_counts(held)
  local perm, timed = 0, 0
  for _, h in pairs(held or {}) do
    if h.expires == nil then perm = perm + 1 else timed = timed + 1 end
  end
  return perm, timed
end

function M.now_rows(catalog, core, lang, held, filter)
  local rows = {}
  for key, h in pairs(held or {}) do
    local e = h.entry
    local cat = e.cat or "other"
    if not filter or filter == "all" or filter == cat then
      rows[#rows + 1] = {
        key = key,
        name = M.nm(e, lang),
        fx_short = M.fx_summary(e.fx, core, lang, 2),
        src_short = M.src_text(e, catalog, lang),
        expires = h.expires,
        permanent = h.expires == nil,
        cat = cat,
        entry = e,
      }
    end
  end
  table.sort(rows, function(a, b)
    if a.permanent ~= b.permanent then return a.permanent end
    return a.key < b.key
  end)
  return rows
end

function M.stats_rows(core, lang, values)
  local rows = {}
  for _, st in ipairs(core.stats or {}) do
    local v = values and values[st.key] or nil
    rows[#rows + 1] = {
      id = st.id,
      key = st.key,
      name = M.nm(st, lang),
      value = v,
      text = v ~= nil and M.fmt_val(st.unit, v, true) or M.t(lang, "dash"),
    }
  end
  return rows
end

-- ---------------------------------------------------------------------------
-- Chances: missions and decisions available now or nearly
-- ---------------------------------------------------------------------------
local RES = {
  permanent_claim = { zh = "永久宣称", en = "Permanent Claims" },
  claim = { zh = "宣称", en = "Claims" },
  prestige = { zh = "威望", en = "Prestige" },
  adm_power = { zh = "行政点数", en = "ADM" },
  dip_power = { zh = "外交点数", en = "DIP" },
  mil_power = { zh = "军事点数", en = "MIL" },
  mercantilism = { zh = "重商主义", en = "Mercantilism" },
  free_idea_group = { zh = "免费理念组", en = "Free Idea Group" },
  reform = { zh = "改革进度", en = "Reform Progress" },
  casus_belli = { zh = "宣战理由", en = "Casus Belli" },
  stability = { zh = "稳定度", en = "Stability" },
  government = { zh = "政体", en = "Government" },
  army_tradition = { zh = "陆军传统", en = "Army Tradition" },
  treasury = { zh = "金币", en = "Treasury" },
  legitimacy = { zh = "正统性", en = "Legitimacy" },
  navy_tradition = { zh = "海军传统", en = "Navy Tradition" },
  core = { zh = "核心", en = "Core" },
  ruler_modifier = { zh = "统治者修正", en = "Ruler Modifier" },
  ruler_personality = { zh = "统治者特质", en = "Ruler Personality" },
  accepted_culture = { zh = "接纳文化", en = "Accepted Culture" },
  splendor = { zh = "辉煌点数", en = "Splendor" },
  devotion = { zh = "虔诚度", en = "Devotion" },
  republican_tradition = { zh = "共和传统", en = "Republican Tradition" },
  government_power = { zh = "政府点数", en = "Government Power" },
  manpower = { zh = "人力", en = "Manpower" },
  absolutism = { zh = "专制度", en = "Absolutism" },
  horde_unity = { zh = "部落团结", en = "Horde Unity" },
  meritocracy = { zh = "贤能值", en = "Meritocracy" },
  revolutionary_zeal = { zh = "革命热情", en = "Revolutionary Zeal" },
  heir_personality = { zh = "继承人特质", en = "Heir Personality" },
}

function M.res_name(k, lang)
  local e = RES[k]
  if e then return M.nm(e, lang) end
  return k
end

local function dedupe_temp(temp)
  local out, seen = {}, {}
  for _, t in ipairs(temp or {}) do
    if not seen[t[1]] then
      seen[t[1]] = true
      out[#out + 1] = { key = t[1], days = t[2] }
    end
  end
  return out
end

local function res_names(cat, lang)
  local out = {}
  for k in pairs(cat.res or {}) do out[#out + 1] = M.res_name(k, lang) end
  table.sort(out)
  return out
end

local function opp_row(catalog, core, lang, kind, key, name, cat, can, reasons)
  local perm = cat.perm or {}
  local parts = {}
  if #perm > 0 then
    local names = {}
    for i = 1, math.min(#perm, 2) do
      local me = catalog.mods[perm[i]] or { zh = perm[i], en = perm[i] }
      names[#names + 1] = M.nm(me, lang)
    end
    local s = table.concat(names, M.t(lang, "list_sep"))
    if #perm > 2 then s = s .. M.t(lang, "more", #perm - 2) end
    parts[#parts + 1] = M.t(lang, "perm_tag", s)
  end
  local target = cat.form or (cat.chg and cat.chg[1])
  if target then
    parts[#parts + 1] = M.t(lang, "form_tag", M.tag_name(catalog, target, lang))
  end
  local temps = dedupe_temp(cat.temp)
  if #temps > 0 then parts[#parts + 1] = M.t(lang, "temp_tag", #temps) end
  local rn = res_names(cat, lang)
  if #rn > 0 then parts[#parts + 1] = M.t(lang, "res_tag", table.concat(rn, M.t(lang, "list_sep"))) end
  local status
  if can then
    status = M.t(lang, kind == "m" and "st_can_m" or "st_can_d")
  else
    status = M.t(lang, "st_miss", #reasons)
  end
  local tier = (#perm > 0 or target or #temps > 0) and 0 or 1
  return {
    kind = kind,
    key = key,
    name = name,
    reward = table.concat(parts, M.t(lang, "sep")),
    status = status,
    can = can,
    missing = #reasons,
    reasons = reasons,
    tier = tier,
    nperm = #perm,
    cat = cat,
  }
end

local function opp_cmp(a, b)
  if a.tier ~= b.tier then return a.tier < b.tier end
  if a.can ~= b.can then return a.can end
  if a.missing ~= b.missing then return a.missing < b.missing end
  if a.nperm ~= b.nperm then return a.nperm > b.nperm end
  if a.name ~= b.name then return a.name < b.name end
  return a.key < b.key
end

-- Name of a catalogue entry in the mod's language, falling back to the name
-- the game itself gives (localised by the game's own language).
local function entry_name(entry, game_name, lang)
  local nm = entry and M.nm(entry, lang) or "?"
  if nm ~= "?" then return nm end
  return game_name or "?"
end

function M.opps(catalog, core, lang, missions, decisions)
  local rows = {}
  for _, m in ipairs(missions or {}) do
    local cat = m.mission and catalog.missions[m.mission]
    if cat and not m.completed then
      rows[#rows + 1] = opp_row(catalog, core, lang, "m", m.mission, entry_name(cat, m.name, lang), cat,
        m.can == true, m.reasons or {})
    end
  end
  for _, d in ipairs(decisions or {}) do
    local cat = d.decision and catalog.decisions[d.decision]
    if cat and (cat.form or (cat.perm and #cat.perm > 0) or (cat.temp and #cat.temp > 0)) then
      rows[#rows + 1] = opp_row(catalog, core, lang, "d", d.decision, entry_name(cat, d.name, lang), cat,
        d.can == true, d.reasons or {})
    end
  end
  table.sort(rows, opp_cmp)
  return rows
end

function M.opp_counts(rows)
  local ready, near, rest = 0, 0, 0
  for _, r in ipairs(rows or {}) do
    if r.can then ready = ready + 1
    elseif r.missing <= 2 then near = near + 1
    else rest = rest + 1 end
  end
  return ready, near, rest
end

function M.opp_detail(row, catalog, core, lang, held)
  local cat = row.cat or {}
  local lines = {}
  lines[#lines + 1] = M.t(lang, row.kind == "m" and "kind_m" or "kind_d") .. " · " .. row.status
  if row.can then
    lines[#lines + 1] = M.t(lang, row.kind == "m" and "can_now_m" or "can_now_d")
  elseif #row.reasons > 0 then
    lines[#lines + 1] = M.t(lang, "why_head")
    for _, r in ipairs(row.reasons) do lines[#lines + 1] = "• " .. tostring(r) end
  else
    lines[#lines + 1] = M.t(lang, "why_none")
  end
  local perm = cat.perm or {}
  if #perm > 0 then
    lines[#lines + 1] = M.t(lang, "perm_head")
    for _, pk in ipairs(perm) do
      local me = catalog.mods[pk]
      local nm = me and M.nm(me, lang) or pk
      local fx = me and me.fx
      local mark = (held and held[pk]) and M.t(lang, "held_mark") or ""
      lines[#lines + 1] = "• " .. nm .. mark .. M.t(lang, "colon") .. M.fx_summary(fx, core, lang, 4)
    end
  end
  local temps = dedupe_temp(cat.temp)
  if #temps > 0 then
    lines[#lines + 1] = M.t(lang, "temp_head")
    for i = 1, math.min(#temps, 6) do
      local t = temps[i]
      local te = catalog.tmods and catalog.tmods[t.key]
      local nm = te and M.nm(te, lang) or t.key
      lines[#lines + 1] = "• " .. nm .. "（" .. M.t(lang, "days", t.days) .. "）"
    end
    if #temps > 6 then lines[#lines + 1] = "• " .. M.t(lang, "more_items", #temps - 6) end
  end
  local rn = res_names(cat, lang)
  if #rn > 0 then
    lines[#lines + 1] = M.t(lang, "res_head") .. table.concat(rn, M.t(lang, "list_sep"))
  end
  local target = cat.form or (cat.chg and cat.chg[1])
  if target then
    lines[#lines + 1] = M.t(lang, "form_head_one", M.tag_name(catalog, target, lang) .. "（" .. target .. "）")
    local te = catalog.tags and catalog.tags[target]
    if te and te.egt == 1 then lines[#lines + 1] = M.t(lang, "egt_note") end
  end
  if cat.req and #cat.req > 0 then
    local names = {}
    for _, rk in ipairs(cat.req) do
      local re = catalog.missions[rk]
      names[#names + 1] = re and M.nm(re, lang) or rk
    end
    lines[#lines + 1] = M.t(lang, "prereq_head") .. table.concat(names, M.t(lang, "list_sep"))
  end
  return { title = row.name, lines = lines }
end

-- ---------------------------------------------------------------------------
-- Route: stations, formation requirements, per-tag permanent rewards
-- ---------------------------------------------------------------------------
function M.tag_index(catalog)
  local idx = { missions = {}, decisions = {} }
  for k, e in pairs(catalog.missions or {}) do
    if e.perm and #e.perm > 0 then
      for _, t in ipairs(e.tags or {}) do
        local l = idx.missions[t]
        if not l then l = {}; idx.missions[t] = l end
        l[#l + 1] = k
      end
    end
  end
  for k, e in pairs(catalog.decisions or {}) do
    if e.perm and #e.perm > 0 then
      for _, t in ipairs(e.tags or {}) do
        local l = idx.decisions[t]
        if not l then l = {}; idx.decisions[t] = l end
        l[#l + 1] = k
      end
    end
  end
  for _, l in pairs(idx.missions) do table.sort(l) end
  for _, l in pairs(idx.decisions) do table.sort(l) end
  return idx
end

local function taglist(catalog, tags, lang, limit)
  local out = {}
  limit = limit or 3
  for i = 1, math.min(#tags, limit) do out[#out + 1] = M.tag_name(catalog, tags[i], lang) end
  local s = table.concat(out, M.t(lang, "list_sep"))
  if #tags > limit then s = s .. M.t(lang, "more", #tags - limit) end
  return s
end

local function names_of(core, req, field, lang)
  local out = {}
  for _, k in ipairs(req[field] or {}) do
    out[#out + 1] = M.pair(core.reqnames and core.reqnames[k], lang, k)
  end
  return table.concat(out, M.t(lang, "list_sep"))
end

-- Short one-line requirement summary.
function M.req_short(req, catalog, core, lang, max_parts)
  req = req or {}
  max_parts = max_parts or 4
  local parts = {}
  local function add(s) if s and s ~= "" then parts[#parts + 1] = s end end
  if #(req.cultures or {}) > 0 then add(M.t(lang, "req_culture", names_of(core, req, "cultures", lang))) end
  if #(req.cgroups or {}) > 0 then add(M.t(lang, "req_cgroup", names_of(core, req, "cgroups", lang))) end
  if #(req.religions or {}) > 0 then add(M.t(lang, "req_religion", names_of(core, req, "religions", lang))) end
  if #(req.rgroups or {}) > 0 then add(M.t(lang, "req_rgroup", names_of(core, req, "rgroups", lang))) end
  local tech = req.tech or {}
  if tech.adm_tech then add(M.t(lang, "tech_adm", M.fmt_num(tech.adm_tech))) end
  if tech.dip_tech then add(M.t(lang, "tech_dip", M.fmt_num(tech.dip_tech))) end
  if tech.mil_tech then add(M.t(lang, "tech_mil", M.fmt_num(tech.mil_tech))) end
  if #(req.own or {}) > 0 then add(M.t(lang, "req_own", #req.own)) end
  if #(req.core or {}) > 0 then add(M.t(lang, "req_core", #req.core)) end
  for _, rg in ipairs(req.regions or {}) do
    if not rg.neg then
      if rg.region and rg.region ~= "" then
        add(M.t(lang, "req_region_named", rg.v or 0, M.pair(core.reqnames and core.reqnames[rg.region], lang, rg.region)))
      else
        add(M.t(lang, "req_region_plain", rg.v or 0))
      end
    end
  end
  if req.cities then add(M.t(lang, "req_cities", req.cities)) end
  if #(req.need_tags or {}) > 0 then add(M.t(lang, "req_need", taglist(catalog, req.need_tags, lang, 3))) end
  if #(req.not_tags or {}) > 0 then add(M.t(lang, "req_not", taglist(catalog, req.not_tags, lang, 3))) end
  if #parts == 0 then return M.t(lang, "dash") end
  if #parts > max_parts then
    local head = {}
    for i = 1, max_parts do head[#head + 1] = parts[i] end
    return table.concat(head, " · ") .. M.t(lang, "more", #parts - max_parts)
  end
  return table.concat(parts, " · ")
end

-- Full requirement lines for a detail pop-up.
function M.req_lines(req, catalog, core, lang)
  req = req or {}
  local lines = {}
  local function add(s) if s and s ~= "" then lines[#lines + 1] = "• " .. s end end
  if #(req.cultures or {}) > 0 then add(M.t(lang, "req_culture", names_of(core, req, "cultures", lang))) end
  if #(req.cgroups or {}) > 0 then add(M.t(lang, "req_cgroup", names_of(core, req, "cgroups", lang))) end
  if #(req.religions or {}) > 0 then add(M.t(lang, "req_religion", names_of(core, req, "religions", lang))) end
  if #(req.rgroups or {}) > 0 then add(M.t(lang, "req_rgroup", names_of(core, req, "rgroups", lang))) end
  local tech = req.tech or {}
  local tl = {}
  if tech.adm_tech then tl[#tl + 1] = M.t(lang, "tech_adm", M.fmt_num(tech.adm_tech)) end
  if tech.dip_tech then tl[#tl + 1] = M.t(lang, "tech_dip", M.fmt_num(tech.dip_tech)) end
  if tech.mil_tech then tl[#tl + 1] = M.t(lang, "tech_mil", M.fmt_num(tech.mil_tech)) end
  if #tl > 0 then add(M.t(lang, "req_detail_tech", table.concat(tl, M.t(lang, "list_sep")))) end
  local function provs(ids)
    local out = {}
    for i = 1, math.min(#ids, 12) do
      local id = tostring(ids[i])
      out[#out + 1] = M.pair(core.provnames and core.provnames[id], lang, id)
    end
    if #ids > 12 then out[#out + 1] = M.t(lang, "more_items", #ids - 12) end
    return table.concat(out, M.t(lang, "list_sep"))
  end
  if #(req.own or {}) > 0 then add(M.t(lang, "req_detail_own", provs(req.own))) end
  if #(req.core or {}) > 0 then add(M.t(lang, "req_detail_core", provs(req.core))) end
  local rl = {}
  for _, rg in ipairs(req.regions or {}) do
    if not rg.neg then
      if rg.region and rg.region ~= "" then
        rl[#rl + 1] = M.t(lang, "req_region_named", rg.v or 0, M.pair(core.reqnames and core.reqnames[rg.region], lang, rg.region))
      else
        rl[#rl + 1] = M.t(lang, "req_region_plain", rg.v or 0)
      end
    end
  end
  if #rl > 0 then add(M.t(lang, "req_detail_region", table.concat(rl, M.t(lang, "list_sep")))) end
  if req.cities then add(M.t(lang, "req_cities", req.cities)) end
  if #(req.need_tags or {}) > 0 then add(M.t(lang, "req_need", taglist(catalog, req.need_tags, lang, 6))) end
  if #(req.not_tags or {}) > 0 then add(M.t(lang, "req_not", taglist(catalog, req.not_tags, lang, 6))) end
  return lines
end

-- The formation decision for tag that fits the tag we come from.
function M.pick_formable(catalog, tag, from_tag)
  local list = catalog.formables and catalog.formables[tag]
  if not list or #list == 0 then return nil end
  local function has_need(f, ft)
    local nt = (f.req and f.req.need_tags) or {}
    for _, x in ipairs(nt) do if x == ft then return true end end
    return false
  end
  local function rich(f)
    local r = f.req or {}
    return (#(r.cultures or {}) + #(r.religions or {}) + #(r.rgroups or {}) + #(r.cgroups or {}) > 0)
  end
  if from_tag then
    local generic
    for _, f in ipairs(list) do
      local nt = (f.req and f.req.need_tags) or {}
      if #nt > 0 and has_need(f, from_tag) then return f end
      if #nt == 0 and not generic then generic = f end
    end
    for _, f in ipairs(list) do
      local nt = (f.req and f.req.need_tags) or {}
      if #nt == 0 and rich(f) then return f end
    end
    if generic then return generic end
    return list[1]
  end
  for _, f in ipairs(list) do
    if rich(f) then return f end
  end
  return list[1]
end

function M.route_rows(route, catalog, core, lang, cur_tag, idx)
  local rows = {}
  local cur_idx = nil
  local tags = route.tags or {}
  for i, t in ipairs(tags) do if t == cur_tag then cur_idx = i end end
  for i, t in ipairs(tags) do
    local tn = catalog.tags and catalog.tags[t] or {}
    local status
    if cur_idx then
      if i == cur_idx then status = M.t(lang, "st_cur")
      elseif i < cur_idx then status = M.t(lang, "st_passed")
      elseif i == cur_idx + 1 then status = M.t(lang, "st_next")
      else status = M.t(lang, "st_later") end
    else
      if i == 1 then status = M.t(lang, "st_start") else status = M.t(lang, "st_later") end
    end
    local from_tag = i > 1 and tags[i - 1] or nil
    local form = M.pick_formable(catalog, t, from_tag)
    local nm_m = idx and idx.missions[t] or {}
    local nm_d = idx and idx.decisions[t] or {}
    local bench
    if #nm_d > 0 then
      bench = M.t(lang, "bench_plus", #nm_m, #nm_d)
    else
      bench = M.t(lang, "bench", #nm_m)
    end
    rows[#rows + 1] = {
      idx = i, tag = t, name = t ~= "" and M.tag_name(catalog, t, lang) or t,
      egt = tn.egt == 1,
      status = status,
      cur = (i == cur_idx),
      bench = bench,
      nperm = #nm_m + #nm_d,
      req_short = form and M.req_short(form.req, catalog, core, lang) or M.t(lang, "form_none_short"),
      form = form,
      ntags = #tags,
    }
  end
  return rows, cur_idx
end

function M.route_hint(lang, route)
  local txt = M.nm(route, lang) .. "\n" .. (route[lang == "zh" and "note_zh" or "note_en"] or "")
  return txt
end

function M.route_detail(row, catalog, core, lang, idx, cur_tag, held)
  local lines = {}
  local tn = catalog.tags and catalog.tags[row.tag] or {}
  lines[#lines + 1] = row.status .. (row.egt and (" · " .. M.t(lang, "egt_note")) or "")
  local form = row.form
  if form then
    lines[#lines + 1] = M.t(lang, "form_head", form[lang == "zh" and "zh" or "en"] or form.decision)
    for _, l in ipairs(M.req_lines(form.req, catalog, core, lang)) do lines[#lines + 1] = l end
  else
    lines[#lines + 1] = M.t(lang, "form_none")
  end
  if tn.ni then
    lines[#lines + 1] = M.t(lang, "ni_head") .. M.fx_summary(tn.ni, core, lang, 5)
  end
  local ms = idx and idx.missions[row.tag] or {}
  if #ms > 0 then
    lines[#lines + 1] = M.t(lang, "mis_head")
    for i = 1, math.min(#ms, 10) do
      local me = catalog.missions[ms[i]]
      local nm = me and M.nm(me, lang) or ms[i]
      local perm = me and me.perm or {}
      local pn = {}
      for j = 1, math.min(#perm, 2) do
        local pm = catalog.mods[perm[j]]
        pn[#pn + 1] = pm and M.nm(pm, lang) or perm[j]
      end
      local more = ""
      if held then
        local have = 0
        for _, pk in ipairs(perm) do if held[pk] then have = have + 1 end end
        if have > 0 then more = M.t(lang, "held_mark") end
      end
      lines[#lines + 1] = "• " .. nm .. " → " .. table.concat(pn, M.t(lang, "list_sep")) .. more
    end
    if #ms > 10 then lines[#lines + 1] = "• " .. M.t(lang, "more_items", #ms - 10) end
  elseif #(idx and idx.decisions[row.tag] or {}) == 0 then
    lines[#lines + 1] = M.t(lang, "mis_none")
  end
  local ds = idx and idx.decisions[row.tag] or {}
  if #ds > 0 then
    lines[#lines + 1] = M.t(lang, "dec_head")
    for i = 1, math.min(#ds, 6) do
      local de = catalog.decisions[ds[i]]
      lines[#lines + 1] = "• " .. (de and M.nm(de, lang) or ds[i])
    end
  end
  return { title = M.tag_name(catalog, row.tag, lang) .. "（" .. row.tag .. "）", lines = lines }
end

-- ---------------------------------------------------------------------------
-- Goal: candidates for a stat and their availability
-- ---------------------------------------------------------------------------
local KIND_KEY = {
  mod = "sk_mod", policy = "sk_policy", reform = "sk_reform", idea = "sk_idea", ideabonus = "sk_ideabonus",
  age = "sk_age", priv = "sk_priv", trig = "sk_trig", monument = "sk_mon", ni = "sk_ni",
}

function M.kind_label(lang, kind)
  return M.t(lang, KIND_KEY[kind] or "sk_mod")
end

local function add_cand(list, c)
  if c.delta and c.delta ~= 0 then list[#list + 1] = c end
end

-- Raw list of everything that moves stat_key (any direction).
function M.goal_candidates(catalog, systems, core, stat_key, lang)
  local out = {}
  local key = stat_key
  for mk, e in pairs(catalog.mods or {}) do
    local d = e.fx and e.fx[key]
    if d and d ~= 0 then
      add_cand(out, { kind = "mod", key = mk, name = M.nm(e, lang), delta = d, entry = e })
    end
  end
  local sys = systems or {}
  for pk, e in pairs(sys.policies or {}) do
    local d = e.fx and e.fx[key]
    if d and d ~= 0 then add_cand(out, { kind = "policy", key = pk, name = M.nm(e, lang), delta = d }) end
  end
  for rk, e in pairs(sys.reforms or {}) do
    local d = e.fx and e.fx[key]
    if d and d ~= 0 then add_cand(out, { kind = "reform", key = rk, name = M.nm(e, lang), delta = d }) end
  end
  for gk, g in pairs(sys.idea_groups or {}) do
    local gn = M.nm(g, lang)
    local bd = g.bonus and g.bonus[key]
    if bd and bd ~= 0 then
      add_cand(out, { kind = "ideabonus", key = gk, name = gn, delta = bd })
    end
    for i, idea in ipairs(g.ideas or {}) do
      local d = idea.fx and idea.fx[key]
      if d and d ~= 0 then
        add_cand(out, { kind = "idea", key = gk, idx = i, name = gn .. " · " .. M.nm(idea, lang), delta = d })
      end
    end
  end
  for ak, a in pairs(sys.ages or {}) do
    for bk, ab in pairs(a.abilities or {}) do
      local d = ab.fx and ab.fx[key]
      if d and d ~= 0 then
        add_cand(out, { kind = "age", key = bk, name = M.nm(ab, lang), delta = d, age = ak })
      end
    end
  end
  for pk, e in pairs(sys.privileges or {}) do
    local d = e.fx and e.fx[key]
    if d and d ~= 0 then add_cand(out, { kind = "priv", key = pk, name = M.nm(e, lang), delta = d }) end
  end
  for tk, e in pairs(sys.triggered or {}) do
    local d = e.fx and e.fx[key]
    if d and d ~= 0 then add_cand(out, { kind = "trig", key = tk, name = M.nm(e, lang), delta = d }) end
  end
  for mk, e in pairs(sys.monuments or {}) do
    local tiers = e.tiers or {}
    local tier_names = {}
    for tn in pairs(tiers) do tier_names[#tier_names + 1] = tn end
    table.sort(tier_names)
    local best
    for _, tn in ipairs(tier_names) do
      local d = tiers[tn] and tiers[tn][key]
      if d and d ~= 0 then best = { tn = tn, d = d } end
    end
    if best then
      add_cand(out, { kind = "monument", key = mk, name = M.nm(e, lang), delta = best.d, tier = best.tn })
    end
  end
  for tag, te in pairs(catalog.tags or {}) do
    local d = te.ni and te.ni[key]
    if d and d ~= 0 then add_cand(out, { kind = "ni", key = tag, name = M.nm(te, lang), delta = d, tag = tag }) end
  end
  return out
end

-- Availability of one candidate.
-- Returns rank (0 held/active, 1 current mission/decision, 2 available now, 3 needs a tag switch / other), short label, detail.
local function availability(c, ctx)
  local lang = ctx.lang
  local extras = ctx.extras
  if extras == false then extras = nil end
  local kind = c.kind
  if kind == "mod" then
    if ctx.held and ctx.held[c.key] then
      return 0, M.t(lang, "rank_held"), M.t(lang, "src_mod", c.name)
    end
    local e = c.entry or {}
    local best_pri, best_detail, best_st = nil, nil, nil
    local tags = {}
    local saw_event = nil
    for _, s in ipairs(e.src or {}) do
      if s.t == "m" then
        local live = ctx.live_m and ctx.live_m[s.id]
        if live and not live.completed then
          local miss = #(live.reasons or {})
          local st = live.can and M.t(lang, "st_can_m") or M.t(lang, "st_miss", miss)
          local pri = (live.can and 0 or 1) * 100 + miss
          if not best_pri or pri < best_pri then
            best_pri = pri
            best_st = M.t(lang, "rank_mission")
            best_detail = M.t(lang, "src_mission_live", entry_name(ctx.catalog.missions[s.id], live.name or s.id, lang), st)
          end
        end
      elseif s.t == "d" then
        local live = ctx.live_d and ctx.live_d[s.id]
        if live then
          local miss = #(live.reasons or {})
          local st = live.can and M.t(lang, "st_can_d") or M.t(lang, "st_miss", miss)
          local pri = (live.can and 0 or 1) * 100 + miss
          if not best_pri or pri < best_pri then
            best_pri = pri
            best_st = M.t(lang, "rank_decision")
            best_detail = M.t(lang, "src_decision_live", entry_name(ctx.catalog.decisions[s.id], live.name or s.id, lang), st)
          end
        end
      else
        saw_event = s.id
      end
      for _, t in ipairs(s.tags or {}) do tags[#tags + 1] = t end
    end
    if best_st then return 1, best_st, best_detail end
    local seen, uniq = {}, {}
    for _, t in ipairs(tags) do
      if not seen[t] then seen[t] = true; uniq[#uniq + 1] = t end
    end
    if #uniq > 0 then
      local names = {}
      for i = 1, math.min(#uniq, 3) do names[#names + 1] = M.tag_name(ctx.catalog, uniq[i], lang) end
      local s = table.concat(names, M.t(lang, "list_sep"))
      if #uniq > 3 then s = s .. M.t(lang, "more", #uniq - 3) end
      return 3, M.t(lang, "rank_need"), M.t(lang, "src_taglist", s)
    end
    if saw_event then
      return 3, M.t(lang, "rank_other"), M.t(lang, "src_event", tostring(saw_event))
    end
    return 3, M.t(lang, "rank_other"), M.t(lang, "src_other")
  elseif kind == "ni" then
    if c.tag == ctx.cur_tag then
      return 0, M.t(lang, "rank_active"), M.t(lang, "src_ni_cur")
    end
    return 3, M.t(lang, "rank_need"), M.t(lang, "src_ni_tag", c.name)
  elseif kind == "policy" then
    local ex = extras and extras.policies and extras.policies[c.key]
    if ex and ex.enabled then return 0, M.t(lang, "rank_active"), M.t(lang, "src_policy_on", c.name) end
    if ex then return 2, M.t(lang, "rank_sys"), M.t(lang, "src_policy_off", c.name) end
    if extras == nil then return 2, M.t(lang, "rank_sys"), M.t(lang, "src_sys_generic") end
    return 3, M.t(lang, "rank_other"), M.t(lang, "src_policy_locked", c.name)
  elseif kind == "reform" then
    local ex = extras and extras.reforms and extras.reforms[c.key]
    if ex and ex.adopted then return 0, M.t(lang, "rank_active"), M.t(lang, "src_reform_adopted", c.name) end
    if ex then return 2, M.t(lang, "rank_sys"), M.t(lang, "src_reform_avail", c.name) end
    if extras == nil then return 2, M.t(lang, "rank_sys"), M.t(lang, "src_sys_generic") end
    return 3, M.t(lang, "rank_other"), M.t(lang, "src_reform_locked", c.name)
  elseif kind == "idea" or kind == "ideabonus" then
    local ex = extras and extras.ideas and extras.ideas[c.key]
    if ex and ex.taken then
      local all = ex.of and ex.ideas and ex.ideas >= ex.of
      if kind == "ideabonus" then
        if all then return 0, M.t(lang, "rank_active"), M.t(lang, "src_ideas_taken", c.name) end
        return 2, M.t(lang, "rank_sys"), M.t(lang, "src_ideas_taken", c.name) .. "（" .. ex.ideas .. "/" .. ex.of .. "）"
      end
      if c.idx and ex.ideas and c.idx <= ex.ideas then
        return 0, M.t(lang, "rank_active"), M.t(lang, "src_idea_taken", c.name, ex.ideas, ex.of)
      end
      return 2, M.t(lang, "rank_sys"), M.t(lang, "src_idea_avail", c.name, ex.ideas or 0, ex.of or 0)
    end
    if extras == nil then return 2, M.t(lang, "rank_sys"), M.t(lang, "src_sys_generic") end
    if ex then
      return 2, M.t(lang, "rank_sys"), M.t(lang, "src_ideas_avail", c.name)
    end
    return 3, M.t(lang, "rank_other"), M.t(lang, "src_ideas_locked", c.name)
  elseif kind == "age" then
    local ex = extras and extras.abilities and extras.abilities[c.key]
    if ex and ex.taken then return 0, M.t(lang, "rank_active"), M.t(lang, "src_age_taken", c.name) end
    if extras == nil then return 2, M.t(lang, "rank_sys"), M.t(lang, "src_sys_generic") end
    if extras.age and c.age == extras.age then
      return 2, M.t(lang, "rank_sys"), M.t(lang, "src_age_now", c.name)
    end
    return 3, M.t(lang, "rank_other"), M.t(lang, "src_age_other", c.name)
  elseif kind == "priv" then
    local ex = extras and extras.privs and extras.privs[c.key]
    if ex and ex.granted then return 0, M.t(lang, "rank_active"), M.t(lang, "src_priv_on", c.name) end
    if ex or extras == nil then return 2, M.t(lang, "rank_sys"), M.t(lang, "src_priv_off", c.name) end
    return 3, M.t(lang, "rank_other"), M.t(lang, "src_priv_off", c.name)
  elseif kind == "trig" then
    return 2, M.t(lang, "rank_sys"), M.t(lang, "src_trig", c.name)
  elseif kind == "monument" then
    return 2, M.t(lang, "rank_sys"), M.t(lang, "src_mon", c.name)
  end
  return 3, M.t(lang, "rank_other"), M.t(lang, "src_other")
end

-- ctx: catalog, systems, core, lang, tpl, stat, current, held, live_m, live_d, extras, cur_tag, raw
function M.goal_view(ctx)
  local lang, core, stat, tpl = ctx.lang, ctx.core, ctx.stat, ctx.tpl
  local dir = stat and stat.dir or 1
  local unit = stat and stat.unit or "pct"
  local raw = ctx.raw or M.goal_candidates(ctx.catalog, ctx.systems, core, stat.key, lang)
  local rows = {}
  for _, c in ipairs(raw) do
    local benefit = dir * c.delta
    if benefit > 0 then
      local rank, av, avd = availability(c, ctx)
      rows[#rows + 1] = {
        cand = c, kind = c.kind, name = c.name, delta = c.delta, benefit = benefit,
        val = M.fmt_val(unit, c.delta, true), rank = rank, av = av, avd = avd,
      }
    end
  end
  table.sort(rows, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.benefit ~= b.benefit then return a.benefit > b.benefit end
    if a.name ~= b.name then return a.name < b.name end
    return tostring(a.cand.key) < tostring(b.cand.key)
  end)
  local gain = 0
  for _, r in ipairs(rows) do
    if r.rank == 1 or r.rank == 2 then gain = gain + r.benefit end
  end
  local cur = ctx.current
  local out = {
    rows = rows, gain = gain, dir = dir, unit = unit,
    target = tpl.target, cur = cur, n = #rows,
  }
  if cur then
    local diff = tpl.target - cur
    if dir * diff <= 0 then
      out.reached = true
      out.rem = nil
    else
      out.reached = false
      out.rem = diff
    end
    local reach = cur + dir * gain
    out.reach = reach
    local diff2 = tpl.target - reach
    if dir * diff2 <= 0 then
      out.left = nil
    else
      out.left = diff2
    end
  end
  return out
end

function M.goal_title(lang, i, total, tpl)
  return M.t(lang, "goal_head", i, total, M.nm(tpl, lang), tpl[lang == "zh" and "desc_zh" or "desc_en"] or "")
end

function M.goal_hint(lang, stat, view)
  local unit = view.unit
  local function fv(v) return M.fmt_val(unit, v, true) end
  local lines = {}
  if not view.cur then
    lines[#lines + 1] = M.t(lang, "goal_vals", M.t(lang, "dash"), fv(view.target), M.t(lang, "dash"))
  elseif view.reached then
    lines[#lines + 1] = M.t(lang, "goal_done", fv(view.cur), fv(view.target))
  else
    lines[#lines + 1] = M.t(lang, "goal_vals", fv(view.cur), fv(view.target), fv(view.rem))
  end
  if view.cur then
    local tail
    if view.reached then
      tail = M.t(lang, "goal_gain_ok")
    elseif view.left then
      tail = M.t(lang, "goal_gain_left", fv(view.left))
    else
      tail = M.t(lang, "goal_gain_ok")
    end
    lines[#lines + 1] = M.t(lang, "goal_gain", fv(view.dir * view.gain), fv(view.reach), tail)
  else
    lines[#lines + 1] = M.t(lang, "goal_unknown")
  end
  if #view.rows == 0 then lines[#lines + 1] = M.t(lang, "goal_none") end
  return table.concat(lines, "\n")
end

function M.goal_detail(row, ctx)
  local lang, core, stat = ctx.lang, ctx.core, ctx.stat
  local c = row.cand
  local lines = {}
  lines[#lines + 1] = M.kind_label(lang, c.kind) .. (row.av and (" · " .. row.av) or "")
  lines[#lines + 1] = M.t(lang, "effect_on", M.nm(stat, lang), M.fmt_val(stat.unit, c.delta, true))
  if row.avd then lines[#lines + 1] = row.avd end
  if c.kind == "mod" then
    local e = c.entry or {}
    for _, l in ipairs(M.fx_lines(e.fx, core, lang)) do lines[#lines + 1] = l end
    for _, s in ipairs(M.src_list(e, ctx.catalog, lang)) do
      local label
      if s.kind == "m" then
        label = M.t(lang, "src_mission", s.name)
      elseif s.kind == "d" then
        label = M.t(lang, "src_decision", s.name)
      else
        label = M.t(lang, "src_event", s.name)
      end
      lines[#lines + 1] = "• " .. label
    end
    if e.rm and e.rm > 0 then lines[#lines + 1] = M.t(lang, "rm_note", e.rm) end
  else
    local how = "how_" .. (c.kind == "ideabonus" and "ideabonus" or c.kind)
    if c.kind == "idea" or c.kind == "ideabonus" then how = c.kind == "idea" and "how_idea" or "how_ideabonus" end
    if c.kind == "ni" or c.kind == "mod" then how = "how_" .. c.kind end
    local txt = M.t(lang, how)
    if txt ~= how then lines[#lines + 1] = txt end
  end
  return { title = c.name, lines = lines }
end

-- Count helper used by tests and summaries.
function M.count_rows(rows, pred)
  local n = 0
  for _, r in ipairs(rows or {}) do if pred(r) then n = n + 1 end end
  return n
end

-- ===========================================================================
-- v0.1 redesign: categories, trigger atoms, tooltips, custom route, browse
-- ===========================================================================

local NEWP = {
  hdr_route = { zh = "猴戏规划器 · 路线 · {1}（{2}）", en = "Tag Switch Planner · Route · {1} ({2})" },
  hdr_browse = { zh = "猴戏规划器 · 浏览 · 1.37.5 全量目录", en = "Tag Switch Planner · Browse · 1.37.5 catalogue" },

  cat_all = { zh = "全部", en = "All" },
  cat_mil = { zh = "军事", en = "Military" },
  cat_eco = { zh = "经济", en = "Economy" },
  cat_adm = { zh = "行政", en = "Admin" },
  cat_dip = { zh = "外交", en = "Diplomacy" },
  cat_other = { zh = "其他", en = "Other" },

  now_sum_f = { zh = "持有：永久 {1} 项，限时 {2} 项 ｜ 筛选「{3}」：{4} 项。悬停修正或点「详情」看效果与触发来源。", en = "Held: {1} permanent, {2} timed | Filter '{3}': {4}. Hover a modifier or press Details for effects and sources." },
  now_empty_f = { zh = "当前筛选下没有已收录的修正。", en = "No catalogued modifier matches this filter." },
  entry_tip = { zh = "§Y猴戏规划器§!\n打开或关闭规划器。\n当前可触发修正：§Y{1}§! 项", en = "§YTag Switch Planner§!\nOpen or close the planner.\nTriggerable modifiers now: §Y{1}§!" },
  entry_tip_zero = { zh = "§Y猴戏规划器§!\n打开或关闭规划器。\n当前没有可触发的修正。", en = "§YTag Switch Planner§!\nOpen or close the planner.\nNo modifier is triggerable right now." },

  route_sum = { zh = "共 {1} 站 ｜ 沿途永久奖励（目录粗计）：任务 {2} 项、决议 {3} 项", en = "{1} stops | permanent rewards along the route (catalogue count): {2} missions, {3} decisions" },
  custom_hint_step = { zh = "自定义路线 › 第 {1} 站「{2}」（{3} 年）：在右栏点「选取」切换该站要拿的永久修正（✔ 为已选）；「添加变身」挑选下一站。", en = "Custom route > stop {1} '{2}' ({3}): press Pick on the right to toggle permanent modifiers for this stop (✔ = picked); Add tag picks the next stop." },
  custom_hint_add = { zh = "自定义路线 › 为第 {1} 站「{2}」挑选下一站：在右栏点「选取」把目标加到路线末尾（再点「添加变身」可返回修正列表）。", en = "Custom route > pick the next stop after stop {1} '{2}': press Pick on the right to append it (press Add tag again to return to modifiers)." },
  custom_hint_empty = { zh = "自定义路线还是空的：点「重置」以当前国家为起点，再用「添加变身」规划路线。", en = "The custom route is empty: press Reset to start from your country, then Add tag to plan." },
  custom_sum_steps = { zh = "总站数 {1} ｜ 已选修正 {2} 项（去重 {3} 项）", en = "Stops {1} | picked modifiers {2} ({3} unique)" },
  custom_sum_sel = { zh = "第 {1} 站：{2}（{3}）· 年份 {4}", en = "Stop {1}: {2} ({3}) · year {4}" },
  custom_sum_fx = { zh = "已选效果合计：{1}", en = "Combined picked effects: {1}" },
  custom_sum_none = { zh = "尚未选择修正。", en = "No modifier picked yet." },
  custom_sum_addmode = { zh = "右栏正在挑选下一站目标。", en = "Right panel: choosing the next tag." },
  custom_warn_egt = { zh = "⚠ 第 {1} 站 {2} 是终局 tag，之后不能再变身。", en = "! Stop {1} {2} is an end-game tag: no tag switch after it." },
  custom_warn_order = { zh = "⚠ 第 {1} 站「{2}」不能直接从第 {3} 站「{4}」成立，请调整顺序。", en = "! Stop {1} '{2}' cannot be formed directly from stop {3} '{4}'; reorder the stops." },
  custom_warn_order_head = { zh = "⚠ 第 {1} 站「{2}」的前置顺序可能不成立（需先成为 {3}）。", en = "! Stop {1} '{2}' needs {3} first; the order may not work." },
  custom_no_targets = { zh = "该 tag 之后没有可直接成立的变身目标。", en = "No directly formable tag follows this one." },
  custom_no_mods = { zh = "该站在目录里没有收录可拿的永久修正。", en = "No catalogued permanent modifier for this stop." },
  custom_right_mods = { zh = "第 {1} 站「{2}」可拿的永久修正：", en = "Permanent modifiers for stop {1} '{2}':" },
  custom_right_add = { zh = "为第 {1} 站「{2}」挑选下一站：", en = "Pick the next stop after stop {1} '{2}':" },
  custom_step_fmt = { zh = "{1}{2}. {3}（{4}）  {5} · 已选 {6} 项", en = "{1}{2}. {3} ({4})  {5} · {6} picked" },
  custom_step_arrow = { zh = "▶ ", en = "> " },
  custom_step_tip_head = { zh = "{1}（{2}）· 第 {3} 站 · 年份 {4}", en = "{1} ({2}) · stop {3} · year {4}" },
  custom_step_tip_req = { zh = "从上一站 {1} 成立的条件：", en = "Formation from {1}:" },
  custom_step_tip_none = { zh = "起始站。", en = "Starting stop." },
  custom_step_tip_mods = { zh = "已选修正（{1}）：", en = "Picked modifiers ({1}):" },
  custom_step_tip_nomod = { zh = "尚未选修正。", en = "No modifier picked." },
  custom_step_tip_next = { zh = "下一站可选 {1} 个目标。", en = "{1} possible next stops." },
  custom_step_time = { zh = "年份 {1}", en = "year {1}" },

  browse_hint = { zh = "{1} · {2}：{3} 条 ｜ 第 {4}/{5} 页 ｜ 悬停行看效果与触发条件，点「详情」看全文", en = "{1} · {2}: {3} items | page {4}/{5} | hover a row for effects and conditions, Details for the full text" },
  browse_empty = { zh = "该筛选下没有条目。", en = "No entries in this filter." },
  bk_mods = { zh = "永久修正", en = "Permanent Modifiers" },
  bk_missions = { zh = "任务奖励", en = "Mission Rewards" },
  bk_decisions = { zh = "决议", en = "Decisions" },
  bk_ideas = { zh = "理念", en = "Ideas" },
  bk_policies = { zh = "政策", en = "Policies" },
  bk_reforms = { zh = "政体改革", en = "Reforms" },
  bk_ages = { zh = "时代能力", en = "Age Abilities" },
  bk_privileges = { zh = "阶层特权", en = "Estate Privileges" },
  bk_triggered = { zh = "触发修正", en = "Triggered Modifiers" },
  bk_monuments = { zh = "奇观", en = "Monuments" },
  bk_ni = { zh = "国家理念", en = "National Ideas" },
  bk_tmods = { zh = "限时修正", en = "Timed Modifiers" },

  how_mission_tag = { zh = "任务 · {1}", en = "Mission · {1}" },
  how_mission_generic = { zh = "通用任务树", en = "Generic mission tree" },
  how_decision = { zh = "决议", en = "Decision" },
  how_decision_form = { zh = "决议 → 成立{1}", en = "Decision → form {1}" },
  how_policy_req = { zh = "需理念组：{1}", en = "Needs: {1}" },
  how_policy_plain = { zh = "政策", en = "Policy" },
  how_reform_plain = { zh = "政体改革", en = "Government reform" },
  how_age_plain = { zh = "时代能力", en = "Age ability" },
  how_priv_plain = { zh = "阶层特权", en = "Estate privilege" },
  how_trig_plain = { zh = "触发修正", en = "Triggered modifier" },
  how_monument = { zh = "奇观 · 始于 {1}", en = "Monument · from {1}" },
  how_monument_plain = { zh = "奇观", en = "Monument" },
  how_ni = { zh = "{1} 国家理念", en = "National ideas of {1}" },
  how_tmod = { zh = "限时修正（随任务/决议临时获得）", en = "Timed modifier (temporary, from missions/decisions)" },
  how_event_chain = { zh = "事件链触发", en = "event chain" },
  how_idea_bonus = { zh = "点满 {1} 获得", en = "Complete {1}" },
  src_event_named = { zh = "事件：{1}（{2}）", en = "Event: {1} ({2})" },
  prereq_short = { zh = "前置任务 {1} 个", en = "{1} prerequisite missions" },
  cond_head2 = { zh = "触发/满足条件：", en = "Conditions:" },
  cond_none = { zh = "脚本条件较复杂或随局势变化，详见游戏内提示。", en = "Script conditions are complex or situational; see the in-game tooltip." },
  cond_none2 = { zh = "此条目没有额外触发条件。", en = "No extra trigger conditions." },
  cond_origin = { zh = "获得方式：", en = "How to get it:" },
  tags_line = { zh = "相关国家：{1}", en = "Countries: {1}" },
  colon = { zh = "：", en = ": " },

  c_and = { zh = " 且 ", en = " and " },
  c_or_sep = { zh = " 或 ", en = " or " },
  c_not = { zh = "非（{1}）", en = "not ({1})" },
  c_tag = { zh = "需为 {1}（{2}）", en = "must be {1} ({2})" },
  c_rel = { zh = "宗教：{1}", en = "Religion: {1}" },
  c_relg = { zh = "宗教组：{1}", en = "Religion group: {1}" },
  c_cul = { zh = "主流文化：{1}", en = "Primary culture: {1}" },
  c_culg = { zh = "文化组：{1}", en = "Culture group: {1}" },
  c_own = { zh = "拥有 {1}", en = "Own {1}" },
  c_ownc = { zh = "核心持有 {1}", en = "Core on {1}" },
  c_ownn = { zh = "本国或属国拥有 {1}", en = "Own or subject owns {1}" },
  c_own_area = { zh = "拥有「{1}」区域全部省份", en = "Own every province in {1}" },
  c_own_region = { zh = "拥有「{1}」区域全部省份", en = "Own every province in {1}" },
  c_provstate = { zh = "{1} 设为州", en = "{1} is a state" },
  c_ideafull = { zh = "点满理念组 {1}", en = "Complete idea group {1}" },
  c_ideagroup = { zh = "拥有理念组 {1}", en = "Have idea group {1}" },
  c_idea = { zh = "已点理念 {1}", en = "Idea {1}" },
  c_reform = { zh = "政体改革：{1}", en = "Reform: {1}" },
  c_priv = { zh = "已授予特权：{1}", en = "Privilege: {1}" },
  c_age = { zh = "当前时代：{1}", en = "Age: {1}" },
  c_mission = { zh = "已完成任务：{1}", en = "Mission completed: {1}" },
  c_subject_t = { zh = "是附属国", en = "Is a subject" },
  c_subject_f = { zh = "不是附属国", en = "Is not a subject" },
  c_atwar_t = { zh = "处于战争中", en = "At war" },
  c_atwar_f = { zh = "未处于战争", en = "At peace" },
  c_emperor_t = { zh = "是神圣罗马帝国皇帝", en = "Is Holy Roman Emperor" },
  c_emperor_f = { zh = "不是神圣罗马帝国皇帝", en = "Is not Holy Roman Emperor" },
  c_dof_t = { zh = "是信仰守护者", en = "Is Defender of the Faith" },
  c_dof_f = { zh = "不是信仰守护者", en = "Is not Defender of the Faith" },
  c_exists = { zh = "{1} 存在", en = "{1} exists" },
  c_rank = { zh = "政府等级 ≥ {1}", en = "Government rank ≥ {1}" },
  c_year = { zh = "年份 ≥ {1}", en = "Year ≥ {1}" },
  c_gmod = { zh = "{1} ≥ {2}", en = "{1} ≥ {2}" },
  c_institution = { zh = "已接纳思潮：{1}", en = "Embraced institution: {1}" },
  c_ahead_tech = { zh = "科技领先：{1}", en = "Ahead of time in {1}" },
  c_ownnum = { zh = "拥有 {1} 个「{2}」省份", en = "Own {1} provinces in {2}" },
  c_ownnum_plain = { zh = "拥有 {1} 个符合条件的省份", en = "Own {1} matching provinces" },
  c_estate_loy = { zh = "{1} 忠诚度 ≥ {2}", en = "{1} loyalty ≥ {2}" },
  c_estate_inf = { zh = "{1} 影响力 ≥ {2}", en = "{1} influence ≥ {2}" },
  c_estate_privs = { zh = "{1} 特权数 ≥ {2}", en = "{1} privileges ≥ {2}" },
  cs_tech_adm = { zh = "行政科技 ≥ {1}", en = "ADM tech ≥ {1}" },
  cs_tech_dip = { zh = "外交科技 ≥ {1}", en = "DIP tech ≥ {1}" },
  cs_tech_mil = { zh = "军事科技 ≥ {1}", en = "MIL tech ≥ {1}" },
  cs_stability = { zh = "稳定度 ≥ {1}", en = "Stability ≥ {1}" },
  cs_prestige = { zh = "威望 ≥ {1}", en = "Prestige ≥ {1}" },
  cs_army_size = { zh = "陆军规模 ≥ {1}", en = "Army size ≥ {1}" },
  cs_army_pct = { zh = "陆军规模 ≥ 兵力上限的 {1}", en = "Army size ≥ {1} of force limit" },
  cs_navy_size = { zh = "海军规模 ≥ {1}", en = "Navy size ≥ {1}" },
  cs_navy_pct = { zh = "海军规模 ≥ 上限的 {1}", en = "Navy size ≥ {1} of force limit" },
  cs_naval_forcelimit = { zh = "海军上限 ≥ {1}", en = "Naval force limit ≥ {1}" },
  cs_total_dev = { zh = "总发展度 ≥ {1}", en = "Total development ≥ {1}" },
  cs_cities = { zh = "城市数 ≥ {1}", en = "Number of cities ≥ {1}" },
  cs_treasury = { zh = "国库 ≥ {1}", en = "Treasury ≥ {1}" },
  cs_army_trad = { zh = "陆军传统 ≥ {1}", en = "Army tradition ≥ {1}" },
  cs_navy_trad = { zh = "海军传统 ≥ {1}", en = "Navy tradition ≥ {1}" },
  cs_legitimacy = { zh = "正统性 ≥ {1}", en = "Legitimacy ≥ {1}" },
  cs_rep_trad = { zh = "共和传统 ≥ {1}", en = "Republican tradition ≥ {1}" },
  cs_devotion = { zh = "虔诚度 ≥ {1}", en = "Devotion ≥ {1}" },
  cs_horde_unity = { zh = "部落团结 ≥ {1}", en = "Horde unity ≥ {1}" },
  cs_meritocracy = { zh = "贤能值 ≥ {1}", en = "Meritocracy ≥ {1}" },
  cs_corruption = { zh = "腐败度 ≤ {1}", en = "Corruption ≤ {1}" },
  cs_manpower_pct = { zh = "人力 ≥ 上限的 {1}", en = "Manpower ≥ {1} of maximum" },
  cs_monthly_income = { zh = "月收入 ≥ {1}", en = "Monthly income ≥ {1}" },
  cs_loans = { zh = "贷款数 ≤ {1}", en = "Loans ≤ {1}" },
  cs_crown_land = { zh = "王室领地 ≥ {1}", en = "Crown land ≥ {1}" },
  cs_reform_level = { zh = "改革等级 ≥ {1}", en = "Reform level ≥ {1}" },
  cs_hre_size = { zh = "帝国规模 ≥ {1}", en = "HRE size ≥ {1}" },
  cs_allies = { zh = "盟友 ≥ {1}", en = "Allies ≥ {1}" },
  cs_subjects = { zh = "附属国 ≥ {1}", en = "Subjects ≥ {1}" },
  cs_heavy_ship = { zh = "重型战舰 ≥ {1}", en = "Heavy ships ≥ {1}" },
  cs_light_ship = { zh = "轻型战舰 ≥ {1}", en = "Light ships ≥ {1}" },
  cs_galley = { zh = "桨帆船 ≥ {1}", en = "Galleys ≥ {1}" },
  cs_generals = { zh = "将领 ≥ {1}", en = "Generals ≥ {1}" },
  cs_merchants = { zh = "商人团 ≥ {1}", en = "Merchants ≥ {1}" },
  cs_monthly_adm = { zh = "月行政点 ≥ {1}", en = "Monthly ADM ≥ {1}" },
  cs_monthly_dip = { zh = "月外交点 ≥ {1}", en = "Monthly DIP ≥ {1}" },
  cs_monthly_mil = { zh = "月军事点 ≥ {1}", en = "Monthly MIL ≥ {1}" },
  cs_reform_progress = { zh = "改革进度 ≥ {1}", en = "Reform progress ≥ {1}" },
  cs_absolutism = { zh = "专制度 ≥ {1}", en = "Absolutism ≥ {1}" },
  cs_innovativeness = { zh = "创新度 ≥ {1}", en = "Innovativeness ≥ {1}" },
  cs_religious_unity = { zh = "宗教统一 ≥ {1}", en = "Religious unity ≥ {1}" },
  cs_war_exhaustion = { zh = "厌战度 ≤ {1}", en = "War exhaustion ≤ {1}" },
  cs_autonomy = { zh = "平均自治度 ≤ {1}", en = "Average autonomy ≤ {1}" },
  cs_grown_dev = { zh = "发展度增长 ≥ {1}", en = "Development grown ≥ {1}" },
  cs_grown_states = { zh = "新增设州 ≥ {1}", en = "States grown ≥ {1}" },
  cs_capital_dev = { zh = "首都发展度 ≥ {1}", en = "Capital development ≥ {1}" },
}
for k, v in pairs(NEWP) do P[k] = v end

-- ---------------------------------------------------------------------------
-- Text helpers
-- ---------------------------------------------------------------------------
local function clip(s, n)
  if not s then return "" end
  local len = utf8.len(s)
  if not len or len <= n then return s end
  local i = utf8.offset(s, n + 1)
  return s:sub(1, i - 1) .. "…"
end
M.clip = clip

function M.join_tip(lines, max_lines, max_chars)
  max_lines = max_lines or 12
  max_chars = max_chars or 130
  local out = {}
  for i = 1, math.min(#(lines or {}), max_lines) do
    out[#out + 1] = clip(tostring(lines[i]), max_chars)
  end
  if #(lines or {}) > max_lines then
    out[#out + 1] = "…"
  end
  return table.concat(out, "\n")
end

local function prov_name(core, id, lang)
  local p = core.provnames and core.provnames[tostring(id)]
  if p then return M.pair(p, lang, tostring(id)) end
  return tostring(id)
end
M.prov_name = prov_name

local function lookup_name(key, ctx)
  if not key then return "?" end
  local core = ctx and ctx.core
  local p = core and core.reqnames and core.reqnames[key]
  if p then return M.pair(p, ctx.lang, key) end
  local cat = ctx and ctx.catalog
  if cat then
    local t = cat.tags and cat.tags[key]
    if t then return M.nm(t, ctx.lang) end
    local ms = cat.missions and cat.missions[key]
    if ms then return M.nm(ms, ctx.lang) end
    local dc = cat.decisions and cat.decisions[key]
    if dc then return M.nm(dc, ctx.lang) end
    local md = cat.mods and cat.mods[key]
    if md then return M.nm(md, ctx.lang) end
    local tm = cat.tmods and cat.tmods[key]
    if tm then return M.nm(tm, ctx.lang) end
  end
  local sys = ctx and ctx.systems
  if sys then
    local ig = sys.idea_groups and sys.idea_groups[key]
    if ig then return M.nm(ig, ctx.lang) end
    local po = sys.policies and sys.policies[key]
    if po then return M.nm(po, ctx.lang) end
    local rf = sys.reforms and sys.reforms[key]
    if rf then return M.nm(rf, ctx.lang) end
    local pv = sys.privileges and sys.privileges[key]
    if pv then return M.nm(pv, ctx.lang) end
    local tg = sys.triggered and sys.triggered[key]
    if tg then return M.nm(tg, ctx.lang) end
    local mn = sys.monuments and sys.monuments[key]
    if mn then return M.nm(mn, ctx.lang) end
    for _, a in pairs(sys.ages or {}) do
      local ab = a.abilities and a.abilities[key]
      if ab then return M.nm(ab, ctx.lang) end
    end
  end
  return key
end

-- ---------------------------------------------------------------------------
-- Trigger atoms rendered in the player's language
-- ---------------------------------------------------------------------------
local STAT_KEY = {
  stability = "cs_stability", prestige = "cs_prestige", army_size = "cs_army_size", army_pct = "cs_army_pct",
  navy_size = "cs_navy_size", navy_pct = "cs_navy_pct", naval_forcelimit = "cs_naval_forcelimit",
  total_dev = "cs_total_dev", cities = "cs_cities", treasury = "cs_treasury", army_trad = "cs_army_trad",
  navy_trad = "cs_navy_trad", legitimacy = "cs_legitimacy", rep_trad = "cs_rep_trad", devotion = "cs_devotion",
  horde_unity = "cs_horde_unity", meritocracy = "cs_meritocracy", corruption = "cs_corruption",
  manpower_pct = "cs_manpower_pct", monthly_income = "cs_monthly_income", loans = "cs_loans",
  crown_land = "cs_crown_land", reform_level = "cs_reform_level", hre_size = "cs_hre_size", allies = "cs_allies",
  subjects = "cs_subjects", heavy_ship = "cs_heavy_ship", light_ship = "cs_light_ship", galley = "cs_galley",
  generals = "cs_generals", merchants = "cs_merchants", monthly_adm = "cs_monthly_adm",
  monthly_dip = "cs_monthly_dip", monthly_mil = "cs_monthly_mil", reform_progress = "cs_reform_progress",
  absolutism = "cs_absolutism", innovativeness = "cs_innovativeness", religious_unity = "cs_religious_unity",
  war_exhaustion = "cs_war_exhaustion", autonomy = "cs_autonomy", grown_dev = "cs_grown_dev",
  grown_states = "cs_grown_states", capital_dev = "cs_capital_dev",
}
local STAT_PCT = {
  army_pct = true, navy_pct = true, manpower_pct = true, religious_unity = true, autonomy = true,
}

local function render_atom(a, ctx)
  local lang, core = ctx.lang, ctx.core
  local code = a[1]
  if code == "tt" then
    local p = core.trigloc and core.trigloc[a[2]]
    if p then return M.pair(p, lang, a[2]) end
    return nil
  elseif code == "or" then
    local parts = {}
    for _, b in ipairs(a[2] or {}) do
      local sub = {}
      for _, x in ipairs(b) do
        local s = render_atom(x, ctx)
        if s and s ~= "" then sub[#sub + 1] = s end
      end
      if #sub > 0 then parts[#parts + 1] = table.concat(sub, M.t(lang, "c_and")) end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, M.t(lang, "c_or_sep"))
  elseif code == "not" then
    local sub = {}
    for _, x in ipairs(a[2] or {}) do
      local s = render_atom(x, ctx)
      if s and s ~= "" then sub[#sub + 1] = s end
    end
    if #sub == 0 then return nil end
    return M.t(lang, "c_not", table.concat(sub, M.t(lang, "c_and")))
  elseif code == "tag" then
    return M.t(lang, "c_tag", M.tag_name(ctx.catalog, a[2], lang), a[2])
  elseif code == "rel" then return M.t(lang, "c_rel", lookup_name(a[2], ctx))
  elseif code == "relg" then return M.t(lang, "c_relg", lookup_name(a[2], ctx))
  elseif code == "cul" then return M.t(lang, "c_cul", lookup_name(a[2], ctx))
  elseif code == "culg" then return M.t(lang, "c_culg", lookup_name(a[2], ctx))
  elseif code == "own" then return M.t(lang, "c_own", prov_name(core, a[2], lang))
  elseif code == "ownc" then return M.t(lang, "c_ownc", prov_name(core, a[2], lang))
  elseif code == "ownn" then return M.t(lang, "c_ownn", prov_name(core, a[2], lang))
  elseif code == "own_area" then return M.t(lang, "c_own_area", lookup_name(a[2], ctx))
  elseif code == "own_region" then return M.t(lang, "c_own_region", lookup_name(a[2], ctx))
  elseif code == "provstate" then return M.t(lang, "c_provstate", prov_name(core, a[2], lang))
  elseif code == "tech" then
    local map = { adm = "cs_tech_adm", dip = "cs_tech_dip", mil = "cs_tech_mil" }
    return M.t(lang, map[a[2]] or "cs_tech_adm", a[3])
  elseif code == "stat" then
    local key = STAT_KEY[a[2]]
    if not key then return nil end
    local v = a[3]
    local txt = STAT_PCT[a[2]] and (M.fmt_num(v * 100) .. "%") or M.fmt_num(v)
    return M.t(lang, key, txt)
  elseif code == "ideafull" then return M.t(lang, "c_ideafull", lookup_name(a[2], ctx))
  elseif code == "ideagroup" then return M.t(lang, "c_ideagroup", lookup_name(a[2], ctx))
  elseif code == "idea" then return M.t(lang, "c_idea", lookup_name(a[2], ctx))
  elseif code == "reform" then return M.t(lang, "c_reform", lookup_name(a[2], ctx))
  elseif code == "priv" then return M.t(lang, "c_priv", lookup_name(a[2], ctx))
  elseif code == "age" then return M.t(lang, "c_age", lookup_name(a[2], ctx))
  elseif code == "mission" then return M.t(lang, "c_mission", lookup_name(a[2], ctx))
  elseif code == "subject" then return M.t(lang, a[2] and "c_subject_t" or "c_subject_f")
  elseif code == "atwar" then return M.t(lang, a[2] and "c_atwar_t" or "c_atwar_f")
  elseif code == "emperor" then return M.t(lang, a[2] and "c_emperor_t" or "c_emperor_f")
  elseif code == "dof" then return M.t(lang, a[2] and "c_dof_t" or "c_dof_f")
  elseif code == "exists" then return M.t(lang, "c_exists", lookup_name(a[2], ctx))
  elseif code == "rank" then return M.t(lang, "c_rank", a[2])
  elseif code == "year" then return M.t(lang, "c_year", a[2])
  elseif code == "gmod" then
    local nm = M.pair(core.fxnames and core.fxnames[a[2]], lang, a[2])
    local unit = (core.units and core.units[a[2]]) or "pct"
    return M.t(lang, "c_gmod", nm, M.fmt_val(unit, a[3], true))
  elseif code == "institution" then return M.t(lang, "c_institution", lookup_name(a[2], ctx))
  elseif code == "ahead_tech" then
    local map = { adm = "cs_tech_adm", dip = "cs_tech_dip", mil = "cs_tech_mil" }
    local nm = M.t(lang, map[a[2]] or "cs_tech_adm", "?")
    return M.t(lang, "c_ahead_tech", nm)
  elseif code == "ownnum" then
    if a[3] and a[3] ~= "" and a[4] and a[4] ~= "" then
      local nm = lookup_name(a[4], ctx)
      return M.t(lang, "c_ownnum", a[2], nm)
    end
    return M.t(lang, "c_ownnum_plain", a[2])
  elseif code == "estate_loy" then return M.t(lang, "c_estate_loy", lookup_name(a[2], ctx), a[3])
  elseif code == "estate_inf" then return M.t(lang, "c_estate_inf", lookup_name(a[2], ctx), a[3])
  elseif code == "estate_privs" then return M.t(lang, "c_estate_privs", lookup_name(a[2], ctx), a[3])
  end
  return nil
end

function M.cond_lines(atoms, ctx)
  local out = {}
  for _, a in ipairs(atoms or {}) do
    local s = render_atom(a, ctx)
    if s and s ~= "" then out[#out + 1] = s end
  end
  return out
end

function M.cond_text(atoms, ctx, sep)
  local ls = M.cond_lines(atoms, ctx)
  return table.concat(ls, sep or M.t(ctx.lang, "c_and"))
end

-- ---------------------------------------------------------------------------
-- Permanent modifier details, source conditions and tooltips
-- ---------------------------------------------------------------------------
function M.mod_detail(ctx, key, held)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local e = cat.mods[key] or {}
  local op, cl = lang == "zh" and "（" or "(", lang == "zh" and "）" or ")"
  local lines = {}
  lines[#lines + 1] = M.t(lang, "fx_head")
  for _, l in ipairs(M.fx_lines(e.fx, core, lang)) do lines[#lines + 1] = l end
  lines[#lines + 1] = M.t(lang, "src_head")
  local any = false
  for _, s in ipairs(M.src_list(e, cat, lang)) do
    any = true
    local text
    if s.kind == "m" then
      local m = cat.missions[s.id]
      local conds = m and m.cond and M.cond_lines(m.cond, ctx) or {}
      local tail = #conds > 0 and (" — " .. table.concat(conds, M.t(lang, "c_and"))) or ""
      local pre = (m and m.req and #m.req > 0) and (op .. M.t(lang, "prereq_short", #m.req) .. cl) or ""
      text = "• " .. M.t(lang, "src_mission", s.name) .. pre .. tail
    elseif s.kind == "d" then
      local d = cat.decisions[s.id]
      local conds = d and d.cond and M.cond_lines(d.cond, ctx) or {}
      local tail = #conds > 0 and (" — " .. table.concat(conds, M.t(lang, "c_and"))) or ""
      text = "• " .. M.t(lang, "src_decision", s.name) .. tail
    else
      local ev = cat.events and cat.events[s.id]
      local nm = ev and M.nm(ev, lang) or s.id
      text = "• " .. M.t(lang, "src_event_named", nm, tostring(s.id))
      local conds = ev and ev.cond and M.cond_lines(ev.cond, ctx) or {}
      if #conds > 0 then
        text = text .. " — " .. table.concat(conds, M.t(lang, "c_and"))
      else
        text = text .. " — " .. M.t(lang, "how_event_chain")
      end
    end
    if #s.tags > 0 then
      local tn = {}
      for i = 1, math.min(#s.tags, 4) do tn[#tn + 1] = M.tag_name(cat, s.tags[i], lang) end
      text = text .. op .. table.concat(tn, M.t(lang, "list_sep")) .. cl
    end
    lines[#lines + 1] = text
    if #lines >= 16 then break end
  end
  if not any then lines[#lines + 1] = "• " .. M.t(lang, "dash") end
  if e.rm and e.rm > 0 then lines[#lines + 1] = M.t(lang, "rm_note", e.rm) end
  return { title = M.nm(e, lang), lines = lines }
end

function M.mod_tooltip(ctx, key, held, prefix)
  local info = M.mod_detail(ctx, key, held)
  local lines = {}
  if prefix then lines[#lines + 1] = prefix end
  for _, l in ipairs(info.lines) do lines[#lines + 1] = l end
  return M.join_tip(lines, 12, 120)
end

function M.now_detail(row, catalog, core, lang, held)
  local ctx = { catalog = catalog, core = core, lang = lang }
  local info = M.mod_detail(ctx, row.key, held)
  local lines = {}
  if row.permanent then
    lines[#lines + 1] = M.t(lang, "perm")
  else
    lines[#lines + 1] = M.t(lang, "timed", M.fmt_date(row.expires))
  end
  for _, l in ipairs(info.lines) do lines[#lines + 1] = l end
  return { title = info.title, lines = lines }
end

-- ---------------------------------------------------------------------------
-- Rewards summary (missions / decisions)
-- ---------------------------------------------------------------------------
function M.reward_short(e, catalog, core, lang)
  local parts = {}
  local perm = e.perm or {}
  if #perm > 0 then
    local names = {}
    for i = 1, math.min(#perm, 2) do
      local me = catalog.mods[perm[i]]
      names[#names + 1] = me and M.nm(me, lang) or perm[i]
    end
    local s = M.t(lang, "perm_tag", table.concat(names, M.t(lang, "list_sep")))
    if #perm > 2 then s = s .. M.t(lang, "more", #perm - 2) end
    parts[#parts + 1] = s
  end
  local target = e.form or (e.chg and e.chg[1])
  if target then parts[#parts + 1] = M.t(lang, "form_tag", M.tag_name(catalog, target, lang)) end
  local temps = dedupe_temp(e.temp)
  if #temps > 0 then parts[#parts + 1] = M.t(lang, "temp_tag", #temps) end
  local rn = res_names(e, lang)
  if #rn > 0 then parts[#parts + 1] = table.concat(rn, M.t(lang, "list_sep")) end
  if #parts == 0 then return M.t(lang, "dash") end
  return table.concat(parts, M.t(lang, "sep"))
end

function M.mission_detail(ctx, key, held)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local e = cat.missions[key] or {}
  local lines = {}
  lines[#lines + 1] = M.t(lang, "kind_m")
  M.push_reward_lines(lines, e, ctx, held)
  if e.req and #e.req > 0 then
    local names = {}
    for _, rk in ipairs(e.req) do
      local re = cat.missions[rk]
      names[#names + 1] = re and M.nm(re, lang) or rk
    end
    lines[#lines + 1] = M.t(lang, "prereq_head") .. table.concat(names, M.t(lang, "list_sep"))
  end
  local conds = M.cond_lines(e.cond, ctx)
  lines[#lines + 1] = M.t(lang, "cond_head2")
  if #conds > 0 then
    for i = 1, math.min(#conds, 8) do lines[#lines + 1] = "• " .. clip(conds[i], 110) end
    if #conds > 8 then lines[#lines + 1] = "• " .. M.t(lang, "more_items", #conds - 8) end
  else
    lines[#lines + 1] = "• " .. M.t(lang, "cond_none")
  end
  if e.tags and #e.tags > 0 then
    local tn = {}
    for i = 1, math.min(#e.tags, 6) do tn[#tn + 1] = M.tag_name(cat, e.tags[i], lang) end
    lines[#lines + 1] = M.t(lang, "tags_line", table.concat(tn, M.t(lang, "list_sep")))
  end
  return { title = M.nm(e, lang), lines = lines }
end

function M.push_reward_lines(lines, e, ctx, held)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local perm = e.perm or {}
  if #perm > 0 then
    lines[#lines + 1] = M.t(lang, "perm_head")
    for _, pk in ipairs(perm) do
      local me = cat.mods[pk]
      local nm = me and M.nm(me, lang) or pk
      local fx = me and me.fx
      local mark = (held and held[pk]) and M.t(lang, "held_mark") or ""
      lines[#lines + 1] = "• " .. nm .. mark .. M.t(lang, "colon") .. M.fx_summary(fx, core, lang, 4)
    end
  end
  local temps = dedupe_temp(e.temp)
  if #temps > 0 then
    lines[#lines + 1] = M.t(lang, "temp_head")
    for i = 1, math.min(#temps, 6) do
      local t = temps[i]
      local te = cat.tmods and cat.tmods[t.key]
      local nm = te and M.nm(te, lang) or t.key
      lines[#lines + 1] = "• " .. nm .. "（" .. M.t(lang, "days", t.days) .. "）"
    end
    if #temps > 6 then lines[#lines + 1] = "• " .. M.t(lang, "more_items", #temps - 6) end
  end
  local rn = res_names(e, lang)
  if #rn > 0 then lines[#lines + 1] = M.t(lang, "res_head") .. table.concat(rn, M.t(lang, "list_sep")) end
  local target = e.form or (e.chg and e.chg[1])
  if target then
    lines[#lines + 1] = M.t(lang, "form_head_one", M.tag_name(cat, target, lang) .. "（" .. target .. "）")
    local te = cat.tags and cat.tags[target]
    if te and te.egt == 1 then lines[#lines + 1] = M.t(lang, "egt_note") end
  end
end

function M.decision_detail(ctx, key, held)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local e = cat.decisions[key] or {}
  local lines = {}
  lines[#lines + 1] = M.t(lang, "kind_d")
  M.push_reward_lines(lines, e, ctx, held)
  if e.form then
    local form = M.pick_formable(cat, e.form, nil)
    if form then
      lines[#lines + 1] = M.t(lang, "form_head", form[lang == "zh" and "zh" or "en"] or form.decision)
      for _, l in ipairs(M.req_lines(form.req, cat, core, lang)) do lines[#lines + 1] = l end
    end
  end
  local conds = M.cond_lines(e.cond, ctx)
  if #conds > 0 then
    lines[#lines + 1] = M.t(lang, "cond_head2")
    for i = 1, math.min(#conds, 8) do lines[#lines + 1] = "• " .. clip(conds[i], 110) end
    if #conds > 8 then lines[#lines + 1] = "• " .. M.t(lang, "more_items", #conds - 8) end
  end
  if e.tags and #e.tags > 0 then
    local tn = {}
    for i = 1, math.min(#e.tags, 6) do tn[#tn + 1] = M.tag_name(cat, e.tags[i], lang) end
    lines[#lines + 1] = M.t(lang, "tags_line", table.concat(tn, M.t(lang, "list_sep")))
  end
  return { title = M.nm(e, lang), lines = lines }
end

-- ---------------------------------------------------------------------------
-- Triggerable modifier count for the entry icon
-- ---------------------------------------------------------------------------
function M.triggerable_count(rows)
  local n = 0
  for _, r in ipairs(rows or {}) do
    if r.can then n = n + 1 end
  end
  return n
end

-- ---------------------------------------------------------------------------
-- Community route: totals and tooltips
-- ---------------------------------------------------------------------------
function M.route_reward_counts(route, idx)
  local nm, nd = 0, 0
  for _, t in ipairs(route.tags or {}) do
    nm = nm + #(idx and idx.missions[t] or {})
    nd = nd + #(idx and idx.decisions[t] or {})
  end
  return nm, nd
end

function M.route_hint_full(lang, route, idx)
  local nm, nd = M.route_reward_counts(route, idx)
  return M.nm(route, lang) .. "\n" .. (route[lang == "zh" and "note_zh" or "note_en"] or "")
    .. "\n" .. M.t(lang, "route_sum", #(route.tags or {}), nm, nd)
end

function M.route_tooltip(row, ctx, idx, cur_tag, held)
  local info = M.route_detail(row, ctx.catalog, ctx.core, ctx.lang, idx, cur_tag, held)
  return M.join_tip(info.lines, 12, 120)
end

-- ---------------------------------------------------------------------------
-- Custom route planning
-- ---------------------------------------------------------------------------
function M.custom_init(custom, cur_tag)
  if type(custom) ~= "table" then custom = {} end
  if type(custom.steps) ~= "table" then custom.steps = {} end
  local clean = {}
  for _, st in ipairs(custom.steps) do
    if type(st) == "table" and type(st.tag) == "string" and st.tag ~= "" then
      clean[#clean + 1] = st
    end
  end
  custom.steps = clean
  if #custom.steps == 0 and cur_tag and cur_tag ~= "" then
    custom.steps[1] = { tag = cur_tag, year = 1444, mods = {} }
  end
  for _, st in ipairs(custom.steps) do
    if type(st.mods) ~= "table" then st.mods = {} end
    local y = tonumber(st.year) or 1444
    if y < 1444 then y = 1444 end
    if y > 1821 then y = 1821 end
    st.year = math.floor(y)
  end
  custom.sel = math.floor(tonumber(custom.sel) or 1)
  if custom.sel < 1 then custom.sel = 1 end
  if custom.sel > #custom.steps then custom.sel = #custom.steps end
  if custom.sel < 1 then custom.sel = 1 end
  custom.mode = custom.mode == "add" and "add" or "mods"
  return custom
end

function M.custom_step(custom)
  if not custom or not custom.steps then return nil, 0 end
  local i = custom.sel or 1
  return custom.steps[i], i
end

function M.custom_used(custom)
  local used = {}
  for _, st in ipairs(custom and custom.steps or {}) do used[st.tag] = true end
  return used
end

function M.custom_targets(from_tag, ctx, used)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local out = {}
  if not from_tag or from_tag == "" then return out end
  local te = cat.tags and cat.tags[from_tag]
  if te and te.egt == 1 then return out end
  for tag, list in pairs(cat.formables or {}) do
    if not (used and used[tag]) and list and #list > 0 then
      local form = M.pick_formable(cat, tag, from_tag)
      if form then
        local req = form.req or {}
        local nt = req.need_tags or {}
        local ok = (#nt == 0)
        if not ok then
          for _, x in ipairs(nt) do if x == from_tag then ok = true end end
        end
        if ok then
          local ti = cat.tags and cat.tags[tag] or {}
          out[#out + 1] = {
            tag = tag, name = M.tag_name(cat, tag, lang), egt = ti.egt == 1, form = form,
            req_short = M.req_short(req, cat, core, lang),
          }
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.egt ~= b.egt then return not a.egt end
    if a.name ~= b.name then return a.name < b.name end
    return a.tag < b.tag
  end)
  return out
end

function M.custom_target_tip(t, ctx)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local lines = { t.name .. " (" .. t.tag .. ")" }
  if t.form then
    lines[#lines + 1] = M.t(lang, "form_head", t.form[lang == "zh" and "zh" or "en"] or t.form.decision)
    for _, l in ipairs(M.req_lines(t.form.req, cat, core, lang)) do lines[#lines + 1] = l end
  end
  if t.egt then lines[#lines + 1] = M.t(lang, "egt_note") end
  return M.join_tip(lines, 14, 120)
end

function M.custom_mod_pool(step, ctx, idx)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local out, seen = {}, {}
  local function add_mod(pk, kind, srcname)
    if not pk or seen[pk] then return end
    local e = cat.mods and cat.mods[pk]
    if not e then return end
    seen[pk] = true
    out[#out + 1] = {
      key = pk, name = M.nm(e, lang), fx_short = M.fx_summary(e.fx, core, lang, 2),
      cat = e.cat or "other", kind = kind, src = srcname,
    }
  end
  local tag = step and step.tag
  if not tag then return out end
  for _, mk in ipairs(idx and idx.missions[tag] or {}) do
    local me = cat.missions[mk]
    if me then
      for _, pk in ipairs(me.perm or {}) do add_mod(pk, "m", M.nm(me, lang)) end
    end
  end
  for _, dk in ipairs(idx and idx.decisions[tag] or {}) do
    local de = cat.decisions[dk]
    if de then
      for _, pk in ipairs(de.perm or {}) do add_mod(pk, "d", M.nm(de, lang)) end
    end
  end
  table.sort(out, function(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.key < b.key
  end)
  return out
end

function M.custom_summary(custom, ctx, idx)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local total, uniq, combined = 0, {}, {}
  for _, st in ipairs(custom and custom.steps or {}) do
    for pk in pairs(st.mods or {}) do
      total = total + 1
      if not uniq[pk] then
        uniq[pk] = true
        local e = cat.mods and cat.mods[pk]
        if e and e.fx then
          for k, v in pairs(e.fx) do
            if type(v) == "number" then combined[k] = (combined[k] or 0) + v end
          end
        end
      end
    end
  end
  local u = 0
  for _ in pairs(uniq) do u = u + 1 end
  local fx_text = ""
  if next(combined) then fx_text = M.fx_summary(combined, core, lang, 4) end
  local warns = {}
  local steps = custom and custom.steps or {}
  for i, st in ipairs(steps) do
    local t = cat.tags and cat.tags[st.tag]
    if t and t.egt == 1 and i < #steps then
      warns[#warns + 1] = M.t(lang, "custom_warn_egt", i, M.tag_name(cat, st.tag, lang))
    end
    if i > 1 then
      local prev = steps[i - 1]
      local form = M.pick_formable(cat, st.tag, prev.tag)
      if not form then
        warns[#warns + 1] = M.t(lang, "custom_warn_order", i, M.tag_name(cat, st.tag, lang), i - 1, M.tag_name(cat, prev.tag, lang))
      else
        local nt = (form.req and form.req.need_tags) or {}
        if #nt > 0 then
          local ok = false
          for _, x in ipairs(nt) do if x == prev.tag then ok = true end end
          if not ok then
            local names = {}
            for _, x in ipairs(nt) do names[#names + 1] = M.tag_name(cat, x, lang) end
            warns[#warns + 1] = M.t(lang, "custom_warn_order_head", i, M.tag_name(cat, st.tag, lang), table.concat(names, M.t(lang, "list_sep")))
          end
        end
      end
    end
  end
  return { n = #steps, total = total, unique = u, fx_text = fx_text, warns = warns }
end

function M.custom_summary_text(custom, ctx, idx)
  local cat, lang = ctx.catalog, ctx.lang
  local steps = custom and custom.steps or {}
  local s = M.custom_summary(custom, ctx, idx)
  local lines = {}
  lines[#lines + 1] = M.t(lang, "custom_sum_steps", s.n, s.total, s.unique)
  local st, i = M.custom_step(custom)
  if st then
    lines[#lines + 1] = M.t(lang, "custom_sum_sel", i, M.tag_name(cat, st.tag, lang), st.tag, st.year)
  end
  if custom and custom.mode == "add" then
    lines[#lines + 1] = M.t(lang, "custom_sum_addmode")
  end
  if s.fx_text ~= "" then
    lines[#lines + 1] = clip(M.t(lang, "custom_sum_fx", s.fx_text), 95)
  else
    lines[#lines + 1] = M.t(lang, "custom_sum_none")
  end
  for _, w in ipairs(s.warns) do lines[#lines + 1] = clip(w, 95) end
  return table.concat(lines, "\n")
end

function M.custom_step_text(step, i, catalog, lang, selected)
  local arrow = selected and M.t(lang, "custom_step_arrow") or ""
  local nm = M.tag_name(catalog, step.tag, lang)
  local n = 0
  for _ in pairs(step.mods or {}) do n = n + 1 end
  return M.t(lang, "custom_step_fmt", arrow, i, nm, step.tag, step.year, n)
end

function M.custom_step_tip(step, i, custom, ctx, idx)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local lines = {}
  local nm = M.tag_name(cat, step.tag, lang)
  lines[#lines + 1] = M.t(lang, "custom_step_tip_head", nm, step.tag, i, step.year)
  if i > 1 then
    local prev = custom.steps[i - 1]
    local form = M.pick_formable(cat, step.tag, prev.tag)
    lines[#lines + 1] = M.t(lang, "custom_step_tip_req", M.tag_name(cat, prev.tag, lang))
    if form then
      lines[#lines + 1] = M.t(lang, "form_head", form[lang == "zh" and "zh" or "en"] or form.decision)
      for _, l in ipairs(M.req_lines(form.req, cat, core, lang)) do lines[#lines + 1] = l end
    else
      lines[#lines + 1] = "• " .. M.t(lang, "form_none")
    end
  else
    lines[#lines + 1] = M.t(lang, "custom_step_tip_none")
  end
  local keys = {}
  for pk in pairs(step.mods or {}) do keys[#keys + 1] = pk end
  table.sort(keys)
  if #keys > 0 then
    lines[#lines + 1] = M.t(lang, "custom_step_tip_mods", #keys)
    for i2 = 1, math.min(#keys, 10) do
      local e = cat.mods[keys[i2]]
      lines[#lines + 1] = "• " .. (e and M.nm(e, lang) or keys[i2]) .. M.t(lang, "colon") .. M.fx_summary(e and e.fx, core, lang, 2)
    end
    if #keys > 10 then lines[#lines + 1] = "• " .. M.t(lang, "more_items", #keys - 10) end
  else
    lines[#lines + 1] = M.t(lang, "custom_step_tip_nomod")
  end
  local nxt = M.custom_targets(step.tag, ctx, M.custom_used(custom))
  if #nxt > 0 then lines[#lines + 1] = M.t(lang, "custom_step_tip_next", #nxt) end
  return M.join_tip(lines, 14, 120)
end

function M.custom_toggle(custom, key)
  local st = M.custom_step(custom)
  if not st or not key then return end
  st.mods = st.mods or {}
  if st.mods[key] then st.mods[key] = nil else st.mods[key] = true end
end

function M.custom_add(custom, tag)
  if not custom or not tag or tag == "" then return end
  local cur = M.custom_step(custom)
  local year = cur and cur.year or 1444
  custom.steps[#custom.steps + 1] = { tag = tag, year = year, mods = {} }
  custom.sel = #custom.steps
  custom.mode = "mods"
end

function M.custom_move(custom, dir)
  local i = custom.sel or 1
  local j = i + dir
  if j < 1 or j > #custom.steps then return end
  custom.steps[i], custom.steps[j] = custom.steps[j], custom.steps[i]
  custom.sel = j
end

function M.custom_delete(custom)
  local i = custom.sel or 1
  if i < 1 or i > #custom.steps then return end
  table.remove(custom.steps, i)
  if custom.sel > #custom.steps then custom.sel = #custom.steps end
  if custom.sel < 1 then custom.sel = 1 end
  custom.mode = "mods"
end

function M.custom_year(custom, delta)
  local st = M.custom_step(custom)
  if not st then return end
  local y = (tonumber(st.year) or 1444) + delta
  if y < 1444 then y = 1444 end
  if y > 1821 then y = 1821 end
  st.year = y
end

-- ---------------------------------------------------------------------------
-- Browse: every catalogued effect with its trigger conditions
-- ---------------------------------------------------------------------------
M.BROWSE_CATS = { "mods", "missions", "decisions", "ideas", "policies", "reforms", "ages", "privileges",
                  "triggered", "monuments", "ni", "tmods" }

local BK_KEY = {
  mods = "bk_mods", missions = "bk_missions", decisions = "bk_decisions", ideas = "bk_ideas",
  policies = "bk_policies", reforms = "bk_reforms", ages = "bk_ages", privileges = "bk_privileges",
  triggered = "bk_triggered", monuments = "bk_monuments", ni = "bk_ni", tmods = "bk_tmods",
}
function M.browse_cat_label(lang, cat)
  return M.t(lang, BK_KEY[cat] or "bk_mods")
end

function M.browse_keys(catalog, systems, cat_id, fxcat, lang)
  local out = {}
  local function want(c)
    return fxcat == "all" or (c or "other") == fxcat
  end
  local function add(id, name)
    out[#out + 1] = { id = id, name = name }
  end
  if cat_id == "mods" then
    for key, e in pairs(catalog.mods or {}) do
      if want(e.cat) then add("mod:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "missions" then
    for key, e in pairs(catalog.missions or {}) do
      if want(e.cat) then add("mis:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "decisions" then
    for key, e in pairs(catalog.decisions or {}) do
      if want(e.cat) then add("dec:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "ideas" then
    for gkey, g in pairs(systems.idea_groups or {}) do
      if want(g.cat) then
        local gn = M.nm(g, lang)
        add("idea:" .. gkey .. "#0", gn .. " · " .. M.t(lang, "sk_ideabonus"))
        for i, idea in ipairs(g.ideas or {}) do
          add("idea:" .. gkey .. "#" .. i, M.nm(idea, lang) .. " · " .. gn)
        end
      end
    end
  elseif cat_id == "policies" then
    for key, e in pairs(systems.policies or {}) do
      if want(e.cat2) then add("pol:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "reforms" then
    for key, e in pairs(systems.reforms or {}) do
      if want(e.cat) then add("ref:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "ages" then
    for ak, a in pairs(systems.ages or {}) do
      for bk, ab in pairs(a.abilities or {}) do
        if want(ab.cat) then add("age:" .. ak .. "#" .. bk, M.nm(ab, lang) .. " · " .. M.nm(a, lang)) end
      end
    end
  elseif cat_id == "privileges" then
    for key, e in pairs(systems.privileges or {}) do
      if want(e.cat) then add("priv:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "triggered" then
    for key, e in pairs(systems.triggered or {}) do
      if want(e.cat) then add("trig:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "monuments" then
    for key, e in pairs(systems.monuments or {}) do
      if want(e.cat) then add("mon:" .. key, M.nm(e, lang)) end
    end
  elseif cat_id == "ni" then
    for tag, te in pairs(catalog.tags or {}) do
      if te.ni and want(te.nicat) then add("ni:" .. tag, M.nm(te, lang) .. " (" .. tag .. ")") end
    end
  elseif cat_id == "tmods" then
    for key, e in pairs(catalog.tmods or {}) do
      if want(e.cat) then add("tmod:" .. key, M.nm(e, lang)) end
    end
  end
  table.sort(out, function(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  return out
end

local function sorted_keys(t)
  local ks = {}
  for k in pairs(t or {}) do ks[#ks + 1] = k end
  table.sort(ks)
  return ks
end

function M.browse_row(id, ctx, held)
  local cat, sys, core, lang = ctx.catalog, ctx.systems, ctx.core, ctx.lang
  local kind, rest = tostring(id):match("^(%a+):(.+)$")
  local row = { id = id, name = "?", fx_text = M.t(lang, "dash"), how_text = M.t(lang, "dash") }
  local detail = { title = "?", lines = {} }
  local lines = {}
  local function fx_lines(fx)
    lines[#lines + 1] = M.t(lang, "fx_head")
    for _, l in ipairs(M.fx_lines(fx, core, lang)) do lines[#lines + 1] = l end
  end
  if kind == "mod" then
    local e = cat.mods[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.fx_summary(e.fx, core, lang, 3)
    row.how_text = clip(M.src_text(e, cat, lang), 44)
    local info = M.mod_detail(ctx, rest, held)
    detail = { title = info.title, lines = info.lines }
  elseif kind == "mis" then
    local e = cat.missions[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.reward_short(e, cat, core, lang)
    if e.tags and #e.tags > 0 then
      local tn = {}
      for i = 1, math.min(#e.tags, 2) do tn[#tn + 1] = M.tag_name(cat, e.tags[i], lang) end
      row.how_text = clip(M.t(lang, "how_mission_tag", table.concat(tn, M.t(lang, "list_sep"))), 36)
    else
      row.how_text = M.t(lang, "how_mission_generic")
    end
    local info = M.mission_detail(ctx, rest, held)
    detail = { title = info.title, lines = info.lines }
  elseif kind == "dec" then
    local e = cat.decisions[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.reward_short(e, cat, core, lang)
    if e.form then
      row.how_text = clip(M.t(lang, "how_decision_form", M.tag_name(cat, e.form, lang)), 36)
    else
      row.how_text = M.t(lang, "how_decision")
    end
    local info = M.decision_detail(ctx, rest, held)
    detail = { title = info.title, lines = info.lines }
  elseif kind == "idea" then
    local gkey, idxs = tostring(rest):match("^(.+)#(%d+)$")
    local g = gkey and sys.idea_groups and sys.idea_groups[gkey]
    local idx = tonumber(idxs) or 0
    if g then
      local gn = M.nm(g, lang)
      if idx == 0 then
        row.name = gn .. " · " .. M.t(lang, "sk_ideabonus")
        row.fx_text = M.fx_summary(g.bonus, core, lang, 3)
        row.how_text = M.t(lang, "how_idea_bonus", gn)
        lines[#lines + 1] = M.t(lang, "sk_ideabonus") .. " · " .. gn
        fx_lines(g.bonus)
        lines[#lines + 1] = M.t(lang, "how_ideabonus")
      else
        local idea = g.ideas and g.ideas[idx]
        if idea then
          row.name = M.nm(idea, lang)
          row.fx_text = M.fx_summary(idea.fx, core, lang, 3)
          row.how_text = clip(gn, 36)
          lines[#lines + 1] = M.t(lang, "sk_idea") .. " · " .. gn
          fx_lines(idea.fx)
          lines[#lines + 1] = M.t(lang, "how_idea")
        end
      end
      detail = { title = row.name, lines = lines }
    end
  elseif kind == "pol" then
    local e = sys.policies and sys.policies[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.fx_summary(e.fx, core, lang, 3)
    local reqs = {}
    for _, rg in ipairs(e.req or {}) do
      local ig = sys.idea_groups and sys.idea_groups[rg]
      reqs[#reqs + 1] = ig and M.nm(ig, lang) or rg
    end
    if #reqs > 0 then
      row.how_text = clip(M.t(lang, "how_policy_req", table.concat(reqs, M.t(lang, "list_sep"))), 40)
    else
      row.how_text = M.t(lang, "how_policy_plain")
    end
    lines[#lines + 1] = M.t(lang, "sk_policy")
    fx_lines(e.fx)
    if #reqs > 0 then lines[#lines + 1] = M.t(lang, "how_policy_req", table.concat(reqs, M.t(lang, "list_sep"))) end
    lines[#lines + 1] = M.t(lang, "how_policy")
    detail = { title = row.name, lines = lines }
  elseif kind == "ref" then
    local e = sys.reforms and sys.reforms[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.fx_summary(e.fx, core, lang, 3)
    row.how_text = M.t(lang, "how_reform_plain")
    lines[#lines + 1] = M.t(lang, "sk_reform")
    fx_lines(e.fx)
    lines[#lines + 1] = M.t(lang, "how_reform")
    detail = { title = row.name, lines = lines }
  elseif kind == "age" then
    local ak, bk = tostring(rest):match("^([^#]+)#(.+)$")
    local a = ak and sys.ages and sys.ages[ak]
    local ab = a and a.abilities and a.abilities[bk]
    if ab then
      row.name = M.nm(ab, lang)
      row.fx_text = M.fx_summary(ab.fx, core, lang, 3)
      row.how_text = clip(M.nm(a, lang), 36)
      lines[#lines + 1] = M.t(lang, "sk_age") .. " · " .. M.nm(a, lang)
      fx_lines(ab.fx)
      lines[#lines + 1] = M.t(lang, "how_age")
    end
    detail = { title = row.name, lines = lines }
  elseif kind == "priv" then
    local e = sys.privileges and sys.privileges[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.fx_summary(e.fx, core, lang, 3)
    row.how_text = M.t(lang, "how_priv_plain")
    lines[#lines + 1] = M.t(lang, "sk_priv")
    fx_lines(e.fx)
    lines[#lines + 1] = M.t(lang, "how_priv")
    detail = { title = row.name, lines = lines }
  elseif kind == "trig" then
    local e = sys.triggered and sys.triggered[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.fx_summary(e.fx, core, lang, 3)
    row.how_text = M.t(lang, "how_trig_plain")
    lines[#lines + 1] = M.t(lang, "sk_trig")
    fx_lines(e.fx)
    local conds = M.cond_lines(e.cond, ctx)
    if #conds > 0 then
      lines[#lines + 1] = M.t(lang, "cond_head2")
      for _, c in ipairs(conds) do lines[#lines + 1] = "• " .. clip(c, 110) end
    end
    lines[#lines + 1] = M.t(lang, "how_trig")
    detail = { title = row.name, lines = lines }
  elseif kind == "mon" then
    local e = sys.monuments and sys.monuments[rest] or {}
    row.name = M.nm(e, lang)
    local tiers = e.tiers or {}
    local tk = sorted_keys(tiers)
    local top = tk[#tk] and tiers[tk[#tk]] or {}
    row.fx_text = M.fx_summary(top, core, lang, 3)
    if e.start and e.start ~= "" then
      row.how_text = clip(M.t(lang, "how_monument", e.start), 36)
    else
      row.how_text = M.t(lang, "how_monument_plain")
    end
    lines[#lines + 1] = M.t(lang, "sk_mon")
    lines[#lines + 1] = M.t(lang, "fx_head")
    local shown = math.max(1, #tk - 2)
    for i = shown, #tk do
      lines[#lines + 1] = "• " .. tk[i] .. M.t(lang, "colon") .. M.fx_summary(tiers[tk[i]], core, lang, 5)
    end
    lines[#lines + 1] = M.t(lang, "how_mon")
    detail = { title = row.name, lines = lines }
  elseif kind == "ni" then
    local te = cat.tags and cat.tags[rest] or {}
    row.name = M.tag_name(cat, rest, lang) .. " (" .. rest .. ")"
    row.fx_text = M.fx_summary(te.ni, core, lang, 3)
    row.how_text = clip(M.t(lang, "how_ni", M.tag_name(cat, rest, lang)), 36)
    lines[#lines + 1] = M.t(lang, "ni_head")
    fx_lines(te.ni)
    lines[#lines + 1] = M.t(lang, "how_ni", M.tag_name(cat, rest, lang))
    if te.egt == 1 then lines[#lines + 1] = M.t(lang, "egt_note") end
    detail = { title = row.name, lines = lines }
  elseif kind == "tmod" then
    local e = cat.tmods and cat.tmods[rest] or {}
    row.name = M.nm(e, lang)
    row.fx_text = M.fx_summary(e.fx, core, lang, 3)
    row.how_text = M.t(lang, "how_tmod")
    lines[#lines + 1] = M.t(lang, "sk_mod")
    fx_lines(e.fx)
    lines[#lines + 1] = M.t(lang, "how_tmod")
    detail = { title = row.name, lines = lines }
  end
  detail.title = detail.title ~= "?" and detail.title or row.name
  local tip_lines = {}
  tip_lines[#tip_lines + 1] = detail.title
  for _, l in ipairs(detail.lines) do tip_lines[#tip_lines + 1] = l end
  row.tip = M.join_tip(tip_lines, 13, 120)
  row.detail = detail
  return row
end

-- ===========================================================================
-- v0.2: tint colours & importance, dropdown pickers, route home, filtered browse
-- ===========================================================================
-- Colours follow the modifier-tint mod (创意工坊 3253723536): each effect name
-- carries the same §X code the tint mod gives it, and its order (M,V,O,l,G,Y,E,J)
-- decides which modifiers are listed first: M is the most important.
local TINT_RANK = { M = 1, V = 2, O = 3, l = 4, G = 5, Y = 6, E = 7, J = 8 }
M.TINT_RANK = TINT_RANK
local NO_RANK = 99

function M.colorize(text, code)
  if code and TINT_RANK[code] and text and text ~= "" then
    return "§" .. code .. text .. "§!"
  end
  return text
end

function M.fx_color(core, key)
  local p = core and core.fxnames and core.fxnames[key]
  local c = p and p[3]
  if c and TINT_RANK[c] then return c end
  return nil
end

-- Most important colour among the effects of an fx table.
function M.fx_rank(fx, core)
  local best, bc = NO_RANK, nil
  for k, v in pairs(fx or {}) do
    if type(v) == "number" and v ~= 0 then
      local c = M.fx_color(core, k)
      local r = c and TINT_RANK[c] or NO_RANK
      if r < best then best, bc = r, c end
    end
  end
  return best, bc
end

-- Stored rank for catalog entries (mods, tmods, tags' ni); falls back to fx.
local function entry_rank(e, core)
  if not e then return NO_RANK, nil end
  if e.imp then return e.imp, e.col end
  return M.fx_rank(e.fx, core)
end

local EXTRA = {
  f_all = { zh = "全部", en = "All" },
  f_now_cat = { zh = "类别：{1}", en = "Category: {1}" },
  f_now_fx = { zh = "具体修正：{1}", en = "Modifier: {1}" },
  f_pt = { zh = "期限：{1}", en = "Lifetime: {1}" },
  f_kind = { zh = "来源：{1}", en = "Source: {1}" },
  f_cat = { zh = "类别：{1}", en = "Category: {1}" },
  f_cont = { zh = "大洲：{1}", en = "Continent: {1}" },
  f_ctype = { zh = "国家类型：{1}", en = "Country type: {1}" },

  pt_all = { zh = "全部期限", en = "Any lifetime" },
  pt_perm = { zh = "永久修正", en = "Permanent" },
  pt_timed = { zh = "限时修正", en = "Timed" },
  kind_all = { zh = "全部来源", en = "All sources" },

  cont_all = { zh = "全部大洲", en = "All continents" },
  ctype_all = { zh = "全部国家", en = "All countries" },
  ctype_init = { zh = "初始国家（1444 已存在）", en = "Initial countries (exist in 1444)" },
  ctype_form = { zh = "可成立国家（1444 不存在）", en = "Formables (not in 1444)" },
  ctype_egt = { zh = "终局国家", en = "End-game countries" },
  ctype_other = { zh = "其它", en = "Other" },
  ctype_short_all = { zh = "全部", en = "all" },
  ctype_short_init = { zh = "初始", en = "initial" },
  ctype_short_form = { zh = "可成立", en = "formable" },
  ctype_short_egt = { zh = "终局", en = "end-game" },
  ctype_short_other = { zh = "其它", en = "other" },
  ctype_short_egt_init = { zh = "初始·终局", en = "initial+end" },
  ctype_short_form_egt = { zh = "可成立·终局", en = "formable+end" },

  pick_t_cat = { zh = "选择类别", en = "Choose category" },
  pick_t_fx = { zh = "选择具体修正", en = "Choose modifier" },
  pick_t_pt = { zh = "选择期限类型", en = "Choose lifetime" },
  pick_t_kind = { zh = "选择来源类型", en = "Choose source" },
  pick_t_cont = { zh = "选择大洲", en = "Choose continent" },
  pick_t_type = { zh = "选择国家类型", en = "Choose country type" },
  pick_title = { zh = "选择{1} ｜ 第 {2}/{3} 页（当前：{4}）", en = "Choose {1} | page {2}/{3} (now: {4})" },
  pick_empty = { zh = "没有可选项。", en = "No options." },

  now_sum_ff = { zh = "持有：永久 {1} 项，限时 {2} 项 ｜ 类别「{3}」· 修正「{4}」：{5} 项。悬停修正或点「详情」看效果与触发来源。", en = "Held: {1} permanent, {2} timed | Category '{3}', Modifier '{4}': {5}. Hover a modifier or press Details for effects and sources." },

  browse_hint3 = { zh = "期限「{1}」｜ 来源「{2}」｜ 类别「{3}」：{4} 条 ｜ 第 {5}/{6} 页 ｜ 按重要度排序（M›V›O›l›G›Y›E›J）", en = "Lifetime '{1}' | Source '{2}' | Category '{3}': {4} items | page {5}/{6} | sorted by importance (M>V>O>l>G>Y>E>J)" },

  home_sum = { zh = "主页 · {1} ｜ {2} 站 ｜ 修正 {3} 项 ｜ 已完成 {4} 项 ｜ ✔ 为已完成，○ 为未完成", en = "Home · {1} | {2} stops | {3} modifiers | {4} done | ✔ done, ○ not yet" },
  home_sum_custom = { zh = "主页 · 自定义路线 ｜ {1} 站 ｜ 已选修正 {2} 项 ｜ 已完成 {3} 项 ｜ ✔ 为已完成，○ 为未完成", en = "Home · custom route | {1} stops | {2} picked modifiers | {3} done | ✔ done, ○ not yet" },
  home_empty = { zh = "主页还没有路线：到「社区路线」选一条猴戏路线后点「应用到主页」，或在「自定义」规划后点「应用自定义路线」。", en = "No route applied yet: pick a monkey-business route under Community and press Apply to home, or plan one under Custom and press Apply custom route." },
  home_stop = { zh = "{1}. {2}（{3}）", en = "{1}. {2} ({3})" },
  home_n_mods = { zh = "{1} 项修正 · 已得 {2}", en = "{1} modifiers · {2} held" },
  home_cstop = { zh = "{1}. {2}（{3}）· {4} 年 · 已选 {5} 项", en = "{1}. {2} ({3}) · {4} · {5} picked" },
  home_cstop_none = { zh = "{1}. {2}（{3}）· {4} 年 · 未选修正", en = "{1}. {2} ({3}) · {4} · no modifier picked" },
  src_m_short = { zh = "任务奖励", en = "Mission reward" },
  src_d_short = { zh = "决议奖励", en = "Decision reward" },
  applied_tip = { zh = "已应用到主页：{1}", en = "Applied to home: {1}" },

  custom_no_targets_f = { zh = "当前筛选下没有可选的变身目标。", en = "No formable target matches these filters." },
  custom_right_add_f = { zh = "为第 {1} 站「{2}」挑选下一站（大洲：{3} ｜ 类型：{4}）：", en = "Pick the next stop after stop {1} '{2}' (continent: {3} | type: {4}):" },
  custom_home_none = { zh = "自定义路线还没有选任何修正。", en = "No modifier picked in the custom route yet." },
  ok = { zh = "已确认", en = "OK" },
}
for k, v in pairs(EXTRA) do P[k] = v end

local CONT_ZH = { europe = "欧洲", asia = "亚洲", africa = "非洲", north_america = "北美", south_america = "南美", oceania = "大洋洲" }
local CONT_EN = { europe = "Europe", asia = "Asia", africa = "Africa", north_america = "North America", south_america = "South America", oceania = "Oceania" }
M.CONTINENTS = { "europe", "asia", "africa", "north_america", "south_america", "oceania" }
M.CTYPE_FILTERS = { "all", "init", "form", "egt", "other" }
M.PT_FILTERS = { "all", "perm", "timed" }
M.CAT_FILTERS = { "all", "mil", "eco", "adm", "dip", "other" }
M.BROWSE_KINDS = { "missions", "decisions", "ideas", "policies", "reforms", "ages", "privileges", "triggered", "monuments", "ni" }
M.BROWSE_KIND_ALL = { "mods", "missions", "decisions", "ideas", "policies", "reforms", "ages", "privileges", "triggered", "monuments", "ni", "tmods" }

function M.cont_label(lang, code)
  if not code then return M.t(lang, "dash") end
  if code == "all" then return M.t(lang, "cont_all") end
  if lang == "zh" then return CONT_ZH[code] or code end
  return CONT_EN[code] or code
end

function M.ctype_label(lang, key)
  return M.t(lang, "ctype_" .. (key or "all"))
end

function M.ctype_short(lang, tag_entry)
  local e = tag_entry or {}
  local init = (e.init == 1 or e.init == true)
  local egt = (e.egt == 1 or e.egt == true)
  local form = e.formable and true or false
  local key
  if init and egt then key = "egt_init"
  elseif init then key = "init"
  elseif form and egt then key = "form_egt"
  elseif form then key = "form"
  elseif egt then key = "egt"
  else key = "other" end
  return M.t(lang, "ctype_short_" .. key)
end

-- ---------------------------------------------------------------------------
-- Effects with tint colours; summaries and tooltips keep the full text
-- ---------------------------------------------------------------------------
function M.fx_parts(fx, core, lang)
  local parts = {}
  for k, v in pairs(fx or {}) do
    if type(v) == "number" and v ~= 0 then
      local pairv = core.fxnames and core.fxnames[k]
      local nm = M.pair(pairv, lang, k)
      local c = pairv and pairv[3] or nil
      if c and not TINT_RANK[c] then c = nil end
      local unit = (core.units and core.units[k]) or "pct"
      local val = M.fmt_val(unit, v)
      parts[#parts + 1] = {
        key = k, name = nm, col = c, rank = c and TINT_RANK[c] or NO_RANK,
        value = v, unit = unit, text = nm .. " " .. val,
        ctext = M.colorize(nm, c) .. " " .. val,
      }
    end
  end
  table.sort(parts, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    local aa, bb = math.abs(a.value), math.abs(b.value)
    if aa ~= bb then return aa > bb end
    return a.key < b.key
  end)
  return parts
end

function M.fx_summary(fx, core, lang, limit)
  limit = limit or 3
  local parts = M.fx_parts(fx, core, lang)
  local out = {}
  for i = 1, math.min(#parts, limit) do out[#out + 1] = parts[i].ctext end
  if #out == 0 then return M.t(lang, "dash") end
  local s = table.concat(out, lang == "zh" and "，" or ", ")
  if #parts > limit then s = s .. M.t(lang, "more", #parts - limit) end
  return s
end

function M.fx_lines(fx, core, lang)
  local parts = M.fx_parts(fx, core, lang)
  local lines = {}
  for _, p in ipairs(parts) do lines[#lines + 1] = "• " .. p.ctext end
  if #lines == 0 then lines[1] = "• " .. M.t(lang, "no_fx") end
  return lines
end

-- Tooltips keep everything: no clipping at the old 12 lines / 120 chars.
function M.join_tip(lines, max_lines, max_chars)
  max_lines = max_lines or 40
  max_chars = max_chars or 260
  local out = {}
  for i = 1, math.min(#(lines or {}), max_lines) do
    out[#out + 1] = clip(tostring(lines[i]), max_chars)
  end
  if #(lines or {}) > max_lines then
    out[#out + 1] = "…"
  end
  return table.concat(out, "\n")
end

function M.mod_tooltip(ctx, key, held, prefix)
  local info = M.mod_detail(ctx, key, held)
  local lines = {}
  if prefix then lines[#lines + 1] = prefix end
  for _, l in ipairs(info.lines) do lines[#lines + 1] = l end
  return M.join_tip(lines, 40, 240)
end

-- ---------------------------------------------------------------------------
-- Now: rows filtered by category and by exact modifier, most important first
-- ---------------------------------------------------------------------------
function M.now_rows(catalog, core, lang, held, filter, fxkey)
  local rows = {}
  for key, h in pairs(held or {}) do
    local e = h.entry
    local cat = e.cat or "other"
    local ok = (not filter or filter == "all" or filter == cat)
    if ok and fxkey and fxkey ~= "all" and fxkey ~= key then ok = false end
    if ok then
      local imp, col = entry_rank(e, core)
      local nm = M.nm(e, lang)
      rows[#rows + 1] = {
        key = key,
        name = nm,
        cname = M.colorize(nm, col),
        col = col,
        imp = imp,
        fx_short = M.fx_summary(e.fx, core, lang, 2),
        src_short = M.src_text(e, catalog, lang),
        expires = h.expires,
        permanent = h.expires == nil,
        cat = cat,
        entry = e,
      }
    end
  end
  table.sort(rows, function(a, b)
    if a.permanent ~= b.permanent then return a.permanent end
    if a.imp ~= b.imp then return a.imp < b.imp end
    if a.name ~= b.name then return a.name < b.name end
    return a.key < b.key
  end)
  return rows
end

function M.now_fx_options(catalog, core, lang, held, catfilter)
  local rows = M.now_rows(catalog, core, lang, held, catfilter or "all", "all")
  local out = {}
  for _, r in ipairs(rows) do out[#out + 1] = { key = r.key, label = r.cname or r.name } end
  return out
end

-- ---------------------------------------------------------------------------
-- Pickers: the options behind every dropdown button
-- ---------------------------------------------------------------------------
function M.picker(pid, ctx, held, st)
  local lang = ctx.lang
  st = st or {}
  local opts = {}
  local title
  if pid == "now_cat" then
    title = "pick_t_cat"
    for _, k in ipairs(M.CAT_FILTERS) do
      opts[#opts + 1] = { key = k, label = M.t(lang, "cat_" .. k) }
    end
  elseif pid == "now_fx" then
    title = "pick_t_fx"
    opts[#opts + 1] = { key = "all", label = M.t(lang, "f_all") }
    for _, o in ipairs(M.now_fx_options(ctx.catalog, ctx.core, lang, held, st.now_cat or "all")) do
      opts[#opts + 1] = { key = o.key, label = o.label }
    end
  elseif pid == "b_pt" then
    title = "pick_t_pt"
    for _, k in ipairs(M.PT_FILTERS) do
      opts[#opts + 1] = { key = k, label = M.t(lang, k == "all" and "pt_all" or ("pt_" .. k)) }
    end
  elseif pid == "b_kind" then
    title = "pick_t_kind"
    opts[#opts + 1] = { key = "all", label = M.t(lang, "kind_all") }
    for _, k in ipairs(M.BROWSE_KINDS) do
      opts[#opts + 1] = { key = k, label = M.t(lang, "bk_" .. k) }
    end
  elseif pid == "b_cat" then
    title = "pick_t_cat"
    for _, k in ipairs(M.CAT_FILTERS) do
      opts[#opts + 1] = { key = k, label = M.t(lang, "cat_" .. k) }
    end
  elseif pid == "c_cont" then
    title = "pick_t_cont"
    opts[#opts + 1] = { key = "all", label = M.t(lang, "cont_all") }
    for _, k in ipairs(M.CONTINENTS) do
      opts[#opts + 1] = { key = k, label = M.cont_label(lang, k) }
    end
  elseif pid == "c_type" then
    title = "pick_t_type"
    for _, k in ipairs(M.CTYPE_FILTERS) do
      opts[#opts + 1] = { key = k, label = M.ctype_label(lang, k) }
    end
  end
  return { title = title and M.t(lang, title) or pid, opts = opts }
end

-- ---------------------------------------------------------------------------
-- Route home: whole route, every modifier, with completion ticks
-- ---------------------------------------------------------------------------
function M.tag_perm_mods(tag, catalog, core, lang, idx, held)
  local out, seen = {}, {}
  local function add(pk, kind, srcname)
    if not pk or seen[pk] then return end
    local e = catalog.mods and catalog.mods[pk]
    if not e then return end
    seen[pk] = true
    local imp, col = entry_rank(e, core)
    local nm = M.nm(e, lang)
    out[#out + 1] = {
      key = pk, name = nm, cname = M.colorize(nm, col), col = col, imp = imp,
      fx_short = M.fx_summary(e.fx, core, lang, 3), held = (held and held[pk] ~= nil) or false,
      src_kind = kind, src = srcname,
    }
  end
  for _, mk in ipairs(idx and idx.missions[tag] or {}) do
    local me = catalog.missions[mk]
    if me then
      for _, pk in ipairs(me.perm or {}) do add(pk, "m", M.nm(me, lang)) end
    end
  end
  for _, dk in ipairs(idx and idx.decisions[tag] or {}) do
    local de = catalog.decisions[dk]
    if de then
      for _, pk in ipairs(de.perm or {}) do add(pk, "d", M.nm(de, lang)) end
    end
  end
  table.sort(out, function(a, b)
    if a.imp ~= b.imp then return a.imp < b.imp end
    if a.name ~= b.name then return a.name < b.name end
    return a.key < b.key
  end)
  return out
end

-- Best (lowest) rank among a tag's permanent rewards: used to sort stop lists.
function M.tag_best_imp(tag, catalog, core, idx)
  local best, bc = NO_RANK, nil
  local function look(pk)
    local e = catalog.mods and catalog.mods[pk]
    if e then
      local r, c = entry_rank(e, core)
      if r < best then best, bc = r, c end
    end
  end
  for _, mk in ipairs(idx and idx.missions[tag] or {}) do
    local me = catalog.missions[mk]
    if me then for _, pk in ipairs(me.perm or {}) do look(pk) end end
  end
  for _, dk in ipairs(idx and idx.decisions[tag] or {}) do
    local de = catalog.decisions[dk]
    if de then for _, pk in ipairs(de.perm or {}) do look(pk) end end
  end
  return best, bc
end

local function stop_status(lang, i, cur_idx, visited, tag)
  local seen = (visited and visited[tag]) and true or false
  local reached = seen or (cur_idx ~= nil and i <= cur_idx)
  if cur_idx and i == cur_idx then return M.t(lang, "st_cur"), true end
  if reached then return M.t(lang, "st_passed"), true end
  if cur_idx and i == cur_idx + 1 then return M.t(lang, "st_next"), false end
  if i == 1 and not cur_idx then return M.t(lang, "st_start"), false end
  return M.t(lang, "st_later"), false
end

local function mark_of(done)
  return done and M.colorize("✔", "G") or "○"
end
M.mark_of = mark_of

function M.route_home_rows(route, ctx, idx, cur_tag, held, visited)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local tags = route.tags or {}
  local cur_idx
  for i, t in ipairs(tags) do if t == cur_tag then cur_idx = i end end
  local rows, detail = {}, {}
  local total, done = 0, 0
  for i, t in ipairs(tags) do
    local status, reached = stop_status(lang, i, cur_idx, visited, t)
    local mods = M.tag_perm_mods(t, cat, core, lang, idx, held)
    local nheld = 0
    for _, m in ipairs(mods) do if m.held then nheld = nheld + 1 end end
    total = total + #mods
    done = done + nheld
    local label = M.t(lang, "home_stop", i, M.tag_name(cat, t, lang), t)
    rows[#rows + 1] = {
      kind = "stop", mark = mark_of(reached), tag = t, idx = i,
      name = label, cname = M.colorize(label, reached and "G" or nil),
      fx = status, how = M.t(lang, "home_n_mods", #mods, nheld),
      imp = 0, reached = reached,
    }
    detail[#detail + 1] = { stop = t, idx = i }
    for _, m in ipairs(mods) do
      rows[#rows + 1] = {
        kind = "mod", mark = mark_of(m.held), tag = t,
        name = m.name, cname = m.cname, fx = m.fx_short,
        how = M.t(lang, m.src_kind == "m" and "src_m_short" or "src_d_short"),
        key = m.key, imp = m.imp, held = m.held, src_kind = m.src_kind, src = m.src,
      }
      detail[#detail + 1] = { key = m.key, tag = t }
    end
  end
  return rows, detail, { stops = #tags, total = total, done = done }
end

function M.custom_home_rows(custom, ctx, idx, cur_tag, held, visited)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local steps = custom and custom.steps or {}
  local cur_idx
  for i, st in ipairs(steps) do if st.tag == cur_tag then cur_idx = i end end
  local rows, detail = {}, {}
  local total, done = 0, 0
  for i, st in ipairs(steps) do
    local status, reached = stop_status(lang, i, cur_idx, visited, st.tag)
    local keys = {}
    for pk in pairs(st.mods or {}) do keys[#keys + 1] = pk end
    local mods = {}
    for _, pk in ipairs(keys) do
      local e = cat.mods and cat.mods[pk]
      if e then
        local imp, col = entry_rank(e, core)
        local nm = M.nm(e, lang)
        mods[#mods + 1] = {
          key = pk, name = nm, cname = M.colorize(nm, col), col = col, imp = imp,
          fx_short = M.fx_summary(e.fx, core, lang, 3), held = (held and held[pk] ~= nil) or false,
          src_kind = "m", src = "",
        }
      end
    end
    table.sort(mods, function(a, b)
      if a.imp ~= b.imp then return a.imp < b.imp end
      if a.name ~= b.name then return a.name < b.name end
      return a.key < b.key
    end)
    local nheld = 0
    for _, m in ipairs(mods) do if m.held then nheld = nheld + 1 end end
    total = total + #mods
    done = done + nheld
    local tname = M.tag_name(cat, st.tag, lang)
    local label
    if #mods > 0 then
      label = M.t(lang, "home_cstop", i, tname, st.tag, st.year, #mods)
    else
      label = M.t(lang, "home_cstop_none", i, tname, st.tag, st.year)
    end
    rows[#rows + 1] = {
      kind = "stop", mark = mark_of(reached), tag = st.tag, idx = i,
      name = label, cname = M.colorize(label, reached and "G" or nil),
      fx = status, how = M.t(lang, "home_n_mods", #mods, nheld), imp = 0, reached = reached, year = st.year,
    }
    detail[#detail + 1] = { custom_stop = i }
    for _, m in ipairs(mods) do
      rows[#rows + 1] = {
        kind = "mod", mark = mark_of(m.held), tag = st.tag,
        name = m.name, cname = m.cname, fx = m.fx_short,
        how = M.t(lang, "src_m_short"), key = m.key, imp = m.imp, held = m.held,
      }
      detail[#detail + 1] = { key = m.key, tag = st.tag }
    end
  end
  return rows, detail, { stops = #steps, total = total, done = done }
end

function M.home_hint(lang, title, stats, custom)
  if custom then
    return M.t(lang, "home_sum_custom", stats.stops, stats.total, stats.done)
  end
  return M.t(lang, "home_sum", title, stats.stops, stats.total, stats.done)
end

-- A stop's full details (home page): formation requirements + its rewards.
function M.home_stop_detail(tag, ctx, idx, held)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local lines = {}
  local tn = cat.tags and cat.tags[tag] or {}
  local bits = {}
  if tn.cont then bits[#bits + 1] = M.cont_label(lang, tn.cont) end
  bits[#bits + 1] = M.ctype_short(lang, tn)
  lines[#lines + 1] = table.concat(bits, " · ")
  if tn.egt == 1 then lines[#lines + 1] = M.t(lang, "egt_note") end
  local form = M.pick_formable(cat, tag, nil)
  if form then
    lines[#lines + 1] = M.t(lang, "form_head", form[lang == "zh" and "zh" or "en"] or form.decision)
    for _, l in ipairs(M.req_lines(form.req, cat, core, lang)) do lines[#lines + 1] = l end
  else
    lines[#lines + 1] = M.t(lang, "form_none")
  end
  local mods = M.tag_perm_mods(tag, cat, core, lang, idx, held)
  if #mods > 0 then
    lines[#lines + 1] = M.t(lang, "mis_head")
    for _, m in ipairs(mods) do
      local mark = m.held and " ✔" or ""
      lines[#lines + 1] = "• " .. m.cname .. mark .. M.t(lang, "colon") .. m.fx_short
    end
  else
    lines[#lines + 1] = M.t(lang, "mis_none")
  end
  return { title = M.tag_name(cat, tag, lang) .. " (" .. tag .. ")", lines = lines }
end

-- ---------------------------------------------------------------------------
-- Custom route: filterable targets (continent x country type), importance order
-- ---------------------------------------------------------------------------
function M.custom_targets(from_tag, ctx, used, filter)
  local cat, core, lang, idx = ctx.catalog, ctx.core, ctx.lang, ctx.idx
  filter = filter or {}
  local fcont, ftyp = filter.cont or "all", filter.typ or "all"
  local out = {}
  if not from_tag or from_tag == "" then return out end
  local te = cat.tags and cat.tags[from_tag]
  if te and te.egt == 1 then return out end
  for tag, list in pairs(cat.formables or {}) do
    if not (used and used[tag]) and list and #list > 0 then
      local form = M.pick_formable(cat, tag, from_tag)
      if form then
        local req = form.req or {}
        local nt = req.need_tags or {}
        local ok = (#nt == 0)
        if not ok then
          for _, x in ipairs(nt) do if x == from_tag then ok = true end end
        end
        if ok then
          local ti = cat.tags and cat.tags[tag] or {}
          local init, egt = ti.init == 1, ti.egt == 1
          if fcont ~= "all" and ti.cont ~= fcont then ok = false end
          if ok and ftyp ~= "all" then
            if ftyp == "init" then ok = init
            elseif ftyp == "form" then ok = not init
            elseif ftyp == "egt" then ok = egt
            elseif ftyp == "other" then ok = (not init) and (not egt) and not (cat.formables and cat.formables[tag]) end
          end
          if ok then
            local imp, col = NO_RANK, nil
            if idx then imp, col = M.tag_best_imp(tag, cat, core, idx) end
            local nm = M.tag_name(cat, tag, lang)
            out[#out + 1] = {
              tag = tag, name = nm, cname = M.colorize(nm, col), col = col, imp = imp,
              egt = egt, init = init, cont = ti.cont, form = form, formable = true,
              req_short = M.req_short(req, cat, core, lang, 2),
            }
          end
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.imp ~= b.imp then return a.imp < b.imp end
    if a.egt ~= b.egt then return not a.egt end
    if a.name ~= b.name then return a.name < b.name end
    return a.tag < b.tag
  end)
  return out
end

function M.custom_target_tip(t, ctx)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local lines = { t.name .. " (" .. t.tag .. ")" }
  local bits = {}
  if t.cont then bits[#bits + 1] = M.cont_label(lang, t.cont) end
  bits[#bits + 1] = M.ctype_short(lang, t)
  lines[#lines + 1] = table.concat(bits, " · ")
  if t.form then
    lines[#lines + 1] = M.t(lang, "form_head", t.form[lang == "zh" and "zh" or "en"] or t.form.decision)
    for _, l in ipairs(M.req_lines(t.form.req, cat, core, lang)) do lines[#lines + 1] = l end
  end
  if t.egt then lines[#lines + 1] = M.t(lang, "egt_note") end
  return M.join_tip(lines, 40, 240)
end

function M.custom_mod_pool(step, ctx, idx)
  local cat, core, lang = ctx.catalog, ctx.core, ctx.lang
  local out, seen = {}, {}
  local function add(pk, kind, srcname)
    if not pk or seen[pk] then return end
    local e = cat.mods and cat.mods[pk]
    if not e then return end
    seen[pk] = true
    local imp, col = entry_rank(e, core)
    local nm = M.nm(e, lang)
    out[#out + 1] = {
      key = pk, name = nm, cname = M.colorize(nm, col), col = col, imp = imp,
      fx_short = M.fx_summary(e.fx, core, lang, 2), cat = e.cat or "other", kind = kind, src = srcname,
    }
  end
  local tag = step and step.tag
  if not tag then return out end
  for _, mk in ipairs(idx and idx.missions[tag] or {}) do
    local me = cat.missions[mk]
    if me then
      for _, pk in ipairs(me.perm or {}) do add(pk, "m", M.nm(me, lang)) end
    end
  end
  for _, dk in ipairs(idx and idx.decisions[tag] or {}) do
    local de = cat.decisions[dk]
    if de then
      for _, pk in ipairs(de.perm or {}) do add(pk, "d", M.nm(de, lang)) end
    end
  end
  table.sort(out, function(a, b)
    if a.imp ~= b.imp then return a.imp < b.imp end
    if a.name ~= b.name then return a.name < b.name end
    return a.key < b.key
  end)
  return out
end

-- Custom summary: no clipping; adds how many picked modifiers are already held.
function M.custom_summary_text(custom, ctx, idx)
  local cat, lang = ctx.catalog, ctx.lang
  local s = M.custom_summary(custom, ctx, idx)
  local lines = {}
  lines[#lines + 1] = M.t(lang, "custom_sum_steps", s.n, s.total, s.unique)
  local st, i = M.custom_step(custom)
  if st then
    lines[#lines + 1] = M.t(lang, "custom_sum_sel", i, M.tag_name(cat, st.tag, lang), st.tag, st.year)
  end
  if custom and custom.mode == "add" then
    lines[#lines + 1] = M.t(lang, "custom_sum_addmode")
  end
  if s.fx_text ~= "" then
    lines[#lines + 1] = M.t(lang, "custom_sum_fx", s.fx_text)
  else
    lines[#lines + 1] = M.t(lang, "custom_sum_none")
  end
  for _, w in ipairs(s.warns) do lines[#lines + 1] = w end
  return table.concat(lines, "\n")
end

-- ---------------------------------------------------------------------------
-- Browse: 3 independent filters (lifetime, source kind, category), importance order
-- ---------------------------------------------------------------------------
local function best_of_mods(catalog, core, perm)
  local best, bc = NO_RANK, nil
  for _, pk in ipairs(perm or {}) do
    local e = catalog.mods and catalog.mods[pk]
    local r, c = entry_rank(e, core)
    if r < best then best, bc = r, c end
  end
  return best, bc
end

function M.browse_keys(ctx, filter)
  local catalog, systems, core, lang = ctx.catalog, ctx.systems, ctx.core, ctx.lang
  filter = filter or {}
  local pt = filter.pt or "all"
  local kindf = filter.kind or "all"
  local catf = filter.cat or "all"
  local out = {}
  local function add(id, name, c, hp, ht, imp, col)
    if catf ~= "all" and tostring(c or "other"):lower() ~= catf then return end
    if pt == "perm" and not hp then return end
    if pt == "timed" and not ht then return end
    col = col or nil
    out[#out + 1] = { id = id, name = name, imp = imp or NO_RANK, col = col, cname = M.colorize(name, col) }
  end
  local kinds = (kindf == "all") and M.BROWSE_KIND_ALL or { kindf }
  for _, kind in ipairs(kinds) do
    if kind == "mods" then
      for key, e in pairs(catalog.mods or {}) do
        local imp, col = entry_rank(e, core)
        add("mod:" .. key, M.nm(e, lang), e.cat, true, false, imp, col)
      end
    elseif kind == "tmods" then
      for key, e in pairs(catalog.tmods or {}) do
        local imp, col = entry_rank(e, core)
        add("tmod:" .. key, M.nm(e, lang), e.cat, false, true, imp, col)
      end
    elseif kind == "missions" then
      for key, e in pairs(catalog.missions or {}) do
        local imp, col = best_of_mods(catalog, core, e.perm)
        add("mis:" .. key, M.nm(e, lang), e.cat, #(e.perm or {}) > 0, #(e.temp or {}) > 0, imp, col)
      end
    elseif kind == "decisions" then
      for key, e in pairs(catalog.decisions or {}) do
        local imp, col = best_of_mods(catalog, core, e.perm)
        add("dec:" .. key, M.nm(e, lang), e.cat, #(e.perm or {}) > 0, #(e.temp or {}) > 0, imp, col)
      end
    elseif kind == "ideas" then
      for gkey, g in pairs(systems.idea_groups or {}) do
        local gn = M.nm(g, lang)
        local imp0, col0 = M.fx_rank(g.bonus, core)
        add("idea:" .. gkey .. "#0", gn .. " · " .. M.t(lang, "sk_ideabonus"), g.cat, true, false, imp0, col0)
        for i, idea in ipairs(g.ideas or {}) do
          local imp, col = M.fx_rank(idea.fx, core)
          add("idea:" .. gkey .. "#" .. i, M.nm(idea, lang) .. " · " .. gn, g.cat, true, false, imp, col)
        end
      end
    elseif kind == "policies" then
      for key, e in pairs(systems.policies or {}) do
        local imp, col = M.fx_rank(e.fx, core)
        add("pol:" .. key, M.nm(e, lang), e.cat2, true, false, imp, col)
      end
    elseif kind == "reforms" then
      for key, e in pairs(systems.reforms or {}) do
        local imp, col = M.fx_rank(e.fx, core)
        add("ref:" .. key, M.nm(e, lang), e.cat, true, false, imp, col)
      end
    elseif kind == "ages" then
      for ak, a in pairs(systems.ages or {}) do
        for bk, ab in pairs(a.abilities or {}) do
          local imp, col = M.fx_rank(ab.fx, core)
          add("age:" .. ak .. "#" .. bk, M.nm(ab, lang) .. " · " .. M.nm(a, lang), ab.cat, true, false, imp, col)
        end
      end
    elseif kind == "privileges" then
      for key, e in pairs(systems.privileges or {}) do
        local imp, col = M.fx_rank(e.fx, core)
        add("priv:" .. key, M.nm(e, lang), e.cat, true, false, imp, col)
      end
    elseif kind == "triggered" then
      for key, e in pairs(systems.triggered or {}) do
        local imp, col = M.fx_rank(e.fx, core)
        add("trig:" .. key, M.nm(e, lang), e.cat, true, false, imp, col)
      end
    elseif kind == "monuments" then
      for key, e in pairs(systems.monuments or {}) do
        local best, bc = NO_RANK, nil
        for _, tfx in pairs(e.tiers or {}) do
          local r, c = M.fx_rank(tfx, core)
          if r < best then best, bc = r, c end
        end
        add("mon:" .. key, M.nm(e, lang), e.cat, true, false, best, bc)
      end
    elseif kind == "ni" then
      for tag, te in pairs(catalog.tags or {}) do
        if te.ni then
          local imp, col = te.nimp, te.ncol
          if not imp then imp, col = M.fx_rank(te.ni, core) end
          add("ni:" .. tag, M.nm(te, lang) .. " (" .. tag .. ")", te.nicat, true, false, imp, col)
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.imp ~= b.imp then return a.imp < b.imp end
    if a.name ~= b.name then return a.name < b.name end
    return a.id < b.id
  end)
  return out
end

function M.browse_hint(lang, filter, n, page, pages)
  local ptl = M.t(lang, filter.pt == "all" and "pt_all" or ("pt_" .. filter.pt))
  local kl = filter.kind == "all" and M.t(lang, "kind_all") or M.t(lang, "bk_" .. filter.kind)
  local cl = M.t(lang, "cat_" .. (filter.cat or "all"))
  return M.t(lang, "browse_hint3", ptl, kl, cl, n, page, pages)
end

-- Colour of a browse row: same rule as the importance sort.
local function row_col(id, ctx)
  local cat, sys, core = ctx.catalog, ctx.systems, ctx.core
  local kind, rest = tostring(id):match("^(%a+):(.+)$")
  if kind == "mod" then
    local e = cat.mods and cat.mods[rest]
    local _, c = entry_rank(e, core); return c
  elseif kind == "tmod" then
    local e = cat.tmods and cat.tmods[rest]
    local _, c = entry_rank(e, core); return c
  elseif kind == "mis" then
    local e = cat.missions and cat.missions[rest]
    local _, c = best_of_mods(cat, core, e and e.perm); return c
  elseif kind == "dec" then
    local e = cat.decisions and cat.decisions[rest]
    local _, c = best_of_mods(cat, core, e and e.perm); return c
  elseif kind == "idea" then
    local gkey, idxs = tostring(rest):match("^(.+)#(%d+)$")
    local g = gkey and sys.idea_groups and sys.idea_groups[gkey]
    if not g then return nil end
    if tonumber(idxs) == 0 then local _, c = M.fx_rank(g.bonus, core); return c end
    local idea = g.ideas and g.ideas[tonumber(idxs)]
    local _, c = M.fx_rank(idea and idea.fx, core); return c
  elseif kind == "pol" then
    local e = sys.policies and sys.policies[rest]; local _, c = M.fx_rank(e and e.fx, core); return c
  elseif kind == "ref" then
    local e = sys.reforms and sys.reforms[rest]; local _, c = M.fx_rank(e and e.fx, core); return c
  elseif kind == "age" then
    local ak, bk = tostring(rest):match("^([^#]+)#(.+)$")
    local a = ak and sys.ages and sys.ages[ak]
    local ab = a and a.abilities and a.abilities[bk]
    local _, c = M.fx_rank(ab and ab.fx, core); return c
  elseif kind == "priv" then
    local e = sys.privileges and sys.privileges[rest]; local _, c = M.fx_rank(e and e.fx, core); return c
  elseif kind == "trig" then
    local e = sys.triggered and sys.triggered[rest]; local _, c = M.fx_rank(e and e.fx, core); return c
  elseif kind == "mon" then
    local e = sys.monuments and sys.monuments[rest]
    local best, bc = NO_RANK, nil
    for _, tfx in pairs((e and e.tiers) or {}) do
      local r, c = M.fx_rank(tfx, core)
      if r < best then best, bc = r, c end
    end
    return bc
  elseif kind == "ni" then
    local te = cat.tags and cat.tags[rest]
    if te then
      if te.ncol then return te.ncol end
      local _, c = M.fx_rank(te.ni, core); return c
    end
  end
  return nil
end

local browse_row_base = M.browse_row
function M.browse_row(id, ctx, held)
  local r = browse_row_base(id, ctx, held)
  local col = row_col(id, ctx)
  r.col = col
  r.cname = M.colorize(r.name, col)
  local tl = {}
  if r.detail and r.detail.title and r.detail.title ~= "?" then tl[#tl + 1] = r.detail.title end
  for _, l in ipairs((r.detail and r.detail.lines) or {}) do tl[#tl + 1] = l end
  if #tl > 0 then r.tip = M.join_tip(tl, 40, 260) end
  return r
end

function M.route_tooltip(row, ctx, idx, cur_tag, held)
  local info = M.route_detail(row, ctx.catalog, ctx.core, ctx.lang, idx, cur_tag, held)
  return M.join_tip(info.lines, 40, 240)
end

return M
