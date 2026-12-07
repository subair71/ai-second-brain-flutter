import http from 'node:http';
import {randomBytes,timingSafeEqual,createHash} from 'node:crypto';
import {ask} from './api.mjs';
const {GEMINI_API_KEY:key,GEMINI_MODEL:model='gemini-3.5-flash-lite',PORT=8791,HOST='127.0.0.1'}=process.env;
const token=process.env.BRAIN_TOKEN||randomBytes(24).toString('base64url');
if(token.length<24)throw Error('Use a random BRAIN_TOKEN of at least 24 characters');
if(HOST!=='127.0.0.1'&&!process.env.BRAIN_TOKEN)throw Error('Set a private BRAIN_TOKEN before hosting');
const hash=s=>createHash('sha256').update(s).digest();
let count=0,until=0;
http.createServer(async(req,res)=>{
 res.setHeader('Cache-Control','no-store');res.setHeader('X-Content-Type-Options','nosniff');res.setHeader('X-Frame-Options','DENY');
 const reply=(status,data)=>{res.writeHead(status,{'Content-Type':'application/json'});res.end(JSON.stringify(data))};
 if(req.method!=='POST'||req.url!=='/api/gemini')return reply(404,{error:'Unknown route'});
 if(!timingSafeEqual(hash(req.headers.authorization||''),hash('Bearer '+token)))return reply(401,{error:'Check the pairing token in Settings.'});
 if(!key)return reply(503,{error:'Add GEMINI_API_KEY to the server environment and restart it.'});
 if(Date.now()>until){until=Date.now()+60000;count=0}
 if(++count>15)return reply(429,{error:'Please wait a minute and retry.'});
 let length=0;const chunks=[];
 try{for await(const chunk of req){length+=chunk.length;if(length>11500000)return reply(413,{error:'File too large'});chunks.push(chunk)}
 const result=await ask(JSON.parse(Buffer.concat(chunks).toString()),key,model);reply(200,result);
 }catch(e){reply(502,{error:/^Gemini status \d+$/.test(e.message)?e.message+'. Check model, key and quota.':'Could not process this input. Review it and try again.'})}
}).listen(Number(PORT),HOST,()=>{console.log('Second Brain at http://'+HOST+':'+PORT);if(!process.env.BRAIN_TOKEN)console.log('Local pairing token:',token);if(!key)console.log('Local mode • Gemini key not configured')});
