"""Assemble the Tag Switch Planner data files from raw extraction + localisation."""
import os
import re
import glob
import json
import pickle
import collections
import ck
import loc
import cond
from extract import G, TREE_ATTRS

WS_ZH = r"D:/steam/steamapps/workshop/content/236850/2976470733/localisation"
OUT = "out"

# ------------------------------------------------------------------ curated names
CURATED_ZH = {
    "global_autonomy": "最低自治度", "global_manpower_modifier": "国家人力修正", "global_tariffs": "国家关税",
    "manpower_recovery_speed": "人力恢复速度", "range": "范围", "global_tax_income": "国家税收收入",
    "heavy_ship_power": "重型战舰作战能力", "fire_damage_received": "受到的火力伤害",
    "global_colonial_growth": "全国殖民增长", "min_autonomy": "最低自治度", "army_tradition_decay": "陆军传统衰减",
    "reinforce_cost_modifier": "补充花费修正", "trade_range_modifier": "贸易范围修正", "global_sailors_modifier": "国家水手修正",
    "global_spy_defence": "全球间谍防御", "global_ship_cost": "船只花费", "shock_damage_received": "受到的冲击伤害",
    "has_galleass": "加莱赛船", "reduced_trade_penalty_on_non_main_tradenode": "非主贸易节点惩罚减免",
    "movement_speed_in_fleet_modifier": "舰队移动速度", "global_prosperity_growth": "全国繁荣度增长",
    "movement_speed_onto_off_boat_modifier": "上下船移动速度", "state_governing_cost": "州治理成本",
    "global_ship_recruit_speed": "全国造船速度", "merc_leader_army_tradition": "雇佣兵将领陆军传统",
    "light_ship_cost": "轻型战舰花费", "sailors_recovery_speed": "水手恢复速度", "light_ship_power": "轻型战舰作战能力",
    "global_religious_conversion_resistance": "全国改教抵抗", "landing_penalty": "登陆惩罚",
    "national_focus_years": "国家焦点冷却年数", "sea_repair": "海上修理", "global_rebel_suppression_efficiency": "全国叛军镇压效率",
    "global_regiment_cost": "全国军团花费", "morale_damage_received": "受到的士气伤害", "heavy_ship_cost": "重型战舰花费",
    "cb_on_religious_enemies": "对宗教敌人宣战理由", "diplomats": "外交官", "merchants": "商人团", "missionaries": "传教士",
    "colonists": "殖民队", "diplomatic_reputation": "外交声誉", "global_missionary_strength": "传教强度",
    "tolerance_of_heathens_capacity": "最大异教容忍度", "tolerance_of_heretics_capacity": "最大异端容忍度",
    "max_absolutism_effect": "专制度效果上限", "war_exhaustion": "每月厌战度", "prestige_decay": "威望衰减",
    "personal_union_income": "联统国收入", "land_forcelimit": "陆军规模上限", "global_manpower": "全国人力",
    "imperial_mandate": "天命增长修正", "imperial_authority": "帝国权威增长修正", "imperial_authority_value": "帝国权威修正",
    "government_reform_progress": "政府改革进度", "monthly_reform_progress": "每月改革进度",
    "chance_of_new_heir": "新继承人几率", "heir_chance": "新继承人几率", "female_advisor_chance": "女性顾问概率",
    "yearly_corruption": "每年腐败度", "interest": "年利息", "global_unrest": "全国叛乱度", "min_autonomy_in_territories": "自治领地最低自治度",
    "local_autonomy": "本地自治度", "local_core_creation": "本地核心化花费", "local_unrest": "本地叛乱度",
    "diplomatic_annexation_cost": "外交合并花费", "ae_impact": "侵略扩张影响", "core_creation": "核心化花费",
    "administrative_efficiency": "行政效率", "province_warscore_cost": "省份战争分数花费",
    "warscore_cost_vs_other_religion": "对其他宗教的战争分数花费", "unjustified_demands": "不正当要求",
}

CURATED_EN = {
    "global_autonomy": "Minimum Autonomy", "global_manpower_modifier": "National Manpower Modifier", "global_tariffs": "National Tariffs",
    "manpower_recovery_speed": "Manpower Recovery Speed", "range": "Range", "global_tax_income": "National Tax Income",
    "heavy_ship_power": "Heavy Ship Combat Ability", "fire_damage_received": "Fire Damage Received",
    "global_colonial_growth": "Global Colonial Growth", "min_autonomy": "Minimum Autonomy", "army_tradition_decay": "Army Tradition Decay",
    "reinforce_cost_modifier": "Reinforce Cost Modifier", "trade_range_modifier": "Trade Range Modifier", "global_sailors_modifier": "National Sailors Modifier",
    "global_spy_defence": "Global Spy Defence", "global_ship_cost": "Ship Cost", "shock_damage_received": "Shock Damage Received",
    "has_galleass": "Has Galleass", "reduced_trade_penalty_on_non_main_tradenode": "Reduced Trade Penalty on Non-Main Trade Node",
    "movement_speed_in_fleet_modifier": "Movement Speed in Fleet", "global_prosperity_growth": "Global Prosperity Growth",
    "movement_speed_onto_off_boat_modifier": "Movement Speed onto/off Boat", "state_governing_cost": "State Governing Cost",
    "global_ship_recruit_speed": "National Shipbuilding Speed", "merc_leader_army_tradition": "Mercenary Leader Army Tradition",
    "light_ship_cost": "Light Ship Cost", "sailors_recovery_speed": "Sailors Recovery Speed", "light_ship_power": "Light Ship Combat Ability",
    "global_religious_conversion_resistance": "Global Religious Conversion Resistance", "landing_penalty": "Landing Penalty",
    "national_focus_years": "National Focus Cooldown Years", "sea_repair": "Sea Repair", "global_rebel_suppression_efficiency": "Global Rebel Suppression Efficiency",
    "global_regiment_cost": "Regiment Cost", "morale_damage_received": "Morale Damage Received", "heavy_ship_cost": "Heavy Ship Cost",
    "cb_on_religious_enemies": "CB on Religious Enemies", "diplomats": "Diplomats", "merchants": "Merchants", "missionaries": "Missionaries",
    "colonists": "Colonists", "diplomatic_reputation": "Diplomatic Reputation", "global_missionary_strength": "Missionary Strength",
    "tolerance_of_heathens_capacity": "Max Tolerance of Heathens", "tolerance_of_heretics_capacity": "Max Tolerance of Heretics",
    "max_absolutism_effect": "Max Absolutism Effect", "war_exhaustion": "Monthly War Exhaustion", "prestige_decay": "Prestige Decay",
    "imperial_authority_value": "Imperial Authority Modifier", "yearly_corruption": "Yearly Corruption", "interest": "Interest per Annum",
}

