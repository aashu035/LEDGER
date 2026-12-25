import json
from tempfile import TemporaryDirectory
from shutil import which
from pathlib import Path
from playwright.sync_api import sync_playwright
with TemporaryDirectory() as tmp, sync_playwright() as pw:
 browser=pw.chromium.launch(headless=True,executable_path=which('chromium') or which('chromium-browser'))
 page=browser.new_page(viewport={'width':1190,'height':870},reduced_motion="reduce")
 errors=[]; requests=[]
 page.on('pageerror',lambda e:errors.append(str(e)))
 page.on('request',lambda r:requests.append(r.url))
 page.set_content((Path(__file__).resolve().parents[1] / 'Studio/The-City-Measure.html').read_text(encoding='utf-8'))
 page.screenshot(path=Path(tmp)/'desk.png',full_page=True)
 def click(id):page.locator('#'+id).click(timeout=2000)
 def move(k):page.locator('[data-a="'+k+'"]').click(timeout=2000)
 def rd():return page.inner_text("#reading")
 def fits():assert page.evaluate('document.documentElement.scrollWidth<=innerWidth')
 for w in [375,320,768,820,1190]:
  page.set_viewport_size({'width':w,'height':850});fits()
  if w==375:page.screenshot(path=Path(tmp)/'phone.png',full_page=True)
 move('hint');move('seal');move('custody');move('touch');click('startFile');click('next');assert page.locator('#file').is_visible()
 click('finish');assert page.locator('.answer').count()==1;click('again')
 traces=[]
 for n in range(3):
  page.set_viewport_size({'width':[375,1190,320][n],'height':850})
  for j in range(3):
   assert rd()=='Right low · 40 g'
   move('swap');a=rd();move('empty');b=rd();move('toggle');c=rd();move('pair');assert rd()==c
   key={('Left low · 40 g','Level · 0 g','Level · 0 g'):'short',('Right low · 40 g','Right low · 40 g','Level · 0 g'):'load',('Right low · 40 g','Right low · 40 g','Right low · 40 g'):'offset'}[a,b,c]
   move('toggle');assert rd()==b;move('original');move('verify');assert ('560' in page.inner_text('#report'))==(key=='short')
   click('startFile');page.select_option('#finding',key);page.select_option('#person','worker' if j==1 else 'unknown');fits();click('next')
  assert page.locator('.answer').count()==3
  assert page.inner_text('#answers').count('The charge names a person')==1
  fits()
  with page.expect_download() as dl:click('download')
  data=json.loads(dl.value.path().read_text())['runs']
  assert sorted(t['caseId'] for t in data)==['load','offset','short']
  assert all(t['caseId']==t['finding'] for t in data)
  traces.append([t['caseId'] for t in data]);click('again')
 # Invoke the same rendered controls to cover repeated operations and orders.
 result=page.evaluate("""() => {
 const original=Math.random; let orders=new Set(), configurations=new Set(), checked=0;
 for (const a of [.05,.4,.9]) for(const b of [.2,.8]){
  let nums=[a,b];Math.random=()=>nums.shift();begin();Math.random=original;
  orders.add(order.join(','));
  for(let j=0;j<3;j++){
   const id=current.caseId;
   for(let placement of ['original','swap','empty','pair']){
    for(let fixed of [false,true]){
     const move=k=>document.querySelector('[data-a='+k+']').click();
     move('original');move(placement);if(fixed!==current.fitted)move('toggle');
     move('swap');move('swap');move('custody');
     let expected=id==='short'?({original:40,swap:-40,empty:0,pair:0}[placement]):(id==='offset'||fixed?40:0);
     const message=expected===0?'Level · 0 g':(expected>0?'Right':'Left')+' low · 40 g';
     if(el('reading').textContent!==message)throw Error(id+' '+placement+' '+fixed);
     configurations.add([id,placement,fixed].join(','));checked++;
    }
   }
   el('startFile').click();el('finding').value=j===0?'unknown':id==='short'?'offset':'short';el('person').value='inspector';el('next').click();
  }
  if(!el('answers').innerText.includes('conflicts')||!el('answers').innerText.includes('open.')) throw Error('Missed counterexample');
 }
 return [orders.size,configurations.size,checked];
 }""")
 assert result==[6,24,144],result
 print('Orders, distinct configurations, observations including repetitions',result)
 assert not errors and all(s.startswith(('file:','blob:')) for s in requests),(errors,requests)
 print(traces, len(requests), 'requests',errors)
 browser.close()
