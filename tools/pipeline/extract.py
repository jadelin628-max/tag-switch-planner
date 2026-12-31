"""Extract EU4 1.37.5 game data into raw structures for the Tag Switch Planner."""
import os
import re
import glob
import json
import pickle
import time
import ck

G = r"D:/steam/steamapps/common/Europa Universalis IV"

RES_KEYS = {
    # structural rewards
    "add_permanent_claim": "permanent_claim",
    "add_claim": "claim",
    "add_core": "core",
    "add_accepted_culture": "accepted_culture",
    "add_country_modifier": "modifier",
    "add_government_reform": "reform",
    "add_idea_group": "idea_group",
    "free_idea_group": "free_idea_group",
    "swap_free_idea_group": "free_idea_group",
    "add_casus_belli": "casus_belli",
    "add_cb": "casus_belli",
    "add_personal_union": "personal_union",
    "add_legitimacy": "legitimacy",
    "add_stability": "stability",
    "add_prestige": "prestige",
    "add_republican_tradition": "republican_tradition",
    "add_horde_unity": "horde_unity",
    "add_devotion": "devotion",
    "add_meritocracy": "meritocracy",
    "add_army_tradition": "army_tradition",
    "add_navy_tradition": "navy_tradition",
    "add_absolutism": "absolutism",
    "add_splendor": "splendor",
    "add_government_reform_progress": "reform_progress",
    "add_government_power": "government_power",
    "add_mercantilism": "mercantilism",
    "add_colonist": "colonist",
    "add_merchant": "merchant",
    "add_missionary": "missionary",
    "add_diplomat": "diplomat",
    "add_mil_power": "mil_power",
    "add_adm_power": "adm_power",
    "add_dip_power": "dip_power",
    "add_years_of_manpower": "manpower",
    "add_manpower": "manpower",
    "add_treasury": "treasury",
    "add_country_manpower": "manpower",
    "add_innovativeness": "innovativeness",
    "add_revolutionary_zeal": "revolutionary_zeal",
    "change_government": "government",
    "change_government_type": "government",
    "add_ruler_personality": "ruler_personality",
    "add_heir_personality": "heir_personality",
    "add_ruler_modifier": "ruler_modifier",
    "add_heir_modifier": "heir_modifier",
}


class EffectAcc:
    def __init__(self):
        self.perm = []
        self.temp = []
        self.res = {}
        self.events = []
        self.tags = []

    def add_perm(self, name):
        if name and name not in self.perm:
            self.perm.append(name)

    def add_temp(self, name, dur):
        if name:
            self.temp.append([name, dur])

    def add_res(self, label):
        self.res[label] = self.res.get(label, 0) + 1

    def add_event(self, eid):
        if eid and eid not in self.events:
            self.events.append(eid)

    def merge(self, other):
        for k in other.perm:
            self.add_perm(k)
        self.temp.extend(other.temp)
        for k, v in other.res.items():
            self.res[k] = self.res.get(k, 0) + v
        for e in other.events:
            self.add_event(e)
        for t in other.tags:
            if t not in self.tags:
                self.tags.append(t)


def walk_effect(blk, acc, skip=()):
    if not isinstance(blk, ck.Block):
        return
    for k, o, v in blk.items:
        if k is None or k in skip:
            continue
        if k == "add_country_modifier" and isinstance(v, ck.Block):
            name = v.scalar("name")
            dur = v.scalar("duration", "-1")
            if dur == "-1":
                acc.add_perm(name)
            else:
                acc.add_temp(name, dur)
            continue
        if k in ("country_event", "province_event"):
            eid = v.scalar("id") if isinstance(v, ck.Block) else v
            if isinstance(eid, str):
                acc.add_event(eid)
            continue
        if k == "change_tag":
            if isinstance(v, str):
                acc.tags.append(v)
            continue
        if k in RES_KEYS and k != "add_country_modifier":
            acc.add_res(RES_KEYS[k])
            # continue walking? skip to avoid double counting nested; some blocks not blocks
            if isinstance(v, ck.Block):
                pass
            continue
        if isinstance(v, ck.Block):
            if k == "if":
                walk_effect(v, acc, skip=("limit",))
            elif k in ("random_list", "random", "else", "else_if"):
                walk_effect(v, acc, skip=("limit",))
            else:
                walk_effect(v, acc, skip=())


