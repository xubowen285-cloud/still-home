from pathlib import Path
from playwright.sync_api import sync_playwright
import json
B=Path(__file__).resolve().parent
with sync_playwright() as p:
    browser=p.chromium.launch(headless=True,args=['--mute-audio']);page=browser.new_page(viewport={'width':1200,'height':870})
    errors=[];page.on('pageerror',lambda exc:errors.append(str(exc)))
    page.set_default_timeout(7000);page.goto((B/'index.html').as_uri()); rows=[]
    for i in range(5):
        page.locator('nav button').nth(i).click()
        page.wait_for_function('sound.readyState>=1 && sound.duration>0')
        if i in (1,4):
            page.wait_for_function('!sound.paused && sound.readyState>=2'); assert page.evaluate('sound.currentTime')>11
        page.locator('#points button').nth(2).click();page.wait_for_function('!sound.paused && sound.readyState>=2 && sound.currentTime>0.2')
        stamp=page.evaluate('[sound.currentTime,sound.duration,sound.volume]');rows.append(stamp)
        if i in (0,3):
            page.locator('#points button').nth(3 if i==0 else 2).click();page.wait_for_function('sound.currentTime>11')
        if i==0:page.screenshot(path=str(B/'qa/desk.png'))
        if i in (1,2,4):page.locator('#play').click();page.wait_for_function('sound.paused')
    page.set_viewport_size({'width':360,'height':790});assert page.evaluate('document.body.scrollWidth<=innerWidth');page.screenshot(path=str(B/'qa/mobile.png'),full_page=True)
    assert not errors,errors
    (B/'qa/browser.json').write_text(json.dumps({'playback':rows,'errors':errors,'muted':True,'widths':[1200,360]},indent=1));print(rows);browser.close()