CURATED_ZH.update({
    "fabricate_claims_cost": "伪造宣称花费", "flagship_durability": "旗舰耐久", "global_regiment_recruit_speed": "全国招募速度",
    "janissary_cost_modifier": "耶尼切里花费修正", "leader_land_manuever": "陆军将领机动", "leader_naval_manuever": "海军将领机动",
    "local_heir_adm": "继承人行政能力", "local_heir_dip": "继承人外交能力", "local_heir_mil": "继承人军事能力",
    "loyalty_change_on_revoked": "撤回特权忠诚度变化", "navy_tradition_decay": "海军传统衰减",
    "regiment_disembark_speed": "军团登陆速度", "reserves_organisation": "后备组织度",
    "sailor_maintenance_modifer": "水手维护费修正", "territories_governing_cost": "自治领治理成本",
})
CURATED_EN.update({
    "fabricate_claims_cost": "Fabricate Claims Cost", "flagship_durability": "Flagship Durability",
    "global_regiment_recruit_speed": "Regiment Recruitment Speed", "janissary_cost_modifier": "Janissary Cost Modifier",
    "leader_land_manuever": "Leader Land Maneuver", "leader_naval_manuever": "Leader Naval Maneuver",
    "local_heir_adm": "Heir Administrative Skill", "local_heir_dip": "Heir Diplomatic Skill",
    "local_heir_mil": "Heir Military Skill", "loyalty_change_on_revoked": "Loyalty Change on Revoked Privilege",
    "navy_tradition_decay": "Navy Tradition Decay", "regiment_disembark_speed": "Regiment Disembark Speed",
    "reserves_organisation": "Reserves Organisation", "sailor_maintenance_modifer": "Sailor Maintenance Modifier",
    "territories_governing_cost": "Territories Governing Cost",
})

# keys whose values are plain numbers, not fractions shown as percentages
FLAT_KEYS = set("""
legitimacy republican_tradition horde_unity devotion meritocracy prestige army_tradition navy_tradition
monthly_splendor imperial_mandate imperial_authority imperial_authority_value yearly_corruption num_accepted_cultures
diplomats merchants missionaries colonists advisor_pool free_leader_pool governing_capacity yearly_absolutism max_absolutism
interest num_of_age_rewards yearly_innovativeness innovativeness_gain war_exhaustion monthly_war_exhaustion max_absolutism_effect
tolerance_own tolerance_heretic tolerance_heathen tolerance_of_heathens_capacity tolerance_of_heretics_capacity
tolerance_heretic_capacity tolerance_heathen_capacity num_of_merchants num_of_colonists num_of_missionaries num_of_diplomats
max_states max_absolutism force_limit land_forcelimit
diplomatic_reputation prestige_per_development_from_conversion hostile_attrition max_hostile_attrition
""".split())

PCT_KEYS = set("""
land_morale discipline administrative_efficiency core_creation diplomatic_annexation_cost ae_impact
province_warscore_cost warscore_cost_vs_other_religion unjustified_demands cavalry_power infantry_power artillery_power
movement_speed siege_ability land_forcelimit_modifier naval_forcelimit_modifier global_manpower_modifier cav_to_inf_ratio
technology_cost idea_cost development_cost all_power_cost stability_cost_modifier global_tax_modifier trade_efficiency
production_efficiency build_cost advisor_cost reform_progress_growth global_unrest governing_capacity_modifier
reduced_liberty_desire global_institution_spread global_missionary_strength trade_efficiency
yearly_army_professionalism yearly_navy_professionalism army_professionalism_from_battle drill_gain_modifier
female_advisor_chance heir_chance
""".split())

COLOR_RE = re.compile(r"§[A-Za-z!]")


def clean_text(s):
    if s is None:
        return None
    s = COLOR_RE.sub("", s)
    s = re.sub(r"\[[^\]]*\]", "", s)
    s = re.sub(r"\$[^$]*\$", "", s)
    s = s.replace("\\n", " ").replace("\\t", " ")
    s = re.sub(r"\s+", " ", s).strip()
    return s or None


def clean_text_en(v):
    if not v:
        return ""
    return cond.clean_loc(v)


def lookup_name(k, d, prefs=("MODIFIER_", "UPPER", "RAW")):
    tried = []
    for p in prefs:
        if p == "MODIFIER_":
            tried.append("MODIFIER_" + k.upper())
        elif p == "UPPER":
            tried.append(k.upper())
            tried.append(k.upper() + "_MODIFIER")
        else:
            tried.append(k)
    for c in tried:
        if c in d:
            v = clean_text(d[c])
            if v and len(v) <= 60:
                return v
    return None


def mod_zh(k, zh):
    if k in CURATED_ZH:
        return CURATED_ZH[k]
    return lookup_name(k, zh) or k


def mod_en(k, en):
    if k in CURATED_EN:
        return CURATED_EN[k]
    return lookup_name(k, en) or k


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def parse_fx(block):
    fx = {}
    if isinstance(block, ck.Block):
        pairs = block.items
    elif isinstance(block, dict):
        pairs = list(block.items())
    else:
        return fx
    for k, o_v in ((p[0], (p[2] if len(p) == 3 else p[1])) for p in pairs):
        v = o_v
        if not k or not isinstance(v, str):
            continue
        if k in ("religion", "picture") or re.match(r"^is_.*_modifier$", k):
            continue
        f = num(v)
        if f is None:
            continue
        fx[k] = round(f, 6)
    return fx


