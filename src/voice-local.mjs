import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {promises as fs,existsSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {randomUUID} from 'node:crypto';
import {fileURLToPath} from 'node:url';
import {pythonCommand} from './zehen.mjs';
const exec=promisify(execFile);
const root=fileURLToPath(new URL('../',import.meta.url));
export const moonshineReady=()=>['model/encoder_model.ort','model/decoder_model_merged.ort','model/tokens.txt','packages/sherpa_onnx'].every(p=>existsSync(path.join(root,'.leo-voice',p)));
export async function moonshineTest(signal){
 const {file,args}=pythonCommand();const {stdout}=await exec(file,[...args,path.join(root,'scripts','moonshine.py'),'--self-test'],{timeout:30000,signal,windowsHide:true,maxBuffer:15000});const data=JSON.parse(stdout.trim());if(data.error)throw Error(data.error);return data
}
export async function listenMoonshine({signal}={}){
 if(!moonshineReady())throw Error('Moonshine offline model is not installed.');
 const filename=path.join(tmpdir(),'leo-mic-'+randomUUID()+'.wav');
 try{
  const source=await fs.readFile(path.join(root,'scripts','record-voice.ps1'),'utf8');
  const env={...process.env,LEO_VOICE_WAV:filename,PYTHONDONTWRITEBYTECODE:'1'};
  const recorded=await exec('powershell.exe',['-NoProfile','-NonInteractive','-Command',source],{timeout:18000,signal,windowsHide:true,maxBuffer:12000,env});
  const result=JSON.parse(recorded.stdout.trim());if(result.error)throw Error(result.error);
  if(signal?.aborted)throw Error('Stopped');
  const {file,args}=pythonCommand();const {stdout}=await exec(file,[...args,path.join(root,'scripts','moonshine.py')],{timeout:25000,signal,windowsHide:true,maxBuffer:15000,env});
  const data=JSON.parse(stdout.trim());if(data.error)throw Error(data.error);return data
 }finally{await fs.rm(filename,{force:true}).catch(()=>{})}
}

