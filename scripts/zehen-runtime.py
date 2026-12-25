# Independent, permission-checked bridge to pinned upstream ZEHEN runtime.
# Upstream copyright 2026 priyanshusta, AGPL-3.0-only; see LICENSE.
import sys, os, pathlib, json, re, hashlib, importlib.util, contextlib, time, urllib.parse, ipaddress
ROOT=pathlib.Path(__file__).resolve().parents[1]
SOURCE=ROOT.parent/"ZEHEN-Reference"/"zehen.py"
sys.path.insert(0,str(ROOT/".leo-zehen"))
os.environ["PYTHONDONTWRITEBYTECODE"]="1"
sys.dont_write_bytecode=True
DANGER=re.compile(r"password|passcode|credential|security|bank|wallet|payment|checkout|login|log.in|sign.in|account|verify|captcha|email|gmail|outlook|whatsapp|teams|discord|messenger|terminal|powershell|command prompt|registry|task manager|leo island|leo settings|private",re.I)
ACTION_DANGER=re.compile(r"password|passcode|credential|otp|delete|remove|erase|discard|format|reset|payment|purchase|checkout|transfer|submit|send|publish|post|upload|sign.in|log.in|install|execute|run command|security|grant|allow|accept|close|quit|uninstall|clear all",re.I)
def public_url(raw):
    u=urllib.parse.urlparse(raw)
    if u.scheme not in ("https","http") or not u.hostname or u.username or u.password or u.port not in (None,80,443): raise ValueError("Only public HTTP(S) URLs allowed")
    host=u.hostname.lower().rstrip(".")
    if host=="localhost" or "." not in host or host.endswith((".local",".internal",".lan")): raise ValueError("Private destination blocked")
    try:
        ip=ipaddress.ip_address(host)
        if not ip.is_global: raise ValueError("Private address blocked")
    except ValueError as e:
        if "Private address" in str(e): raise
    if DANGER.search(host): raise ValueError("Sensitive account site blocked")
    return raw
def load():
    if not SOURCE.is_file(): raise RuntimeError("Pinned ZEHEN source folder is missing")
    if hashlib.sha256(SOURCE.read_bytes()).hexdigest().lower()!="abb99a6267065eff8f33f48ad1917eddfeaf83c451812630251864aaa3e8dfa8": raise RuntimeError("ZEHEN source checksum mismatch")
    spec=importlib.util.spec_from_file_location("leo_upstream_zehen",SOURCE); z=importlib.util.module_from_spec(spec);sys.modules[spec.name]=z
    with contextlib.redirect_stdout(sys.stderr): spec.loader.exec_module(z)
    z.DATA=ROOT/".leo-zehen-data";z.DATA.mkdir(exist_ok=True)
    cfg={"voice":False,"camera_on":False,"camera_ok":False,"screen":False,"auto_update":False,"ai_route":"zehen","ai_brain":"off"}
    with contextlib.redirect_stdout(sys.stderr): t=z.Tracker(None,cfg,start=False);t.apps=z.installed_apps()
    # This independent controller never loads voice/model packages, uses arbitrary PowerShell, or calls ZEHEN's own model.
    return z,t
z,t=load(); target=None; observed={}
def selected():
    global target
    if not target: raise ValueError("Open or select an exact application window before inspecting it")
    hwnd,title=target
    if not z.u32.IsWindow(hwnd) or DANGER.search(z.window_text(hwnd)): raise ValueError("Selected window became unavailable or sensitive")
    if z.u32.GetForegroundWindow()!=hwnd:
        z.focus_window(hwnd); time.sleep(.25)
    if z.u32.GetForegroundWindow()!=hwnd: raise RuntimeError("Could not focus the selected window")
    return hwnd,z.window_text(hwnd)
def pick(title):
    global target,observed
    if target and z.window_text(target[0]).casefold()==title.casefold():
        return selected()[1]
    names=[(h,n) for h,n in z.list_windows() if not DANGER.search(n)]
    exact=[(h,n) for h,n in names if n.casefold()==title.casefold()]
    hits=exact or [(h,n) for h,n in names if title.casefold() in n.casefold()]
    if len(hits)!=1: raise ValueError("Select one exact visible window")
    target=hits[0];observed={};selected();return target[1]
def front():
    global target,observed
    h=z.u32.GetForegroundWindow();name=z.window_text(h)
    if h and name and not DANGER.search(name):
        target=(h,name);observed={}
    else: target=None;observed={}
    return name if target else None
def tool(name,args):
    with contextlib.redirect_stdout(sys.stderr): content,err=z.mcp_call(t,name,args)
    msg="\n".join(str(c.get("text","")) for c in content if c.get("type")=="text")
    if err: raise RuntimeError(msg or "ZEHEN action failed")
    return msg[:2500]