def parse_reqs(pot, allow):
    r = {"cultures": [], "cgroups": [], "religions": [], "rgroups": [], "tech": {}, "core": [], "own": [],
         "regions": [], "cities": None, "not_tags": [], "need_tags": [], "egt": False}

    def add(lst, v):
        if isinstance(v, (str, int)) and v not in lst:
            lst.append(v)

    def ai_gate(b):
        return isinstance(b, ck.Block) and (b.has("ai") or b.has("is_playing_custom_nation"))

    def walk(blk, neg=False):
        if not isinstance(blk, ck.Block):
            return
        for k, o, v in blk.items:
            if k is None:
                continue
            if k == "NOT":
                if isinstance(v, ck.Block):
                    walk(v, True)
                continue
            if k == "OR" and isinstance(v, ck.Block):
                for bk, bo, bv in v.items:
                    if isinstance(bv, ck.Block) and ai_gate(bv):
                        continue
                    if bk in ("AND", "OR") and isinstance(bv, ck.Block):
                        walk(bv, neg)
                    else:
                        walk(ck.Block([(bk, bo, bv)]), neg)
                continue
            if k == "AND" and isinstance(v, ck.Block):
                if ai_gate(v):
                    continue
                walk(v, neg)
                continue
            if k in ("custom_trigger_tooltip", "hidden_trigger", "if", "else", "else_if", "limit"):
                if isinstance(v, ck.Block):
                    walk(v, neg)
                continue
            if isinstance(v, ck.Block):
                if k == "num_of_owned_provinces_with":
                    val = v.scalar("value")
                    reg = v.scalar("region")
                    if val is not None:
                        r["regions"].append({"v": int(num(val) or 0), "region": reg or "", "neg": neg})
                else:
                    walk(v, neg)
                continue
            if k in ("primary_culture", "culture"):
                if not neg:
                    add(r["cultures"], v)
            elif k == "culture_group":
                if not neg:
                    add(r["cgroups"], v)
            elif k == "religion":
                if not neg:
                    add(r["religions"], v)
            elif k == "religion_group":
                if not neg:
                    add(r["rgroups"], v)
            elif k in ("adm_tech", "dip_tech", "mil_tech"):
                n = int(num(v) or 0)
                if not neg and n > r["tech"].get(k, 0):
                    r["tech"][k] = n
            elif k in ("owns_core_province", "owns"):
                n = int(num(v) or 0)
                if n:
                    add(r["core"] if k == "owns_core_province" else r["own"], n)
            elif k == "tag":
                add(r["not_tags"] if neg else r["need_tags"], v)
            elif k == "was_never_end_game_tag_trigger":
                if not neg and v == "yes":
                    r["egt"] = True
            elif k == "num_of_cities":
                n = int(num(v) or 0)
                if not neg and (r["cities"] is None or n < r["cities"]):
                    r["cities"] = n

    for b in (pot, allow):
        if isinstance(b, ck.Block):
            walk(b)
    return r


def scan_removals():
    pat = re.compile(r"remove_country_modifier\s*=\s*\{\s*name\s*=\s*([A-Za-z0-9_]+)")
    cnt = collections.Counter()
    files = glob.glob(G + "/missions/*.txt") + glob.glob(G + "/decisions/*.txt") + glob.glob(G + "/events/*.txt")
    for path in files:
        try:
            txt = open(path, "r", encoding="utf-8-sig", errors="replace").read()
        except OSError:
            continue
        for m in pat.finditer(txt):
            cnt[m.group(1)] += 1
    return cnt


STATS = [
    ("admin_eff", "administrative_efficiency", 1),
    ("ccr", "core_creation", -1),
    ("annex", "diplomatic_annexation_cost", -1),
    ("ae", "ae_impact", -1),
    ("warscore_prov", "province_warscore_cost", -1),
    ("warscore_religion", "warscore_cost_vs_other_religion", -1),
    ("unjustified", "unjustified_demands", -1),
    ("autonomy", "min_autonomy", -1),
    ("land_morale", "land_morale", 1),
    ("discipline", "discipline", 1),
    ("cav_power", "cavalry_power", 1),
    ("inf_power", "infantry_power", 1),
    ("art_power", "artillery_power", 1),
    ("movement", "movement_speed", 1),
    ("siege", "siege_ability", 1),
    ("force_limit", "land_forcelimit_modifier", 1),
    ("manpower", "global_manpower_modifier", 1),
    ("hostile_attrition", "hostile_attrition", 1),
    ("cav_ratio", "cav_to_inf_ratio", 1),
    ("tech_cost", "technology_cost", -1),
    ("idea_cost", "idea_cost", -1),
    ("dev_cost", "development_cost", -1),
    ("all_power_cost", "all_power_cost", -1),
    ("stab_cost", "stability_cost_modifier", -1),
    ("tax", "global_tax_modifier", 1),
    ("trade_eff", "trade_efficiency", 1),
    ("prod_eff", "production_efficiency", 1),
    ("build_cost", "build_cost", -1),
    ("advisor_cost", "advisor_cost", -1),
    ("reform_progress", "reform_progress_growth", 1),
    ("unrest", "global_unrest", -1),
    ("max_absolutism", "max_absolutism", 1),
    ("yearly_absolutism", "yearly_absolutism", 1),
    ("gov_cap_mod", "governing_capacity_modifier", 1),
    ("tolerance", "tolerance_own", 1),
    ("liberty_desire", "reduced_liberty_desire", 1),
    ("accepted_cultures", "num_accepted_cultures", 1),
    ("diplo_rep", "diplomatic_reputation", 1),
    ("splendor", "monthly_splendor", 1),
    ("mandate", "imperial_mandate", 1),
    ("institution", "global_institution_spread", 1),
    ("missionary", "global_missionary_strength", 1),
]

