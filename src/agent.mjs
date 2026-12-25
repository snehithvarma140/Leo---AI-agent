import {BrowserSession,BrowserBlocked} from './browser.mjs';
import {desktopCommand} from './desktop.mjs';
import {decide} from './model.mjs';
import {redact,assertNoSensitive,publicUrl} from './privacy.mjs';
export function firstUrl(task){const m=task.match(/https?:\/\/[^\s<>"']+/i);return m?m[0].replace(/[),.;]+$/,''):null}
export class Agent{
 constructor({browserFactory=(p)=>new BrowserSession(p),model=decide}={}){this.browserFactory=browserFactory;this.model=model;this.state={status:'idle',events:[],result:''}}
 event(type,text,details={}){this.state.events.push({type,text:redact(text).text,time:new Date().toISOString(),...details});if(this.state.events.length>80)this.state.events.shift()}
 async run({task,provider='ollama',model='qwen3.5:2b-q4_K_M',browser='chrome',cloudConsent=false,headless=false,maxSteps=8}){
  if(this.state.status==='running')throw Error('A task is already running.');
  if(typeof task!=='string'||!task.trim()||task.length>2000)throw Error('Enter a task up to 2,000 characters.');
  assertNoSensitive(task);if(!['ollama','gemini'].includes(provider))throw Error('Unsupported model provider.');
  if(provider==='gemini'&&!cloudConsent)throw Error('Approve redacted public page text being sent to Gemini before running.');
  if(!['chrome','edge'].includes(browser))throw Error('Choose Chrome or Edge.');
  this.controller=new AbortController();const signal=this.controller.signal;this.state={status:'running',events:[],result:'',provider,model};const requestedBrowser=task.match(/^\s*(?:open|launch|start)\s+(?:google\s+)?(chrome|edge)\s*[.!]?\s*$/i)?.[1]?.toLowerCase()||browser;const b=this.browserFactory(requestedBrowser);this.browser=b;
  const history=[];const sources=[];const actionKeys=new Set();let obs=null;try{this.event('start','Started '+provider+' browser research. Isolated browser; no private account or form submission access.');
  await b.start({headless});if(signal.aborted)throw Error('Stopped');if(/^\s*(open|launch|start)\s+(google\s+)?(chrome|edge|browser)\s*[.!]?\s*$/i.test(task)){this.state.status='complete';this.state.result='Opened the isolated '+requestedBrowser+' browser window.';this.event('complete',this.state.result);return this.state;}const initial=firstUrl(task);const summaryOnly=Boolean(initial&&/summariz|explain|what (is|are)|describe|read this/i.test(task)&&!/(compare|multiple sources|search for|find other)/i.test(task));
  if(initial){const url=publicUrl(initial);this.event('navigate','Opening user-specified URL.',{url});obs=await b.navigate(url);this.event('observe',obs.title,{url:obs.url});sources.push(obs.url)}
  for(let i=0;i<Math.min(Math.max(maxSteps,1),12);i++){if(signal.aborted)throw Error('Stopped');
   this.event('thinking','Choosing action '+(i+1));
   let action;try{action=await this.model({provider,model,task,observation:obs,history,signal,summaryOnly})}catch(e){if(signal.aborted)throw e;if(summaryOnly&&obs){this.state.status='partial';this.state.result='The model could not generate a reliable answer. Source excerpt: '+obs.text.slice(0,1000)+'\nSource: '+obs.url;this.event('warning','A source excerpt is provided instead of an invented summary.');return this.state}if(i===0&&!obs&&provider==='ollama'){this.event('warning','Model unavailable or invalid. Search-only fallback; no invented answer.');obs=await b.search(task.slice(0,300));this.state.result='Opened search results: '+obs.url+'. The model did not complete its research.';this.state.status='partial';return this.state}throw e}
   if(signal.aborted)throw Error('Stopped');
   history.push({action:action.action,value:action.action==='finish'?'[answer]':redact(action.value).text,reason:redact(action.reason).text});
   if(summaryOnly&&action.action!=='finish'){this.state.status='partial';this.state.result='The model did not return a summary. Source excerpt: '+obs.text.slice(0,1000)+'\nSource: '+obs.url;this.event('warning','Stopped unnecessary follow-up searches.');return this.state}
   if(action.action==='finish'){if(!obs)throw Error('Model attempted to finish without observing any page.');this.state.result=redact(action.value).text+'\n\nObserved sources:\n'+[...new Set(sources)].join('\n');this.state.status='complete';this.event('complete','Research finished. Review the observed sources and answer.');return this.state}
   const actionKey=action.action+':'+action.value.trim().toLowerCase();if(actionKeys.has(actionKey)){this.state.status='partial';this.state.result='The model repeated a previous action. Leo stopped. Observed pages:\n'+[...new Set(sources)].join('\n');return this.state}actionKeys.add(actionKey);
   try{if(action.action==='search'){this.event('search','Searching: '+action.value);obs=await b.search(action.value)}else if(action.action==='follow'){this.event('follow','Opening link #'+action.value);if(!obs)throw Error('No observation available.');obs=await b.follow(action.value)}else throw Error('Unsupported action.');this.event('observe',obs.title,{url:obs.url});sources.push(obs.url)}catch(e){if(e instanceof BrowserBlocked)throw e;history.push({error:redact(e.message).text});this.event('warning',e.message)}
  }
  this.state.status='partial';this.state.result='The step budget was reached. Review the observed pages before continuing.';return this.state;
  }catch(e){this.state.status=signal.aborted?'stopped':e instanceof BrowserBlocked?'partial':'error';this.state.result=signal.aborted?'Task stopped.':redact(e.message).text;this.event('warning',this.state.result);return this.state}finally{if(this.state.status==='error'||this.state.status==='stopped')await b.close()}
 }
 async runDesktop({task,folder,allowFileWrites=false}){if(this.state.status==='running')throw Error('A task is already running.');if(typeof task!=='string'||!task.trim()||task.length>2000)throw Error('Enter a command up to 2,000 characters.');this.controller=new AbortController();this.browser=null;this.state={status:'running',events:[],result:'',provider:'desktop'};try{this.event('start','Desktop task: on-device tools only; no cloud AI call.');this.state.result=await desktopCommand({task,folder,allowFileWrites,signal:this.controller.signal,log:(kind,text)=>this.event(kind,text)});this.state.status='complete';this.event('complete','Desktop action finished.');}catch(e){this.state.status=this.controller.signal.aborted?'stopped':'error';this.state.result=redact(e.message).text;this.event('warning',this.state.result)}return this.state;}
 async stop(){if(this.state.status==='running')this.controller?.abort();await this.browser?.close();if(this.state.status==='running')this.state.status='stopping';}
}
