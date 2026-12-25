import {execFile} from 'node:child_process';
import {promisify} from 'node:util';
import {promises as fs} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {randomUUID} from 'node:crypto';
import {fileURLToPath} from 'node:url';
const exec=promisify(execFile);
export async function transcribeWav({wav,key,signal,fetcher=fetch}) {
 if(typeof key!=='string'||!/^gsk_[A-Za-z0-9_-]{20,}$/.test(key))throw Error('Connect your own free-tier Groq key first.');
 if(!Buffer.isBuffer(wav)||wav.length<44||wav.length>4_000_000||wav.subarray(0,4).toString()!=='RIFF'||wav.subarray(8,12).toString()!=='WAVE')throw Error('Microphone recording is not a valid short WAV.');
 const form=new FormData();
 form.set('file',new Blob([wav],{type:'audio/wav'}),'command.wav');
 form.set('model','whisper-large-v3-turbo');
 form.set('temperature','0');
 form.set('response_format','json');
 const response=await fetcher('https://api.groq.com/openai/v1/audio/transcriptions',{method:'POST',headers:{Authorization:'Bearer '+key},body:form,signal:AbortSignal.any([signal||new AbortController().signal,AbortSignal.timeout(20000)])});
 if(!response.ok)throw Error('Whisper transcription HTTP '+response.status+'; check API key and free-tier quota.');
 const data=await response.json();
 const text=String(data.text||'').trim();
 if(!text||text.length>2000)throw Error('No usable speech recognized. Try again.');
 return {text,grammar:'Cloud Whisper',confidence:null};
}
export async function listenCloud({signal,key=process.env.GROQ_API_KEY,consent=false}={}){
 if(!consent||process.env.GROQ_FREE_TIER_CONFIRMED!=='yes')throw Error('Enable the free Whisper voice option and consent to sending your short microphone recording to Groq.');
 if(!/^gsk_[A-Za-z0-9_-]{20,}$/.test(key||''))throw Error('Connect your own free-tier Groq key first.');
 if(process.platform!=='win32')throw Error('Native recording requires Windows.');
 const filename=path.join(tmpdir(),'leo-mic-'+randomUUID()+'.wav');
 const source=await fs.readFile(fileURLToPath(new URL('../scripts/record-voice.ps1',import.meta.url)),'utf8');
 try{
  const {stdout}=await exec('powershell.exe',['-NoProfile','-NonInteractive','-Command',source],{timeout:18000,signal,windowsHide:true,maxBuffer:12000,env:{...process.env,LEO_VOICE_WAV:filename}});
  const result=JSON.parse(stdout.trim());if(result.error)throw Error(result.error);
  if(signal?.aborted)throw Error('Stopped');
  const wav=await fs.readFile(filename);
  return await transcribeWav({wav,key,signal});
 }finally{await fs.rm(filename,{force:true}).catch(()=>{});}
}
