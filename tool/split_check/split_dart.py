import re,os,sys,json,collections
CAP=90
def lex_mask(s):
    n=len(s); m=[True]*n; i=0; stack=[]   # stack of ('S',quote,raw,triple) or ('I',depth)
    st=None
    def mark(a,b,v=False):
        for k in range(a,b): m[k]=v
    while i<n:
        c=s[i]
        if not stack or stack[-1][0]=='I':
            if stack and stack[-1][0]=='I':
                if c=='{': stack[-1][1]+=1
                elif c=='}':
                    stack[-1][1]-=1
                    if stack[-1][1]==0: stack.pop(); m[i]=False; i+=1; continue
            if c=='/' and s.startswith('//',i):
                j=s.find('\n',i); j=n if j<0 else j; mark(i,j); i=j; continue
            if c=='/' and s.startswith('/*',i):
                d=1;j=i+2
                while j<n and d>0:
                    if s.startswith('/*',j): d+=1;j+=2
                    elif s.startswith('*/',j): d-=1;j+=2
                    else: j+=1
                mark(i,j); i=j; continue
            if c in '\'"' or (c=='r' and i+1<n and s[i+1] in '\'"' and (i==0 or not (s[i-1].isalnum() or s[i-1]=='_'))):
                raw=False;j=i
                if c=='r': raw=True;j=i+1
                q=s[j]
                if s.startswith(q*3,j): triple=True;sl=3
                else: triple=False;sl=1
                mark(i,j+sl); stack.append(['S',q,raw,triple]); i=j+sl; continue
            i+=1; continue
        # in string
        _,q,raw,triple=stack[-1]
        if c=='\\' and not raw: m[i]=False; 
        if c=='\\' and not raw:
            if i+1<n: m[i+1]=False
            i+=2; continue
        if c=='$' and not raw and i+1<n and s[i+1]=='{':
            m[i]=m[i+1]=False; stack.append(['I',1]); i+=2; continue
        if c=='$' and not raw and i+1<n and (s[i+1].isalpha() or s[i+1]=='_'):
            j=i+1
            while j<n and (s[j].isalnum() or s[j]=='_'): j+=1
            mark(i,j); i=j; continue
        if triple and s.startswith(q*3,i): mark(i,i+3); stack.pop(); i+=3; continue
        if not triple and c==q: m[i]=False; stack.pop(); i+=1; continue
        if not triple and c=='\n': stack.pop(); continue
        m[i]=False; i+=1
    return m
def find_spans(s,m,a,b,ctor_names=()):
    """split region [a,b) at depth 0 into declaration spans (start,end) char offsets (end exclusive, includes trailing same-line comment)."""
    spans=[];i=a;n=b
    while True:
        # skip to first code char of next decl
        j=i; startline=None
        k=i
        # find first code non-space char
        while k<n and (not m[k] or s[k].isspace()): k+=1
        if k>=n: break
        # decl start = beginning of line after previous end (includes comments/annotations)
        # determine leading comment/annotation block: start at i (prev end), trim leading blank lines
        st=i
        # trim leading newlines
        while st<k and s[st] in ' \t\r\n' : st+=1
        # step back to line start
        st=s.rfind('\n',0,st)+1 if st>0 else 0
        if st<i: st=i
        pd=0;bd=0;seenEq=False;block=False;expr=False;end=None
        # first token for ctor exception
        mt=re.match(r'\s*((?:const|factory|external)\s+)*([A-Za-z_]\w*)',s[k:k+80])
        isctor=bool(mt and (mt.group(2) in ctor_names))
        p=k
        while p<n:
            if not m[p]: p+=1; continue
            c=s[p]
            if c in '([': pd+=1
            elif c in ')]': pd-=1
            elif c=='{':
                if pd==0 and bd==0 and not seenEq and not expr: block=True
                bd+=1
            elif c=='}':
                bd-=1
                if bd==0 and block and pd==0: end=p+1; break
            elif c==';' and pd==0 and bd==0: end=p+1; break
            elif c=='=' and pd==0 and bd==0:
                nx=s[p+1] if p+1<n else ''; pv=s[p-1] if p>0 else ''
                if nx=='>': expr=True
                elif nx!='=' and pv not in '=!<>' and not isctor: seenEq=True
            p+=1
        if end is None: end=n
        # extend to end of line if only comment/space follows
        q=end
        while q<n and s[q] in ' \t': q+=1
        if q<n and (s.startswith('//',q)):
            e2=s.find('\n',q); end=n if e2<0 else e2
        spans.append((st,end,k)); i=end
    return spans

