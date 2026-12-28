// 애니메이션 목록 페이지 시험: 가짜 claude(저장소·댓글)를 넣고 요청 남기기 → 보내기 → 처리 → 확인까지 눌러 본다
// tools/animlist.sh 로 페이지를 만든 뒤: node tests/animlist.cjs  (화면은 build/anim/shot_*.png)
const {chromium}=require('playwright'); const D=require('path').resolve(__dirname,'../build/anim'),P=D+'/shot_',url='file://'+D+'/index.html';
const fake=()=>{ const docs=new Map(),L=new Set(); let n=0; const snap=()=>({docs:[...docs].map(([id,d])=>({id,exists:true,data:()=>Object.freeze(structuredClone(d))}))}); const fire=()=>L.forEach(f=>f(snap()));
 window.__t={docs,fire,sent:[],can:'available',fail:null};
 const doc=p=>{const id=p.split('/')[1];return{async update(o){if(!docs.has(id))throw{code:'invalid_argument'};docs.set(id,{...docs.get(id),...structuredClone(o)});fire()},async delete(){docs.delete(id);fire()}}};
 const db={doc,collection:()=>({async add(o){if(__t.fail)throw{code:__t.fail};docs.set('r'+(++n),structuredClone(o));fire()},onSnapshot(f){L.add(f);setTimeout(()=>f(snap()),50)}})};
 const comments={canSendToClaude:async()=>__t.can,anchorFor:async e=>({path:'x',x:0,y:0}),sendToClaude:async o=>{if(__t.fail)throw{code:__t.fail};__t.sent.push(o);return{threadId:'T1',commentId:'c'}}};
 window.claude={use:async n=>({db,comments}[n]||null),hot:{snapshot(f){window.__snap=f},ready(f){f(window.__data||{})}}}};