TEMPLATES = [
    ("t_annex", "annex", -0.985, "秒吞流", "外交合并花费压到 -98.5% 以下（社区常说的「秒吞」门槛）", "Annexation", "Push Diplomatic Annexation Cost below -98.5%"),
    ("t_ccr", "ccr", -0.75, "造核流", "造核花费压到 -75%，配合行政效率滚雪球", "Coring", "Core-Creation Cost down to -75%"),
    ("t_admin_eff", "admin_eff", 0.7, "行政效率", "行政效率堆到 +70%，配合专制与时代滚雪球", "Admin Efficiency", "Administrative Efficiency up to +70%"),
    ("t_ae", "ae", -0.5, "战狂流", "侵略扩张影响压到 -50%，吃地不拉网", "Coalition-free", "Aggressive Expansion Impact down to -50%"),
    ("t_warscore", "warscore_prov", -0.6, "和谈大师", "省份战争分数花费压到 -60%，一口吞更多", "Peace Deals", "Province Warscore Cost down to -60%"),
    ("t_morale", "land_morale", 0.5, "铁军士气", "陆军士气堆到 +50%", "Morale", "Morale of Armies up to +50%"),
    ("t_disc", "discipline", 0.4, "铁军训练", "训练度堆到 +40%", "Discipline", "Discipline up to +40%"),
    ("t_cav", "cav_power", 0.6, "全骑流", "骑兵作战能力堆到 +60%", "Cavalry", "Cavalry Combat Ability up to +60%"),
    ("t_dev", "dev_cost", -0.4, "种田流", "发展成本压到 -40%", "Development", "Development Cost down to -40%"),
    ("t_tech", "tech_cost", -0.4, "科技流", "科技花费压到 -40%", "Technology", "Technology Cost down to -40%"),
    ("t_absol", "max_absolutism", 40, "专制度", "最大专制度 +40", "Absolutism", "Maximum Absolutism +40"),
    ("t_unrest", "unrest", -10, "维稳流", "全国叛乱度 -10", "Stability", "National Unrest -10"),
]

ROUTES = [
    {
        "id": "german_brandenburg",
        "zh": "勃兰登堡 → 普鲁士 → 德意志",
        "en": "Brandenburg → Prussia → Germany",
        "tags": ["BRA", "PRU", "GER"],
        "note_zh": "1.37.5 经典德意志线：先以勃兰登堡成立普鲁士（新教/改革宗/胡斯/圣公宗、行政科技 10，核心持有柏林与柯尼斯堡或但泽），收完普鲁士任务树的永久修正后再成立德意志（日耳曼文化组、行政科技 18、北/南德意志 50 个核心省等）。德意志是终局 tag，成立后不能再变身。",
        "note_en": "Classic 1.37.5 German line: Brandenburg forms Prussia (Protestant/Reformed/Hussite/Anglican, ADM tech 10, cores on Berlin and Königsberg or Danzig), collects Prussia's permanent mission rewards, then forms Germany (Germanic culture group, ADM tech 18, 50 cores in North/South Germany, key cores). Germany is an end-game tag: no tag switch after it.",
    },
    {
        "id": "german_teutonic",
        "zh": "条顿骑士团 → 普鲁士 → 德意志",
        "en": "Teutonic Order → Prussia → Germany",
        "tags": ["TEU", "PRU", "GER"],
        "note_zh": "条顿骑士团在新教路线下可直接成立普鲁士（行政科技 10、柯尼斯堡为核心并设州，宗教条件可走新教或狮鹫 DLC 的专属路线），收完任务奖励后按同一条件成立德意志。德意志为终局 tag。",
        "note_en": "The Teutonic Order can form Prussia directly (ADM tech 10, Königsberg core and state, Protestant/Reformed or the Lions of the North path), collect its rewards, then form Germany under the usual conditions. Germany is an end-game tag.",
    },
    {
        "id": "italy_savoy",
        "zh": "萨伏依 → 撒丁-皮埃蒙特 → 意大利",
        "en": "Savoy → Sardinia-Piedmont → Italy",
        "tags": ["SAV", "SPI", "ITA"],
        "note_zh": "萨伏依起手成立撒丁-皮埃蒙特（撒丁/皮埃蒙特文化、行政科技 10、科西嘉-撒丁与皮埃蒙特/利古里亚核心），收割其任务树后再成立意大利（拉丁文化组、行政科技 10、意大利区域 20 个核心省并持有罗马等）。意大利是终局 tag。",
        "note_en": "Savoy forms Sardinia-Piedmont (Sardinian/Piedmontese culture, ADM tech 10, cores in Corsica-Sardinia and Piedmont/Liguria), collects its mission rewards, then forms Italy (Latin culture group, ADM tech 10, 20 cores in Italy and Rome etc.). Italy is an end-game tag.",
    },
    {
        "id": "rome_savoy",
        "zh": "萨伏依 → 撒丁-皮埃蒙特 → 罗马帝国",
        "en": "Savoy → Sardinia-Piedmont → Roman Empire",
        "tags": ["SAV", "SPI", "ROM"],
        "note_zh": "先在撒丁-皮埃蒙特拿永久修正，再以基督教或原始宗教身份重建罗马帝国（拥有罗马并满足罗马帝国决议的 425 省等条件）。罗马帝国为终局 tag；不要中途成立意大利——意大利同样是终局 tag，会锁死后续变身。",
        "note_en": "Collect Sardinia-Piedmont's permanent rewards, then restore the Roman Empire as Christian or Pagan (own Rome and meet the 425-province Roman trigger). Rome is an end-game tag; do not form Italy on the way, as Italy is also end-game and would block the switch.",
    },
    {
        "id": "italy_tuscany",
        "zh": "佛罗伦萨 → 托斯卡纳 → 意大利",
        "en": "Florence → Tuscany → Italy",
        "tags": ["LAN", "TUS", "ITA"],
        "note_zh": "佛罗伦萨（托斯卡纳文化）先成立托斯卡纳（行政科技 10、核心持有佛罗伦萨、比萨、锡耶纳等），再满足拉丁文化组与意大利区域 20 核心省等条件成立意大利。意大利为终局 tag。",
        "note_en": "Florence (Tuscan culture) forms Tuscany (ADM tech 10, cores on Florence, Pisa, Siena and more), then Italy (Latin culture group, 20 cores in the Italy region, Rome etc.). Italy is an end-game tag.",
    },
    {
        "id": "qing_manchu",
        "zh": "建州女真 → 满洲 → 清",
        "en": "Jianzhou → Manchu → Qing",
        "tags": ["MJZ", "MCH", "QNG"],
        "note_zh": "建州女真（满洲文化）先统一女真成立满洲（核心持有吉林与珲春、设州等），再入主中原成立清（需为满洲、控制沈阳与北京等关键省份，并满足中华天命或政府等级 3）。清为终局 tag。",
        "note_en": "Jianzhou (Manchu culture) unites the Jurchens to form Manchu (cores on Girin and Huncun, state etc.), then takes China to form Qing (as Manchu, hold Mukden/Beijing etc. and meet the Mandate or government rank 3). Qing is an end-game tag.",
    },
    {
        "id": "spain_castile",
        "zh": "卡斯蒂利亚 → 西班牙",
        "en": "Castile → Spain",
        "tags": ["CAS", "SPA"],
        "note_zh": "入门线：卡斯蒂利亚成立西班牙（行政科技 10、伊比利亚文化组、控制伊比利亚关键省份并清除伊斯兰统治）。西班牙为终局 tag。",
        "note_en": "Starter line: Castile forms Spain (ADM tech 10, Iberian culture group, key Iberian cores and no Muslim rulers in Iberia). Spain is an end-game tag.",
    },
]


