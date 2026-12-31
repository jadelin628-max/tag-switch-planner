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
  res_head = { zh = "附带收益：", en = "Also grants:" },
  form_head_one = { zh = "变为：{1}", en = "Changes tag to: {1}" },
  prereq_head = { zh = "前置任务：", en = "Prerequisites:" },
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
  ni_head = { zh = "国家理念合计：", en = "National ideas total:" },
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

function M.now_rows(catalog, core, lang, held)
  local rows = {}
  for key, h in pairs(held or {}) do
    local e = h.entry
    rows[#rows + 1] = {
      key = key,
      name = M.nm(e, lang),
      fx_short = M.fx_summary(e.fx, core, lang, 2),
      src_short = M.src_text(e, catalog, lang),
      expires = h.expires,
      permanent = h.expires == nil,
    }
  end
  table.sort(rows, function(a, b)
    if a.permanent ~= b.permanent then return a.permanent end
    return a.key < b.key
  end)
  return rows
end

function M.now_detail(row, catalog, core, lang, held)
  local e = catalog.mods[row.key] or {}
  local lines = {}
  if row.permanent then
    lines[#lines + 1] = M.t(lang, "perm")
  else
    lines[#lines + 1] = M.t(lang, "timed", M.fmt_date(row.expires))
  end
  lines[#lines + 1] = M.t(lang, "fx_head")
  for _, l in ipairs(M.fx_lines(e.fx, core, lang)) do lines[#lines + 1] = l end
  lines[#lines + 1] = M.t(lang, "src_head")
  local any = false
  for _, s in ipairs(M.src_list(e, catalog, lang)) do
    any = true
    local label
    if s.kind == "m" then
      label = M.t(lang, "src_mission", s.name)
    elseif s.kind == "d" then
      label = M.t(lang, "src_decision", s.name)
    else
      label = M.t(lang, "src_event_short", s.name)
    end
    if #s.tags > 0 then
      local tn = {}
      for i = 1, math.min(#s.tags, 4) do tn[#tn + 1] = M.tag_name(catalog, s.tags[i], lang) end
      label = label .. "（" .. table.concat(tn, M.t(lang, "list_sep")) .. "）"
    end
    lines[#lines + 1] = "• " .. label
  end
  if not any then lines[#lines + 1] = "• " .. M.t(lang, "dash") end
  if e.rm and e.rm > 0 then lines[#lines + 1] = M.t(lang, "rm_note", e.rm) end
  return { title = row.name, lines = lines }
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
      lines[#lines + 1] = "• " .. nm .. mark .. "：" .. M.fx_summary(fx, core, lang, 4)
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
function M.req_short(req, catalog, core, lang)
  req = req or {}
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
  if #parts > 4 then
    local head = {}
    for i = 1, 4 do head[#head + 1] = parts[i] end
    return table.concat(head, " · ") .. M.t(lang, "more", #parts - 4)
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
    local form
    if catalog.formables and catalog.formables[t] then form = catalog.formables[t][1] end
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

return M