const ok=(c,m)=>{if(!c){console.log('실패:',m);process.exitCode=1}else console.log('통과:',m)};
(async()=>{const b=await chromium.launch();
 const pg=async(o,init=fake)=>{const c=await b.newContext(o),p=await c.newPage();p.on('pageerror',e=>ok(false,'오류 '+e.message));p.on('console',m=>m.type()==='error'&&ok(false,'콘솔 '+m.text()));if(init)await p.addInitScript(init);await p.goto(url);await p.waitForTimeout(700);return p};
 await Promise.all([(async()=>{
  const p=await pg({viewport:{width:1280,height:900}}); await p.screenshot({path:P+'top.png'});
  await p.click('figure[data-key="berserk/attack"] .cel, figure[data-key$="/attack"] .cel'); await p.waitForTimeout(400);
  ok(await p.isVisible('#v'),'크게 보기 열림'); for(let i=0;i<3;i++)await p.click('#fw'); const fn=await p.textContent('#fn'); await p.screenshot({path:P+'view.png'});
  await p.fill('#msg','팔이 <b>길다</b>'); await p.click('#ok'); await p.waitForTimeout(100);
  const d=await p.evaluate(()=>[...__t.docs][0][1]); ok(d.log[0].frame>0&&fn.includes('장면 '+d.log[0].frame+' ')&&d.state==='new','장면 번호와 함께 저장 '+fn+' '+d.name);
  ok(await p.inputValue('#msg')==='','보낸 뒤 입력칸 비움'); ok((await p.textContent('#vr')).includes('<b>길다</b>'),'글자 그대로 표시');
  await p.click('#nx'); await p.click('#vp').catch(()=>{}); await p.evaluate(()=>__t.fail='unavailable'); await p.fill('#msg','실패할 글'); await p.click('#ok'); await p.waitForTimeout(100);
  ok(await p.inputValue('#msg')==='실패할 글','저장 실패 때 글 유지'); await p.evaluate(()=>__t.fail=null); await p.click('#ok'); await p.waitForTimeout(100);
  await p.click('#x'); await p.evaluate(()=>scrollTo(0,0)); ok((await p.textContent('#call')).includes('2건'),'보내기 단추 2건'); await p.click('#call'); await p.waitForTimeout(150);
  ok(await p.evaluate(()=>__t.sent.length===1&&__t.sent[0].text.includes('장면')&&[...__t.docs.values()].every(d=>d.sent)),'Claude에게 보냄'); console.log(await p.evaluate(()=>__t.sent[0].text)); ok(!await p.isVisible('#call'),'보낸 뒤 단추 숨음');
  await p.evaluate(()=>{const [k,v]=[...__t.docs][0];__t.docs.set(k,{...v,state:'done',log:[...v.log,{who:'claude',text:'팔을 5칸으로 줄였습니다.',at:1}]});const [k2,v2]=[...__t.docs][1];__t.docs.set(k2,{...v2,state:'working'});__t.fire()}); await p.waitForTimeout(200); await p.screenshot({path:P+'list.png'});
  await p.click('#list >> text=다시 고쳐 줘'); await p.waitForTimeout(200); await p.fill('#msg','아직 길다'); await p.click('#ok'); await p.waitForTimeout(100);
  ok(await p.evaluate(()=>{const v=[...__t.docs.values()][0];return v.log.length===3&&v.state==='new'&&!v.sent}),'다시 고쳐 줘'); await p.click('#x');
  await p.evaluate(()=>{const [k,v]=[...__t.docs][0];__t.docs.set(k,{...v,state:'done'});__t.fire()}); await p.waitForTimeout(100); await p.click('#list >> text=확인했음'); await p.waitForTimeout(100);
  ok(await p.evaluate(()=>[...__t.docs.values()][0].state==='ok')&&await p.isVisible('#old'),'확인했음 → 끝난 요청'); await p.click('#old summary'); await p.click('#old >> text=지우기'); ok(await p.evaluate(()=>__t.docs.size)===2,'한 번 눌러선 안 지워짐'); await p.click('#old >> text=정말 지우기'); await p.waitForTimeout(100); ok(await p.evaluate(()=>__t.docs.size)===1,'두 번째에 지움');
  await p.click('[data-a=new]'); await p.waitForTimeout(500); await p.screenshot({path:P+'new.png'}); await p.click('#chars .cel'); await p.waitForTimeout(300); await p.fill('#msg','쓰다 만 글'); await p.screenshot({path:P+'cmp.png'});
  const s=await p.evaluate(()=>JSON.parse(JSON.stringify(__snap()))); const q=await pg({viewport:{width:1280,height:900}}, null).catch(()=>0); 
  const c2=await b.newContext(),r=await c2.newPage(); await r.addInitScript(fake); await r.addInitScript(s=>{window.__data=s},s); await r.goto(url); await r.waitForTimeout(500); ok(await r.inputValue('#msg')==='쓰다 만 글'&&await r.isVisible('#v'),'새 버전에서 쓰던 글 되살림'); ok((await q.textContent('#note')).includes('남길 수 없습니다'),'저장소 없을 때 안내');
 })(),(async()=>{const p=await pg({viewport:{width:390,height:844},deviceScaleFactor:2,hasTouch:true}); await p.screenshot({path:P+'m1.png'}); ok(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),'폰 가로 넘침 없음'); await p.evaluate(()=>look(Object.keys(clips).find(k=>clips[k].old),5)); await p.waitForTimeout(400); await p.fill('#msg','폰에서 남긴 요청'); await p.click('#ok'); await p.waitForTimeout(200); await p.screenshot({path:P+'m2.png'}); ok(await p.evaluate(()=>V.scrollWidth<=V.clientWidth),'폰 창 가로 넘침 없음'); await p.evaluate(()=>{__t.can='no_session';draw()}); await p.click('#x'); await p.waitForTimeout(200); await p.evaluate(()=>scrollTo(0,0)); ok((await p.textContent('#note')).includes('채팅창'),'부를 수 없을 때 안내'); await p.screenshot({path:P+'m3.png'})})()]);
 await b.close()})();
