"""Headless rehearsal checks. Uses an intercepted local test origin and no web server."""
from itertools import product
from pathlib import Path
import json
from shutil import which
import sys
import tempfile
from playwright.sync_api import sync_playwright

source = Path(__file__).resolve().parents[1] / "Studio" / "Pear"
sys.path.insert(0, str(source))
from pack import bundle

url = 'http://localhost/pear'
key = 'LEDGER.study.pear.v1'
html = bundle()
errors, remote = [], []

def serve(route):
    if route.request.url == url:
        return route.fulfill(body=html,content_type='text/html; charset=utf-8')
    remote.append(route.request.url[:90])
    route.abort()

def get(selector):
    return page.locator(selector)

def click(action):
    get(f'#actions [data-id="{action}"]').click(timeout=3500)

def at():
    return get('body').get_attribute('data-at')

def run(moves):
    for m in moves.split():
        click(m)
        assert page.evaluate('document.documentElement.scrollWidth<=window.innerWidth'), (m,at())

def stored():
    return json.loads(page.evaluate('(k)=>sessionStorage.getItem(k)', key))

def reset():
    if not get('#book').is_visible():
        get('#open').click()
    get('#restart').click()
    get('#reset').click()
    assert at()=='cover' and stored()==[]

def record():
    get('#open').click()
    with page.expect_download() as response:
        get('#export').click()
    receipt=json.loads(response.value.path().read_text())
    assert receipt['actions']==stored()
    page.keyboard.press('Escape')
    return receipt

def check_routes():
    # Build each route independently of the chapter logic. Verify against the rendered
    # controls, observed receipt, book entry and downloaded record.
    variants = ['return cover','return silent','miss']
    conclusions = list(product(variants,['','patron reject','patron restore']))
    approaches = {
        'upheld': 'waive',
        'suspended': 'public swap file object',
        'struck': 'private empty toggle file strike'
    }
    n = 0
    for fine, path in approaches.items():
        for decision in ('refuse','defer','sell'):
            sold=decision=='sell'
            for friday, patron in (conclusions if sold else [('return share',''),('miss','')]):
                if n: reset()
                w,h=[(320,640),(375,812),(768,720),(960,540),(1366,768)][n%5]
                page.set_viewport_size({'width':w,'height':h})
                run('begin '+('watch ' if n%2 else '')+'work '+path+' listen')
                get('#open').click()
                assert 'grey shawl' in get('#bookText').inner_text()
                get('#dismiss').click()
                if decision!='refuse': run('terms')
                run(decision)
                assert at()=='receipt'
                amount=(4 if fine=='upheld' else 12) if sold else (32 if fine=='upheld' else 24)
                assert int(get('#ticket dd').last.inner_text())==amount
                run(friday)
                assert at()=='aftermath'
                if patron: run(patron)
                if patron=='patron restore':
                    assert ('weren’t there' in get('#narrative').inner_text())==(friday=='miss')
                run('close')
                assert at()=='end'
                r=record()
                assert r['hearing']==fine
                assert (r['friday']=='absent')==(friday=='miss')
                assert r['accounts']['retained' if sold else 'owed']==amount
                assert r['accounts']['held']==(8 if fine=='suspended' else 0)
                assert ('grey shawl' in get('#bookText').inner_text())== (not sold)
                entries=r['extractedAndReturned']
                assert len(entries)==int(sold)+int(patron=='patron restore')
                if len(entries)==2:
                    assert entries[1]['related_event_id']==entries[0]['id']
                    assert r['merchant']=='restored_but_changed'
                n+=1
    assert n==39
    print('Rehearsed', n, 'outcome combinations across 5 viewports.',flush=True)

with sync_playwright() as pw, tempfile.TemporaryDirectory() as tmp:
    browser=pw.chromium.launch(executable_path=which('chromium') or which('chromium-browser'))
    page=browser.new_page(reduced_motion='reduce', viewport={'width':960,'height':540})
    page.set_default_timeout(5000)
    page.on('pageerror',lambda e:errors.append(str(e)))
    page.route('**/*',serve)
    page.goto(url)
    assert page.evaluate('Array.from(document.images).every(i=>i.complete&&i.naturalWidth>0)')
    page.screenshot(path=Path(tmp)/'title.png')
    get('#sound').click()
    assert get('#sound').get_attribute('aria-pressed')=='true'
    run('begin work private empty toggle')
    assert 'Level' in get('#level').inner_text()
    assert 'Leave now' in get('#hint').inner_text()
    get('#sound').click()
    assert get('#sound').get_attribute('aria-pressed')=='false'
    before=stored()
    page.reload()
    assert stored()==before and 'Level' in get('#level').inner_text()
    run('touch custody')
    assert not get('[data-id=strike]').count()
    run('object listen terms')
    page.evaluate('document.querySelector("[data-id=sell]").click()')
    assert at()=='confirm'
    get('#open').click()
    get('#restart').click()
    get('#keep').click()
    page.keyboard.press('Escape')
    run('sell')
    page.reload()
    assert at()=='receipt' and stored().count('sell')==1
    assert record()['custody']
    reset()
    run('begin work ask divert touch empty toggle file testimony protect strike listen why terms defer')
    assert 'One more market' in get('#title').inner_text()
    reset()
    run('begin work ask divert file testimony sign listen refuse miss close')
    assert record()['hearing']=='suspended'
    assert 'invoice is under review' in get('#bookText').inner_text()
    reset()
    run('begin work public touch file petition listen refuse miss close')
    reset()
    # Unreadable route: never silently overwrite a damaged record.
    page.evaluate('(k)=>sessionStorage.setItem(k,JSON.stringify(["begin","sell"]))',key)
    page.reload()
    assert 'Unreadable' in get('#status').inner_text() and at()=='cover'
    run('begin watch')
    assert stored()==['begin','sell']
    reset()
    check_routes()
    assert not errors and not remote,(errors,remote)
    print('Reload, custody, audio, rapid input, witness, cancel, damaged record, no remote requests checked.')
    browser.close()
