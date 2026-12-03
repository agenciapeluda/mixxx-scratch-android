import re,glob,sys
files=glob.glob("res/qml/**/*.qml",recursive=True)
ints=set(["pixelSize","pointSize","weight","columns","rows","currentIndex","maximumLineCount","count","columnSpan","rowSpan","row","column","horizontalAlignment","verticalAlignment","elide","wrapMode","fontWeight","capitalization","orientation","fillMode","interval","duration","flickableDirection","boundsBehavior","textFormat","renderType","from","to","stepSize","decimals"])
for f in files:
    for m in re.finditer(r'property\s+int\s+(\w+)',open(f).read()): ints.add(m.group(1))
# real-typed in Qt that share names: from/to/stepSize are real in Slider; remove ambiguous
for x in ["from","to","stepSize","duration"]: ints.discard(x)
bad=0
for f in files:
    for i,l in enumerate(open(f),1):
        if l.strip().startswith("//"): continue
        for m in re.finditer(r'(?:^|[\s{;.])(\w+)\s*:\s*(-?\d+\.\d+)\s*(?=$|;|//|\})',l):
            if m.group(1) in ints: print(f"{f}:{i}: {m.group(1)}: {m.group(2)}"); bad+=1
print("BAD",bad); sys.exit(1 if bad else 0)