# ---------------------------------------------------------------- event modifiers
def load_event_modifiers():
    em = {}
    for path in sorted(glob.glob(G + "/common/event_modifiers/*.txt")):
        b = ck.parse_file(path)
        for k, o, v in b.items:
            if k is None or not isinstance(v, ck.Block):
                continue
            fx = {}
            for (mk, mo, mv) in v.items:
                if mk is None:
                    continue
                if isinstance(mv, ck.Block):
                    continue
                fx[mk] = mv
            if fx:
                em[k] = fx
    return em


# ---------------------------------------------------------------- events
def load_events():
    events = {}
    files = sorted(glob.glob(G + "/events/*.txt"))
    for path in files:
        try:
            b = ck.parse_file(path)
        except Exception as e:
            print("event parse fail", path, e)
            continue
        for k, o, v in b.items:
            if k not in ("country_event", "province_event") or not isinstance(v, ck.Block):
                continue
            eid = v.scalar("id")
            if not eid:
                continue
            acc = EffectAcc()
            imm = v.first("immediate")
            if isinstance(imm, ck.Block):
                walk_effect(imm, acc)
            for opt in v.blocks("option"):
                walk_effect(opt, acc, skip=("ai_chance",))
            # also option-like effects in immediate handled
            trig = v.first("trigger")
            events[eid] = {
                "id": eid,
                "file": os.path.basename(path),
                "title_key": v.scalar("title"),
                "perm": acc.perm,
                "temp": acc.temp,
                "res": acc.res,
                "events": acc.events,
                "tags": acc.tags,
                "triggered_only": v.scalar("is_triggered_only"),
                "fire_once": v.scalar("fire_only_once"),
                "trigger": trig if isinstance(trig, ck.Block) else None,
                "mtth": isinstance(v.first("mean_time_to_happen"), ck.Block),
            }
    return events


def closure(acc, events, depth=2):
    """Follow country_event references up to depth, merging their effects."""
    frontier = list(acc.events)
    seen = set(frontier)
    for _ in range(depth):
        nxt = []
        for eid in frontier:
            ev = events.get(eid)
            if not ev:
                continue
            for p in ev["perm"]:
                acc.add_perm(p)
            acc.temp.extend(ev["temp"])
            for k, v in ev["res"].items():
                acc.res[k] = acc.res.get(k, 0) + v
            for t in ev["tags"]:
                if t not in acc.tags:
                    acc.tags.append(t)
            for e2 in ev["events"]:
                if e2 not in seen:
                    seen.add(e2)
                    nxt.append(e2)
        frontier = nxt


# ---------------------------------------------------------------- missions
TREE_ATTRS = {"slot", "generic", "ai", "potential", "potential_on_load", "has_country_shield", "potential_on_load",
              "ai_mission", "weight", "country_shield"}
MISSION_HINT = {"trigger", "effect", "required_missions", "provinces_to_highlight", "icon"}


def find_tags_in(block):
    tags = []

    def rec(b, neg=False):
        if not isinstance(b, ck.Block):
            return
        for k, o, v in b.items:
            if k == "NOT":
                if isinstance(v, ck.Block):
                    rec(v, True)
                continue
            if k == "tag" and isinstance(v, str):
                if not neg and v not in tags:
                    tags.append(v)
            elif k == "tag" and isinstance(v, ck.Block):
                if not neg:
                    for x in v.list_values():
                        if isinstance(x, str) and x not in tags:
                            tags.append(x)
            elif isinstance(v, ck.Block):
                rec(v, neg)

    rec(block)
    return tags


