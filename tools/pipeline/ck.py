"""Minimal Clausewitz script parser for EU4 game files.

Parses `key = value`, `key = { ... }`, bare lists `{ a b c }`, comparisons.
Returns Block / str trees. Repeated keys are kept in order.
"""
import re

TOKEN_RE = re.compile(r'''
    (?P<ws>[ \t\r\f\v]+) |
    (?P<nl>\n) |
    (?P<comment>\#[^\n]*) |
    (?P<str>"(?:[^"\\]|\\.)*") |
    (?P<op><=|>=|!=|\?=|=|<|>) |
    (?P<brace>[{}]) |
    (?P<word>[^\s{}="<>#]+)
''', re.VERBOSE)


class Block:
    __slots__ = ("items",)

    def __init__(self, items=None):
        # items: list of (key, op, value); key/op None for list entries
        self.items = items if items is not None else []

    def pairs(self, key):
        return [v for (k, o, v) in self.items if k == key]

    def first(self, key, default=None):
        for (k, o, v) in self.items:
            if k == key:
                return v
        return default

    def has(self, key):
        for (k, o, v) in self.items:
            if k == key:
                return True
        return False

    def scalar(self, key, default=None):
        v = self.first(key, default)
        return v if isinstance(v, str) else default

    def keys(self):
        seen = []
        for (k, o, v) in self.items:
            if k is not None:
                seen.append(k)
        return seen

    def list_values(self):
        return [v for (k, o, v) in self.items if k is None]

    def blocks(self, key):
        return [v for (k, o, v) in self.items if k == key and isinstance(v, Block)]

    def __repr__(self):
        return f"Block({len(self.items)})"


def parse(text, pos=0):
    """Parse a whole document; returns a Block of top-level entries."""
    tokens = []
    for m in TOKEN_RE.finditer(text):
        kind = m.lastgroup
        if kind in ("ws", "nl", "comment"):
            continue
        tokens.append((kind, m.group()))
    root = Block()
    # stack of (block, pending_key, pending_op)
    stack = [(root, None, None)]
    i = 0
    n = len(tokens)
    while i < n:
        kind, tok = tokens[i]
        block, key, op = stack[-1]
        if kind == "brace":
            if tok == "{":
                new = Block()
                if key is not None:
                    block.items.append((key, op, new))
                else:
                    block.items.append((None, None, new))
                stack[-1] = (block, None, None)
                stack.append((new, None, None))
            else:
                if len(stack) > 1:
                    stack.pop()
            i += 1
            continue
        if kind == "op":
            # operator follows a key; turn the last bare entry into key
            if block.items and block.items[-1][0] is None and block.items[-1][1] is None and isinstance(block.items[-1][2], str):
                v = block.items.pop()[2]
                stack[-1] = (block, v, tok)
            i += 1
            continue
        # word / str
        val = tok
        if kind == "str":
            val = tok[1:-1].replace('\\"', '"')
        # look ahead: is next token an op? then this is a key
        if i + 1 < n and tokens[i + 1][0] == "op":
            stack[-1] = (block, val, None)  # op will be set on the op token
            # store key pending: put it as tuple with op None; when op arrives it checks last item...
            # Simpler: handle directly: find operator token and parse value next.
            i += 1
            op_tok = tokens[i][1]
            i += 1
            if i < n and tokens[i][0] == "brace" and tokens[i][1] == "{":
                new = Block()
                block.items.append((val, op_tok, new))
                stack[-1] = (block, None, None)
                stack.append((new, None, None))
                i += 1
                continue
            elif i < n:
                vkind, vtok = tokens[i]
                if vkind == "brace":
                    # empty? handled above; stray
                    i += 1
                    continue
                if vkind == "str":
                    vtok = vtok[1:-1].replace('\\"', '"')
                block.items.append((val, op_tok, vtok))
                stack[-1] = (block, None, None)
                i += 1
                continue
            else:
                break
        else:
            if block.items and block.items[-1][0] is None and block.items[-1][1] is None and isinstance(block.items[-1][2], str):
                pass
            block.items.append((None, None, val))
            i += 1
    return root


def parse_file(path):
    with open(path, "r", encoding="utf-8-sig", errors="replace") as f:
        return parse(f.read())


def num(v, default=0.0):
    if v is None:
        return default
    if isinstance(v, str):
        s = v.strip().rstrip("%")
        try:
            return float(s)
        except ValueError:
            if s.lower() == "yes":
                return 1.0
            if s.lower() == "no":
                return 0.0
            return default
    return default
