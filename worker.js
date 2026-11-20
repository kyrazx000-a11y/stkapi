const RK=['MEMBRO','RECRUTADOR','LÍDER DE RECRUTAMENTO','ADM','VICE-DONO','DONO'];
const LD='LÍDER DE RECRUTAMENTO';
const STAFF=['DONO','VICE-DONO','ADM',LD,'RECRUTADOR'];
const MOD=['DONO','VICE-DONO','ADM'];
const TEXT_MODEL='openai/gpt-oss-120b',VISION_MODEL='qwen/qwen3.8-27b';
const T={ACADEMY:[250,250,250],OFC:[350,350,300]};
const NEXT={ACADEMY:'OFC',OFC:'ELITE'};
const HELLO='Olá! Eu sou o bot da STK.\nPara entrar na guilda, envie aqui no chat um print das suas skills (tela de status do Rucoy) mostrando o seu nick. Depois a equipe confere e responde por aqui.';
const CORS={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'Content-Type, Authorization','Access-Control-Allow-Methods':'GET, POST, OPTIONS'};
const J=(d,s=200)=>new Response(JSON.stringify(d),{status:s,headers:{...CORS,'Content-Type':'application/json'}});
const rk=r=>RK.indexOf(r);
const hex=b=>[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,'0')).join('');
const rnd=(n=16)=>hex(crypto.getRandomValues(new Uint8Array(n)));
const now=()=>Date.now();
const q=(env,sql,...b)=>env.DB.prepare(sql).bind(...b);
const strip=s=>String(s||'').replace(/<think>[\s\S]*?<\/think>/g,'').trim();
const READ='Esta é uma captura de tela do Rucoy Online. Extraia o nick do personagem e os níveis de skill: Melee = knight, Distance = archer, Magic = mage, Defense = defense. Responda só JSON: {"nick":string|null,"knight":number|null,"archer":number|null,"mage":number|null,"defense":number|null}. Use null para o que não estiver visível.';
const nn=v=>Math.min(2000,Math.max(0,Math.round(+v||0)));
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
  const t=(req.headers.get('Authorization')||'').replace('Bearer ','');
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
async function isMuted(env,uid){
  const m=await q(env,'SELECT until FROM mutes WHERE user_id=?',uid).first();
  return !!m&&(m.until==0||m.until>now());
}
function canRoom(u,room){
  const st=STAFF.includes(u.role);
  if(room==='global')return st;
  if(room==='anuncios')return st||!!u.is_member;
  if(room==='adms')return rk(u.role)>=rk(LD);
  if(room==='recrutadores')return rk(u.role)>=rk('RECRUTADOR');
  if(room.startsWith('ped:'))return st||room==='ped:'+u.id;
  if(st)return ['academy','ofc','elite'].includes(room);
  return !!u.is_member&&String(u.div).toLowerCase()===room;
}
const canWrite=(u,room)=>room==='anuncios'?MOD.includes(u.role):canRoom(u,room);
const canAct=(a,t)=>MOD.includes(a.role)&&rk(a.role)>rk(t.role)&&a.id!==t.id;
const meOut=async(env,u)=>({id:u.id,nick:u.nick,role:u.role,div:u.div,is_member:!!u.is_member,muted:await isMuted(env,u.id)});

async function promo(env,m){
  for(;;){
    const t=T[m.div];if(!t)break;
    const h=[['Knight',m.k,t[0]],['Archer',m.a,t[1]],['Mage',m.m,t[2]]].find(x=>x[1]>=x[2]);
    if(!h)break;
    const to=NEXT[m.div],title=to=='OFC'?'NOVO STK OFC!':'NOVO STK ELITE!';
    const body=to=='OFC'
      ?`Parabéns, ${m.nick}!\nNosso jogador acaba de alcançar ${h[1]} de ${h[0]} e agora faz parte da STK OFC!\nContinue evoluindo. A família STK está crescendo!`
      :`O jogador ${m.nick} acaba de alcançar ${h[1]} de ${h[0]} e conquistou seu lugar na STK ELITE!\nUma grande conquista para nossa guilda. Parabéns pela evolução!`;
    const ts=now();
    await q(env,'INSERT INTO promotions(user_id,from_div,to_div,c,s,ts) VALUES(?,?,?,?,?,?)',m.id,m.div,to,h[0],h[1],ts).run();
    await q(env,'INSERT INTO notes(t,b,ts) VALUES(?,?,?)',title,body,ts).run();
    await sysMsg(env,to.toLowerCase(),title+'\n'+body);
    await q(env,'UPDATE users SET div=? WHERE id=?',to,m.id).run();
    await log(env,'SISTEMA','PROMOÇÃO',`${m.nick}: ${m.div} → ${to} (${h[0]} ${h[1]})`);
    m.div=to;
  }
}