def load_missions(events):
    missions = {}
    trees = {}
    files = sorted(glob.glob(G + "/missions/*.txt"))
    for path in files:
        try:
            b = ck.parse_file(path)
        except Exception as e:
            print("mission parse fail", path, e)
            continue
        fname = os.path.basename(path)
        for tk, to, tv in b.items:
            if tk is None or not isinstance(tv, ck.Block):
                continue
            if not tv.has("slot") and not tv.has("potential") and not tv.has("potential_on_load"):
                # maybe a bare mission? skip
                pass
            tags = []
            for key in ("potential", "potential_on_load"):
                pb = tv.first(key)
                if isinstance(pb, ck.Block):
                    for t in find_tags_in(pb):
                        if t not in tags:
                            tags.append(t)
            tree_missions = []
            for mk, mo, mv in tv.items:
                if mk is None or not isinstance(mv, ck.Block):
                    continue
                if mk in TREE_ATTRS:
                    continue
                keys = set(mv.keys())
                if not (keys & MISSION_HINT):
                    continue
                acc = EffectAcc()
                eff = mv.first("effect")
                if isinstance(eff, ck.Block):
                    walk_effect(eff, acc)
                direct_perm = list(acc.perm)
                direct_temp = list(acc.temp)
                closure(acc, events, depth=2)
                req = []
                rb = mv.first("required_missions")
                if isinstance(rb, ck.Block):
                    req = [x for x in rb.list_values() if isinstance(x, str)]
                trig = mv.first("trigger")
                missions[mk] = {
                    "key": mk,
                    "tree": tk,
                    "file": fname,
                    "tags": tags,
                    "req": req,
                    "perm": acc.perm,
                    "direct_perm": direct_perm,
                    "temp": acc.temp,
                    "direct_temp": direct_temp,
                    "res": acc.res,
                    "events": acc.events,
                    "change_tags": acc.tags,
                    "has_trigger": isinstance(trig, ck.Block),
                    "trigger": trig if isinstance(trig, ck.Block) else None,
                    "trigger_raw": mv.scalar("trigger"),
                }
                tree_missions.append(mk)
            trees[tk] = {"key": tk, "file": fname, "tags": tags, "missions": tree_missions,
                         "generic": tv.scalar("generic")}
    return missions, trees


# ---------------------------------------------------------------- decisions
def load_decisions(events):
    decisions = {}
    for path in sorted(glob.glob(G + "/decisions/*.txt")):
        try:
            b = ck.parse_file(path)
        except Exception as e:
            print("decision parse fail", path, e)
            continue
        fname = os.path.basename(path)

        def take(key, blk):
            acc = EffectAcc()
            eff = blk.first("effect")
            if isinstance(eff, ck.Block):
                walk_effect(eff, acc)
            direct_perm = list(acc.perm)
            closure(acc, events, depth=2)
            tags = []
            for key2 in ("potential", "allow"):
                pb = blk.first(key2)
                if isinstance(pb, ck.Block):
                    for t in find_tags_in(pb):
                        if t not in tags:
                            tags.append(t)
            pot = blk.first("potential")
            allow = blk.first("allow")
            decisions[key] = {
                "key": key,
                "file": fname,
                "major": blk.scalar("major"),
                "tags": tags,
                "perm": acc.perm,
                "direct_perm": direct_perm,
                "temp": acc.temp,
                "res": acc.res,
                "events": acc.events,
                "change_tags": acc.tags,
                "potential": pot if isinstance(pot, ck.Block) else None,
                "allow": allow if isinstance(allow, ck.Block) else None,
                "effect": eff if isinstance(eff, ck.Block) else None,
            }

        for k, o, v in b.items:
            if k == "country_decisions" and isinstance(v, ck.Block):
                for dk, do, dv in v.items:
                    if dk and isinstance(dv, ck.Block):
                        take(dk, dv)
            elif k and isinstance(v, ck.Block) and (v.has("potential") or v.has("allow")) and v.has("effect"):
                take(k, v)
    return decisions


# ---------------------------------------------------------------- ideas
def _fx_from_block(blk):
    fx = {}
    if not isinstance(blk, ck.Block):
        return fx
    for k, o, v in blk.items:
        if k is None:
            continue
        if isinstance(v, str) and k not in ("trigger", "potential", "allow", "ai_will_do"):
            fx[k] = v
    return fx


