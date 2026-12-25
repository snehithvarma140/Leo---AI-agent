import http from 'node:http';
import {randomBytes} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {listenOnce} from './desktop.mjs';
import {listenCloud} from './speech-cloud.mjs';
import {listenMoonshine,moonshineReady} from './voice-local.mjs';
import {Agent} from './agent.mjs';
import {warmZehen} from './zehen.mjs';
import {listModels} from './model.mjs';
const root=fileURLToPath(new URL('../public/',import.meta.url));const port=Number(process.env.LEO_PORT||4781);
const token=randomBytes(32).toString('hex');const agent=new Agent();let voiceBusy=false;let voiceController=null;
const headers={'Cache-Control':'no-store','X-Content-Type-Options':'nosniff','X-Frame-Options':'DENY','Referrer-Policy':'no-referrer','Content-Security-Policy':"default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self'; connect-src 'self'; frame-ancestors 'none'; form-action 'self'"};
function send(res,status,data){res.writeHead(status,{'Content-Type':'application/json; charset=utf-8',...headers});res.end(JSON.stringify(data))}
async function json(req){let body='';for await(const chunk of req){body+=chunk;if(body.length>12000)throw Error('Request too large')}return JSON.parse(body||'{}')}
async function serve(req,res){try{
 if(req.headers.host!=='127.0.0.1:'+port){return send(res,403,{error:'Local origin only.'})}
 const path=new URL(req.url,'http://127.0.0.1:'+port).pathname;
 if(req.method==='GET'&&path==='/api/bootstrap'){return send(res,200,{token,geminiConfigured:Boolean(process.env.GEMINI_API_KEY&&process.env.GEMINI_FREE_TIER_CONFIRMED==='yes'),moonshineReady:moonshineReady(),whisperConfigured:Boolean(process.env.GROQ_API_KEY&&process.env.GROQ_FREE_TIER_CONFIRMED==='yes'),model:process.env.OLLAMA_MODEL||'qwen3.5:2b-q4_K_M'})}
 if(path.startsWith('/api/')){if(req.headers['x-leo-token']!==token)return send(res,403,{error:'Invalid local session token.'});
  if(req.method==='GET'&&path==='/api/models')return send(res,200,await listModels());
  if(req.method==='GET'&&path==='/api/state')return send(res,200,{...agent.state,geminiConfigured:Boolean(process.env.GEMINI_API_KEY&&process.env.GEMINI_FREE_TIER_CONFIRMED==='yes')});
  if(req.method!=='POST'||req.headers.origin!=='http://127.0.0.1:'+port||!String(req.headers['content-type']).startsWith('application/json'))return send(res,403,{error:'Invalid local request.'});
  if(path==='/api/listen'){if(voiceBusy)return send(res,409,{error:'Microphone is already listening.'});voiceBusy=true;voiceController=new AbortController();try{const body=await json(req);return send(res,200,await (body.engine==='moonshine'?listenMoonshine({signal:voiceController.signal}):body.engine==='whisper'?listenCloud({signal:voiceController.signal,consent:body.consent===true}):listenOnce({signal:voiceController.signal})))}finally{voiceBusy=false;voiceController=null}}
  if(path==='/api/configure-gemini'){const body=await json(req);if(body.freeTier!==true||typeof body.key!=='string'||!/^(?:AIza|AQ\.)[A-Za-z0-9_-]{20,}$/.test(body.key))return send(res,400,{error:'Enter your free-tier AI Studio API key and confirm billing is disabled.'});process.env.GEMINI_API_KEY=body.key;process.env.GEMINI_MODEL='gemini-4-hydrogen';process.env.GEMINI_FREE_TIER_CONFIRMED='yes';return send(res,200,{ok:true})}
  if(path==='/api/configure-whisper'){const body=await json(req);if(body.freeTier!==true||typeof body.key!=='string'||!/^gsk_[A-Za-z0-9_-]{20,}$/.test(body.key))return send(res,400,{error:'Enter your own free-tier Groq API key and confirm billing is disabled.'});process.env.GROQ_API_KEY=body.key;process.env.GROQ_FREE_TIER_CONFIRMED='yes';return send(res,200,{ok:true})}
  if(path==='/api/run'){if(['running','paused','stopping','awaiting_approval'].includes(agent.state.status))return send(res,409,{error:'Stop the current task first.'});const body=await json(req);if(body.provider==='gemini'&&(!process.env.GEMINI_API_KEY||process.env.GEMINI_FREE_TIER_CONFIRMED!=='yes'||!body.cloudConsent))body.provider='ollama';if(!body.model)body.model=process.env.OLLAMA_MODEL||'qwen3.5:2b-q4_K_M';body.continueBrowser=Boolean(agent.browser&&/^(?:click|tap|select|scroll|zoom)\b/i.test(String(body.task||'').trim()));if(!body.continueBrowser)await agent.stop();agent.runGeneral({...body,headless:false,maxSteps:body.provider==='gemini'?6:8}).catch(e=>{agent.state={status:'error',events:[],result:e.message}});return send(res,202,{ok:true})}
  if(path==='/api/approve'){const body=await json(req);return send(res,200,{ok:agent.approve(body.id,body.allow===true)})}
  if(path==='/api/pause')return send(res,200,{ok:agent.pause()});
  if(path==='/api/resume')return send(res,200,{ok:agent.resume()});
  if(path==='/api/stop'){voiceController?.abort();await agent.stop();return send(res,200,{ok:true})}
  return send(res,404,{error:'Not found.'})
 }
 const allowed={'/':['index.html','text/html; charset=utf-8'],'/app.js':['app.js','text/javascript; charset=utf-8'],'/style.css':['style.css','text/css; charset=utf-8'],'/leo.svg':['leo.svg','image/svg+xml']};if(req.method!=='GET'||!allowed[path])return send(res,404,{error:'Not found'});
 const [file,type]=allowed[path];res.writeHead(200,{'Content-Type':type,...headers});res.end(await readFile(root+file));
 }catch(e){send(res,400,{error:e.message})}}
http.createServer(serve).listen(port,'127.0.0.1',()=>{console.log('LEO AI agent: http://127.0.0.1:'+port);warmZehen()});
process.on('SIGINT',async()=>{await agent.stop();process.exit(0)})


