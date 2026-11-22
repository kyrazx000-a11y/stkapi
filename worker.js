const RK=['MEMBRO','RECRUTADOR','LÍDER DE RECRUTAMENTO','ADM','VICE-DONO','DONO'];
const LD='LÍDER DE RECRUTAMENTO';
const STAFF=['DONO','VICE-DONO','ADM',LD,'RECRUTADOR'];
const MOD=['DONO','VICE-DONO','ADM'];
const TEXT_MODEL='openai/gpt-oss-120b',VISION_MODEL='qwen/qwen3.8-27b';
let T={ACADEMY:[350,350,300],OFC:[350,350,300]},LVT={OFC:350,ELITE:450},JOIN=[5,5,5],LVJ=0;
const NEXT={ACADEMY:'OFC',OFC:'ELITE'};
const HELLO='Olá! Eu sou o bot da STK.\nPara entrar na guilda, envie aqui no chat um print das suas skills (tela de status do Rucoy) mostrando o seu nick. Depois a equipe confere e responde por aqui.';
const LANGS=['pt','es','en'],LROOMS=['pt','es','en'];
const HELLOS={es:'¡Hola! Soy el bot de STK.\nPara entrar al gremio, envía aquí en el chat una captura de tu pantalla de skills de Rucoy mostrando tu nick. Después el equipo la revisa y te responde por aquí.',en:'Hi! I am the STK bot.\nTo join the guild, send a screenshot of your Rucoy skills screen showing your nick here in the chat. Then the staff will check it and reply here.'};
const days=n=>n<=5?1:n<20?2:Math.floor(n/10)+1;
async function loadCfg(env){
  try{const r=await q(env,"SELECT v FROM config WHERE k='cfg'").first();if(r){const c=JSON.parse(r.v);if(c.T)T=c.T;if(c.LVT)LVT=c.LVT;if(c.JOIN)JOIN=c.JOIN;if(c.LVJ!=null)LVJ=c.LVJ}}catch(e){}
}
async function snap(env,id){
  const r=await q(env,'SELECT k,a,m,lv FROM users WHERE id=?',id).first();
  if(r)await q(env,'INSERT INTO skill_hist(user_id,ts,k,a,m,lv) VALUES(?,?,?,?,?,?)',id,now(),r.k,r.a,r.m,r.lv||0).run();
}
async function ratesOf(env,id){
  const rows=(await q(env,'SELECT ts,k,a,m,lv FROM skill_hist WHERE user_id=? AND ts>=? ORDER BY ts',id,now()-30*86400000).all()).results;
  const out={};
  if(rows.length<2)return out;
  const f=rows[0],l=rows[rows.length-1],days=Math.max(1,(l.ts-f.ts)/86400000);
  for(const x of ['k','a','m','lv']){const g=l[x]-f[x];if(g>0)out[x]=g/days}
  return out;
}
function estText(m,rates){
  const t=T[m.div];if(!t)return '';
  const gaps=[['Knight',t[0]-m.k,'k'],['Archer',t[1]-m.a,'a'],['Mage',t[2]-m.m,'m']];
  const lvT=m.div==='ACADEMY'?LVT.OFC:LVT.ELITE;
  if(lvT)gaps.push(['LV',lvT-(m.lv||0),'lv']);
  const g=gaps.sort((a,b)=>a[1]-b[1])[0],n=Math.max(0,g[1]);
  const head=`Faltam **${n}** de **${g[0]}** para a **${NEXT[m.div]}**`;
  if(n===0)return head+'.';
  const rate=rates&&rates[g[2]];
  if(!rate)return head+'. Ainda não tenho histórico suficiente para estimar os dias.';
  const d=Math.max(1,Math.ceil(n/rate));
  return head+`. No seu ritmo, cerca de **${d} dia${d>1?'s':''}**.`;
}
const DIVROOMS={academyes:['academy','es'],academyen:['academy','en'],ofces:['ofc','es'],ofcen:['ofc','en'],elitees:['elite','es'],eliteen:['elite','en']};
const LABEL={pt:'Chat Brasileiro',academyes:'STK Academy',academyen:'STK Academy',elitees:'STK Elite',eliteen:'STK Elite',ofces:'STK OFC',ofcen:'STK OFC',global:'Chat Superior',anuncios:'Anúncios',adms:'Chat dos ADMs',recrutadores:'Chat dos Recrutadores',geral:'Chat geral',es:'Chat Español',en:'English chat',academy:'STK Academy',ofc:'STK OFC',elite:'STK Elite'};
const CORS={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'Content-Type, Authorization','Access-Control-Allow-Methods':'GET, POST, OPTIONS'};
const J=(d,s=200)=>new Response(JSON.stringify(d),{status:s,headers:{...CORS,'Content-Type':'application/json'}});
const rk=r=>RK.indexOf(r);
const hex=b=>[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,'0')).join('');
const rnd=(n=16)=>hex(crypto.getRandomValues(new Uint8Array(n)));
const now=()=>Date.now();
const q=(env,sql,...b)=>env.DB.prepare(sql).bind(...b);
const strip=s=>String(s||'').replace(/<think>[\s\S]*?<\/think>/g,'').trim();
const READ='Esta é uma captura de tela do Rucoy Online. Extraia o nick do personagem e os níveis de skill: Melee = knight, Distance = archer, Magic = mage, Defense = defense. Procure também o LV (nível) do personagem. Responda só JSON: {"nick":string|null,"lv":number|null,"knight":number|null,"archer":number|null,"mage":number|null,"defense":number|null}. Use null para o que não estiver visível.';
const nn=v=>Math.min(2000,Math.max(5,Math.round(+v||0)));
const m5=v=>nn(v);
const norm=s=>String(s||'').toLowerCase().replace(/[^a-z0-9]/g,'');
const COOL=new Map();
const cool=id=>{const t=COOL.get(id)||0;if(Date.now()-t<15000)return true;COOL.set(id,Date.now());return false};
async function readPrint(env,img){
  const r=await fetch('https://api.groq.com/openai/v1/chat/completions',{method:'POST',headers:{'Content-Type':'application/json','Authorization':'Bearer '+env.GROQ_KEY},body:JSON.stringify({model:env.VISION_MODEL||VISION_MODEL,temperature:0,max_tokens:2000,messages:[{role:'user',content:[{type:'text',text:READ},{type:'image_url',image_url:{url:img}}]}]})});
  const j=await r.json();
  if(!r.ok)throw new Error((j.error&&j.error.message)||'Erro na leitura');
  const m=strip(j.choices[0].message.content).match(/\{[\s\S]*\}/);
  if(!m)throw new Error('resposta inválida');
  return JSON.parse(m[0]);
}
async function sysMsgImg(env,room,body,img){
  await q(env,'INSERT INTO messages(room,user_id,body,img,reply_id,ts) VALUES(?,0,?,?,NULL,?)',room,body,img,now()).run();
}
async function hashPw(pw,salt){
  const k=await crypto.subtle.importKey('raw',new TextEncoder().encode(pw),'PBKDF2',false,['deriveBits']);
  return hex(await crypto.subtle.deriveBits({name:'PBKDF2',salt:new TextEncoder().encode(salt),iterations:100000,hash:'SHA-256'},k,256));
}
async function getMe(req,env){
  const t=(req.headers.get('Authorization')||'').replace('Bearer ','')||new URL(req.url).searchParams.get('t')||'';
  if(!t)return null;
  return await q(env,'SELECT u.* FROM sessions s JOIN users u ON u.id=s.user_id WHERE s.token=?',t).first();
}
async function newSession(env,uid){
  const token=rnd(24);
  await q(env,'INSERT INTO sessions(token,user_id,created) VALUES(?,?,?)',token,uid,now()).run();
  return token;
}
async function log(env,who,action,detail){
  await q(env,'INSERT INTO logs(ts,who,action,detail) VALUES(?,?,?,?)',now(),who,action,detail).run();
}
async function sysMsg(env,room,body){
  const l=await q(env,'SELECT body,ts FROM messages WHERE room=? ORDER BY id DESC LIMIT 1',room).first();
  if(l&&l.body===body&&now()-l.ts<60000)return;
  await q(env,'INSERT INTO messages(room,user_id,body,img,reply_id,ts) VALUES(?,0,?,NULL,NULL,?)',room,body,now()).run();
}
const b64uEnc=b=>btoa(String.fromCharCode(...new Uint8Array(b))).replace(/\+/g,'-').replace(/\//g,'_').replace(/=+$/,'');
const b64uDec=s=>{s=s.replace(/-/g,'+').replace(/_/g,'/');while(s.length%4)s+='=';return Uint8Array.from(atob(s),c=>c.charCodeAt(0))};
const catB=(...a)=>{const o=new Uint8Array(a.reduce((x,y)=>x+y.length,0));let i=0;for(const y of a){o.set(y,i);i+=y.length}return o};
async function hkdf(salt,ikm,info,len){
  const k=await crypto.subtle.importKey('raw',ikm,'HKDF',false,['deriveBits']);
  return new Uint8Array(await crypto.subtle.deriveBits({name:'HKDF',hash:'SHA-256',salt,info},k,len*8));
}
async function vapidHeader(env,aud){
  const enc=new TextEncoder();
  const h=b64uEnc(enc.encode(JSON.stringify({typ:'JWT',alg:'ES256'})));
  const p=b64uEnc(enc.encode(JSON.stringify({aud,exp:Math.floor(Date.now()/1000)+12*3600,sub:env.VAPID_SUBJECT||'mailto:admin@example.com'})));
  const key=await crypto.subtle.importKey('jwk',JSON.parse(env.VAPID_PRIVATE_JWK),{name:'ECDSA',namedCurve:'P-256'},false,['sign']);
  const sig=await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},key,enc.encode(h+'.'+p));
  return `vapid t=${h}.${p}.${b64uEnc(sig)}, k=${env.VAPID_PUBLIC}`;
}
async function encPush(sub,text){
  const enc=new TextEncoder();
  const uaPub=b64uDec(sub.keys.p256dh),auth=b64uDec(sub.keys.auth);
  const ua=await crypto.subtle.importKey('raw',uaPub,{name:'ECDH',namedCurve:'P-256'},false,[]);
  const eph=await crypto.subtle.generateKey({name:'ECDH',namedCurve:'P-256'},true,['deriveBits']);
  const asPub=new Uint8Array(await crypto.subtle.exportKey('raw',eph.publicKey));
  const secret=new Uint8Array(await crypto.subtle.deriveBits({name:'ECDH',public:ua},eph.privateKey,256));
  const ikm=await hkdf(auth,secret,catB(enc.encode('WebPush: info\0'),uaPub,asPub),32);
  const salt=crypto.getRandomValues(new Uint8Array(16));
  const cek=await hkdf(salt,ikm,enc.encode('Content-Encoding: aes128gcm\0'),16);
  const nonce=await hkdf(salt,ikm,enc.encode('Content-Encoding: nonce\0'),12);
  const key=await crypto.subtle.importKey('raw',cek,'AES-GCM',false,['encrypt']);
  const ct=new Uint8Array(await crypto.subtle.encrypt({name:'AES-GCM',iv:nonce},key,catB(enc.encode(text),new Uint8Array([2]))));
  return catB(salt,new Uint8Array([0,0,16,0,asPub.length]),asPub,ct);
}
async function pushTo(env,uid,payload){
  if(!env.VAPID_PUBLIC||!env.VAPID_PRIVATE_JWK)return;
  const subs=(await q(env,'SELECT endpoint,p256dh,auth FROM push_subs WHERE user_id=?',uid).all()).results;
  for(const s of subs){
    try{
      const body=await encPush({keys:{p256dh:s.p256dh,auth:s.auth}},JSON.stringify(payload));
      const r=await fetch(s.endpoint,{method:'POST',headers:{TTL:'86400',Urgency:'normal','Content-Encoding':'aes128gcm','Content-Type':'application/octet-stream',Authorization:await vapidHeader(env,new URL(s.endpoint).origin)},body});
      if(r.status===404||r.status===410)await q(env,'DELETE FROM push_subs WHERE endpoint=?',s.endpoint).run();
    }catch(e){}
  }
}
async function staffNotif(env,text){
  const us=(await q(env,'SELECT id,role FROM users').all()).results.filter(x=>STAFF.includes(x.role));
  for(const x of us)await pushTo(env,x.id,{title:'Revisão de skills',body:text,url:'/'});
  for(const x of us)await q(env,"INSERT INTO notifs(user_id,kind,text,room,from_nick,img,ts,read) VALUES(?,'revisao',?,'','IA',NULL,?,0)",x.id,text,now()).run();
}
async function notifyMsg(env,u,room,text,replyId){
  const us=(await q(env,'SELECT id,nick,role,div,is_member,lang,prefs FROM users').all()).results;
  const tags=[...text.matchAll(/@([^\s@]{2,20})/g)].map(m=>m[1].toLowerCase());
  const t=new Map();
  if(tags.includes('todos'))for(const x of us)if(x.id!==u.id&&canRoom(x,room))t.set(x.id,'todos');
  for(const x of us)if(x.id!==u.id&&tags.includes(x.nick.toLowerCase())&&canRoom(x,room))t.set(x.id,'mencao');
  if(replyId){const o=await q(env,'SELECT user_id FROM messages WHERE id=?',replyId).first();if(o&&o.user_id&&o.user_id!==u.id&&!t.has(o.user_id))t.set(o.user_id,'resposta')}
  const TT={mencao:'Você foi mencionado',todos:'@todos',resposta:'Nova resposta'};
  for(const [id,kind] of t)await pushTo(env,id,{title:TT[kind]||'STK',body:`${u.nick}: ${text}`.slice(0,140),url:'/'});
  for(const [id,kind] of t)await q(env,'INSERT INTO notifs(user_id,kind,text,room,from_nick,img,ts,read) VALUES(?,?,?,?,?,NULL,?,0)',id,kind,text.slice(0,140),room,u.nick,now()).run();
}
const purgeQ=env=>q(env,"DELETE FROM messages WHERE room LIKE 'qk:%' AND ts<?",now()-3600000).run();
async function welcome(env,m){
  const D=m.div,es=estText(m,await ratesOf(env,m.id));
  await sysMsg(env,D.toLowerCase(),`Seja bem-vindo à ${D}, ${m.nick}!${es?'\n'+es:''}`);
  await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)','NOVO MEMBRO',`${m.nick} entrou na STK e foi para a ${D}. Bem-vindo!`,now()).run();
}
async function skNote(env,t,n){
  const up=[];
  if(n.k>t.k)up.push(`Knight ${t.k} → ${n.k}`);
  if(n.a>t.a)up.push(`Archer ${t.a} → ${n.a}`);
  if(n.m>t.m)up.push(`Mage ${t.m} → ${n.m}`);
  if(n.d>t.d)up.push(`Defesa ${t.d} → ${n.d}`);
  if(up.length)await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)','SKILLS ATUALIZADAS',`${t.nick} subiu: ${up.join(', ')}.`,now()).run();
}
function peopleOf(x,room){
  const st=STAFF.includes(x.role),mb=!!x.is_member;
  if(room==='global')return st;
  if(room==='anuncios'||room==='geral')return st||mb;
  if(room==='adms')return rk(x.role)>=rk(LD);
  if(room==='recrutadores')return rk(x.role)>=rk('RECRUTADOR');
  if(LROOMS.includes(room))return ((x.lang||'pt')===room||prefsOf(x).extra.includes(room))&&(mb||st);
  return mb&&String(x.div).toLowerCase()===room;
}
async function isMuted(env,uid){
  const m=await q(env,'SELECT until FROM mutes WHERE user_id=?',uid).first();
  return !!m&&(m.until==0||m.until>now());
}
function canRoom(u,room){
  const st=STAFF.includes(u.role);
  if(room==='global')return st;
  if(room==='anuncios'||room==='geral')return st||!!u.is_member;
  if(LROOMS.includes(room))return st||(!!u.is_member&&((u.lang||'pt')===room||prefsOf(u).extra.includes(room)));
  if(DIVROOMS[room])return st||(!!u.is_member&&String(u.div).toLowerCase()===DIVROOMS[room][0]&&(u.lang||'pt')===DIVROOMS[room][1]);
  if(/^(dm|qk):\d+:\d+$/.test(room)){const p=room.split(':');return +p[1]===u.id||+p[2]===u.id}
  if(room==='adms')return rk(u.role)>=rk(LD);
  if(room==='recrutadores')return rk(u.role)>=rk('RECRUTADOR');
  if(room.startsWith('ped:'))return st||room==='ped:'+u.id;
  if(st)return ['academy','ofc','elite'].includes(room);
  return !!u.is_member&&String(u.div).toLowerCase()===room;
}
const canWrite=(u,room)=>room==='anuncios'?MOD.includes(u.role):canRoom(u,room);
const canAct=(a,t)=>MOD.includes(a.role)&&rk(a.role)>rk(t.role)&&a.id!==t.id;
const prefsOf=u=>{try{const p=JSON.parse(u.prefs||'{}');return{hidden:Array.isArray(p.hidden)?p.hidden:[],extra:Array.isArray(p.extra)?p.extra:[]}}catch{return{hidden:[],extra:[]}}};
const meOut=async(env,u)=>({id:u.id,nick:u.nick,role:u.role,div:u.div,is_member:!!u.is_member,muted:await isMuted(env,u.id),lang:u.lang||'pt',bio:u.bio||'',prefs:prefsOf(u),avatar:u.avatar||'',formDone:!!u.form_done,rulesOk:!!u.rules_ok});