export default {
  async fetch(req,env){
    if(req.method==='OPTIONS')return new Response(null,{headers:CORS});
    const p=new URL(req.url).pathname;
    const body=req.method==='POST'?await req.json().catch(()=>({})):{};
    const u=await getMe(req,env);
    try{
      if(p==='/api/register'&&req.method==='POST'){
        const nick=(body.nick||'').trim(),pw=body.senha||'';
        if(!/^[\w. -]{2,20}$/.test(nick)||pw.length<6)return J({error:'Nick de 2 a 20 caracteres e senha de 6 ou mais.'},400);
        if(await q(env,'SELECT id FROM users WHERE nick=?',nick).first())return J({error:'Esse nick já existe.'},409);
        const c=await q(env,'SELECT COUNT(*) n FROM users').first();
        const role=c.n==0?'DONO':'MEMBRO',salt=rnd(),ph=await hashPw(pw,salt);
        const r=await q(env,'INSERT INTO users(nick,role,div,pass_hash,salt,created,is_member) VALUES(?,?,?,?,?,?,0)',nick,role,'ACADEMY',ph,salt,now()).run();
        const id=r.meta.last_row_id;
        await log(env,nick,'CONTA CRIADA',role);
        if(role=='MEMBRO')await sysMsg(env,'ped:'+id,HELLO);
        const x={id,nick,role,div:'ACADEMY',is_member:0};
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
        const r=await q(env,'SELECT id,nick,role,div,is_member,k,a,m,d FROM users ORDER BY id').all();
        return J(r.results);
      }
      if(p==='/api/members'){
        const mm=await q(env,'SELECT id,nick,role,div,k,a,m,d,joined FROM users WHERE is_member=1 ORDER BY id').all();
        const pr=await q(env,'SELECT * FROM promotions ORDER BY id').all();
        return J(mm.results.map(x=>({...x,hist:pr.results.filter(h=>h.user_id==x.id).map(h=>({from:h.from_div,to:h.to_div,c:h.c,s:h.s,ts:h.ts}))})));
      }
      if(p==='/api/notes'){
        const r=await q(env,'SELECT t,b,ts FROM notes ORDER BY id DESC LIMIT 50').all();
        return J(r.results);
      }

      if(p==='/api/messages'&&req.method==='GET'){
        const room=new URL(req.url).searchParams.get('room')||'';
        if(!canRoom(u,room))return J({error:'Sem acesso.'},403);
        const r=await q(env,"SELECT m.id,m.room,m.user_id,COALESCE(u.nick,'SISTEMA') nick,COALESCE(u.role,'SISTEMA') role,m.body,m.img,m.reply_id,m.deleted,m.ts FROM messages m LEFT JOIN users u ON u.id=m.user_id WHERE m.room=? ORDER BY m.id DESC LIMIT 150",room).all();
        return J(r.results.reverse());
      }
      if(p==='/api/messages'&&req.method==='POST'){
        const room=body.room||'';
        if(!canWrite(u,room))return J({error:'Você não pode escrever aqui.'},403);
        if(await isMuted(env,u.id))return J({error:'Você está mutado.'},403);
        const text=(body.body||'').slice(0,500),img=body.img||null;
        if(!text&&!img)return J({error:'Mensagem vazia.'},400);
        if(img&&img.length>900000)return J({error:'Foto grande demais.'},413);
        const last=await q(env,'SELECT id,body,img,ts FROM messages WHERE room=? AND user_id=? ORDER BY id DESC LIMIT 1',room,u.id).first();
        if(last&&!img&&!last.img&&last.body===text&&now()-last.ts<4000)return J({id:last.id});
        const r=await q(env,'INSERT INTO messages(room,user_id,body,img,reply_id,ts) VALUES(?,?,?,?,?,?)',room,u.id,text,img,body.reply_id||null,now()).run();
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
        if(!MOD.includes(u.role)||!canRoom(u,room))return J({error:'Sem permissão.'},403);
        if(body.media){
          await q(env,"DELETE FROM messages WHERE room=? AND user_id!=0 AND img IS NOT NULL AND body=''",room).run();
          await q(env,'UPDATE messages SET img=NULL WHERE room=? AND img IS NOT NULL',room).run();
        }else await q(env,'DELETE FROM messages WHERE room=? AND user_id!=0',room).run();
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
        return J({ok:true});
      }

      if(p==='/api/apply'&&req.method==='POST'){
        if(u.is_member)return J({error:'Você já é membro.'},400);
        const img=body.img||null;
        if(img&&img.length>900000)return J({error:'Foto grande demais.'},413);
        await q(env,"DELETE FROM applications WHERE user_id=? AND status='pendente'",u.id).run();
        await q(env,'INSERT INTO applications(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,+body.k||0,+body.a||0,+body.m||0,+body.d||0,img,now()).run();
        await sysMsg(env,'ped:'+u.id,`${u.nick} enviou as skills: Knight ${+body.k||0}, Archer ${+body.a||0}, Mage ${+body.m||0}, Defesa ${+body.d||0}`);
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
        await promo(env,{id:t.id,nick:t.nick,div:'ACADEMY',k:a.k,a:a.a,m:a.m,d:a.d});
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
        const k=+body.k||0,a=+body.a||0,m=+body.m||0,d=+body.d||0;
        await q(env,'UPDATE users SET k=?,a=?,m=?,d=? WHERE id=?',k,a,m,d,t.id).run();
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
        await q(env,'INSERT INTO skill_requests(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,+body.k||0,+body.a||0,+body.m||0,+body.d||0,img,now()).run();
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
        const k=nn(r&&r.knight),a=nn(r&&r.archer),m=nn(r&&r.mage),d=nn(r&&r.defense);
        const ok=!!r&&(k||a||m||d);
        const same=ok&&!!r.nick&&norm(r.nick)===norm(u.nick);
        if(!why&&!ok)why='não achei as skills no print';
        if(!why&&!same)why=r.nick?`o nick no print (${r.nick}) é diferente do cadastro`:'não achei o nick no print';
        if(why){
          const sk=ok?[k,a,m,d]:[+body.k||0,+body.a||0,+body.m||0,+body.d||0];
          await q(env,"DELETE FROM applications WHERE user_id=? AND status='pendente'",u.id).run();
          await q(env,'INSERT INTO applications(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,sk[0],sk[1],sk[2],sk[3],img,now()).run();
          await sysMsg(env,'ped:'+u.id,`Não consegui confirmar sozinho (${why}). A equipe vai conferir o seu print.`);
          return J({status:'review',why});
        }
        await q(env,'UPDATE users SET is_member=1,div=?,k=?,a=?,m=?,d=?,joined=? WHERE id=?','ACADEMY',k,a,m,d,now(),u.id).run();
        await q(env,"UPDATE applications SET status='aprovado',img=NULL WHERE user_id=? AND status='pendente'",u.id).run();
        const mm={id:u.id,nick:u.nick,div:'ACADEMY',k,a,m,d};
        await promo(env,mm);
        const D=mm.div;
        await log(env,'IA','PEDIDO ACEITO',`${u.nick} (aceito pela IA)`);
        await sysMsg(env,'ped:'+u.id,`Bem-vindo à STK, ${u.nick}! A IA conferiu o seu print e você entrou na ${D}.`);
        await sysMsg(env,D.toLowerCase(),`Seja bem-vindo à ${D}, ${u.nick}!`);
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
        const ok=!!r&&(k||a||m||d);
        const same=ok&&!!r.nick&&norm(r.nick)===norm(u.nick);
        if(!why&&!ok)why='não achei as skills no print';
        if(!why&&!same)why=r.nick?`o nick no print (${r.nick}) é diferente do seu`:'não achei o nick no print';
        if(why){
          await q(env,"DELETE FROM skill_requests WHERE user_id=? AND status='pendente'",u.id).run();
          await q(env,'INSERT INTO skill_requests(user_id,k,a,m,d,img,ts) VALUES(?,?,?,?,?,?,?)',u.id,ok?k:u.k,ok?a:u.a,ok?m:u.m,ok?d:u.d,img,now()).run();
          return J({status:'review',why});
        }
        const nk=Math.max(k,u.k),na=Math.max(a,u.a),nm=Math.max(m,u.m),nd=Math.max(d,u.d);
        if(nk==u.k&&na==u.a&&nm==u.m&&nd==u.d)return J({status:'same'});
        await q(env,'UPDATE users SET k=?,a=?,m=?,d=? WHERE id=?',nk,na,nm,nd,u.id).run();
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
        const sys='Você é o assistente da guilda STK no jogo Rucoy Online. Responda em português do Brasil, de forma curta, SOMENTE sobre Rucoy Online. Se a pergunta não for sobre Rucoy, recuse com educação. Se não tiver certeza, diga e não invente números.';
        const msgs=(body.messages||[]).slice(-12).map(x=>({role:x.role,content:String(x.content).slice(0,500)}));
        const r=await fetch('https://api.groq.com/openai/v1/chat/completions',{method:'POST',headers:{'Content-Type':'application/json','Authorization':'Bearer '+env.GROQ_KEY},body:JSON.stringify({model:env.TEXT_MODEL||TEXT_MODEL,messages:[{role:'system',content:sys},...msgs],temperature:.5,max_tokens:2000})});
        const j=await r.json();
        if(!r.ok)return J({error:(j.error&&j.error.message)||'Erro na IA'},502);
        return J({text:strip(j.choices[0].message.content)});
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
