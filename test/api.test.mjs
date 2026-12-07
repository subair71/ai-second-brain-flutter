import test from 'node:test';
import assert from 'node:assert/strict';
import {ask} from '../server/api.mjs';
function fake(output,inspect=()=>{}) {
 return async(url,config)=>{
  assert.equal(url,'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent');
  assert.equal(config.headers['x-goog-api-key'],'mock-key');assert(!config.body.includes('mock-key'));
  inspect(JSON.parse(config.body));
  return Response.json({candidates:[{content:{parts:[{text:JSON.stringify(output)}]}}]});
 }
}
const call=(input,output,inspect)=>ask(input,'mock-key','gemini-3.5-flash-lite',fake(output,inspect));
const result={title:'Schedule',body:'ഓർമിപ്പിക്കണം',translation:'Remind me',collection:'Work',due:'2026-12-07T11:00'};
for(const mime of ['application/pdf','image/jpeg','image/png','image/webp','audio/wav'])test(mime,async()=>{
 assert.deepEqual(await call({kind:'extract',mime,data:'YWJj'},result,request=>{
 assert.deepEqual(request.contents[0].parts[0].inlineData,{data:'YWJj',mimeType:mime});
 assert.equal(request.generationConfig.responseMimeType,'application/json')
 }),result);
});
test('source validation',async()=>{
 const r=await call({kind:'chat',question:'Which?',notes:[{id:'a',body:'hello'}]},{answer:'a',sources:['a','b']});
 assert.deepEqual(r.sources,['a']);
});
test('reject unsupported payload',async()=>{await assert.rejects(call({kind:'extract',mime:'text/html',data:'WA=='},result),/Invalid file/)});
test('discard malformed date',async()=>{assert.equal((await call({kind:'text',question:'Remember'}, {...result,due:'tomorrow'})).due,'')});
test('reject malformed AI response',async()=>{await assert.rejects(call({kind:'text',question:'ok'},{}),/Unexpected output/)});
test('redact upstream errors',async()=>{await assert.rejects(ask({kind:'text',question:'ok'},'a','m',async()=>new Response('sensitive',{status:429})),/^Error: Gemini status 429$/)});