def body_range(s,m,a,b):
    """for a class-like span, return (open_idx+1, close_idx) of the main body braces."""
    pd=0
    for p in range(a,b):
        if not m[p]: continue
        c=s[p]
        if c in '([': pd+=1
        elif c in ')]': pd-=1
        elif c=='{' and pd==0:
            # matching close
            bd=0
            for q in range(p,b):
                if not m[q]: continue
                if s[q]=='{': bd+=1
                elif s[q]=='}':
                    bd-=1
                    if bd==0: return p+1,q
    return None
def first_code_line(txt):
    for l in txt.split('\n'):
        t=l.strip()
        if t and not t.startswith('//') and not t.startswith('@') and not t.startswith('/*') and not t.startswith('*'): return t
    return ''
def annotations(txt):
    out=[]
    for l in txt.split('\n'):
        t=l.strip()
        if t.startswith('@'): out.append(t)
        elif t and not t.startswith('//') and not t.startswith('/*') and not t.startswith('*'): break
    return out
def classify_member(txt,cls,mk=None):
    first=first_code_line(txt)
    an=annotations(txt)
    if an: return 'stay','annotated'
    if re.match(r'^(static|const|final|late|var|abstract|external|covariant|factory)\b',first): return 'stay','kw'
    if re.match(r'^(const\s+)?'+re.escape(cls)+r'(\.\w+)?\s*\(',first): return 'stay','ctor'
    if first.startswith('operator ') or ' operator ' in first.split('(')[0]: return 'stay','operator'
    head=first.split('=>')[0].split('{')[0]
    is_get=re.search(r'\bget\s+\w+',head) is not None
    is_set=re.search(r'\bset\s+\w+\s*\(',head) is not None
    ismeth='(' in head
    if ismeth and mk is not None and not is_get and not is_set:
        # a method has a body (or =>) right after its first parameter list; a field does not
        p=next((i for i,ch in enumerate(txt) if mk[i] and ch=='('),None)
        ismeth=False
        if p is not None:
            d=0;q=p
            while q<len(txt):
                if mk[q]:
                    if txt[q]=='(': d+=1
                    elif txt[q]==')':
                        d-=1
                        if d==0: break
                q+=1
            rest=''.join(ch for i,ch in enumerate(txt[q+1:],q+1) if mk[i]).lstrip()
            ismeth=rest.startswith(('{','=>','async','sync','native'))
    if not (is_get or is_set or ismeth): return 'stay','field'
    if re.search(r'\bsuper\b',txt): return 'stay','super'
    return 'move',first
def snake(n):
    n=n.lstrip('_'); return n.lower() if n.upper()==n else re.sub(r'(?<!^)(?=[A-Z])','_',n).lower()
def member_name(first):
    h=first.split('(')[0]
    if re.search(r'(?<![=!<>])=(?![=>])',h):
        mm=re.findall(r'(\w+)\s*=',h)
        if mm and not re.search(r'\b(get|set)\s+\w+',h): return mm[-1]
    m=re.search(r'\bget\s+(\w+)',first) or re.search(r'\bset\s+(\w+)',first) or re.search(r'(\w+)\s*(?:<[^()]*>)?\s*\(',first) or re.search(r'(\w+)\s*(?:=|;)',first)
    return m.group(1) if m else 'part'
