import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {fileURLToPath} from 'node:url';
import {existsSync} from 'node:fs';
import {pythonCommand} from './zehen.mjs';
const worker=fileURLToPath(new URL('../scripts/zehen-runtime.py',import.meta.url));
const installed=fileURLToPath(new URL('../.leo-zehen/cv2',import.meta.url));
export const runtimeReady=()=>existsSync(installed);
export class ZehenRuntime{
 constructor(signal){this.signal=signal}
 async start(){if(!runtimeReady())throw Error('The full ZEHEN desktop runtime is not installed.');const {file,args}=pythonCommand();this.child=spawn(file,[...args,'-u',worker],{windowsHide:true,stdio:['pipe','pipe','pipe'],env:{...process.env,PYTHONDONTWRITEBYTECODE:'1'}});this.stderr='';this.child.stderr.on('data',d=>{this.stderr=(this.stderr+String(d)).slice(-800)});this.lines=createInterface({input:this.child.stdout});this.lines.on('line',s=>{if(!this.pending)return;try{const v=JSON.parse(s);v.ok?this.pending.resolve(v.result):this.pending.reject(Error(v.error||'Runtime error'))}catch{this.pending.reject(Error('Invalid desktop runtime response'))}});this.child.once('error',e=>this.pending?.reject(e));this.child.once('exit',()=>this.pending?.reject(Error('ZEHEN runtime exited; '+this.stderr.slice(-200))));this.signal?.addEventListener('abort',()=>this.close(),{once:true});return this.request({op:'hello'},20000)}
 request(body,timeout=14000){if(this.signal?.aborted)throw Error('Stopped');if(this.pending)throw Error('Runtime already executing a step');return new Promise((resolve,reject)=>{const finish=(fn,v)=>{clearTimeout(timer);this.pending=null;fn(v)};const timer=setTimeout(()=>{finish(reject,Error('ZEHEN action timed out'));this.close()},timeout);this.pending={resolve:v=>finish(resolve,v),reject:e=>finish(reject,e)};this.child.stdin.write(JSON.stringify(body)+'\n',err=>{if(err&&this.pending)this.pending.reject(err)})})}
 close(){if(this.pending)this.pending.reject(Error('Stopped'));this.lines?.close();this.child?.kill();}
}

