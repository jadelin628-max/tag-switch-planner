"""EU4 localisation loading: Chinese (EU4DLL double-byte escape) and English."""
import os
import re
import glob

LINE_RE = re.compile(r'^\s*([^\s#][^:]*?):(\d*)\s*"(.*)"\s*$')
BOM = "\ufeff"


def _esc_to_bytes(s):
    out = bytearray()
    for ch in s:
        try:
            out += ch.encode("cp1252")
        except UnicodeEncodeError:
            o = ord(ch)
            out.append(o & 0xFF)
    return bytes(out)


def decode_zh_escaped(s):
    b = _esc_to_bytes(s)
    i = 0
    out = []
    n = len(b)
    while i < n:
        c = b[i]
        if 0x10 <= c <= 0x1F and i + 2 < n:
            mark = c & 0x0F
            b1, b2 = b[i + 1], b[i + 2]
            lo = (b1 - 0x0E) & 0xFF if (mark & 1) else b1
            hi = (b2 + 0x09) & 0xFF if (mark & 2) else b2
            u = (hi << 8) | lo
            out.append(chr(u))
            i += 3
        else:
            out.append(chr(c))
            i += 1
    return "".join(out)


COLOR_RE = re.compile(r"§[A-Za-z!]")
BRACKET_RE = re.compile(r"\[([^\]]*)\]")


def clean(s):
    s = COLOR_RE.sub("", s)
    s = s.replace("\\n", " ").replace("\\t", " ")
    s = s.replace("§", "")
    s = re.sub(r"\s+", " ", s).strip()
    return s


def load_zh(workshop_loc_dir):
    d = {}
    for path in sorted(glob.glob(os.path.join(workshop_loc_dir, "*_l_english.yml"))):
        try:
            with open(path, "r", encoding="utf-8-sig", errors="replace") as f:
                text = f.read()
        except OSError:
            continue
        for line in text.split("\n"):
            m = LINE_RE.match(line)
            if not m:
                continue
            key = m.group(1).strip().lstrip(BOM)
            if not key or key == "l_english":
                continue
            try:
                val = decode_zh_escaped(m.group(3))
            except Exception:
                continue
            if key not in d:
                d[key] = val
    return d


def load_en(game_loc_dir):
    d = {}
    for path in sorted(glob.glob(os.path.join(game_loc_dir, "*_l_english.yml"))):
        try:
            with open(path, "r", encoding="utf-8-sig", errors="replace") as f:
                text = f.read()
        except OSError:
            continue
        for line in text.split("\n"):
            m = LINE_RE.match(line)
            if not m:
                continue
            key = m.group(1).strip().lstrip(BOM)
            if not key or key == "l_english":
                continue
            if key not in d:
                d[key] = m.group(3)
    return d


def pick(d, *keys):
    for k in keys:
        if k in d:
            return d[k]
    return None


if __name__ == "__main__":
    ws = r"D:/steam/steamapps/workshop/content/236850/2976470733/localisation"
    G = r"D:/steam/steamapps/common/Europa Universalis IV"
    import time
    t = time.time()
    zh = load_zh(ws)
    print("zh keys", len(zh), round(time.time() - t, 2), "s")
    t = time.time()
    en = load_en(G + "/localisation")
    print("en keys", len(en), round(time.time() - t, 2), "s")
    for k in ["MODIFIER_CORE_CREATION", "MODIFIER_LAND_MORALE", "MODIFIER_DIPLOMATIC_ANNEX_COST", "MODIFIER_ADMINISTRATIVE_EFFICIENCY", "MODIFIER_AE_IMPACT", "MODIFIER_WARSCORE_COST", "emp_hab_ostend_company_title", "italian_nation_title", "HAB", "FRA"]:
        print(k, "|", clean(zh.get(k, "<none>")), "|", clean(en.get(k, "<none>")))
