import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { once } from 'node:events';
import { DatabaseSync } from 'node:sqlite';
import { service } from '../server/member.mjs';

test('Team access follows the current role in the authenticated gym', async t => {
  const db = new DatabaseSync(':memory:');
  const env={SUPABASE_URL:'https://identity.example', SUPABASE_ANON_KEY:'sample'};
  const gym = service(db, env,
    async (_,options) => Response.json({id:options.headers.Authorization.slice(7)}));
  const a = gym.provision('Ultimate Fitness',['Main']);
  const b = gym.provision('Other gym',['North']);
  const server = http.createServer(gym.handler).listen(0,'127.0.0.1');
  await once(server,'listening');
  t.after(async () => {server.closeAllConnections(); await new Promise(resolve=>server.close(resolve));db.close();});
  async function call(path,token,body) {
    const response=await fetch(`http://127.0.0.1:${server.address().port}${path}`,{method:body?'POST':'GET',
      headers:{Authorization:'Bearer '+token,'Content-Type':'application/json'},body:body?JSON.stringify(body):undefined});
    return {status:response.status, ...await response.json()};
  }
  assert.equal((await call('/v2/join/'+a.gym,'')).status,503);
  env.SUPABASE_ANON_KEY='sb_publishable_test';
  const invite=await call('/v2/join/'+a.gym,'');
  assert.equal(invite.gym,a.gym);assert.equal(invite.name,'Ultimate Fitness');
  assert.deepEqual(Object.keys(invite).sort(),['gym','identity','name','publishable','status']);
  const login=async (id,tenant=a)=>call('/v2/session',id,{gym:tenant.gym,role:'owner'});
  const owner=await login('operator'),employee=await login('front-desk'),visitor=await login('member'),other=await login('front-desk',b);
  const desk=t=>call('/v2/team/desk',t);
  const change=(t,id,role)=>call('/v2/team/role',t,{member:id,role});
  assert.equal(owner.role,'member');
  assert.equal((await desk(owner.token)).status,403);
  assert.equal((await call('/v2/claim-owner',owner.token,{key:b.owner})).status,403);
  assert.equal((await call('/v2/claim-owner',owner.token,{key:a.owner})).role,'owner');
  assert.equal((await change(owner.token,other.state.id,'staff')).status,404);
  assert.equal((await change(owner.token,employee.state.id,'staff')).status,200);
  const front=await desk(employee.token);
  assert.equal(front.role,'staff');assert.ok(Array.isArray(front.classes));
  assert.ok(!('members' in front));assert.ok(!('revenue' in front));
  assert.equal((await call('/v2/team/scan',employee.token,{code:'invalid'})).status,400);
  assert.equal((await call('/v2/team/announce',employee.token,{text:'Blocked'})).status,403);
  assert.equal((await call('/v1/gym',employee.token)).status,403);
  assert.equal((await desk(other.token)).status,403);
  assert.equal((await change(owner.token,employee.state.id,'admin')).status,200);
  const admin=await desk(employee.token);
  assert.ok(admin.members.length>=3);assert.ok(!('revenue' in admin));
  assert.equal((await change(employee.token,employee.state.id,'owner')).status,403);
  assert.equal((await call('/v2/team/announce',employee.token,{text:'Yoga at six'})).status,200);
  assert.equal((await call('/v2/member',visitor.token)).state.notifications[0].title,'Yoga at six');
  assert.equal((await call('/v2/member',other.token)).state.notifications.length,0);
  assert.equal((await call('/v2/team/reply',employee.token,{member:visitor.state.id,text:'Welcome'})).status,200);
  assert.equal((await call('/v2/member',visitor.token)).state.messages.at(-1).text,'Welcome');
  assert.equal((await change(owner.token,owner.state.id,'staff')).status,403);
  assert.equal((await desk(owner.token)).revenue,0);
  assert.equal((await change(owner.token,employee.state.id,'member')).status,200);
  assert.equal((await desk(employee.token)).status,403);
});
