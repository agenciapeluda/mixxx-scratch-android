import re,sys
for p in sys.argv[1:]:
    stack=[set()]; 
    for n,l in enumerate(open(p),1):
        st=l.strip()
        if st.startswith('//'): continue
        # property assignment at line start (single-statement)
        m=re.match(r'([A-Za-z_][\w.]*)\s*:(?!:)', st)
        if m and not st.startswith(('case ','default')) and '{' not in st.split(':',1)[0]:
            name=m.group(1)
            if name in stack[-1] and not name.startswith(('Layout.ignore',)):
                print(f'{p}:{n}: duplicate {name}')
            stack[-1].add(name)
        # also inline props in one-line objects: skip
        for ch in re.sub(r'"[^"]*"|\'[^\']*\'','',l.split('//')[0]):
            if ch=='{': stack.append(set())
            elif ch=='}':
                if len(stack)>1: stack.pop()