def count_lines(t): return t.count('\n')+1
def analyze_file(path,subclassed):
    s=open(path,encoding='utf8',newline='').read()
    if '\r' in s: return None,'crlf'
    m=lex_mask(s)
    mfirst=re.search(r'^(?!import |export |part |library |//|\s*$|@|/\*|\*)',s,re.M)
    # header end = start of first declaration line (after imports/parts)
    lines=s.split('\n'); off=0; first_decl=None
    for idx,l in enumerate(lines):
        t=l.strip()
        if t and not t.startswith(('import ','export ','part ','library ','//','/*','*','@')) and not t.startswith('}') :
            # skip continuation lines of multi-line import/export (show/hide ... ;)
            if idx>0 and re.match(r"^\s*(show|hide|as|'|\)|\}|,)",l): off+=len(l)+1; continue
            first_decl=off; break
        off+=len(l)+1
    # directives may span multiple lines: handled by startswith; continuation lines begin with spaces + names; treat conservatively
    return (s,m,first_decl),None

import subprocess
PIN=set()
DENY={'showDialog','showModalBottomSheet','showDatePicker','showTimePicker','showMenu','showSnackBar','runApp','print','debugPrint','min','max','compute','identical','sqrt','pow','log','exp','sin','cos','showAboutDialog','showLicensePage','showSearch','showBottomSheet','showGeneralDialog','showCupertinoDialog','jsonEncode','jsonDecode','utf8','base64Encode','base64Decode','unawaited','precacheImage','lookupMimeType','kIsWeb','launchUrl','canLaunchUrl'}
def repo_scan(root='.'):
    files=subprocess.check_output("git ls-files '*.dart'",shell=True,text=True,cwd=root).split()
    sub=set(); top=set(); ext_used=collections.Counter(); global SHOWN; SHOWN=set()
    for f in files:
        t=open(os.path.join(root,f),encoding='utf8').read()
        for mm in re.finditer(r'\b(?:extends|implements|with)\s+([\w<>?,\s.]+?)(?=\s*(?:\{|implements|with|extends|;))',t):
            for nm in re.split(r'[,\s]+',re.sub(r'<[^<>]*>','',mm.group(1))):
                if nm: sub.add(nm)
        for mm in re.finditer(r'^(?:@\w+\s+)*(?:(?:static|const|final|late|var|Future|Stream|void|bool|int|double|String|num|List|Map|Set|dynamic|[A-Z]\w*)(?:<[^>\n]*>)?\??\s+)+(_?\w+)\s*[(=;]',t,re.M):
            top.add(mm.group(1))
        for mm in re.finditer(r"^(?:import|export)\s+'([^']+)'[^;]*?\b(?:show|hide)\b[^;]*;",t,re.M|re.S): SHOWN.add(os.path.basename(mm.group(1)))
    return files,sub,top
