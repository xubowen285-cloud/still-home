import json
from pathlib import Path
from playwright.sync_api import sync_playwright
ROOT = Path(__file__).resolve().parent
URL = (ROOT / 'index.html').as_uri()
TRIALS = ROOT.parent / 'binaural' / 'trials'

def run(p):
    b=p.chromium.launch(headless=True,args=['--mute-audio'])
    page=b.new_page(viewport={'width':1050,'height':860})
    errors=[]
    page.on('pageerror',lambda error: errors.append(str(error)))
    page.on('console',lambda m: errors.append(m.text) if m.type=='error' and 'ERR_FILE_NOT_FOUND' not in m.text else None)
    page.set_default_timeout(6000)
    def layout():
        assert page.evaluate('document.body.scrollWidth<=window.innerWidth')
    def register():
        page.goto(URL,wait_until='networkidle')
        page.fill('[name=id]','T-000')
        page.fill('[name=build]','QA-test')
        page.check('[name=consent]')
        page.click('#registration button')
        assert page.is_visible('#survey')
        for k in ('real','immersion','fear'):
            page.locator(f'input[name={k}][value="0"]+span').click()
        page.select_option('[name=masked]','unsure')
        layout()
    def answer(discomfort='no'):
        page.select_option('[name=discomfort]',discomfort)
        page.click('#ratings button')
    def export():
        assert page.is_visible('#observer')
        for k in ('blind','solo','headphones','complete'):
            page.select_option(f'[name={k}]','否')
        page.select_option('[name=action]','未观察')
        page.click('#add')
        page.fill('[name=event]','QA-1')
        page.select_option('[name=actual]','前')
        page.select_option('[name=response]','不确定')
        layout()
        with page.expect_download() as info:
            page.click('#observations .primary')
        data=json.loads(info.value.path().read_text(encoding='utf-8'))
        assert data['id']=='T-000' and data['fear']==(None if data.get('withdrawn') else 0) and data['game'][0]['event']=='QA-1'
        page.click('#clear')
        page.wait_for_selector('#intro')
        assert page.input_value('[name=id]')==''
        return data
    register()
    page.evaluate("document.getElementById('ratings').reset()")
    page.fill('[name=feedback]','<test>')
    page.click('#withdraw')
    partial=export()
    assert partial['withdrawn'] and partial['fear'] is None and partial['feedback']=='<test>'
    register(); answer('yes')
    assert export()['end']=='skipped'
    page.set_viewport_size({'width':360,'height':780})
    layout(); register();answer();layout()
    assert page.locator('#compass button:disabled').count()==9
    page.click('#stop')
    row=export()
    assert row['end']=='skipped'
    page.click('#switch'); layout()
    data={'name':'QA.json','mimeType':'application/json','buffer':json.dumps(row).encode()}
    page.set_input_files('#files',[data,data]);page.wait_for_selector('.result')
    assert '已合并 1 个重复副本' in page.inner_text('#summary') and page.locator('.result').count()==7
    with page.expect_download() as info:page.click('#download')
    report=json.loads(info.value.path().read_text(encoding='utf-8'))
    assert len(report['unique'])==1 and report['groups'][0]['n']==0
    layout();page.click('#switch')
    assert not page.locator('#summary').text_content() and page.input_value('#files')==''
    register();answer()
    if all((TRIALS/f'{i:02d}.wav').is_file() for i in range(1,13)):
        for i in range(12):
            page.click('#play')
            page.wait_for_selector('#compass button:enabled',timeout=20000)
            assert page.is_disabled('#play')
            page.locator('#compass button').nth(4).click()
        record=export()
        assert record['end']=='done' and sorted(t['n'] for t in record['clips'])==list(range(1,13))
        print('12 browser audio playback-end events verified (muted)')
    elif not list(TRIALS.glob('*.wav')):
        page.click('#play');page.wait_for_selector('#status:has-text("无法播放")')
        page.click('#stop');assert export()['end']=='error'
        print('Missing WAV handled, playback pending')
    else: print('WAV set incomplete, playback pending')
    b.close()
    assert not errors,errors
    print('Offline form, mobile width, export and re-import passed')

if __name__=='__main__':
    with sync_playwright() as p: run(p)

