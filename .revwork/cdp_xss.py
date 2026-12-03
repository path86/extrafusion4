import asyncio, json, subprocess, time, urllib.request, os, re
import websockets
CHROME="/usr/bin/chromium"; PORT=9334
async def main():
    proc=subprocess.Popen([CHROME,"--headless=new","--no-sandbox","--disable-gpu",
        f"--remote-debugging-port={PORT}",f"--user-data-dir={os.path.abspath('prof4')}","about:blank"],
        stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    for _ in range(100):
        try: urllib.request.urlopen(f"http://127.0.0.1:{PORT}/json/version"); break
        except Exception: time.sleep(0.1)
    tabs=json.load(urllib.request.urlopen(f"http://127.0.0.1:{PORT}/json"))
    wsurl=[t for t in tabs if t["type"]=="page"][0]["webSocketDebuggerUrl"]
    async with websockets.connect(wsurl,max_size=50_000_000) as ws:
        i=0
        async def cmd(method,params=None):
            nonlocal i; i+=1; mid=i
            await ws.send(json.dumps({"id":mid,"method":method,"params":params or {}}))
            while True:
                m=json.loads(await ws.recv())
                if m.get("id")==mid: return m
        async def ev(expr,awaitp=False):
            return await cmd("Runtime.evaluate",{"expression":expr,"returnByValue":True,"awaitPromise":awaitp})
        await cmd("Page.enable"); await cmd("Runtime.enable")
        await cmd("Page.navigate",{"url":"file://"+os.path.abspath("skin.html")})
        await asyncio.sleep(1.2)
        payload="</script><img src=x onerror=document.title='X'>"
        print("payload bytes",len(payload.encode()))
        script=r"""
        (async()=>{
          const id=document.getElementById('ovId');
          id.value=%s;
          id.dispatchEvent(new Event('input',{bubbles:true}));
          const count=document.getElementById('ovIdCount').textContent;
          const blobs=[]; const orig=URL.createObjectURL.bind(URL);
          URL.createObjectURL=(b)=>{blobs.push(b);return orig(b);};
          document.getElementById('ovSave').click();
          window.__saved=await blobs[0].text();
          return {count, savedId:JSON.parse(document.getElementById('skinData').textContent).displayId};
        })()
        """%json.dumps(payload)
        r=await ev(script,awaitp=True)
        print("UI state",json.dumps(r["result"]["result"]["value"],ensure_ascii=False))
        r=await ev("window.__saved")
        open("saved_xss.html","w",encoding="utf-8").write(r["result"]["result"]["value"])
    proc.terminate(); proc.wait()
    p=subprocess.run([CHROME,"--headless=new","--no-sandbox","--disable-gpu",
        f"--user-data-dir={os.path.abspath('prof5')}","--virtual-time-budget=3000","--dump-dom",
        "file://"+os.path.abspath("saved_xss.html")],capture_output=True,text=True,timeout=60)
    out=p.stdout
    print("REOPEN title:",re.search(r"<title>(.*?)</title>",out,re.S).group(1))
    print('REOPEN skinTag:',repr(re.search(r'id="skinTag"[^>]*>([^<]*)',out).group(1)))
    print("img onerror present:", 'onerror="document.title=&#39;PWNED-BY-ID&#39;"' in out or "PWNED-BY-ID" in out)
asyncio.run(main())
