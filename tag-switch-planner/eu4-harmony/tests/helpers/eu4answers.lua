-- Fake-game answers shared by the Tag Switch Planner tests.
-- Answers the capabilities a session reads, with a Castile-like start.
-- Lists the tests do not need are refused (the mod treats nil as "none").
local H = {}

H.mods = {
  { modifier = "administrative_efficiency", value = 0.10 },
  { modifier = "core_creation", value = -0.20 },
  { modifier = "diplomatic_annexation_cost", value = -0.35 },
  { modifier = "ae_impact", value = -0.10 },
  { modifier = "discipline", value = 0.05 },
}

function H.answers(mod, opts)
  opts = opts or {}
  local player = opts.player or "CAS"
  mod:answer("session.get", {
    number = 1, player = player, observing = false, date = { year = 1444, month = 11, day = 11 },
  })
  mod:answer("country.get", opts.country or {
    tag = player, manpower = 12000, max_manpower = 20000, stability = 1, prestige = 10,
    technology = { adm = 4, dip = 4, mil = 4 },
    army_tradition = 20, navy_tradition = 10,
    named_modifiers = {
      { key = "hab_ostende_company" },
      { key = "thriving_arms_industry", expires = { year = 1450, month = 1, day = 1 } },
    },
  })
  mod:answer("country.modifiers", opts.modifiers or { country = player, values = H.mods })
  mod:answer("mission.list", opts.missions or {
    { mission = "build_army_mission", name = "Build to Force Limit", column = 0, completed = false, can = true },
    { mission = "expand_country_mission", name = "Expand", column = 0, completed = false, can = false, reasons = { "Build to Force Limit" } },
    { mission = "conquer_paris", name = "Conquer Paris", column = 1, completed = true, can = false },
  })
  mod:answer("decision.list", opts.decisions or {
    { decision = "boh_abolish_the_elective_monarchy", name = "Abolish the Elective Monarchy", major = true, can = false, reasons = { "Is not Bohemia" } },
    { decision = "set_focus_on_professional_army", name = "Focus on a professional Army", major = false, can = true },
  })
  mod:answer("idea.list", opts.ideas or {
    { group = "aristocracy_ideas", name = "Aristocratic Ideas", category = "mil", taken = false, ideas = 0, of = 7, can = true },
  })
  mod:refuse("policy.list", "not_found", "no policy offered")
  mod:refuse("government.reforms", "not_ready", "no reform offered")
  mod:answer("age.get", opts.age or {
    age = "age_of_discovery", name = "Age of Discovery", splendor = 0,
    golden_era = { can = false },
  })
  mod:answer("age.abilities", opts.abilities or {
    { ability = "ab_justified_wars", name = "Justified Wars", taken = false, can = true },
  })
  mod:refuse("estate.list", "not_found", "no estate")
end

return H
