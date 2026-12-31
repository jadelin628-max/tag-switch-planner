"""Turn Clausewitz trigger blocks into compact, language-neutral atoms.

Atoms are small JSON arrays rendered by lua/core.lua in the player's language:
  ["tt", loc_key]            a scripted tooltip (localised by the game's texts)
  ["or", [[...], [...]]]     alternatives
  ["not", [...]]             negation
  ["tag", "CAS"]             must be that tag
  ["rel", "protestant"] ...  names looked up in core.reqnames
  ["stat", "army_size", 80]  numeric threshold
  ...
Unknown blocks are skipped rather than shown raw.
"""
import re

NAME_KINDS = {"rel", "relg", "cul", "culg", "region", "area", "cgroup2", "trade_goods", "estate"}

SIMPLE = {
    "religion": "rel",
    "religion_group": "relg",
    "primary_culture": "cul",
    "culture_group": "culg",
    "has_idea_group": "ideagroup",
    "full_idea_group": "ideafull",
    "has_idea": "idea",
    "has_reform": "reform",
    "has_estate_privilege": "priv",
    "current_age": "age",
    "mission_completed": "mission",
    "tag": "tag",
}

BOOLS = {
    "is_subject": "subject",
    "is_at_war": "atwar",
    "is_emperor": "emperor",
    "is_defender_of_faith": "dof",
}

NUM = {
    "stability": ("stability", "ge"),
    "prestige": ("prestige", "ge"),
    "army_size": ("army_size", "ge"),
    "army_size_percentage": ("army_pct", "ge"),
    "navy_size": ("navy_size", "ge"),
    "navy_size_percentage": ("navy_pct", "ge"),
    "naval_forcelimit": ("naval_forcelimit", "ge"),
    "total_development": ("total_dev", "ge"),
    "num_of_cities": ("cities", "ge"),
    "treasury": ("treasury", "ge"),
    "army_tradition": ("army_trad", "ge"),
    "navy_tradition": ("navy_trad", "ge"),
    "legitimacy_equivalent": ("legitimacy", "ge"),
    "republican_tradition": ("rep_trad", "ge"),
    "devotion": ("devotion", "ge"),
    "horde_unity": ("horde_unity", "ge"),
    "meritocracy": ("meritocracy", "ge"),
    "corruption": ("corruption", "le"),
    "manpower_percentage": ("manpower_pct", "ge"),
    "monthly_income": ("monthly_income", "ge"),
    "num_of_loans": ("loans", "le"),
    "crown_land_share": ("crown_land", "ge"),
    "reform_level": ("reform_level", "ge"),
    "hre_size": ("hre_size", "ge"),
    "num_of_allies": ("allies", "ge"),
    "num_of_non_tributary_subjects": ("subjects", "ge"),
    "num_of_heavy_ship": ("heavy_ship", "ge"),
    "num_of_light_ship": ("light_ship", "ge"),
    "num_of_galley": ("galley", "ge"),
    "num_of_generals": ("generals", "ge"),
    "num_of_merchants": ("merchants", "ge"),
    "monthly_adm": ("monthly_adm", "ge"),
    "monthly_dip": ("monthly_dip", "ge"),
    "monthly_mil": ("monthly_mil", "ge"),
    "government_reform_progress": ("reform_progress", "ge"),
    "absolutism": ("absolutism", "ge"),
    "innovativeness": ("innovativeness", "ge"),
    "religious_unity": ("religious_unity", "ge"),
    "war_exhaustion": ("war_exhaustion", "le"),
    "average_autonomy": ("autonomy", "le"),
    "grown_by_development": ("grown_dev", "ge"),
    "grown_by_states": ("grown_states", "ge"),
}

SKIP_KEYS = {
    "ai", "normal_or_historical_nations", "is_playing_custom_nation", "was_never_end_game_tag_trigger",
    "is_free_or_tributary_trigger", "is_colonial_nation", "is_former_colonial_nation", "has_dlc",
    "not_in_mission_preview_mode", "has_country_flag", "custom_trigger_tooltip", "hidden_trigger",
    "calc_true_if", "has_reform", "country_or_non_sovereign_subject_holds", "has_country_shield",
    "is_nomad", "has_regent", "has_regency", "is_revolutionary", "is_emperor_of_china",
}


def num(v):
    try:
        f = float(v)
        return int(f) if f == int(f) else f
    except (TypeError, ValueError):
        return None