MIL_WORDS = ("morale", "discipline", "land_", "naval", "navy", "ship", "sailor", "army", "cavalry", "infantry",
             "artillery", "cav_", "leader_", "general", "admiral", "siege", "attrition", "regiment", "manpower",
             "forcelimit", "professional", "drill", "reinforce", "blockade", "privateer", "galley", "heavy_ship",
             "light_ship", "transport", "boarding", "repair", "landing", "amphibious", "shock", "fire_damage",
             "maneuver", "movement_speed", "reserve", "mercenar", "merc_", "janissary", "horde", "tribal",
             "war_exhaustion", "war_taxes", "loot", "supply", "garrison", "fort", "conscription", "soldier",
             "combat", "damage", "siege", "military", "battle", "militarized", "caroleans", "banana")
ECO_WORDS = ("tax", "trade", "production", "gold", "inflation", "interest", "development", "dev_", "build_cost",
             "goods", "merchant", "tariff", "income", "treasury", "corruption", "loan", "manufactor", "workshop",
             "center_of_trade", "colony", "colonial", "colonist", "migration", "prosperity", "steering",
             "caravan", "warehouse", "shipbuilding", "regiment_cost", "ship_cost", "advisor_cost", "cost")
ADM_WORDS = ("core", "coring", "autonomy", "unrest", "stability", "stab_", "admin", "governing", "governance",
             "state_", "territory", "reform", "legitimacy", "devotion", "republican_tradition", "meritocracy",
             "horde_unity", "absolutism", "institution", "technology_cost", "tech_cost", "idea_cost", "advisor",
             "culture", "missionary", "tolerance", "toleration", "religion", "church", "estate", "loyalty",
             "influence", "land_share", "crown", "parliament", "centraliz", "centralis", "accept", "years_of_",
             "innovativeness", "missionaries", "number_of_cards", "prestige_per_development")
DIP_WORDS = ("diplomat", "diplomatic", "relation", "reputation", "opinion", "ae_impact", "aggressive_expansion",
             "warscore", "unjustified", "claim", "casus_belli", "cb_", "personal_union", "union", "subject",
             "vassal", "liberty_desire", "prestige", "splendor", "spy", "royal_marriage", "heir", "improve_relation",
             "mercenary_leader", "leader_land_manuever")
RES_CAT = {
    "permanent_claim": "dip", "claim": "dip", "casus_belli": "dip", "prestige": "dip", "dip_power": "dip",
    "splendor": "dip", "accepted_culture": "adm", "core": "adm", "reform": "adm", "stability": "adm",
    "government": "adm", "legitimacy": "adm", "devotion": "adm", "republican_tradition": "adm",
    "meritocracy": "adm", "horde_unity": "adm", "absolutism": "adm", "government_power": "adm",
    "ruler_modifier": "adm", "ruler_personality": "adm", "heir_personality": "adm", "adm_power": "adm",
    "free_idea_group": "adm", "revolutionary_zeal": "adm", "mil_power": "mil", "army_tradition": "mil",
    "navy_tradition": "mil", "manpower": "mil", "treasury": "eco", "mercantilism": "eco",
}


def classify_fx(fx, res=None, default="other"):
    scores = {"mil": 0, "eco": 0, "adm": 0, "dip": 0}
    for k in (fx or {}):
        kl = str(k).lower()
        hit = False
        for cat, words in (("mil", MIL_WORDS), ("eco", ECO_WORDS), ("adm", ADM_WORDS), ("dip", DIP_WORDS)):
            if any(w in kl for w in words):
                scores[cat] += 1
                hit = True
                break
        if not hit:
            pass
    for k, n in (res or {}).items():
        c = RES_CAT.get(k)
        if c:
            scores[c] += n
    best, bn = default, 0
    for cat in ("mil", "eco", "adm", "dip"):
        if scores[cat] > bn:
            best, bn = cat, scores[cat]
    return best