def handle(r):
    global target,observed
    op=r.get("op")
    if op=="hello": return {"ready":True,"version":z.VERSION,"apps":len(t.apps)}
    if op=="context":
        return {"windows":[n for _,n in z.list_windows() if not DANGER.search(n)][:20],"apps":[n for n,_ in t.apps if not DANGER.search(n)][:100]}
    if op=="open_app":
        name=str(r.get("value","")); exact=[a for a in t.apps if a[0].casefold()==name.casefold()]
        if len(exact)!=1 or DANGER.search(name) or ACTION_DANGER.search(name): raise ValueError("Choose an exact non-sensitive installed application")
        msg=tool("open_app",{"name":name}); time.sleep(.35); actual=front()
        out={"action":msg,"window":actual}
        if target:
            try: out.update(handle({"op":"inspect"}))
            except Exception: pass
        return out
    if op=="open_url":
        msg=tool("open_url",{"url":public_url(str(r.get("value","")))});time.sleep(.4);return {"action":msg,"window":front()}
    if op=="search_web":
        value=str(r.get("value",""))
        if not value or len(value)>200 or DANGER.search(value): raise ValueError("Only ordinary public search queries allowed")
        msg=tool("search_web",{"query":value});time.sleep(.4);return {"action":msg,"window":front()}
    if op=="focus_window":return {"action":"Focused "+pick(str(r.get("value",""))),"window":target[1]}
    if op=="inspect":
        h,name=selected()
        with contextlib.redirect_stdout(sys.stderr): elems,_=z.ui_elements(limit=60,top=h)
        if not elems:
            with contextlib.redirect_stdout(sys.stderr):
                import uiautomation as auto
                with z.uia_thread():
                    top=z._uia_top(auto,h)
                    if top is None: raise RuntimeError("No accessible selected window")
                    walked=z._uia_walk(top,12)
                if not walked: raise RuntimeError("The selected app exposes no accessible controls")
        observed={str(e["id"]):e for e in elems if e.get("name") and not ACTION_DANGER.search(e["name"])}
        return {"window":name,"controls":[{"id":k,"name":e["name"],"kind":e["kind"]} for k,e in observed.items()]}
    if op=="read_screen":
        h,name=selected()
        with contextlib.redirect_stdout(sys.stderr): words=z.screen_text(1600)
        return {"window":name,"text":words[:1600]}
    if op=="click":
        h,name=selected(); key=str(r.get("value","")); old=observed.get(key)
        if not old or ACTION_DANGER.search(old["name"]): raise ValueError("Click needs a previously observed non-sensitive control ID")
        if r.get("approved") is not True: raise ValueError("Native control approval required")
        # Re-observe the same exact element, not stale coordinates.
        with contextlib.redirect_stdout(sys.stderr): elems,_=z.ui_elements(limit=60,top=h)
        hits=[e for e in elems if e["name"]==old["name"] and e["kind"]==old["kind"] and abs(e["cx"]-old["cx"])<10 and abs(e["cy"]-old["cy"])<10]
        if len(hits)!=1 or h!=z.u32.GetForegroundWindow(): raise ValueError("The target changed; inspect again")
        msg=tool("click_element",{"id":str(hits[0]["id"])})
        observed={};name=front();out={"action":msg,"window":name}
        if target:
            try: out.update(handle({"op":"inspect"}))
            except Exception: pass
        return out
    if op=="click_series":
        if r.get("approved") is not True: raise ValueError("Validated sequence required")
        ids=str(r.get("value","")).split(",")
        if not 1<=len(ids)<=6 or any(k not in observed for k in ids): raise ValueError("Choose at most six observed control IDs")
        original=[observed[k].copy() for k in ids];done=[]
        for e in original:
            matches=[(k,row) for k,row in observed.items() if row["name"]==e["name"] and row["kind"]==e["kind"] and abs(row["cx"]-e["cx"])<10 and abs(row["cy"]-e["cy"])<10]
            if len(matches)!=1: return {"action":"Clicked "+", ".join(done),"partial":True,"window":target[1] if target else None,"controls":[{"id":k,"name":x["name"],"kind":x["kind"]} for k,x in observed.items()]}
            out=handle({"op":"click","value":matches[0][0],"approved":True});done.append(e["name"])
        out["action"]="Clicked "+", ".join(done);return out
    if op=="type":
        h,name=selected(); text=str(r.get("value",""))
        if r.get("approved") is not True or not text or len(text)>1000 or DANGER.search(text) or z.password_box(): raise ValueError("Type requires approved ordinary text and a non-password field")
        msg=tool("type_text",{"text":text});observed={};return {"action":msg,"window":name}
    if op=="scroll" or op=="zoom":
        h,name=selected();v=str(r.get("value",""))
        if op=="scroll" and not re.fullmatch(r"(?:up|down)(?: [1-9]| 1[0-5])?|top|bottom",v): raise ValueError("Invalid scroll")
        if op=="zoom" and v not in ("in","out"): raise ValueError("Invalid zoom")
        msg=tool(op,{"amount" if op=="scroll" else "direction":v});observed={};return {"action":msg,"window":name}
    if op=="create_file":
        name=str(r.get("value",""));text=str(r.get("detail",""))
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9 _.-]{0,70}\.(?:txt|md|csv)",name,re.I) or ".." in name or DANGER.search(name) or len(text)>6000: raise ValueError("Only new TXT, MD or CSV output files in Leo's project folder are allowed")
        folder=ROOT/".leo-outputs";folder.mkdir(exist_ok=True);dst=folder/name
        with dst.open("x",encoding="utf-8") as file:file.write(text)
        os.startfile(str(dst));return {"action":"Created and opened "+name,"path":str(dst)}
    raise ValueError("Tool not enabled in the reviewed ZEHEN runtime")
for line in sys.stdin:
    try:
        r=json.loads(line); result=handle(r);print(json.dumps({"ok":True,"result":result},ensure_ascii=True),flush=True)
    except Exception as e: print(json.dumps({"ok":False,"error":str(e)},ensure_ascii=True),flush=True)