async function promo(env,m){
  for(;;){
    const t=T[m.div];if(!t)break;
    let h=[['Knight',m.k,t[0]],['Archer',m.a,t[1]],['Mage',m.m,t[2]]].find(x=>x[1]>=x[2]);
    const lvT=m.div==='ACADEMY'?LVT.OFC:LVT.ELITE;
    if(!h&&lvT&&(m.lv||0)>=lvT)h=['LV',m.lv||0,lvT];
    if(!h)break;
    const to=NEXT[m.div],title=to=='OFC'?'NOVO STK OFC!':'NOVO STK ELITE!';
    const body=to=='OFC'
      ?`Parabéns, ${m.nick}!\nNosso jogador acaba de alcançar ${h[1]} de ${h[0]} e agora faz parte da STK OFC!\nContinue evoluindo. A família STK está crescendo!`
      :`O jogador ${m.nick} acaba de alcançar ${h[1]} de ${h[0]} e conquistou seu lugar na STK ELITE!\nUma grande conquista para nossa guilda. Parabéns pela evolução!`;
    const ts=now();
    await q(env,'INSERT INTO promotions(user_id,from_div,to_div,c,s,ts) VALUES(?,?,?,?,?,?)',m.id,m.div,to,h[0],h[1],ts).run();
    await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)',title,body,ts).run();
    await sysMsg(env,to.toLowerCase(),'# '+title+'\n'+body);
    await q(env,'UPDATE users SET div=? WHERE id=?',to,m.id).run();
    await log(env,'SISTEMA','PROMOÇÃO',`${m.nick}: ${m.div} → ${to} (${h[0]} ${h[1]})`);
    m.div=to;
  }
}