def _ai_gated(block):
    if not hasattr(block, "items"):
        return False
    keys = {k for k, _, _ in block.items if k}
    return "ai" in keys or "is_playing_custom_nation" in keys


def _join(a, b):
    a = [x for x in a if x]
    return a + [x for x in b if x]


def atoms(block, depth=0):
    """Atoms for a trigger block (list of conditions joined as AND)."""
    if block is None or not hasattr(block, "items") or depth > 6:
        return []
    # custom tooltip replaces the rest of this block, as the game's tooltip does
    for k, o, v in block.items:
        if k == "custom_trigger_tooltip" and hasattr(v, "scalar"):
            key = v.scalar("tooltip")
            if key:
                return [["tt", key]]
    out = []
    if_branches = []
    for k, o, v in block.items:
        if not k:
            continue
        if k == "custom_trigger_tooltip" and hasattr(v, "scalar"):
            key = v.scalar("tooltip")
            if key:
                out.append(["tt", key])
            continue
        if k == "NOT":
            inner = atoms(v, depth + 1)
            if inner:
                out.append(["not", inner])
            continue
        if k == "OR":
            branches = []
            for bk, bo, bv in v.items:
                if bk in ("AND", "OR") and hasattr(bv, "items"):
                    if _ai_gated(bv):
                        continue
                    a = atoms(bv, depth + 1)
                    if a:
                        branches.append(a)
                elif bk and hasattr(bv, "items"):
                    if _ai_gated(bv):
                        continue
                    a = atoms(bv, depth + 1)
                    if a:
                        branches.append(a)
                elif bk:
                    a = atoms(v.__class__([(bk, bo, bv)]), depth + 1) if False else _scalar_atom(bk, bv)
                    if a:
                        branches.append([a])
            if len(branches) == 1:
                out.extend(branches[0])
            elif branches:
                out.append(["or", branches[:6]])
            continue
        if k == "AND":
            if _ai_gated(v):
                continue
            out.extend(atoms(v, depth + 1))
            continue
        if k == "if":
            if hasattr(v, "items"):
                body = atoms_without(v, ("limit",), depth + 1)
                if body:
                    if_branches.append(body)
            continue
        if k in ("else_if", "else"):
            if hasattr(v, "items"):
                body = atoms_without(v, ("limit",), depth + 1)
                if body:
                    if_branches.append(body)
            continue
        if k == "calc_true_if":
            key = v.scalar("desc") if hasattr(v, "scalar") else None
            if key:
                out.append(["tt", key])
            continue
        if k == "has_institution" and not hasattr(v, "items"):
            out.append(["institution", v])
            continue
        if k == "is_ahead_of_time_in_technology" and hasattr(v, "items"):
            tech = v.scalar("tech")
            if tech:
                out.append(["ahead_tech", tech])
            continue
        if k == "capital_scope" and hasattr(v, "items"):
            dv = num(v.scalar("development"))
            if dv is not None:
                out.append(["stat", "capital_dev", dv, "ge"])
            continue
        if k == "hidden_trigger":
            out.extend(atoms(v, depth + 1))
            continue
        if k in SIMPLE and not hasattr(v, "items"):
            out.append([SIMPLE[k], v])
            continue
        if k in BOOLS and not hasattr(v, "items"):
            out.append([BOOLS[k], v == "yes"])
            continue
        if k in NUM and not hasattr(v, "items"):
            n = num(v)
            if n is not None:
                out.append(["stat", NUM[k][0], n, NUM[k][1]])
            continue
        if k in ("owns", "owns_core_province", "owns_or_non_sovereign_subject_of") and not hasattr(v, "items"):
            if v.isdigit():
                code = "own" if k == "owns" else ("ownc" if k == "owns_core_province" else "ownn")
                out.append([code, int(v)])
            continue
        if k in ("num_of_owned_provinces_with", "num_of_provinces_owned_or_owned_by_non_sovereign_subjects_with") and hasattr(v, "items"):
            n = num(v.scalar("value"))
            if n is not None:
                for fld, kind in (("region", "region"), ("area", "area"), ("culture_group", "culg"), ("culture", "cul")):
                    val = v.scalar(fld)
                    if val:
                        out.append(["ownnum", n, kind, val])
                        break
                else:
                    out.append(["ownnum", n, "", ""])
            continue
        if k in ("estate_loyalty", "estate_influence", "num_of_estate_privileges") and hasattr(v, "items"):
            estate = v.scalar("estate") or ""
            n = num(v.scalar("loyalty") or v.scalar("influence") or v.scalar("value"))
            if n is not None:
                code = {"estate_loyalty": "estate_loy", "estate_influence": "estate_inf",
                        "num_of_estate_privileges": "estate_privs"}[k]
                out.append([code, estate, n])
            continue
        if k in ("exists",) and not hasattr(v, "items"):
            out.append(["exists", v])
            continue
        if k == "government_rank" and not hasattr(v, "items"):
            n = num(v)
            if n is not None:
                out.append(["rank", n])
            continue
        if k == "is_year" and not hasattr(v, "items"):
            n = num(v)
            if n is not None:
                out.append(["year", n])
            continue
        if k == "has_global_modifier_value" and hasattr(v, "items"):
            which = v.scalar("which")
            n = num(v.scalar("value"))
            if which and n is not None:
                out.append(["gmod", which, n])
            continue
        if k in ("army_size", "navy_size") and hasattr(v, "items"):
            continue
        if k.isdigit() and hasattr(v, "items"):
            if v.scalar("owned_by") == "ROOT" or v.scalar("country_or_non_sovereign_subject_holds") == "ROOT":
                if v.scalar("is_core") == "ROOT":
                    out.append(["ownc", int(k)])
                else:
                    out.append(["own", int(k)])
            elif v.scalar("is_state") == "yes":
                out.append(["provstate", int(k)])
            continue
        if (k.endswith("_area") or k.endswith("_region")) and hasattr(v, "items"):
            if v.scalar("owned_by") == "ROOT" or v.scalar("country_or_non_sovereign_subject_holds") == "ROOT":
                code = "own_area" if k.endswith("_area") else "own_region"
                out.append([code, k])
            continue
        if k in ("area", "region") and isinstance(v, str) and depth > 0:
            out.append(["in_scope_area", v])
            continue
        # scalar fallback (kept for transparency on unfamiliar keys)
        if not hasattr(v, "items") and depth <= 2 and k not in SKIP_KEYS and not k.startswith("is_") \
                and not k.startswith("has_") and not k.startswith("num_"):
            pass
    if if_branches:
        if len(if_branches) == 1:
            out.extend(if_branches[0])
        else:
            out.append(["or", if_branches[:4]])
    return out


