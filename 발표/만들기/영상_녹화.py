# 발표 파일을 보이지 않는 Edge 창(1920×1080)에서 '음성과 함께 재생'으로 틀고,
# 화면을 장면마다 찍어 두고 문장이 시작된 시각을 적어 둬요. (영상은 영상_만들기.py가 만들어요)
# 실행: python 영상_녹화.py <작업 폴더>
import asyncio, base64, json, pathlib, subprocess, sys, tempfile, time
import aiohttp

here = pathlib.Path(__file__).resolve().parent
deck = (here.parent / '소도리할망_발표.html').resolve()
work = pathlib.Path(sys.argv[1]); frames = work / 'frames'
frames.mkdir(parents=True, exist_ok=True)
for f in frames.glob('*.jpg'): f.unlink()
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
PORT = 9344

async def main():
    prof = tempfile.mkdtemp(prefix='sodori-rec-')
    p = subprocess.Popen([EDGE, '--headless=new', f'--remote-debugging-port={PORT}', f'--user-data-dir={prof}',
                          '--window-size=1920,1080', '--hide-scrollbars', '--mute-audio', '--no-first-run',
                          '--autoplay-policy=no-user-gesture-required', 'about:blank'])
    try:
        async with aiohttp.ClientSession() as http:
            for _ in range(50):
                try:
                    tabs = await (await http.get(f'http://127.0.0.1:{PORT}/json')).json(); break
                except Exception: await asyncio.sleep(0.2)
            url = next(t for t in tabs if t['type'] == 'page')['webSocketDebuggerUrl']
            async with http.ws_connect(url, max_msg_size=0) as ws:
                n = 0; waiting = {}; shots = []
                async def reader():
                    async for m in ws:
                        d = json.loads(m.data)
                        if 'id' in d and d['id'] in waiting: waiting.pop(d['id']).set_result(d)
                        elif d.get('method') == 'Page.screencastFrame':
                            pr = d['params']; k = len(shots)
                            (frames / f'{k:06d}.jpg').write_bytes(base64.b64decode(pr['data']))
                            shots.append(pr['metadata']['timestamp'])
                            await ws.send_json({'id': 0, 'method': 'Page.screencastFrameAck', 'params': {'sessionId': pr['sessionId']}})
                rt = asyncio.create_task(reader())
                async def cdp(method, **params):
                    nonlocal n; n += 1; fut = asyncio.get_running_loop().create_future(); waiting[n] = fut
                    await ws.send_json({'id': n, 'method': method, 'params': params}); return (await fut).get('result', {})
                async def js(expr):
                    r = await cdp('Runtime.evaluate', expression=expr, awaitPromise=True, returnByValue=True)
                    return r.get('result', {}).get('value')
                await cdp('Page.enable')
                await cdp('Emulation.setDeviceMetricsOverride', width=1920, height=1080, deviceScaleFactor=1, mobile=False)
                await cdp('Page.navigate', url=deck.as_uri() + '#1')
                await asyncio.sleep(3)
                await js("document.fonts.ready.then(()=>1)")
                # 영상에는 버튼·도움말을 안 보이게, 문장이 시작된 시각(Date.now)을 적어 두기
                await js("""(()=>{const st=document.createElement('style');st.textContent='#narrBtn,#help{display:none!important}';document.head.append(st);
                  window.PLAYS=[];const op=HTMLMediaElement.prototype.play;
                  HTMLMediaElement.prototype.play=function(){PLAYS.push([Date.now()/1000,NARR.findIndex(x=>x.src===this.src)]);return op.call(this)};
                  dispatchEvent(new Event('resize'));return 1})()""")
                await cdp('Page.startScreencast', format='jpeg', quality=92, maxWidth=1920, maxHeight=1080, everyNthFrame=1)
                await asyncio.sleep(1.5)
                t0 = await js("(()=>{const t=Date.now()/1000;narrate(0);return t})()")
                print('녹화 시작', flush=True)
                await asyncio.sleep(2)
                while await js("narr"):
                    await asyncio.sleep(0.5)
                t_end = await js("Date.now()/1000") + 2.5   # 마지막 움직임이 끝나도록 조금 더
                while time.time() < t_end: await asyncio.sleep(0.2)
                await cdp('Page.stopScreencast')
                plays = await js("PLAYS")
                ids = await js("NARR.map(x=>x.id)")
                rt.cancel()
                (work / 'timeline.json').write_text(json.dumps({'t0': t0, 'end': t_end, 'frames': shots, 'plays': plays, 'ids': ids}), encoding='utf-8')
                print(f'화면 {len(shots)}장, 문장 {len(plays)}개, 길이 {t_end - t0:.1f}초')
    finally:
        p.kill()

asyncio.run(main())