def camel(sn): return ''.join(w.capitalize() for w in sn.split('_') if w)
def split_dart(path,sub,top,all_ext_names,dry=False,cap=CAP,root='.'):
    s=open(path,encoding='utf8',newline='').read()
    if '\r' in s: return ('SKIP','crlf')
    n=s.count('\n')+1
    if n<=100: return ('SKIP','small')
    m=lex_mask(s)
    # directives
    dire=[x for x in re.finditer(r"^(import|export|part|library)\b[^;]*;[ \t]*(//[^\n]*)?\n?",s,re.M|re.S) if m[x.start()]]
    hdr_end=max([x.end() for x in dire],default=0)
    is_part=any(x.group(1)=='part' and re.match(r'part\s+of\b',x.group(0)) for x in dire)
    root_file=None
    if is_part:
        mm=re.search(r"part\s+of\s+'([^']+)'",s)
        if not mm: return ('SKIP','part of library name')
        root_file=os.path.normpath(os.path.join(os.path.dirname(path),mm.group(1)))
    spans=find_spans(s,m,hdr_end,len(s))
    units=[]
    for a,b,k in spans:
        txt=s[a:b]; fl=first_code_line(txt)
        mm=re.match(r'^(?:(abstract|base|final|sealed|interface|mixin)\s+)*(class|mixin|enum|extension(?:\s+type)?|typedef)\b\s*(\w+)?',fl)
        kind=mm.group(2) if mm else 'decl'
        name=(mm.group(3) or '') if mm else ''
        mod=fl.split()[0] if fl.split() and fl.split()[0] in('abstract','base','final','sealed','interface') else ''
        units.append(dict(a=a,b=b,k=k,kind=kind,name=name,mod=mod,fl=fl,size=count_lines(txt.strip('\n'))))
    if not units: return ('SKIP','no units')
    # main unit
    cands=[u for u in units if u['kind'] in('class','extension')]
    main=max(cands,key=lambda u:u['size']) if cands else None
    stem=os.path.basename(path)[:-5]; d=os.path.dirname(path)
    edits=[]   # (a,b) char removals
    newfiles=[] # (filename, content)
    used_names=set(os.listdir(d))
    def newname(base):
        nm=f"{stem}_{base}.dart"; k=2
        while nm in used_names or (os.path.join(d,nm) in [x[0] for x in newfiles]):
            nm=f"{stem}_{base}{k}.dart"; k+=1
        used_names.add(nm); return nm
    rel_root=os.path.relpath(root_file if is_part else path, d) if True else None
    partof=f"part of '{rel_root}';"
    # --- other units: pack
    others=[u for u in units if u is not main and u['size']>20]
    # leave tiny-only cases
    chunks=[];cur=[];sz=0
    for u in others:
        if u['size']>cap:
            if cur: chunks.append(cur); cur=[];sz=0
            chunks.append([u]); continue
        if cur and sz+u['size']+1>cap: chunks.append(cur);cur=[];sz=0
        cur.append(u);sz+=u['size']+1
    if cur: chunks.append(cur)
    # merge tail chunk if main is small and total small? keep as is
    remain=n-sum(u['size'] for u in others)  # rough
    # decide: only move others if they exist and the file is >100
    for c in chunks:
        # name by first named unit
        nm=next((u['name'] for u in c if u['name']),None) or member_name(c[0]['fl'])
        fn=newname(snake(nm) or 'part')
        body='\n\n'.join(s[u['a']:u['b']].strip('\n') for u in c)
        newfiles.append((os.path.join(d,fn),f"{partof}\n\n{body}\n",fn))
        for u in c: edits.append((u['a'],u['b']))
    # --- main unit members
    notes=[]
    if main and main['size']>cap:
        br=body_range(s,m,main['a'],main['b'])
        head=s[main['k']:br[0]]
        cls=main['name']
        generic=re.search(r'\b'+re.escape(cls)+r'\s*<',s[main['k']:br[0]])
        if main['kind']=='class' and (main['mod'] in ('abstract','base','sealed','interface') or generic or cls in sub):
            notes.append('class kept whole (abstract/generic/subclassed)')
        else:
            ms=find_spans(s,m,br[0],br[1],ctor_names=(cls,))
            info=[]
            for x,y,k in ms:
                txt=s[x:y]
                if main['kind']=='extension': kind,why='move','ext'
                else: kind,why=classify_member(txt,cls,m[x:y])
                first=first_code_line(txt)
                nm=member_name(first)
                info.append(dict(x=x,y=y,txt=txt.strip('\n'),kind=kind,name=nm,first=first,size=count_lines(txt.strip('\n'))))
            staying=set(i['name'] for i in info if i['kind']=='stay')
            statics=set(i['name'] for i in info if re.match(r'^static\b',i['first']))
            for i in info:
                if i['kind']=='move' and main['kind']=='class':
                    if any(re.search(r'(?<![\w.$])'+re.escape(sn)+r'\b',i['txt']) for sn in statics if sn): i['kind']='stay'
                    elif (cls,i['name']) in PIN: i['kind']='stay'   # a call site there cannot see the extension
            staying=set(i['name'] for i in info if i['kind']=='stay')
            for i in info:
                if i['kind']=='move':
                    if i['name'] in staying or i['name'] in DENY or (i['name'] in top and not i['name'].startswith('_') and main['kind']=='class' and False):
                        i['kind']='stay'
                    elif main['kind']=='class' and i['name'] in top and i['name'] in set(re.findall(r'\b(\w+)\s*\(',s)) and False:
                        i['kind']='stay'
            if main['kind']=='extension':
                if any(re.match(r'^static\b',i['first']) for i in info): info=[]; notes.append('extension has static members; kept')
            mv=[i for i in info if i['kind']=='move']
            if main['kind']=='extension' and mv:
                # keep the first chunk in place
                keep=0;sz=0;idx=0
                while idx<len(mv) and sz+mv[idx]['size']+1<=cap: sz+=mv[idx]['size']+1; idx+=1
                mv=mv[idx:] if idx<len(mv) else []
                if idx==0: mv=mv   # first member itself is huge: still leave it, move the rest
                if idx==0 and mv: mv=mv[1:]
            if mv:
                ch=[];cur=[];sz=0
                for i in mv:
                    if cur and sz+i['size']+1>cap: ch.append(cur);cur=[];sz=0
                    cur.append(i);sz+=i['size']+1
                if cur: ch.append(cur)
                onT=cls
                prot=False
                for c in ch:
                    nm=member_name(c[0]['first'])
                    th=snake(nm) or 'part'
                    fn=newname(th)
                    ename=('_' if cls.startswith('_') else '')+camel(snake(cls))+camel(th)
                    if main['kind']=='extension':
                        ename=main['name']+camel(th)
                        onT=re.search(r'\bon\s+([^{]+?)\s*\{',head+'{').group(1).strip() if False else re.search(r'\bon\s+(.+?)\s*$',head.strip().rstrip('{').strip()).group(1)
                    if ename in all_ext_names: ename+=str(len(all_ext_names)%97)
                    all_ext_names.add(ename)
                    body='\n\n'.join(i['txt'] for i in c)
                    ign='// ignore_for_file: invalid_use_of_protected_member\n' if re.search(r'\b(setState|notifyListeners)\(',body) else ''
                    newfiles.append((os.path.join(d,fn),f"{ign}{partof}\n\nextension {ename} on {onT} {{\n{body}\n}}\n",fn))
                    for i in c: edits.append((i['x'],i['y']))
    if not newfiles: return ('SKIP','nothing movable ('+'; '.join(notes)+')')
    # apply edits to s
    edits.sort()
    out=[];pos=0
    for a,b in edits:
        out.append(s[pos:a]); pos=b
        if pos<len(s) and s[pos]=='\n': pos+=1
    out.append(s[pos:]); res=''.join(out)
    # collapse >2 consecutive newlines only outside strings: rebuild mask
    m2=lex_mask(res)
    buf=[];i=0
    while i<len(res):
        if res[i]=='\n' and m2[i]:
            j=i
            while j<len(res) and res[j]=='\n' and m2[j]: j+=1
            cnt=j-i
            buf.append('\n'*min(cnt,2) if cnt>2 else '\n'*cnt); i=j
        else: buf.append(res[i]); i+=1
    res=''.join(buf)
    # remove blank line before a closing brace at col 0 or indent 0
    res=re.sub(r'\n\n(\}\n)',r'\n\1',res)
    # insert part directives (for non-part files) after last directive
    pl=''.join(f"part '{fn}';\n" for _,_,fn in newfiles)
    target_path=path; 
    texts={}
    if not is_part:
        mm=list(re.finditer(r"^(import|export|part|library)\b[^;]*;[ \t]*\n",res,re.M|re.S))
        mm=[x for x in mm]
        # place after last part directive if exists else after last import/export
        parts=[x for x in mm if x.group(1)=='part']
        anchor=(parts[-1] if parts else mm[-1]).end() if mm else 0
        if not parts: pl='\n'+pl
        res=res[:anchor]+pl+res[anchor:]
        texts[path]=res
    else:
        texts[path]=res
        rt=open(root_file,encoding='utf8',newline='').read()
        mm=list(re.finditer(r"^(import|export|part|library)\b[^;]*;[ \t]*\n",rt,re.M|re.S))
        parts=[x for x in mm if x.group(1)=='part']
        anchor=(parts[-1] if parts else mm[-1]).end()
        # part URIs relative to root's dir
        rl=''.join(f"part '{os.path.relpath(os.path.join(d,fn),os.path.dirname(root_file))}';\n" for _,_,fn in newfiles)
        texts[root_file]=rt[:anchor]+rl+rt[anchor:]
    if not dry:
        for p,t in texts.items(): open(p,'w',encoding='utf8',newline='').write(t)
        for p,t,fn in newfiles: open(p,'w',encoding='utf8',newline='').write(t)
    return ('OK',{'main':count_lines(texts[path]),'parts':{fn:count_lines(t) for p,t,fn in newfiles},'notes':notes})