def main():
    raw = pickle.load(open("out/raw.pkl", "rb"))
    zh = loc.load_zh(WS_ZH)
    en = loc.load_en(G + "/localisation")
    em, events, missions, trees = raw["em"], raw["events"], raw["missions"], raw["trees"]
    decisions, idea_groups, country_ideas = raw["decisions"], raw["idea_groups"], raw["country_ideas"]
    reforms, policies, ages, privs, triggered, monuments = (raw["reforms"], raw["policies"], raw["ages"],
                                                             raw["privs"], raw["triggered"], raw["monuments"])
    removals = scan_removals()

    # ---------------- event modifier definitions
    em_fx = {k: parse_fx(v) for k, v in em.items()}
    mod_sources = collections.defaultdict(list)

    def add_src(key, t, sid, tags):
        mod_sources[key].append({"t": t, "id": sid, "tags": tags})

    miss_em = 0
    for m in missions.values():
        for p in m["perm"]:
            add_src(p, "m", m["key"], m["tags"])
            if p not in em_fx:
                miss_em += 1
    for d in decisions.values():
        for p in d["perm"]:
            add_src(p, "d", d["key"], d["tags"])
    for e in events.values():
        for p in e["perm"]:
            add_src(p, "e", e["id"], [])

    # ---------------- missions catalog (only those with rewards)
    missions_out = {}
    for k, m in missions.items():
        if not (m["perm"] or m["temp"] or m["res"] or m.get("change_tags")):
            continue
        e = {"zh": clean_text(zh.get(k + "_title") or zh.get(k)) or k,
             "en": clean_text(en.get(k + "_title") or en.get(k)) or k,
             "tags": m["tags"], "perm": m["perm"], "res": m["res"]}
        if m["temp"]:
            e["temp"] = [[t[0], int(num(t[1]) or 0)] for t in m["temp"] if t[0]]
        if m["req"]:
            e["req"] = m["req"]
        if m.get("change_tags"):
            e["chg"] = m["change_tags"]
        ca = cond.atoms(m.get("trigger"))
        if ca:
            e["cond"] = ca
        missions_out[k] = e

    # ---------------- decisions catalog
    decisions_out = {}
    formables_out = {}
    for k, d in decisions.items():
        chg = d["change_tags"]
        if not (d["perm"] or d["temp"] or d["res"] or chg):
            continue
        e = {"zh": clean_text(zh.get(k + "_title") or zh.get(k)) or k,
             "en": clean_text(en.get(k + "_title") or en.get(k)) or k,
             "tags": d["tags"], "perm": d["perm"], "res": d["res"]}
        if d["temp"]:
            e["temp"] = [[t[0], int(num(t[1]) or 0)] for t in d["temp"] if t[0]]
        if chg:
            e["form"] = chg[0]
        ca = cond.atoms(d.get("allow")) + cond.atoms(d.get("potential"))
        if ca:
            e["cond"] = ca[:10]
        decisions_out[k] = e
        if chg:
            req = parse_reqs(d["potential"], d["allow"])
            tgt = chg[0]
            formables_out.setdefault(tgt, []).append({
                "decision": k, "zh": e["zh"], "en": e["en"], "req": req,
                "tags": d["tags"], "major": d["major"] == "yes",
            })

    # ---------------- EGT list from scripted trigger
    egt = set()
    try:
        st = ck.parse_file(G + "/common/scripted_triggers/00_scripted_triggers.txt")
        blk = st.first("was_never_end_game_tag_trigger")
        def collect_was_tag(b):
            if not isinstance(b, ck.Block):
                return
            for k2, o2, v2 in b.items:
                if k2 == "was_tag" and isinstance(v2, str):
                    egt.add(v2)
                elif isinstance(v2, ck.Block):
                    collect_was_tag(v2)
        collect_was_tag(blk)
    except OSError:
        pass

    # ---------------- tags
    tag_set = set()
    try:
        ct = ck.parse_file(G + "/common/country_tags/00_countries.txt")
        for k2, o2, v2 in ct.items:
            if len(k2) == 3 and k2.isupper():
                tag_set.add(k2)
    except OSError:
        pass
    for m in missions.values():
        tag_set.update(m["tags"])
    for d in decisions.values():
        tag_set.update(d["tags"])
        tag_set.update(d["change_tags"])
    for t in list(tag_set):
        if t == "ROOT" or len(t) != 3:
            tag_set.discard(t)

    tags_out = {}
    for t in sorted(tag_set):
        ni_key = t + "_ideas"
        ni = None
        if ni_key in country_ideas:
            ci = country_ideas[ni_key]
            fx = {}
            for k2, v in ci["bonus"].items():
                f = num(v)
                if f is not None:
                    fx[k2] = round(fx.get(k2, 0) + f, 6)
            for idea in ci["ideas"]:
                for k2, v in idea["fx"].items():
                    f = num(v)
                    if f is not None:
                        fx[k2] = round(fx.get(k2, 0) + f, 6)
            ni = fx
        tags_out[t] = {
            "zh": clean_text(zh.get(t)) or t, "en": clean_text(en.get(t)) or t,
            "egt": 1 if t in egt else 0,
        }
        if ni:
            tags_out[t]["ni"] = ni

    # ---------------- idea groups
    ig_out = {}
    for k, g in idea_groups.items():
        ig_out[k] = {
            "zh": clean_text(zh.get(k)) or k, "en": clean_text(en.get(k)) or k, "cat": g.get("cat") or "",
            "bonus": {kk: round(vv, 6) for kk, vv in ((x, num(y)) for x, y in g["bonus"].items()) if vv is not None},
            "ideas": [{"zh": clean_text(zh.get(i["key"])) or i["key"], "en": clean_text(en.get(i["key"])) or i["key"],
                       "fx": {kk: round(vv, 6) for kk, vv in ((x, num(y)) for x, y in i["fx"].items()) if vv is not None}}
                      for i in g["ideas"]],
        }

    # ---------------- policies, reforms, ages, privileges, triggered, monuments
    pol_out = {}
    for k, p in policies.items():
        fx = parse_fx_dict(p["fx"])
        if fx:
            pol_out[k] = {"zh": clean_text(zh.get(k)) or k, "en": clean_text(en.get(k)) or k, "cat": p.get("cat") or "", "fx": fx}
            if p.get("req"):
                pol_out[k]["req"] = p["req"]
    ref_out = {}
    for k, r in reforms.items():
        fx = parse_fx_dict(r["fx"])
        if fx:
            ref_out[k] = {"zh": clean_text(zh.get(k)) or k, "en": clean_text(en.get(k)) or k, "fx": fx}
    age_out = {}
    for k, a in ages.items():
        ab = {}
        for ak, av in a["abilities"].items():
            fx = parse_fx_dict(av["fx"])
            fx.pop("num_of_age_rewards", None)
            ab[ak] = {"zh": clean_text(zh.get(ak)) or ak, "en": clean_text(en.get(ak)) or ak, "fx": fx}
        age_out[k] = {"zh": clean_text(zh.get(k)) or k, "en": clean_text(en.get(k)) or k, "abilities": ab}
    priv_out = {}
    for k, p in privs.items():
        fx = parse_fx_dict(p["fx"])
        if fx:
            nm = clean_text(zh.get(k)) or k
            priv_out[k] = {"zh": nm, "en": clean_text(en.get(k)) or k, "fx": fx}
    trig_out = {}
    for k, t in triggered.items():
        fx = parse_fx_dict(t["fx"])
        if fx:
            trig_out[k] = {"zh": clean_text(zh.get(k)) or k, "en": clean_text(en.get(k)) or k, "fx": fx}
            ca = cond.atoms(t.get("trigger")) + cond.atoms(t.get("potential"))
            if ca:
                trig_out[k]["cond"] = ca[:10]
    mon_out = {}
    for k, m in monuments.items():
        tiers = {tk: parse_fx_dict(fx) for tk, fx in m["tiers"].items()}
        tiers = {tk: fx for tk, fx in tiers.items() if fx}
        if tiers:
            mon_out[k] = {"zh": clean_text(zh.get(k)) or k, "en": clean_text(en.get(k)) or k, "start": m.get("start") or "", "tiers": tiers}

    # ---------------- mods catalog
    all_keys = set(mod_sources.keys())
    mods_out = {}
    for k in sorted(all_keys):
        srcs = mod_sources[k]
        # dedupe sources: keep mission/decision with tags; events only if no tagged source
        seen = set()
        out_srcs = []
        for s in srcs:
            sig = (s["t"], s["id"])
            if sig in seen:
                continue
            seen.add(sig)
            if s["t"] == "e" and any(x["t"] in ("m", "d") for x in srcs):
                continue
            out_srcs.append(s)
        fx = em_fx.get(k, {})
        entry = {"zh": mod_zh(k, zh), "en": mod_en(k, en)}
        if fx:
            entry["fx"] = fx
        entry["src"] = out_srcs[:4]
        if removals.get(k):
            entry["rm"] = removals[k]
        mods_out[k] = entry

    # ---------------- classes, event info, names and tooltip texts
    for k, e in mods_out.items():
        e["cat"] = classify_fx(e.get("fx"))
    for k, e in missions_out.items():
        merged = {}
        for pk in e.get("perm", []):
            for fk, fv in em_fx.get(pk, {}).items():
                merged[fk] = merged.get(fk, 0) + fv
        e["cat"] = classify_fx(merged, e.get("res"))
    for k, e in decisions_out.items():
        merged = {}
        for pk in e.get("perm", []):
            for fk, fv in em_fx.get(pk, {}).items():
                merged[fk] = merged.get(fk, 0) + fv
        e["cat"] = classify_fx(merged, e.get("res"))
    for k, e in pol_out.items():
        e["cat2"] = classify_fx(e.get("fx"))
    for k, e in ref_out.items():
        e["cat"] = classify_fx(e.get("fx"))
    cat_map = {"ADM": "adm", "DIP": "dip", "MIL": "mil"}
    for k, g in ig_out.items():
        g["cat"] = cat_map.get((g.get("cat") or "").upper(), "adm")
    for k, a in age_out.items():
        for ak, ab in a["abilities"].items():
            ab["cat"] = classify_fx(ab.get("fx"))
    for k, e in priv_out.items():
        e["cat"] = classify_fx(e.get("fx"))
    for k, e in trig_out.items():
        e["cat"] = classify_fx(e.get("fx"))
    for k, e in mon_out.items():
        merged = {}
        for tk, tfx in e["tiers"].items():
            for fk, fv in tfx.items():
                merged[fk] = max(merged.get(fk, 0), fv) if fv > 0 else min(merged.get(fk, 0), fv)
        e["cat"] = classify_fx(merged)
    for t, te in tags_out.items():
        if te.get("ni"):
            te["nicat"] = classify_fx(te["ni"])

    events_out = {}
    for e in mods_out.values():
        for src in e.get("src", []):
            if src.get("t") != "e":
                continue
            eid = src.get("id")
            ev = events.get(eid)
            if not ev or eid in events_out:
                continue
            tk = ev.get("title_key")
            tzh = clean_text(zh.get(tk)) if tk else ""
            ten = clean_text(en.get(tk)) if tk else ""
            eo = {"zh": tzh or eid, "en": ten or eid}
            ca = cond.atoms(ev.get("trigger"))
            if ca:
                eo["cond"] = ca[:8]
            if ev.get("fire_once") == "yes":
                eo["once"] = True
            events_out[eid] = eo

    all_conds = []
    for dct in (missions_out, decisions_out, trig_out):
        for v in dct.values():
            if v.get("cond"):
                all_conds.append(v["cond"])
    for eo in events_out.values():
        if eo.get("cond"):
            all_conds.append(eo["cond"])
    tt_used = set()
    name_used = set()
    for ca in all_conds:
        tt_used |= cond.tt_keys(ca)
        name_used |= cond.name_keys(ca)
    for _t, _arr in formables_out.items():
        for _f in _arr:
            _r = _f["req"]
            for _fld in ("cultures", "cgroups", "religions", "rgroups"):
                for _x in (_r.get(_fld) or []):
                    name_used.add(_x)
            for _rg in (_r.get("regions") or []):
                if _rg.get("region"):
                    name_used.add(_rg["region"])
            for _x in (_r.get("own") or []) + (_r.get("core") or []):
                name_used.add("PROV%d" % int(_x))
    for _x in list(name_used):
        if _x.startswith("PROV"):
            continue
    trigloc_out = {}
    for key in sorted(tt_used):
        z = clean_text(zh.get(key)) or clean_text_en(en.get(key))
        e2 = clean_text(en.get(key)) or clean_text(zh.get(key))
        if z or e2:
            trigloc_out[key] = [z or e2, e2 or z]

    # ---------------- units per modifier key
    vals = collections.defaultdict(list)

    def collect_fx(o):
        if isinstance(o, dict):
            for kk, vv in o.items():
                if kk == "fx" and isinstance(vv, dict):
                    for fk, fv in vv.items():
                        if isinstance(fv, (int, float)):
                            vals[fk].append(float(fv))
                else:
                    collect_fx(vv)
        elif isinstance(o, list):
            for x in o:
                collect_fx(x)

    for _fx in em_fx.values():
        for _fk, _fv in _fx.items():
            if isinstance(_fv, (int, float)):
                vals[_fk].append(float(_fv))
    collect_fx([ig_out, pol_out, ref_out, age_out, priv_out, trig_out, mon_out])

    FLAT_HINTS = ("amount_of", "_slots", "possible_privileges", "free_", "num_of", "candidate_random_bonus",
                  "country_admin_power", "country_diplomatic_power", "country_military_power",
                  "accept_vassalization", "levels", "level_modifier", "expand_administration_cost",
                  "expand_infrastructure_cost", "expel_minorities_cost", "global_allowed_num_of_buildings",
                  "artillery_level_modifier", "local_heir_")

    def unit_of(k2):
        if k2 in FLAT_KEYS:
            return "flat"
        if k2 in PCT_KEYS:
            return "pct"
        if any(t in k2 for t in FLAT_HINTS):
            return "flat"
        vs = vals.get(k2, [])
        if vs and all(v == int(v) and abs(v) >= 1 for v in vs):
            return "flat"
        return "pct"

    units = {k2: unit_of(k2) for k2 in vals}

    # ---------------- stats/templates/routes -> core
    stats_out = []
    for sid, key, direction in STATS:
        stats_out.append({"id": sid, "key": key, "zh": mod_zh(key, zh), "en": mod_en(key, en), "dir": direction,
                          "unit": units.get(key, "pct")})
    templates_out = [{"id": i, "stat": s, "target": t, "zh": z, "desc_zh": dz, "en": e, "desc_en": de}
                     for (i, s, t, z, dz, e, de) in TEMPLATES]
    routes_out = []
    for r in ROUTES:
        routes_out.append({"id": r["id"], "zh": r["zh"], "en": r["en"], "tags": r["tags"],
                           "note_zh": r["note_zh"], "note_en": r["note_en"]})

    # ---------------- temp (timed) modifier names
    tkeys = set()
    for dct in (missions_out, decisions_out):
        for v in dct.values():
            for t in v.get("temp", []):
                tkeys.add(t[0])
    tmods_out = {}
    for t in sorted(tkeys):
        te = {"zh": mod_zh(t, zh), "en": mod_en(t, en)}
        tfx = em_fx.get(t, {})
        if tfx:
            te["fx"] = tfx
        tmods_out[t] = te
    for t, te in tmods_out.items():
        te["cat"] = classify_fx(te.get("fx"))

    # ---------------- names used in requirements and trigger atoms
    reqnames_out = {}
    provnames_out = {}
    for _k in sorted(name_used):
        if not isinstance(_k, str):
            continue
        if _k.startswith("PROV") and _k[4:].isdigit():
            _i = int(_k[4:])
            _z = clean_text(zh.get(_k)) or clean_text(en.get(_k)) or str(_i)
            _e = clean_text(en.get(_k)) or clean_text(zh.get(_k)) or str(_i)
            provnames_out[str(_i)] = [_z, _e]
        else:
            _z = clean_text(zh.get(_k)) or _k
            _e = clean_text(en.get(_k)) or _k
            reqnames_out[_k] = [_z, _e]

    core = {"version": "1.37.5", "stats": stats_out, "routes": routes_out, "units": units,
            "fxnames": {k2: [mod_zh(k2, zh), mod_en(k2, en)] for k2 in sorted(units)},
            "reqnames": reqnames_out, "provnames": provnames_out, "trigloc": trigloc_out}
    catalog = {"mods": mods_out, "missions": missions_out, "decisions": decisions_out,
               "formables": formables_out, "tags": tags_out, "egt": sorted(egt), "tmods": tmods_out,
               "events": events_out}
    systems = {"idea_groups": ig_out, "policies": pol_out, "reforms": ref_out, "ages": age_out,
               "privileges": priv_out, "triggered": trig_out, "monuments": mon_out}

    os.makedirs(OUT, exist_ok=True)
    for name, obj in (("core.json", core), ("catalog.json", catalog), ("systems.json", systems)):
        with open(os.path.join(OUT, name), "w", encoding="utf-8") as f:
            json.dump(obj, f, ensure_ascii=False, separators=(",", ":"))
        print(name, os.path.getsize(os.path.join(OUT, name)) // 1024, "KB")

    # extra: raw tags ni sets for inspection? no
    print("mods", len(mods_out), "missions", len(missions_out), "decisions", len(decisions_out),
          "formables", len(formables_out), "tags", len(tags_out), "egt", len(egt), "idea_groups", len(ig_out),
          "policies", len(pol_out), "reforms", len(ref_out), "ages", len(age_out), "privs", len(priv_out),
          "triggered", len(trig_out), "monuments", len(mon_out))


def parse_fx_dict(d):
    fx = {}
    if not isinstance(d, dict):
        return fx
    for k, v in d.items():
        if not k:
            continue
        if k in ("religion", "picture") or re.match(r"^is_.*_modifier$", k):
            continue
        f = num(v)
        if f is not None:
            fx[k] = round(f, 6)
    return fx


if __name__ == "__main__":
    main()
