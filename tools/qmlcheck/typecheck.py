import re,glob,sys,collections
files=glob.glob("res/qml/**/*.qml",recursive=True)
T=collections.defaultdict(set)
for f in files:
    for m in re.finditer(r'property\s+(int|real|double|bool|string|color|var|url|list<\w+>|\w+)\s+(\w+)',open(f).read()): T[m.group(2)].add(m.group(1))
builtin={"pixelSize":"int","pointSize":"real","color":"color","text":"string","visible":"bool","enabled":"bool","clip":"bool","opacity":"real","radius":"real","width":"real","height":"real","x":"real","y":"real","z":"real","spacing":"real","letterSpacing":"real","bold":"bool","italic":"bool","family":"string","source":"url","maximumLineCount":"int","currentIndex":"int","columns":"int","rows":"int","anchors.margins":"real"}
def typeof(name):
    if name in builtin: return builtin[name]
    s=T.get(name)
    return next(iter(s)) if s and len(s)==1 else None
bad=0
pat=re.compile(r'(?:^|[\s{;])((?:[\w]+\.)?(\w+))\s*:\s*("([^"\\]|\\.)*"|-?\d+\.\d+|-?\d+|true|false)\s*(?=$|;|//|\})')
for f in files:
    for i,l in enumerate(open(f),1):
        s=l.strip()
        if s.startswith("//") or s.startswith("property") or "readonly property" in s and ":" not in s.split("property",1)[1].split(":")[0]: pass
        for m in pat.finditer(l):
            full,name,val=m.group(1),m.group(2),m.group(3)
            if re.match(r'\s*(readonly\s+)?property\s',l) and full==name and l.split(":")[0].strip().endswith(name):
                t=l.split("property",1)[1].split()[0]
            else:
                t=typeof(name) if "." not in full or full.split(".")[0] in ("font","border","anchors") else None
            if not t: continue
            kind="str" if val.startswith('"') else ("dec" if "." in val else ("bool" if val in("true","false") else "int"))
            err=None
            if t=="int" and kind in("dec","str","bool"): err=1
            if t in("real","double") and kind in("str","bool"): err=1
            if t=="bool" and kind in("str","dec"): err=1
            if t=="string" and kind!="str": err=1
            if t=="color" and kind!="str": err=1
            if t=="color" and kind=="str" and not re.match(r'"(#[0-9a-fA-F]{3,8}|[a-z]+)"',val): err=1
            if err: print(f"{f}:{i}: {full}: {val} ({t})"); bad+=1
print("BAD",bad)
