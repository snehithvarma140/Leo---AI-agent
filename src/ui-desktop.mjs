import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {assertNoSensitive,redact} from './privacy.mjs';
const exec=promisify(execFile);
const file=fileURLToPath(new URL('../scripts/ui-control.ps1',import.meta.url));
export async function uiControl(body,signal){if(process.platform!=='win32')throw Error('Windows UI automation requires Windows.');const source=await readFile(file,'utf8');const {stdout}=await exec('powershell.exe',['-NoProfile','-STA','-NonInteractive','-Command',source],{timeout:22000,windowsHide:true,maxBuffer:90000,signal,env:{...process.env,LEO_UI_REQUEST:JSON.stringify(body)}});const d=JSON.parse(stdout.trim());if(d.error)throw Error(d.error);return d}
export function publicControls(obs){return {window:redact(obs.title).text,controls:(obs.controls||[]).map((c,i)=>({index:i+1,role:c.role,name:redact(c.name).text,actions:c.actions}))}}
export function resolveControl(obs,decision){if(!/^\d+$/.test(decision.target))throw Error('Invalid control number.');const row=obs.controls[Number(decision.target)-1];if(!row||!row.actions.includes(decision.action))throw Error('Unsupported control or action.');if(decision.action==='set_text'){if(!decision.value||decision.value.length>1000)throw Error('Enter ordinary text of at most 1,000 characters.');assertNoSensitive(decision.value)}return {operation:'act',window:obs.title,expectedPid:obs.processId,id:row.id,name:row.name,role:row.role,action:decision.action,value:decision.action==='set_text'?decision.value:''}}
