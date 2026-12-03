import asyncio, json, subprocess, time, urllib.request, os, sys
import websockets

CHROME="/usr/bin/chromium"
PROF=os.path.abspath("prof2")
PORT=9333
proc=None

async def main():
    global proc
    proc=subprocess.Popen([CHROME,"--headless=new","--no-sandbox","--disable-gpu",
        f"--remote-debugging-port={PORT}",f"--user-data-dir={PROF}","about:blank"],
        stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    for _ in range(100):
        try:
            urllib.request.urlopen(f"http://127.0.0.1:{PORT}/json/version"); break
        except Exception: time.sleep(0.1)
    tabs=json.load(urllib.request.urlopen(f"http://127.0.0.1:{PORT}/json"))
    wsurl=[t for t in tabs if t["type"]=="page"][0]["webSocketDebuggerUrl"]
    async with websockets.connect(wsurl,max_size=50_000_000) as ws:
        i=0
        async def cmd(method,params=None):
            nonlocal i
            i+=1; mid=i
            await ws.send(json.dumps({"id":mid,"method":method,"params":params or {}}))
            while True:
                m=json.loads(await ws.recv())
                if m.get("id")==mid: return m
        async def ev(expr, awaitp=False):
            r=await cmd("Runtime.evaluate",{"expression":expr,"returnByValue":True,"awaitPromise":awaitp})
            return r
        await cmd("Page.enable"); await cmd("Runtime.enable")
        await cmd("Page.navigate",{"url":"file://"+os.path.abspath("skin.html")})
        await asyncio.sleep(1.5)
        # 1) inspect default state
        r=await ev("({rows:document.querySelectorAll('#ovSideList .ovRow').length, id:document.getElementById('ovId').value, count:document.getElementById('ovIdCount').textContent, skin:JSON.parse(document.getElementById('skinData').textContent)})")
        print("DEFAULT",json.dumps(r["result"]["result"]["value"],ensure_ascii=False))
        # 2) set colors + display id through UI and capture SAVE blob
        script=r"""
        (async()=>{
          const id=document.getElementById('ovId');
          id.value='星海纪元 / NOVA';
          id.dispatchEvent(new Event('input',{bubbles:true}));
          const row=document.querySelectorAll('#ovSideList .ovRow')[6];
          const hx=row.querySelector('.ovHex'); hx.value='#112233'; hx.dispatchEvent(new Event('change',{bubbles:true}));
          const blobs=[];
          const orig=URL.createObjectURL.bind(URL);
          URL.createObjectURL=(b)=>{blobs.push(b);return orig(b);};
          document.getElementById('ovSave').click();
          const txt=await blobs[0].text();
          window.__saved=txt;
          return txt.length;
        })()
        """
        r=await ev(script,awaitp=True)
        print("SAVE len",r["result"]["result"]["value"])
        r=await ev("window.__saved",awaitp=False)
        saved=r["result"]["result"]["value"]
        open("saved_by_app.html","w",encoding="utf-8").write(saved)
        # inspect saved JSON block
        import re
        m=re.search(r'<script id="skinData" type="application/json">(.*?)</script>',saved,re.S)
        print("SAVED skinData:",m.group(1)[:600].replace("\n"," ") if m else None)
        print("saved rows in serialized clone:",saved.count('class="ovRow"'))
        print("saved has ovSide:", '#ovSide' in saved, " style on wrap:", 'id="wrap" style' in saved)
    proc.terminate()
    process_saved()

def process_saved():
    # load saved file and count regenerated rows
    PROF2=os.path.abspath("prof3")
    p=subprocess.Popen([CHROME,"--headless=new","--no-sandbox","--disable-gpu",
        f"--user-data-dir={PROF2}","--virtual-time-budget=3000","--dump-dom",
        "file://"+os.path.abspath("saved_by_app.html")],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True)
    out,_=p.communicate(timeout=60)
    open("saved_dom.html","w",encoding="utf-8").write(out)
    print("SAVED-REOPEN rows:",out.count('class="ovRow"'))
    import re
    print("SAVED-REOPEN title:",re.search(r"<title>(.*?)</title>",out,re.S).group(1))
    print("SAVED-REOPEN skinTag:",re.search(r'id="skinTag"[^>]*>([^<]*)',out).group(1))

asyncio.run(main())