def load_ideas():
    groups = {}
    for path in sorted(glob.glob(G + "/common/ideas/*.txt")):
        base = os.path.basename(path)
        b = ck.parse_file(path)
        for k, o, v in b.items:
            if k is None or not isinstance(v, ck.Block):
                continue
            if not k.endswith("_ideas"):
                continue
            cat = v.scalar("category")
            bonus = _fx_from_block(v.first("bonus"))
            ideas = []
            for ik, io, iv in v.items:
                if ik in ("category", "bonus", "trigger", "ai_will_do", "important", "removed_effect", "effect"):
                    continue
                if isinstance(iv, ck.Block):
                    fx = _fx_from_block(iv)
                    if fx:
                        ideas.append({"key": ik, "fx": fx})
            if base == "00_country_ideas.txt" or (cat is None and bonus is not None):
                groups.setdefault("__country__", {})[k] = {"key": k, "bonus": bonus, "ideas": ideas}
            else:
                groups.setdefault("__groups__", {})[k] = {"key": k, "cat": cat, "bonus": bonus, "ideas": ideas}
    return groups.get("__groups__", {}), groups.get("__country__", {})


# ---------------------------------------------------------------- reforms / policies
def load_reforms():
    reforms = {}
    for path in sorted(glob.glob(G + "/common/government_reforms/*.txt")):
        b = ck.parse_file(path)
        for k, o, v in b.items:
            if k is None or not isinstance(v, ck.Block):
                continue
            fx = {}
            for fk in ("modifiers", "modifier"):
                fb = v.first(fk)
                if isinstance(fb, ck.Block):
                    for mk, mo, mv in fb.items:
                        if mk and isinstance(mv, str):
                            fx[mk] = mv
            # also direct modifier keys at top-level (other than non-mod keys)
            for mk, mo, mv in v.items:
                if mk in ("allow", "trigger", "ai_will_do", "effect", "on_enact", "can_select", "potential",
                          "removed_effect", "penalties", "conditional_modifier", "custom_trigger_tooltip"):
                    continue
                pass
            reforms[k] = {"key": k, "fx": fx, "has_modifier": bool(fx)}
    return reforms


def load_policies():
    policies = {}
    for path in sorted(glob.glob(G + "/common/policies/*.txt")):
        b = ck.parse_file(path)
        for k, o, v in b.items:
            if k is None or not isinstance(v, ck.Block):
                continue
            fx = {}
            for mk, mo, mv in v.items:
                if mk in ("monarch_power", "potential", "allow", "effect", "removed_effect", "ai_will_do", "custom_tooltip"):
                    continue
                if isinstance(mv, str):
                    fx[mk] = mv
            eff = v.first("effect")
            if isinstance(eff, ck.Block):
                for mk, mo, mv in eff.items:
                    if mk and isinstance(mv, str):
                        fx[mk] = mv
            req = []
            for key2 in ("potential", "allow"):
                pb = v.first(key2)
                if isinstance(pb, ck.Block):
                    def rec_req(b, neg=False):
                        if not isinstance(b, ck.Block):
                            return
                        for rk, ro, rv in b.items:
                            if rk == "NOT":
                                continue
                            if rk in ("OR", "AND", "hidden_trigger"):
                                rec_req(rv, neg)
                            elif rk in ("full_idea_group", "has_idea_group") and isinstance(rv, str):
                                if rv not in req:
                                    req.append(rv)
                    rec_req(pb)
            policies[k] = {"key": k, "cat": v.scalar("monarch_power"), "fx": fx, "req": req}
    return policies


# ---------------------------------------------------------------- ages
def load_ages():
    ages = {}
    b = ck.parse_file(G + "/common/ages/00_default.txt")
    for k, o, v in b.items:
        if k is None or not isinstance(v, ck.Block):
            continue
        abs_ = v.first("abilities")
        abilities = {}
        if isinstance(abs_, ck.Block):
            for ak, ao, av in abs_.items:
                if ak and isinstance(av, ck.Block):
                    fx = _fx_from_block(av.first("modifier"))
                    abilities[ak] = {"key": ak, "fx": fx}
        ages[k] = {"key": k, "abilities": abilities}
    return ages