let READY=0;
async function ensure(env){
  if(READY)return;
  const S=["ALTER TABLE users ADD COLUMN lang TEXT DEFAULT 'pt'","ALTER TABLE users ADD COLUMN bio TEXT DEFAULT ''","ALTER TABLE users ADD COLUMN prefs TEXT DEFAULT '{}'","ALTER TABLE users ADD COLUMN online INTEGER DEFAULT 0","ALTER TABLE users ADD COLUMN last_seen INTEGER DEFAULT 0","ALTER TABLE messages ADD COLUMN cid TEXT","CREATE UNIQUE INDEX IF NOT EXISTS ux_msg_cid ON messages(cid)","CREATE TABLE IF NOT EXISTS friends(a INTEGER,b INTEGER,status TEXT,ts INTEGER,PRIMARY KEY(a,b))","CREATE TABLE IF NOT EXISTS room_info(room TEXT PRIMARY KEY,img TEXT,descr TEXT,by_nick TEXT,ts INTEGER)","ALTER TABLE users ADD COLUMN form TEXT DEFAULT ''","ALTER TABLE users ADD COLUMN form_done INTEGER DEFAULT 0","ALTER TABLE users ADD COLUMN rules_ok INTEGER DEFAULT 0","ALTER TABLE users ADD COLUMN avatar TEXT DEFAULT ''","CREATE TABLE IF NOT EXISTS config(k TEXT PRIMARY KEY,v TEXT)","ALTER TABLE users ADD COLUMN lv INTEGER DEFAULT 0","CREATE TABLE IF NOT EXISTS skill_hist(user_id INTEGER,ts INTEGER,k INTEGER,a INTEGER,m INTEGER,lv INTEGER)","CREATE TABLE IF NOT EXISTS ai_usage(user_id INTEGER,day TEXT,n INTEGER,PRIMARY KEY(user_id,day))","CREATE TABLE IF NOT EXISTS push_subs(endpoint TEXT PRIMARY KEY,user_id INTEGER,p256dh TEXT,auth TEXT,ts INTEGER)","CREATE TABLE IF NOT EXISTS notifs(id INTEGER PRIMARY KEY AUTOINCREMENT,user_id INTEGER,kind TEXT,text TEXT,room TEXT,from_nick TEXT,img TEXT,ts INTEGER,read INTEGER DEFAULT 0)"];
  for(const s of S){try{await env.DB.prepare(s).run()}catch(e){}}
  READY=1;
}
export default {
  async fetch(req,env){
    if(req.method==='OPTIONS')return new Response(null,{headers:CORS});
    await ensure(env);
    await loadCfg(env);
    const p=new URL(req.url).pathname;
    const body=req.method==='POST'?await req.json().catch(()=>({})):{};
    const u=await getMe(req,env);
    try{
      if(p==='/api/register'&&req.method==='POST'){
        const nick=(body.nick||'').trim(),pw=body.senha||'',lang=LANGS.includes(body.lang)?body.lang:'pt';
        if(!/^[\w. -]{2,20}$/.test(nick)||pw.length<6)return J({error:'Nick de 2 a 20 caracteres e senha de 6 ou mais.'},400);
        if(await q(env,'SELECT id FROM users WHERE nick=?',nick).first())return J({error:'Esse nick já existe.'},409);
        const c=await q(env,'SELECT COUNT(*) n FROM users').first();
        const role=c.n==0?'DONO':'MEMBRO',salt=rnd(),ph=await hashPw(pw,salt);
        const r=await q(env,'INSERT INTO users(nick,role,div,pass_hash,salt,created,is_member,lang,k,a,m,d) VALUES(?,?,?,?,?,?,0,?,5,5,5,5)',nick,role,'ACADEMY',ph,salt,now(),lang).run();
        const id=r.meta.last_row_id;
        await log(env,nick,'CONTA CRIADA',role);
        if(role=='MEMBRO')await sysMsg(env,'ped:'+id,HELLOS[lang]||HELLO);
        const x={id,nick,role,div:'ACADEMY',is_member:0,lang,bio:'',prefs:'{}'};
        return J({token:await newSession(env,id),user:await meOut(env,x)});
      }
      if(p==='/api/login'&&req.method==='POST'){
        const x=await q(env,'SELECT * FROM users WHERE nick=?',(body.nick||'').trim()).first();
        if(!x||(await hashPw(body.senha||'',x.salt))!==x.pass_hash)return J({error:'Nick ou senha errados.'},401);
        return J({token:await newSession(env,x.id),user:await meOut(env,x)});
      }
      if(!u)return J({error:'Faça login.'},401);

      if(p==='/api/me')return J(await meOut(env,u));

      if(p==='/api/users'){
        const r=await q(env,'SELECT id,nick,role,div,is_member,k,a,m,d,lv,lang,bio,last_seen,online,avatar FROM users ORDER BY id').all(),nt=now();
        return J(r.results.map(x=>({id:x.id,nick:x.nick,role:x.role,div:x.div,is_member:x.is_member,k:x.k,a:x.a,m:x.m,d:x.d,lv:x.lv||0,lang:x.lang||'pt',bio:x.bio||'',avatar:x.avatar||'',seen:x.last_seen||0,on:x.online==1&&nt-(x.last_seen||0)<90000,off:Math.floor((nt-(x.last_seen||0))/60000)})));
      }
      if(p==='/api/members'){
        const mm=await q(env,'SELECT id,nick,role,div,k,a,m,d,lv,joined FROM users WHERE is_member=1 ORDER BY id').all();
        const pr=await q(env,'SELECT * FROM promotions ORDER BY id').all();
        return J(mm.results.map(x=>({...x,hist:pr.results.filter(h=>h.user_id==x.id).map(h=>({from:h.from_div,to:h.to_div,c:h.c,s:h.s,ts:h.ts}))})));
      }
      if(p==='/api/notes'){
        const r=await q(env,'SELECT t,b,ts FROM notes ORDER BY id DESC LIMIT 50').all();
        return J(r.results);
      }

      if(p==='/api/messages'&&req.method==='GET'){
        const room=new URL(req.url).searchParams.get('room')||'';
        if(room.startsWith('qk:'))await purgeQ(env);
        if(!canRoom(u,room))return J({error:'Sem acesso.'},403);
        const r=await q(env,"SELECT m.id,m.room,m.user_id,COALESCE(u.nick,'SISTEMA') nick,COALESCE(u.role,'SISTEMA') role,COALESCE(u.avatar,'') avatar,m.body,m.img,m.reply_id,m.deleted,m.ts FROM messages m LEFT JOIN users u ON u.id=m.user_id WHERE m.room=? ORDER BY m.id DESC LIMIT 150",room).all();
        return J(r.results.reverse());
      }
      if(p==='/api/messages'&&req.method==='POST'){
        const room=body.room||'';
        if(!canWrite(u,room))return J({error:'Você não pode escrever aqui.'},403);
        if(await isMuted(env,u.id))return J({error:'Você está mutado.'},403);
        const text=(body.body||'').slice(0,500),img=body.img||null;
        if(!text&&!img)return J({error:'Mensagem vazia.'},400);
        if(img&&img.length>900000)return J({error:'Foto grande demais.'},413);
        if(room.startsWith('qk:'))await purgeQ(env);
        const cid=String(body.cid||'').slice(0,40)||null;
        if(cid){const ex=await q(env,'SELECT id FROM messages WHERE cid=?',cid).first();if(ex)return J({id:ex.id})}
        const last=await q(env,'SELECT id,body,img,ts FROM messages WHERE room=? AND user_id=? ORDER BY id DESC LIMIT 1',room,u.id).first();
        if(last&&!img&&!last.img&&last.body===text&&now()-last.ts<4000)return J({id:last.id});
        const r=await q(env,'INSERT OR IGNORE INTO messages(room,user_id,body,img,reply_id,ts,cid) VALUES(?,?,?,?,?,?,?)',room,u.id,text,img,body.reply_id||null,now(),cid).run();
        if(!r.meta.changes&&cid){const ex=await q(env,'SELECT id FROM messages WHERE cid=?',cid).first();return J({id:ex?ex.id:0})}
        if(text)await notifyMsg(env,u,room,text,body.reply_id).catch(()=>{});
        return J({id:r.meta.last_row_id});
      }
      if(p==='/api/delete'&&req.method==='POST'){
        const m=await q(env,"SELECT m.*,COALESCE(u.nick,'SISTEMA') nick,COALESCE(u.role,'SISTEMA') role FROM messages m LEFT JOIN users u ON u.id=m.user_id WHERE m.id=?",body.id).first();
        if(!m||m.deleted)return J({error:'Mensagem não encontrada.'},404);
        if(!canAct(u,{id:m.user_id,role:m.role}))return J({error:'Sem permissão.'},403);
        await q(env,"UPDATE messages SET deleted=1,body='',img=NULL WHERE id=?",m.id).run();
        await log(env,u.nick,'MENSAGEM REMOVIDA',`${m.nick}: "${(m.body||'[foto]').slice(0,80)}"`);
        return J({ok:true});
      }
      if(p==='/api/clear-room'&&req.method==='POST'){
        const room=body.room||'';
        const priv=/^(dm|qk):/.test(room);
        if(!canRoom(u,room)||(!MOD.includes(u.role)&&!priv))return J({error:'Sem permissão.'},403);
        if(body.media){
          await q(env,"DELETE FROM messages WHERE room=? AND img IS NOT NULL AND body=''",room).run();
          await q(env,'UPDATE messages SET img=NULL WHERE room=? AND img IS NOT NULL',room).run();
        }else await q(env,'DELETE FROM messages WHERE room=?',room).run();
        await log(env,u.nick,body.media?'PRINTS APAGADOS':'CHAT LIMPO',room);
        return J({ok:true});
      }

      if(p==='/api/mute'&&req.method==='POST'){
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t||!canAct(u,t))return J({error:'Sem permissão.'},403);
        const until=body.minutes?now()+body.minutes*60000:0;
        await q(env,'INSERT OR REPLACE INTO mutes(user_id,until) VALUES(?,?)',t.id,until).run();
        await log(env,u.nick,'MEMBRO MUTADO',`${t.nick} (${body.minutes?body.minutes+' min':'sem prazo'})`);
        return J({ok:true});
      }
      if(p==='/api/unmute'&&req.method==='POST'){
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t||!canAct(u,t))return J({error:'Sem permissão.'},403);
        await q(env,'DELETE FROM mutes WHERE user_id=?',t.id).run();
        await log(env,u.nick,'MEMBRO DESMUTADO',t.nick);
        return J({ok:true});
      }

      if(p==='/api/role'&&req.method==='POST'){
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t||t.id===u.id)return J({error:'Sem permissão.'},403);
        if(!MOD.includes(u.role)&&u.role!==LD)return J({error:'Sem permissão.'},403);
        const n=body.role;
        if(!RK.includes(n))return J({error:'Cargo inválido.'},400);
        if(u.role!=='DONO'){
          if(rk(t.role)>=rk(u.role)||rk(n)>=rk(u.role))return J({error:'Sem permissão.'},403);
        }
        await q(env,'UPDATE users SET role=? WHERE id=?',n,t.id).run();
        await log(env,u.nick,'CARGO ALTERADO',`${t.nick}: ${t.role} → ${n}`);
        await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)','NOVO CARGO',`${t.nick} agora é ${n} (alterado por ${u.nick}).`,now()).run();
        return J({ok:true});
      }

      if(p==='/api/apply'&&req.method==='POST'){
        if(u.is_member)return J({error:'Você já é membro.'},400);
        const img=body.img||null;
        if(img&&img.length>900000)return J({error:'Foto grande demais.'},413);
        await q(env,"DELETE FROM applications WHERE user_id=? AND status='pendente'",u.id).run();
        await q(env,'INSERT INTO applications(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,m5(body.k),m5(body.a),m5(body.m),m5(body.d),img,now()).run();
        await sysMsg(env,'ped:'+u.id,`${u.nick} enviou as skills: Knight ${m5(body.k)}, Archer ${m5(body.a)}, Mage ${m5(body.m)}, Defesa ${m5(body.d)}`);
        return J({ok:true});
      }
      if(p==='/api/applications'&&req.method==='GET'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const r=await q(env,'SELECT a.id,a.user_id,a.status,a.k,a.a,a.m,a.d,a.ts,u.nick FROM applications a JOIN users u ON u.id=a.user_id WHERE a.id IN (SELECT MAX(id) FROM applications GROUP BY user_id) ORDER BY a.id DESC').all();
        return J(r.results);
      }
      if(p==='/api/accept-app'&&req.method==='POST'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        const a=await q(env,"SELECT * FROM applications WHERE user_id=? AND status='pendente' ORDER BY id DESC LIMIT 1",body.user_id).first();
        if(!t||!a)return J({error:'Pedido não encontrado.'},404);
        if(t.is_member)return J({error:'Já é membro.'},400);
        await q(env,'UPDATE users SET is_member=1,div=?,k=?,a=?,m=?,d=?,joined=? WHERE id=?','ACADEMY',a.k,a.a,a.m,a.d,now(),t.id).run();
        await q(env,"UPDATE applications SET status='aprovado',img=NULL WHERE user_id=? AND status='pendente'",t.id).run();
        await log(env,u.nick,'PEDIDO ACEITO',`${t.nick} (skills conferidas por ${u.nick})`);
        await sysMsg(env,'ped:'+t.id,`Pedido aceito por ${u.nick}. Bem-vindo à STK!`);
        const mm={id:t.id,nick:t.nick,div:'ACADEMY',k:a.k,a:a.a,m:a.m,d:a.d};
        await promo(env,mm);
        await welcome(env,mm);
        return J({ok:true});
      }
      if(p==='/api/reject-app'&&req.method==='POST'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t)return J({error:'Membro não encontrado.'},404);
        await q(env,"UPDATE applications SET status='recusado',img=NULL WHERE user_id=? AND status='pendente'",t.id).run();
        await log(env,u.nick,'PEDIDO RECUSADO',t.nick);
        await sysMsg(env,'ped:'+t.id,`Pedido recusado por ${u.nick}.`);
        return J({ok:true});
      }

      if(p==='/api/member-skills'&&req.method==='POST'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t||!t.is_member)return J({error:'Membro não encontrado.'},404);
        const k=m5(body.k),a=m5(body.a),m=m5(body.m),d=m5(body.d);
        await q(env,'UPDATE users SET k=?,a=?,m=?,d=? WHERE id=?',k,a,m,d,t.id).run();
        await skNote(env,t,{k,a,m,d});
        await log(env,u.nick,'SKILLS ATUALIZADAS',`${t.nick}: K${k} A${a} M${m} D${d} (conferidas por ${u.nick})`);
        await promo(env,{id:t.id,nick:t.nick,div:t.div,k,a,m,d});
        return J({ok:true});
      }
      if(p==='/api/remove-member'&&req.method==='POST'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t||!t.is_member)return J({error:'Membro não encontrado.'},404);
        if(!(u.role==='DONO'||rk(u.role)>rk(t.role)))return J({error:'Sem permissão.'},403);
        await q(env,'UPDATE users SET is_member=0 WHERE id=?',t.id).run();
        await log(env,u.nick,'MEMBRO REMOVIDO',t.nick);
        return J({ok:true});
      }

      if(p==='/api/skill-request'&&req.method==='POST'){
        if(!u.is_member)return J({error:'Só membros enviam atualização de skills.'},403);
        const img=body.img||null;
        if(!img)return J({error:'Anexe o print.'},400);
        if(img.length>900000)return J({error:'Foto grande demais.'},413);
        await q(env,"DELETE FROM skill_requests WHERE user_id=? AND status='pendente'",u.id).run();
        await q(env,'INSERT INTO skill_requests(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,m5(body.k),m5(body.a),m5(body.m),m5(body.d),img,now()).run();
        return J({ok:true});
      }
      if(p==='/api/skill-requests'&&req.method==='GET'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const r=await q(env,"SELECT s.id,s.user_id,s.k,s.a,s.m,s.d,s.img,s.ts,u.nick,u.div FROM skill_requests s JOIN users u ON u.id=s.user_id WHERE s.status='pendente' ORDER BY s.id").all();
        return J(r.results);
      }
      if(p==='/api/skill-decide'&&req.method==='POST'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const s=await q(env,'SELECT * FROM skill_requests WHERE id=?',body.id).first();
        if(!s)return J({error:'Pedido não encontrado.'},404);
        const t=await q(env,'SELECT * FROM users WHERE id=?',s.user_id).first();
        if(body.ok&&t){
          await q(env,'UPDATE users SET k=?,a=?,m=?,d=? WHERE id=?',s.k,s.a,s.m,s.d,t.id).run();
          await skNote(env,t,{k:s.k,a:s.a,m:s.m,d:s.d});
          await log(env,u.nick,'SKILLS ATUALIZADAS (COM PROVA)',t.nick);
          await promo(env,{id:t.id,nick:t.nick,div:t.div,k:s.k,a:s.a,m:s.m,d:s.d});
        }else if(t)await log(env,u.nick,'ATUALIZAÇÃO RECUSADA',t.nick);
        await q(env,"UPDATE skill_requests SET status=?,img=NULL WHERE id=?",body.ok?'aprovado':'recusado',s.id).run();
        return J({ok:true});
      }

      if(p==='/api/auto-join'&&req.method==='POST'){
        if(u.is_member)return J({error:'Você já é membro.'},400);
        const img=body.img||'';
        if(!img||img.length>900000)return J({error:'Print inválido ou grande demais.'},400);
        if(cool(u.id))return J({error:'Espere alguns segundos e tente de novo.'},429);
        let r=null,why='';
        try{r=await readPrint(env,img)}catch(e){why='a IA não conseguiu ler o print'}
        const k=nn(r&&r.knight),a=nn(r&&r.archer),m=nn(r&&r.mage),d=nn(r&&r.defense),lv=Math.max(0,Math.min(9999,Math.round(+(r&&r.lv)||0)));
        const ok=!!r&&[r.knight,r.archer,r.mage,r.defense].some(v=>+v>0);
        const same=ok;
        if(!why&&!ok)why='não achei as skills no print';
        if(!why&&!(k>=JOIN[0]||a>=JOIN[1]||m>=JOIN[2]||lv>=LVJ))why=`abaixo do mínimo da STK Academy (skill ${JOIN[0]} ou LV ${LVJ})`;
        if(!why&&!same)why=r.nick?`o nick no print (${r.nick}) é diferente do cadastro`:'não achei o nick no print';
        if(why){
          const sk=ok?[k,a,m,d]:[m5(body.k),m5(body.a),m5(body.m),m5(body.d)];
          await q(env,"DELETE FROM applications WHERE user_id=? AND status='pendente'",u.id).run();
          await q(env,'INSERT INTO applications(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,sk[0],sk[1],sk[2],sk[3],img,now()).run();
          await sysMsg(env,'ped:'+u.id,`Não consegui confirmar sozinho (${why}). A equipe vai conferir o seu print.`);
          await staffNotif(env,`Revisão de skills: ${u.nick} (${why}).`);
          return J({status:'review',why});
        }
        await q(env,'UPDATE users SET is_member=1,div=?,k=?,a=?,m=?,d=?,joined=? WHERE id=?','ACADEMY',k,a,m,d,now(),u.id).run();
        await q(env,"UPDATE applications SET status='aprovado',img=NULL WHERE user_id=? AND status='pendente'",u.id).run();
        await q(env,'UPDATE users SET lv=? WHERE id=?',lv,u.id).run();
        await snap(env,u.id);
        const mm={id:u.id,nick:u.nick,div:'ACADEMY',k,a,m,d,lv};
        await promo(env,mm);
        const D=mm.div;
        await log(env,'IA','PEDIDO ACEITO',`${u.nick} (aceito pela IA)`);
        await sysMsg(env,'ped:'+u.id,`Bem-vindo à STK, ${u.nick}! A IA conferiu o seu print e você entrou na ${D}.`);
        const wel=estText(mm,await ratesOf(env,u.id));
        await sysMsg(env,D.toLowerCase(),`# Bem-vindo à ${D}, ${u.nick}!`+(wel?'\n'+wel:''));
        if(wel)await q(env,"INSERT INTO notifs(user_id,kind,text,room,from_nick,img,ts,read) VALUES(?,'staff',?,'','BOT',NULL,?,0)",u.id,'Bem-vindo à STK! '+wel,now()).run();
        await sysMsgImg(env,'global',`${u.nick} entrou na guilda (aceito pela IA).\nSkills no print: Knight ${k}, Archer ${a}, Mage ${m}, Defesa ${d}.\nDivisão: ${D}.\nPrint enviado por ele:`,img);
        await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)','NOVO MEMBRO',`${u.nick} entrou na STK pela IA com Knight ${k}, Archer ${a} e Mage ${m}, e foi para a ${D}. Bem-vindo!`,now()).run();
        return J({status:'joined',div:D,k,a,m,d});
      }
      if(p==='/api/skill-auto'&&req.method==='POST'){
        if(!u.is_member)return J({error:'Só membros atualizam skills.'},403);
        const img=body.img||'';
        if(!img||img.length>900000)return J({error:'Print inválido ou grande demais.'},400);
        if(cool(u.id))return J({error:'Espere alguns segundos e tente de novo.'},429);
        let r=null,why='';
        try{r=await readPrint(env,img)}catch(e){why='a IA não conseguiu ler o print'}
        const k=nn(r&&r.knight),a=nn(r&&r.archer),m=nn(r&&r.mage),d=nn(r&&r.defense);
        const ok=!!r&&[r.knight,r.archer,r.mage,r.defense].some(v=>+v>0);
        const same=ok;
        if(!why&&!ok)why='não achei as skills no print';
        if(!why&&!same)why=r.nick?`o nick no print (${r.nick}) é diferente do seu`:'não achei o nick no print';
        if(why){
          await q(env,"DELETE FROM skill_requests WHERE user_id=? AND status='pendente'",u.id).run();
          await q(env,'INSERT INTO skill_requests(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,ok?k:u.k,ok?a:u.a,ok?m:u.m,ok?d:u.d,img,now()).run();
          await staffNotif(env,`Revisão de skills: ${u.nick} (${why}).`);
          return J({status:'review',why});
        }
        const nk=Math.max(k,u.k),na=Math.max(a,u.a),nm=Math.max(m,u.m),nd=Math.max(d,u.d);
        const nlv=Math.max(Math.max(0,Math.min(9999,Math.round(+(r&&r.lv)||0))),u.lv||0);
        if(nk==u.k&&na==u.a&&nm==u.m&&nd==u.d&&nlv==(u.lv||0))return J({status:'same'});
        await q(env,'UPDATE users SET k=?,a=?,m=?,d=?,lv=? WHERE id=?',nk,na,nm,nd,nlv,u.id).run();
        await snap(env,u.id);
        const up=[];
        if(nk>u.k)up.push(`Knight ${u.k} → ${nk}`);
        if(na>u.a)up.push(`Archer ${u.a} → ${na}`);
        if(nm>u.m)up.push(`Mage ${u.m} → ${nm}`);
        if(nd>u.d)up.push(`Defesa ${u.d} → ${nd}`);
        await log(env,'IA','SKILLS ATUALIZADAS (IA)',`${u.nick}: ${up.join(', ')}`);
        await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)','SKILLS ATUALIZADAS',`${u.nick} subiu: ${up.join(', ')}.`,now()).run();
        await sysMsgImg(env,'global',`${u.nick} atualizou as skills (IA): ${up.join(', ')}.\nPrint enviado:`,img);
        const mm={id:u.id,nick:u.nick,div:u.div,k:nk,a:na,m:nm,d:nd};
        await promo(env,mm);
        return J({status:'updated',div:mm.div,k:nk,a:na,m:nm,d:nd});
      }
      if(p==='/api/ping'&&req.method==='POST'){
        await q(env,'UPDATE users SET online=1,last_seen=? WHERE id=?',now(),u.id).run();
        return J({ok:true});
      }
      if(p==='/api/offline'&&req.method==='POST'){
        await q(env,'UPDATE users SET online=0,last_seen=? WHERE id=?',now(),u.id).run();
        return J({ok:true});
      }
      if(p==='/api/prefs'&&req.method==='POST'){
        const sets=[],vals=[];
        if(body.lang!==undefined){if(!LANGS.includes(body.lang))return J({error:'Idioma inválido.'},400);sets.push('lang=?');vals.push(body.lang)}
        if(body.bio!==undefined){sets.push('bio=?');vals.push(String(body.bio||'').slice(0,200))}
        if(body.prefs!==undefined){
          const pf=body.prefs||{},cl=a=>(Array.isArray(a)?a:[]).map(x=>String(x).slice(0,40)).slice(0,80);
          sets.push('prefs=?');vals.push(JSON.stringify({hidden:cl(pf.hidden),extra:cl(pf.extra)}));
        }
        if(!sets.length)return J({error:'Nada para salvar.'},400);
        await q(env,`UPDATE users SET ${sets.join(',')} WHERE id=?`,...vals,u.id).run();
        return J({ok:true});
      }
      if(p==='/api/friends'&&req.method==='GET'){
        const r=await q(env,'SELECT a,b,status FROM friends WHERE a=? OR b=?',u.id,u.id).all();
        const friends=[],incoming=[],outgoing=[];
        for(const x of r.results){const o=x.a===u.id?x.b:x.a;if(x.status==='ok')friends.push(o);else if(x.b===u.id)incoming.push(o);else outgoing.push(o)}
        return J({friends,incoming,outgoing});
      }
      if(p==='/api/friend'&&req.method==='POST'){
        const t=await q(env,'SELECT id,nick FROM users WHERE id=?',body.user_id).first();
        if(!t||t.id===u.id)return J({error:'Jogador não encontrado.'},404);
        const ex=await q(env,'SELECT a,b,status FROM friends WHERE (a=? AND b=?) OR (a=? AND b=?)',u.id,t.id,t.id,u.id).first(),act=body.action;
        if(act==='add'){
          if(ex&&ex.status==='ok')return J({ok:true,status:'ok'});
          if(ex&&ex.a===t.id){await q(env,"UPDATE friends SET status='ok' WHERE a=? AND b=?",t.id,u.id).run();return J({ok:true,status:'ok'})}
          if(!ex)await q(env,"INSERT INTO friends(a,b,status,ts) VALUES(?,?,'pendente',?)",u.id,t.id,now()).run();
          return J({ok:true,status:'pendente'});
        }
        if(act==='accept'){
          if(!ex||ex.a!==t.id||ex.status==='ok')return J({error:'Sem pedido de amizade.'},404);
          await q(env,"UPDATE friends SET status='ok' WHERE a=? AND b=?",t.id,u.id).run();
          return J({ok:true});
        }
        if(act==='decline'||act==='remove'){
          await q(env,'DELETE FROM friends WHERE (a=? AND b=?) OR (a=? AND b=?)',u.id,t.id,t.id,u.id).run();
          return J({ok:true});
        }
        return J({error:'Ação inválida.'},400);
      }
      if(p==='/api/msg-counts'&&req.method==='GET'){
        const r=await q(env,"SELECT room,COUNT(*) n FROM messages WHERE user_id!=0 AND deleted=0 AND room NOT LIKE 'ped:%' AND room NOT LIKE 'dm:%' AND room NOT LIKE 'qk:%' GROUP BY room").all();
        const o={};for(const x of r.results)o[x.room]=x.n;return J(o);
      }
      if(p==='/api/form'&&req.method==='POST'){
        const a=body.answers||{},c={};
        for(const k of ['nick','horas','onde','motivo','contato','lang'])c[k]=String(a[k]||'').trim().slice(0,300);
        if(!c.nick||!c.horas||!c.onde||!c.motivo||!c.contato||!c.lang)return J({error:'Responda todas as perguntas.'},400);
        const lang=LANGS.includes(c.lang)?c.lang:'pt';
        await q(env,'UPDATE users SET form=?,form_done=1,lang=? WHERE id=?',JSON.stringify(c),lang,u.id).run();
        await log(env,u.nick,'FORMULÁRIO',c.motivo.slice(0,80));
        return J({ok:true});
      }
      if(p==='/api/rules'&&req.method==='POST'){
        await q(env,'UPDATE users SET rules_ok=1 WHERE id=?',u.id).run();
        return J({ok:true});
      }
      if(p==='/api/avatar'&&req.method==='POST'){
        const img=String(body.img||'');
        if(img&&!img.startsWith('data:image/'))return J({error:'Imagem inválida.'},400);
        if(img.length>300000)return J({error:'Foto grande demais.'},413);
        await q(env,'UPDATE users SET avatar=? WHERE id=?',img,u.id).run();
        return J({ok:true});
      }
      if(p==='/api/notifs'&&req.method==='GET'){
        const r=await q(env,'SELECT id,kind,text,room,from_nick,ts,read FROM notifs WHERE user_id=? ORDER BY id DESC LIMIT 40',u.id).all();
        return J({unread:r.results.filter(x=>!x.read).length,items:r.results});
      }
      if(p==='/api/notifs/read'&&req.method==='POST'){
        await q(env,'UPDATE notifs SET read=1 WHERE user_id=?',u.id).run();
        return J({ok:true});
      }
      if(p==='/api/notify'&&req.method==='POST'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const t=await q(env,'SELECT id FROM users WHERE id=?',body.user_id).first();
        const text=String(body.text||'').trim().slice(0,300);
        if(!t||!text)return J({error:'Dados inválidos.'},400);
        await pushTo(env,t.id,{title:'Mensagem da equipe',body:text,url:'/'});
        await q(env,"INSERT INTO notifs(user_id,kind,text,room,from_nick,img,ts,read) VALUES(?,'staff',?,'',?,NULL,?,0)",t.id,text,u.nick,now()).run();
        return J({ok:true});
      }
      if(p==='/api/push-key'&&req.method==='GET')return J({key:env.VAPID_PUBLIC||''});
      if(p==='/api/push-sub'&&req.method==='POST'){
        const s=body.sub||{};
        if(!s.endpoint||!s.keys||!s.keys.p256dh||!s.keys.auth)return J({error:'Assinatura inválida.'},400);
        await q(env,'INSERT OR REPLACE INTO push_subs(endpoint,user_id,p256dh,auth,ts) VALUES(?,?,?,?,?)',s.endpoint,u.id,s.keys.p256dh,s.keys.auth,now()).run();
        return J({ok:true});
      }
      if(p==='/api/admin/reset-members'&&req.method==='POST'){
        if(u.role!=='DONO')return J({error:'Só o Dono pode fazer isso.'},403);
        if(body.confirm!=='APAGAR TODOS')return J({error:'Confirmação incorreta.'},400);
        const ph=STAFF.map(()=>'?').join(',');
        const ids=(await q(env,`SELECT id FROM users WHERE id!=? AND role NOT IN (${ph})`,u.id,...STAFF).all()).results.map(x=>x.id);
        for(const id of ids){
          await q(env,'DELETE FROM messages WHERE user_id=?',id).run();
          await q(env,'DELETE FROM friends WHERE a=? OR b=?',id,id).run();
          await q(env,'DELETE FROM notifs WHERE user_id=?',id).run();
          await q(env,'DELETE FROM push_subs WHERE user_id=?',id).run();
          await q(env,'DELETE FROM skill_hist WHERE user_id=?',id).run();
          await q(env,'DELETE FROM ai_usage WHERE user_id=?',id).run();
          await q(env,'DELETE FROM users WHERE id=?',id).run();
        }
        await log(env,u.nick,'RESET','apagou todos os membros ('+ids.length+')');
        return J({ok:true,removed:ids.length});
      }
      if(p==='/api/forms'&&req.method==='GET'){
        if(!MOD.includes(u.role)&&!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const r=(await q(env,"SELECT id,nick,role,div,lang,form,form_done FROM users WHERE form_done=1 ORDER BY id DESC").all()).results;
        return J(r.map(x=>{let f={};try{f=JSON.parse(x.form||'{}')}catch{};return {id:x.id,nick:x.nick,role:x.role,div:x.div,lang:x.lang,form:f}}));
      }
      if(p==='/api/req'&&req.method==='GET')return J({T,LVT,JOIN,LVJ});
      if(p==='/api/req'&&req.method==='POST'){
        if(!MOD.includes(u.role))return J({error:'Sem acesso.'},403);
        const nv=x=>Math.min(5000,Math.max(1,Math.round(+x||0)));
        const src=body.T||{};
        const ofc=(Array.isArray(src.OFC)?src.OFC:[]).slice(0,3).map(nv);
        const elite=(Array.isArray(src.ELITE)?src.ELITE:[]).slice(0,3).map(nv);
        const join=(Array.isArray(body.JOIN)?body.JOIN:[]).slice(0,3).map(nv);
        if(ofc.length!==3||elite.length!==3||join.length!==3)return J({error:'Valores inválidos.'},400);
        const lvJoin=Math.min(9999,Math.max(0,Math.round(+(body.LVJ)||0)));
        const lvReq=Math.min(9999,Math.max(1,Math.round(+(body.LV)||350)));
        const lvElite=Math.min(9999,Math.max(1,Math.round(+(body.LVE)||450)));
        await q(env,"INSERT OR REPLACE INTO config(k,v) VALUES('cfg',?)",JSON.stringify({T:{ACADEMY:ofc,OFC:elite},LVT:{OFC:lvReq,ELITE:lvElite},JOIN:join,LVJ:lvJoin})).run();
        await loadCfg(env);
        const low=(await q(env,"SELECT id,nick FROM users WHERE is_member=1 AND div='OFC' AND NOT (k>=? OR a>=? OR m>=? OR lv>=?)",T.ACADEMY[0],T.ACADEMY[1],T.ACADEMY[2],LVT.OFC).all()).results;
        for(const x of low){
          await q(env,"UPDATE users SET div='ACADEMY' WHERE id=?",x.id).run();
          await q(env,"INSERT INTO notifs(user_id,kind,text,room,from_nick,img,ts,read) VALUES(?,'staff',?,'','BOT',NULL,?,0)",x.id,'Os requisitos da STK OFC mudaram e você voltou para a STK Academy.',now()).run();
          await sysMsg(env,'ofc',`${x.nick} não atingiu o novo mínimo da STK OFC e foi para a STK Academy.`);
          await sysMsg(env,'academy',`${x.nick} voltou para a STK Academy.`);
          await log(env,u.nick,'REBAIXADO',`${x.nick} (novo mínimo OFC)`);
        }
        return J({ok:true,demoted:low.length});
      }
      if(p==='/api/convos'&&req.method==='GET'){
        await purgeQ(env);
        const r=await q(env,"SELECT room,MAX(ts) ts FROM messages WHERE room LIKE 'dm:%' OR room LIKE 'qk:%' GROUP BY room ORDER BY ts DESC").all();
        return J(r.results.filter(x=>canRoom(u,x.room)));
      }
      if(p==='/api/room-info'&&req.method==='GET'){
        const room=new URL(req.url).searchParams.get('room')||'';
        if(!canRoom(u,room)||/^(ped|dm|qk):/.test(room))return J({img:null,descr:'',people:[]});
        const inf=await q(env,'SELECT img,descr,by_nick,ts FROM room_info WHERE room=?',room).first();
        const us=await q(env,'SELECT id,nick,role,div,is_member,lang,last_seen,online FROM users ORDER BY id').all(),nt=now();
        const people=us.results.filter(x=>peopleOf(x,room)).map(x=>({id:x.id,nick:x.nick,role:x.role,on:x.online==1&&nt-(x.last_seen||0)<90000}));
        return J({img:inf?inf.img:null,descr:inf?inf.descr:'',by:inf?inf.by_nick:'',ts:inf?inf.ts:0,people});
      }
      if(p==='/api/room-info'&&req.method==='POST'){
        const room=body.room||'';
        if(!MOD.includes(u.role)||!canRoom(u,room)||/^(ped|dm|qk):/.test(room))return J({error:'Sem permissão.'},403);
        const old=(await q(env,'SELECT img,descr FROM room_info WHERE room=?',room).first())||{img:null,descr:''};
        const descr=body.descr!==undefined?String(body.descr||'').slice(0,300):(old.descr||'');
        let img=old.img||null;
        if(body.img!==undefined){img=body.img||null;if(img&&img.length>900000)return J({error:'Imagem grande demais.'},413)}
        await q(env,'INSERT OR REPLACE INTO room_info(room,img,descr,by_nick,ts) VALUES(?,?,?,?,?)',room,img,descr,u.nick,now()).run();
        const nm=LABEL[room]||('STK '+room.toUpperCase());
        if(descr!==(old.descr||'')){
          await sysMsg(env,room,`${u.nick} alterou a descrição do chat.`);
          await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)','CHAT ATUALIZADO',`${u.nick} alterou a descrição do chat ${nm}.`,now()).run();
        }
        if(img!==(old.img||null)){
          await sysMsg(env,room,`${u.nick} ${img?'trocou':'removeu'} a imagem do chat.`);
          await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)','CHAT ATUALIZADO',`${u.nick} ${img?'trocou':'removeu'} a imagem do chat ${nm}.`,now()).run();
        }
        await log(env,u.nick,'CHAT EDITADO',nm);
        return J({ok:true});
      }
      if(p==='/api/self-join'&&req.method==='POST'){
        if(!MOD.includes(u.role))return J({error:'Sem permissão.'},403);
        if(u.is_member)return J({error:'Você já é membro.'},400);
        const k=nn(body.k),a=nn(body.a),m=nn(body.m),d=nn(body.d);
        await q(env,'UPDATE users SET is_member=1,div=?,k=?,a=?,m=?,d=?,joined=? WHERE id=?','ACADEMY',k,a,m,d,now(),u.id).run();
        const mm={id:u.id,nick:u.nick,div:'ACADEMY',k,a,m,d};
        await promo(env,mm);
        await welcome(env,mm);
        await log(env,u.nick,'ENTROU NOS MEMBROS',`${u.nick} (skills informadas por ele)`);
        return J({ok:true,div:mm.div});
      }
      if(p==='/api/delete-app'&&req.method==='POST'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t)return J({error:'Jogador não encontrado.'},404);
        await q(env,'DELETE FROM applications WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM skill_requests WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM messages WHERE room=?','ped:'+t.id).run();
        await q(env,"DELETE FROM logs WHERE (action IN ('PEDIDO ACEITO','PEDIDO RECUSADO') AND substr(detail,1,?)=?) OR (action='CONTA CRIADA' AND who=?)",t.nick.length,t.nick,t.nick).run();
        return J({ok:true});
      }
      if(p==='/api/delete-user'&&req.method==='POST'){
        if(u.role!=='DONO')return J({error:'Só o DONO exclui contas.'},403);
        const t=await q(env,'SELECT * FROM users WHERE id=?',body.user_id).first();
        if(!t||t.id===u.id)return J({error:'Conta não encontrada.'},404);
        await q(env,'DELETE FROM sessions WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM mutes WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM applications WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM skill_requests WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM promotions WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM messages WHERE user_id=?',t.id).run();
        await q(env,'DELETE FROM messages WHERE room=?','ped:'+t.id).run();
        await q(env,'DELETE FROM friends WHERE a=? OR b=?',t.id,t.id).run();
        await q(env,'DELETE FROM users WHERE id=?',t.id).run();
        await log(env,u.nick,'CONTA EXCLUÍDA',t.nick);
        return J({ok:true});
      }
      if(p==='/api/delete-log'&&req.method==='POST'){
        if(!MOD.includes(u.role))return J({error:'Sem permissão.'},403);
        await q(env,'DELETE FROM logs WHERE id=?',body.id).run();
        return J({ok:true});
      }
      if(p==='/api/clear-logs'&&req.method==='POST'){
        if(!MOD.includes(u.role))return J({error:'Sem permissão.'},403);
        await q(env,'DELETE FROM logs').run();
        return J({ok:true});
      }

      if(p==='/api/logs'){
        if(!STAFF.includes(u.role))return J({error:'Sem acesso.'},403);
        const r=await q(env,'SELECT * FROM logs ORDER BY id DESC LIMIT 300').all();
        return J(r.results);
      }

      if(p==='/api/ai'&&req.method==='POST'){
        if(!env.GROQ_KEY)return J({error:'IA sem chave configurada.'},503);
        const day=new Date().toISOString().slice(0,10),LIMIT=30;
        const used=await q(env,'SELECT n FROM ai_usage WHERE user_id=? AND day=?',u.id,day).first();
        if(used&&used.n>=LIMIT)return J({error:'Você atingiu o limite de perguntas de hoje.'},429);
        await q(env,'INSERT INTO ai_usage(user_id,day,n) VALUES(?,?,1) ON CONFLICT(user_id,day) DO UPDATE SET n=n+1',u.id,day).run();
        let msgs=(body.messages||[]).slice(-12).map(x=>({role:x.role==='assistant'?'assistant':'user',content:String(x.content).slice(0,500)}));
        while(msgs.length&&msgs[0].role!=='user')msgs.shift();
        if(!msgs.length)return J({error:'Pergunta vazia.'},400);
        const question=msgs[msgs.length-1].content;
        const imgs=(body.imgs||[]).filter(x=>typeof x==='string'&&x.startsWith('data:image/')).slice(0,10);
        if(imgs.length){
          const vs='Você é o assistente da guilda STK no jogo Rucoy Online. Responda em português do Brasil, de forma curta. Analise as imagens enviadas (prints do jogo ou da tela de status) e responda a pergunta do membro com base no que aparece nelas. Se a imagem não mostrar a informação, diga isso e não invente números.';
          const vr=await fetch('https://api.groq.com/openai/v1/chat/completions',{method:'POST',headers:{'Content-Type':'application/json','Authorization':'Bearer '+env.GROQ_KEY},body:JSON.stringify({model:env.VISION_MODEL||VISION_MODEL,temperature:0.3,max_tokens:1500,messages:[{role:'user',content:[{type:'text',text:vs+'\n\nPergunta: '+question},...imgs.map(x=>({type:'image_url',image_url:{url:x}}))]}]})});
          const vj=await vr.json();
          if(!vr.ok)return J({error:(vj.error&&vj.error.message)||'Erro na IA de imagem'},502);
          return J({text:((vj.choices&&vj.choices[0]&&vj.choices[0].message&&vj.choices[0].message.content)||'Não consegui analisar as imagens.').trim()});
        }
        // busca na web (Tavily, plano gratuito): 3 consultas, até 50 fontes únicas
        let ctx='',nFontes=0;
        if(env.TAVILY_KEY){
          try{
            const qs=['Rucoy Online '+question,'Rucoy Online guia '+question,'Rucoy '+question+' wiki'];
            const reqs=qs.map((qq,i)=>({query:qq,max_results:20,search_depth:'basic',...(i===0?{include_domains:['rucoyonline.com']}:{})}));
            const res=await Promise.all(reqs.map(rq=>fetch('https://api.tavily.com/search',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({api_key:env.TAVILY_KEY,...rq})}).then(r=>r.json()).catch(()=>({results:[]}))));
            const seen=new Set(),fontes=[];
            for(const sj of res)for(const x of (sj.results||[])){if(!x.url||seen.has(x.url))continue;seen.add(x.url);fontes.push(x)}
            const top=fontes.slice(0,50);
            nFontes=top.length;
            ctx=top.map((x,i)=>`[${i+1}] ${x.title} (${x.url})\n${String(x.content||'').slice(0,250)}`).join('\n\n');
          }catch(e){ctx='';nFontes=0}
        }
        const sys='Você é o assistente da guilda STK no jogo Rucoy Online. Responda em português do Brasil, de forma curta, SOMENTE sobre Rucoy Online; se a pergunta não for sobre Rucoy, recuse com educação. Você SEMPRE deve dar uma resposta. Nunca diga que não encontrou fonte confiável. Recebeu até 50 fontes: conte quantas fontes apoiam cada resposta possível e responda com a resposta que aparece em mais fontes. Se duas respostas empatarem, diga que pode ser uma destas duas e explique as duas. Cite os números das fontes que sustentam a resposta, por exemplo [3][7]. Priorize as fontes do site oficial do Rucoy Online (rucoyonline.com) quando existirem. Escreva em texto simples: não use asteriscos, negrito, títulos com # nem markdown.'+(ctx?'\n\nFontes encontradas na web ('+nFontes+'):\n'+ctx:'\n\nNenhuma fonte foi encontrada; responda com o que você sabe e avise que não está confirmado.')
        const r=await fetch('https://api.groq.com/openai/v1/chat/completions',{method:'POST',headers:{'Content-Type':'application/json','Authorization':'Bearer '+env.GROQ_KEY},body:JSON.stringify({model:env.TEXT_MODEL||TEXT_MODEL,messages:[{role:'system',content:sys},...msgs],temperature:.5,max_tokens:1500})});
        const j=await r.json();
        if(!r.ok)return J({error:(j.error&&j.error.message)||'Erro na IA'},502);
        const text=(j.choices&&j.choices[0]&&j.choices[0].message&&j.choices[0].message.content)||'';
        const limpo=text.replace(/\*\*/g,'').replace(/\*/g,'').replace(/^#+\s*/gm,'').trim();
        return J({text:limpo||'Não consegui responder agora.'});
      }
      if(p==='/api/vision'&&req.method==='POST'){
        const r=await fetch('https://api.groq.com/openai/v1/chat/completions',{method:'POST',headers:{'Content-Type':'application/json','Authorization':'Bearer '+env.GROQ_KEY},body:JSON.stringify({model:env.VISION_MODEL||VISION_MODEL,temperature:0,max_tokens:2000,messages:[{role:'user',content:[{type:'text',text:body.prompt||''},{type:'image_url',image_url:{url:body.img}}]}]})});
        const j=await r.json();
        if(!r.ok)return J({error:(j.error&&j.error.message)||'Erro na leitura'},502);
        return J({text:strip(j.choices[0].message.content)});
      }

      return J({error:'Rota não existe.'},404);
    }catch(e){
      return J({error:String(e.message||e)},500);
    }
  }
};
