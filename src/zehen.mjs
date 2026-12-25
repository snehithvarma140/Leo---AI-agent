import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {existsSync} from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {assertNoSensitive,publicUrl} from './privacy.mjs';
const exec=promisify(execFile);
const script=fileURLToPath(new URL('../third_party/ZEHEN/quick.py',import.meta.url));
export function pythonCommand(){const home=process.env.LOCALAPPDATA||'';const p=process.env.LEO_PYTHON||path.join(home,'Programs','Python','Python314','python.exe');return existsSync(p)?{file:p,args:[]}:{file:'py.exe',args:['-3']}}
let inventory=null,inventoryAt=0;let inventoryPromise=null;
export async function zehenCall(request,signal){if(process.platform!=='win32')throw Error('ZEHEN bridge needs Windows.');const {file,args}=pythonCommand();const {stdout}=await exec(file,[...args,script],{timeout:25000,maxBuffer:250000,windowsHide:true,signal,env:{...process.env,LEO_ZEHEN_REQUEST:JSON.stringify({...request,inventory:Date.now()-inventoryAt<300000?inventory:null}),PYTHONDONTWRITEBYTECODE:'1'}});const result=JSON.parse(stdout.trim());if(result.error)throw Error(result.error);if(Array.isArray(result.inventory)){inventory=result.inventory;inventoryAt=Date.now()}return result}
export const ZEHEN_ACTIONS=['open_app','open_url','search_web','open_folder','wait','click','type','switch','scroll','zoom'];
const protectedApp=/terminal|command prompt|powershell|registry|security|task manager|credential|uninstall|installer|setup|disk cleanup|defragment|computer management|local security|component services|event viewer|camera|password|wallet|bank/i;
const protectedControl=/password|passcode|credential|secret|sign.?in|log.?in|submit|send|publish|post|upload|install|checkout|purchase|payment|delete|erase|discard|remove|reset|allow|accept|security|close|quit|confirm|verify/i;
export function validatePlan(plan){if(!plan||!Array.isArray(plan.actions)||plan.actions.length>10||typeof plan.summary!=='string')throw Error('No usable ZEHEN plan.');return {...plan,actions:plan.actions.map(step=>{if(!step||typeof step!=='object'||Array.isArray(step)||Object.keys(step).length!==1)throw Error('Invalid plan step.');const [kind,value]=Object.entries(step)[0];if(!ZEHEN_ACTIONS.includes(kind)||typeof value!=='string'||value.length>2000)throw Error('This plan needs an unsupported action: '+kind+'. No steps executed.');if(kind==='open_app'&&protectedApp.test(value))throw Error('Protected app is not enabled.');if(kind==='click'&&protectedControl.test(value))throw Error('Sensitive or irreversible clicks need manual control.');if(kind==='open_url')publicUrl(value);if(kind==='open_folder'&&!['desktop','downloads','documents','pictures','music','videos'].includes(value))throw Error('Choose a standard user folder.');if(kind==='wait'&&(!Number.isFinite(Number(value))||Number(value)>5||Number(value)<0))throw Error('Invalid wait.');if(kind==='scroll'&&!/^(?:up|down)(?: [1-9]| 1[0-5])?$|^(top|bottom)$/.test(value))throw Error('Invalid scroll direction.');if(kind==='zoom'&&!['in','out'].includes(value))throw Error('Invalid zoom.');if(kind!=='wait')assertNoSensitive(value);return {[kind]:value}})}}
export function appMatch(names,query){const normalized=s=>s.toLowerCase().replace(/[^a-z0-9]+/g,' ').trim();const q=normalized(query);if(!q||protectedApp.test(query))throw Error('Protected or empty application name.');const exact=names.filter(a=>normalized(a)===q);if(exact.length===1)return exact[0];const hits=names.filter(a=>normalized(a).includes(q));if(hits.length===1&&!protectedApp.test(hits[0]))return hits[0];throw Error('Choose one installed application by exact name. '+hits.slice(0,4).join(', '))}
export function uniqueTarget(rows,query,titleOf=x=>x.name){const q=query.trim().toLowerCase();const exact=rows.filter(x=>titleOf(x).trim().toLowerCase()===q);if(exact.length===1)return exact[0];const hits=rows.filter(x=>titleOf(x).toLowerCase().includes(q));if(hits.length!==1)throw Error('Choose one exact visible target.');return hits[0]}
export const isActionRequest=t=>/^\s*(?:(?:hey leo|leo|please|can you|could you|would you)[, ]+)*(?:open|launch|start|run|click|tap|select|switch|scroll|zoom|type|write|visit|go to|look up|search|find|show|create|make|draw|read|play|watch|press|close|delete|send|submit|install)\b/i.test(t);


export function warmZehen(){if(inventory&&Date.now()-inventoryAt<300000)return Promise.resolve();if(!inventoryPromise)inventoryPromise=zehenCall({op:'apps'}).catch(()=>{}).finally(()=>{inventoryPromise=null});return inventoryPromise}
export function assertPlanCoverage(task,plan){
 const text=String(task).trim();const verbs='open|launch|start|visit|search|find|click|tap|select|type|write|draw|scroll|zoom|switch|create|make|read|calculate|check|summarize|explain|fill|enter|compare|add|edit|update|save|export|convert';
 const follow=[...text.matchAll(new RegExp('(?:\\band(?: then)?\\s+|\\bthen\\s+)(?=('+verbs+')\\b)','gi'))].map(x=>x[1].toLowerCase());
 const actionable=plan.actions.filter(x=>!('wait' in x));
 if(follow.length&&actionable.length<follow.length+1)throw Error('The planner omitted part of your multi-step task. No partial plan was executed. Try specifying the missing action.');
 const wantsDraw=/^(?:please )?draw\b/i.test(text)||follow.includes('draw');if(wantsDraw)throw Error('Use "open whiteboard and draw something" for a drawing. No incomplete plan was executed.');
 if(follow.includes('type')&&!plan.actions.some(x=>'type' in x))throw Error('The plan omitted the requested typing.');
 if(follow.includes('click')&&!plan.actions.some(x=>'click' in x))throw Error('The plan omitted the requested click.');
 if(follow.includes('scroll')&&!plan.actions.some(x=>'scroll' in x))throw Error('The plan omitted the requested scroll.');
}