# ---------------------------------------------------------------- estate privileges
def load_privileges():
    privs = {}
    for path in sorted(glob.glob(G + "/common/estate_privileges/*.txt")):
        b = ck.parse_file(path)
        for k, o, v in b.items:
            if k is None or not isinstance(v, ck.Block):
                continue
            fx = {}
            ben = v.first("benefits")
            if isinstance(ben, ck.Block):
                for mk, mo, mv in ben.items:
                    if mk and isinstance(mv, str):
                        fx[mk] = mv
            for mk, mo, mv in v.items:
                if mk in ("max_absolutism", "loyalty", "influence", "land_share", "icon"):
                    if isinstance(mv, str) and mk == "max_absolutism":
                        fx[mk] = mv
            privs[k] = {"key": k, "fx": fx}
    return privs


# ---------------------------------------------------------------- triggered modifiers
def load_triggered():
    out = {}
    b = ck.parse_file(G + "/common/triggered_modifiers/00_triggered_modifiers.txt")
    for k, o, v in b.items:
        if k is None or not isinstance(v, ck.Block):
            continue
        fx = {}
        for mk, mo, mv in v.items:
            if mk in ("potential", "trigger"):
                continue
            if isinstance(mv, str):
                fx[mk] = mv
        if fx:
            trig = v.first("trigger")
            pot = v.first("potential")
            out[k] = {"key": k, "fx": fx,
                      "trigger": trig if isinstance(trig, ck.Block) else None,
                      "potential": pot if isinstance(pot, ck.Block) else None}
    return out


# ---------------------------------------------------------------- monuments
def load_monuments():
    out = {}
    for path in sorted(glob.glob(G + "/common/great_projects/*.txt")):
        b = ck.parse_file(path)
        for k, o, v in b.items:
            if k is None or not isinstance(v, ck.Block):
                continue
            tiers = {}
            # blocks named tier_0 / tier_1 ... or "tier_1 = {...}"
            for tk, to, tv in v.items:
                if tk and tk.startswith("tier_") and isinstance(tv, ck.Block):
                    fx = {}
                    for fk in ("modifier", "province_modifiers", "area_modifier", "country_modifier"):
                        fb = tv.first(fk)
                        if isinstance(fb, ck.Block):
                            for mk, mo, mv in fb.items:
                                if mk and isinstance(mv, str):
                                    fx[mk] = mv
                    if fx:
                        tiers[tk] = fx
            if tiers:
                out[k] = {"key": k, "tiers": tiers, "start": v.scalar("start"), "type": v.scalar("type")}
    return out


def main():
    t0 = time.time()
    print("loading event modifiers...")
    em = load_event_modifiers()
    print("  ", len(em), "event modifiers", round(time.time() - t0, 1))
    print("loading events...")
    events = load_events()
    print("  ", len(events), "events", round(time.time() - t0, 1))
    print("loading missions...")
    missions, trees = load_missions(events)
    print("  ", len(missions), "missions in", len(trees), "trees", round(time.time() - t0, 1))
    print("loading decisions...")
    decisions = load_decisions(events)
    print("  ", len(decisions), "decisions", round(time.time() - t0, 1))
    print("loading ideas...")
    idea_groups, country_ideas = load_ideas()
    print("  ", len(idea_groups), "idea groups,", len(country_ideas), "country idea sets", round(time.time() - t0, 1))
    reforms = load_reforms()
    policies = load_policies()
    ages = load_ages()
    privs = load_privileges()
    triggered = load_triggered()
    monuments = load_monuments()
    print("  reforms", len(reforms), "policies", len(policies), "ages", len(ages), "privs", len(privs),
          "triggered", len(triggered), "monuments", len(monuments))
    # strip Blocks from decisions to allow pickling? Blocks are picklable by default (slots?). Use __getstate__?
    os.makedirs("out", exist_ok=True)
    with open("out/raw.pkl", "wb") as f:
        pickle.dump({
            "em": em, "events": events, "missions": missions, "trees": trees, "decisions": decisions,
            "idea_groups": idea_groups, "country_ideas": country_ideas, "reforms": reforms, "policies": policies,
            "ages": ages, "privs": privs, "triggered": triggered, "monuments": monuments,
        }, f)
    print("done in", round(time.time() - t0, 1), "s")


if __name__ == "__main__":
    main()