def atoms_without(block, skip_keys, depth=0):
    """Atoms of a block ignoring the given keys (an if-branch's limit)."""
    sub = block.__class__([(k, o, v) for (k, o, v) in block.items if k not in skip_keys])
    return atoms(sub, depth)


def _scalar_atom(k, v):
    if k in SIMPLE:
        return [SIMPLE[k], v]
    if k in BOOLS:
        return [BOOLS[k], v == "yes"]
    if k in NUM:
        n = num(v)
        if n is not None:
            return ["stat", NUM[k][0], n, NUM[k][1]]
    return None


def clean_loc(s):
    if not s:
        return ""
    s = re.sub(r"§.", "", s)
    s = s.replace("\\n", "\n").replace("\r", "")
    s = re.sub(r"\[[^\]]+\]", "", s)
    s = re.sub(r"[ \t]+", " ", s)
    s = re.sub(r"\n +", "\n", s)
    return s.strip()


def tt_keys(atoms_list):
    keys = set()

    def rec(a):
        if not isinstance(a, list) or not a:
            return
        if a[0] == "tt" and len(a) > 1:
            keys.add(a[1])
        elif a[0] == "or":
            for b in a[1]:
                for x in b:
                    rec(x)
        elif a[0] == "not":
            for x in a[1]:
                rec(x)

    for a in atoms_list or []:
        rec(a)
    return keys


def name_keys(atoms_list):
    keys = set()

    def rec(a):
        if not isinstance(a, list) or not a:
            return
        if a[0] in NAME_KINDS and len(a) > 1 and isinstance(a[1], str):
            keys.add(a[1])
        elif a[0] in ("own_area", "own_region", "institution") and len(a) > 1 and isinstance(a[1], str):
            keys.add(a[1])
        elif a[0] == "ownnum" and len(a) > 3 and a[3]:
            keys.add(a[3])
        elif a[0] == "or":
            for b in a[1]:
                for x in b:
                    rec(x)
        elif a[0] == "not":
            for x in a[1]:
                rec(x)

    for a in atoms_list or []:
        rec(a)
    return keys
