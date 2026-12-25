import {chromium} from 'playwright-core';
import {existsSync} from 'node:fs';
import {publicUrl,cleanText,assertNoSensitive} from './privacy.mjs';
const chrome='C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe',edge='C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
export function selectedBrowser(preference='chrome'){const candidates=preference==='edge'?[edge,chrome]:[chrome,edge];const p=candidates.find(existsSync);if(!p&&process.platform==='win32')throw Error('Chrome or Edge is required; no browser download is performed.');return p||process.env.LEO_BROWSER_PATH}
export class BrowserBlocked extends Error{constructor(){super('The site requires human verification or denies automated access. Leo stopped; no retry or bypass.');this.name='BrowserBlocked'}}
export function checkBlocked({url,title,text}){const u=new URL(url);const t=(title+' '+text.slice(0,550)).toLowerCase();if((u.hostname.endsWith('google.com')&&u.pathname.startsWith('/sorry'))||/verify (that )?you are (a )?human|unusual traffic from your computer|complete the security check|checking your browser before accessing|automated access (is )?(blocked|denied)/.test(t))throw new BrowserBlocked()}
export class BrowserSession{
 constructor(preference='chrome'){this.preference=preference;this.links=[]}
 async start({headless=false}={}){this.browser=await chromium.launch({executablePath:selectedBrowser(this.preference),headless,args:['--disable-extensions','--no-first-run']});this.context=await this.browser.newContext({acceptDownloads:false,serviceWorkers:'block'});await this.context.route('**/*',async route=>{try{const req=route.request();publicUrl(req.url());if(!['GET','HEAD','OPTIONS'].includes(req.method()))return route.abort();return route.continue()}catch{return route.abort()}});this.page=await this.context.newPage();this.page.setDefaultTimeout(12000)}
 async navigate(raw){const url=publicUrl(raw);await this.page.goto(url,{waitUntil:'domcontentloaded',timeout:25000});return this.observe()}
 async search(query){assertNoSensitive(query);if(!query.trim()||query.length>300)throw Error('Search query is empty or too long.');return this.navigate('https://www.google.com/search?q='+encodeURIComponent(query))}
 async follow(id){if(!/^\d+$/.test(String(id)))throw Error('A link ID from the latest observation is required.');const l=this.links.find(x=>x.id===Number(id));if(!l)throw Error('The selected link is not available on this page.');return this.navigate(l.url)}
 async observe(){
  const url=publicUrl(this.page.url());const snapshot=await this.page.evaluate(()=>({title:document.title,text:(document.body?.innerText||'').slice(0,8500),links:[...document.querySelectorAll('a[href]')].filter(a=>a.getClientRects().length>0).map(a=>({url:a.href,label:(a.innerText||a.getAttribute('aria-label')||'').trim()})).filter(a=>a.label).slice(0,300)}));
  checkBlocked({url,title:snapshot.title,text:snapshot.text});const seen=new Set();this.links=[];for(const a of snapshot.links){try{const u=publicUrl(a.url);if(!seen.has(u)){seen.add(u);this.links.push({id:this.links.length+1,label:cleanText(a.label,100),url:u});if(this.links.length===24)break}}catch{}}
  return {url,title:cleanText(snapshot.title,160),text:cleanText(snapshot.text,4700),links:this.links.map(l=>({id:l.id,label:l.label,url:l.url}))}
 }
 async close(){try{await this.browser?.close()}catch{}}
}
