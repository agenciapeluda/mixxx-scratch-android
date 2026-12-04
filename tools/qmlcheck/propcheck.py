# [AI-generated text, Claude (Anthropic) — start]
# Cutlab 1.33.37: every property a screen sets on a local QML type must exist
# in that type (its +android twin on the phone) or its local base types. Base
# types from Qt or C++ are unknown here: a name is accepted if it is set on
# some Qt/C++ type elsewhere. Known gaps (C++ properties) are in
# props-baseline.txt. Usage: propcheck.py <res/qml> [baseline]
# Checks that properties set on local QML types exist in the type (or its local base chain).
import os, re, sys
ROOT = sys.argv[1]
BASE = set(l.strip() for l in open(sys.argv[2])) if len(sys.argv) > 2 else set()
def variant(path):
    d, f = os.path.split(path)
    a = os.path.join(d, "+android", f)
    return a if os.path.exists(a) else path
def strip(src):
    src = re.sub(r"/\*.*?\*/", "", src, flags=re.S)
    src = re.sub(r"//[^\n]*", "", src)
    src = re.sub(r'"(?:\\.|[^"\\])*"', '""', src)
    src = re.sub(r"'(?:\\.|[^'\\])*'", "''", src)
    src = re.sub(r"`[^`]*`", "``", src)
    return src
def imports(path):
    base = os.path.dirname(path).replace(os.sep + "+android", "")
    al, dirs = {}, [base]
    for m in re.finditer(r'^import\s+"([^"]+)"(?:\s+as\s+(\w+))?', open(path).read(), re.M):
        d = os.path.normpath(os.path.join(base, m.group(1)))
        if m.group(2): al[m.group(2)] = d
        else: dirs.append(d)
    for m in re.finditer(r'^import\s+([\w.]+)(?:\s+[\d.]+)?\s+as\s+(\w+)', open(path).read(), re.M):
        mod = m.group(1)
        cand = os.path.join(ROOT, *mod.split("."))
        if os.path.isdir(cand): al[m.group(2)] = cand
    for m in re.finditer(r'^import\s+([\w.]+)\s*$', open(path).read(), re.M):
        cand = os.path.join(ROOT, *m.group(1).split("."))
        if os.path.isdir(cand): dirs.append(cand)
    return al, dirs
def qmldir_map(d):
    q = os.path.join(d, "qmldir"); m = {}
    if os.path.exists(q):
        for line in open(q):
            p = line.split()
            if len(p) >= 2 and p[-1].endswith(".qml"):
                m[p[0] if p[0] != "singleton" else p[1]] = os.path.join(d, p[-1])
    return m
def resolve(tname, path):
    al, dirs = imports(path)
    if "." in tname:
        a, t = tname.split(".", 1)
        if a not in al: return None
        cands = [al[a]]
    else:
        t = tname; cands = dirs
    for d in cands:
        m = qmldir_map(d)
        f = m.get(t) or os.path.join(d, t + ".qml")
        if os.path.exists(f): return variant(f)
    return None
cache = {}
def parse(path):
    if path in cache: return cache[path]
    src = strip(open(path).read())
    objs = []  # (type, depth, startline, props_declared, assigned)
    stack = []
    for ln, line in enumerate(src.split("\n"), 1):
        s = line.strip()
        m = re.match(r"^(?:[\w.]+\s*:\s*)?([A-Z][\w]*(?:\.[A-Z]\w*)?)\s*\{", s) or re.match(r"^(?:[\w.]+\s*:\s*)?(\w+\.[A-Z]\w*)\s*\{", s)
        if stack and not m:
            top = stack[-1]
            if top["depthline"] == len(stack):
                pm = re.match(r"^(?:default\s+|readonly\s+|required\s+)*property\s+\S+\s+(\w+)", s)
                if pm: top["decl"].add(pm.group(1))
                am = re.match(r"^([a-z]\w*)\s*:", s)
                if am and not pm and not am.group(1).startswith("on"):
                    top["asg"].append((am.group(1), ln))
                sm = re.match(r"^signal\s+(\w+)", s)
                if sm: top["decl"].add(sm.group(1))
                fm = re.match(r"^function\s+(\w+)", s)
                if fm: top["decl"].add(fm.group(1))
        if m:
            o = {"type": m.group(1), "decl": set(), "asg": [], "line": ln, "depthline": len(stack) + 1}
            objs.append(o)
            stack.append(o)
            # one-line objects
            rest = s[s.index("{")+1:]
            opens = rest.count("{") - rest.count("}")
            if opens < 0:
                # inline props e.g. Foo { a: 1 }
                for am in re.finditer(r"(?:^|;)\s*([a-z]\w*)\s*:", rest):
                    if not am.group(1).startswith("on"): o["asg"].append((am.group(1), ln))
                stack.pop()
            continue
        o_ = s.count("{") - s.count("}")
        if o_ > 0:
            for _ in range(o_): stack.append({"type": None, "decl": set(), "asg": [], "depthline": -1})
        elif o_ < 0:
            for _ in range(-o_):
                if stack: stack.pop()
    cache[path] = objs
    return objs
def chain_props(path, seen=None):
    seen = seen or set()
    if path in seen: return set(), False
    seen.add(path)
    objs = parse(path)
    if not objs: return set(), False
    root = objs[0]
    props = set(root["decl"])
    b = resolve(root["type"], path)
    if b and os.path.normpath(b).replace("/+android","") != os.path.normpath(path).replace("/+android",""):
        p2, known = chain_props(b, seen); return props | p2, known
    return props, False  # base is a Qt/C++ type: unknown extra props
# names set on Qt/C++ types anywhere in the tree: the known Qt properties
qtnames = set()
for d, _, fs in os.walk(ROOT):
    for f in fs:
        if f.endswith(".qml"):
            p = os.path.join(d, f)
            for o in parse(p):
                if o.get("type") and not resolve(o["type"], p):
                    qtnames |= set(n for n, _ in o["asg"])
bad = 0
for d, _, fs in os.walk(ROOT):
    for f in fs:
        if not f.endswith(".qml"): continue
        p = os.path.join(d, f)
        for o in parse(p):
            if not o.get("type"): continue
            t = resolve(o["type"], p)
            if not t or t == p: continue
            props, known = chain_props(t)
            # base is a Qt type: only flag names that look Cutlab-ish? flag all unknown and let user filter
            for name, ln in o["asg"]:
                if name in props or name in ("id",): continue
                if not known and name in qtnames:
                    continue
                key = "%s %s.%s" % (os.path.relpath(p, ROOT), o["type"], name)
                if key in BASE: continue
                print("MISSING %s:%d %s has no property %s" % (p, ln, o["type"], name)); bad += 1
print("PROPS OK" if bad == 0 else "PROPS BAD %d" % bad)
sys.exit(1 if bad else 0)

# [AI-generated text, Claude (Anthropic) — end]
