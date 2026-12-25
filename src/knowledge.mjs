import {assertNoSensitive,cleanText} from './privacy.mjs';
export function classifyLookup(task){const t=String(task).trim();const forms=[
 ['books',/^(?:(?:find|search(?: for)?|recommend|suggest|show me|give me)\s+)?(?:some\s+|good\s+|best\s+|\d+\s+)?books?\s+(?:on|about|for|to learn|related to)\s+(.+)$/i],
 ['papers',/^(?:(?:find|search(?: for)?|show me|give me)\s+)?(?:research\s+|scientific\s+|academic\s+)?papers?\s+(?:on|about|for|related to)\s+(.+)$/i],
 ['wikipedia',/^(?:search|look up|check)\s+(?:on\s+)?wikipedia\s+(?:for|about)\s+(.+)$/i],
 ['github',/^(?:(?:find|search(?: for)?|show me)\s+)?(?:github\s+(?:repos(?:itories)?|projects|tools)|(?:open.source\s+)?(?:ai\s+)?tools\s+on\s+github)\s*(?:on|for|about|related to)?\s*(.*)$/i]];
 for(const [kind,re] of forms){const m=t.match(re);if(m&&m[1]?.trim())return {kind,query:m[1].trim().slice(0,240)}}return null}
const ua='LeoAgent/0.1 (personal educational research; https://github.com/snehithvarma140/Leo---AI-agent)';
const text=v=>cleanText(String(v??''),240);
const stripHtml=s=>String(s??'').replace(/<[^>]*>/g,'').replace(/&amp;/g,'&').replace(/&quot;/g,'"').replace(/&#39;/g,"'");
export function normalize(kind,data){switch(kind){
 case 'books':return (data.docs||[]).slice(0,5).map(x=>({title:text(x.title),detail:text((x.author_name||[]).join(', ')+(x.first_publish_year?' · '+x.first_publish_year:'')),url:'https://openlibrary.org'+(/^\/works\/OL\d+W$/.test(x.key)?x.key:'/search?q='+encodeURIComponent(x.title||''))}));
 case 'papers':return (data.message?.items||[]).slice(0,5).map(x=>({title:text(x.title?.[0]),detail:text((x['container-title']?.[0]||'')+' · '+(x.published?.['date-parts']?.[0]?.[0]||'')),url:x.DOI?'https://doi.org/'+encodeURI(x.DOI):'https://www.crossref.org/'}));
 case 'wikipedia':return (data.query?.search||[]).slice(0,5).map(x=>({title:text(x.title),detail:text(stripHtml(x.snippet)),url:'https://en.wikipedia.org/wiki/'+encodeURIComponent(x.title.replaceAll(' ','_'))}));
 case 'github':return (data.items||[]).slice(0,5).map(x=>({title:text(x.full_name),detail:text((x.description||'')+' · '+x.stargazers_count+' stars'),url:/^https:\/\/github\.com\/[^/]+\/[^/]+$/.test(x.html_url)?x.html_url:'https://github.com/'}));
 default:throw Error('Unknown public data source.')
}}
export async function publicLookup({kind,query,signal,fetcher=fetch}){
 assertNoSensitive(query);if(!query.trim()||query.length>240)throw Error('Provide a short public query.');
 const q=encodeURIComponent(query);
 const sources={books:['Open Library','https://openlibrary.org/search.json?q='+q+'&fields=key,title,author_name,first_publish_year&limit=5'],papers:['Crossref','https://api.crossref.org/works?query.bibliographic='+q+'&rows=5&select=title,DOI,container-title,published'],wikipedia:['Wikipedia','https://en.wikipedia.org/w/api.php?action=query&list=search&format=json&srlimit=5&srsearch='+q],github:['GitHub public repositories','https://api.github.com/search/repositories?q='+q+'&per_page=5&sort=stars']};const s=sources[kind];if(!s)throw Error('Unsupported public lookup.');
 const r=await fetcher(s[1],{headers:{'User-Agent':ua,Accept:'application/json'},signal:AbortSignal.any([signal,AbortSignal.timeout(20000)])});if(!r.ok)throw Error(s[0]+' returned HTTP '+r.status+'. No repeated request or fabricated result.');
 const items=normalize(kind,await r.json()).filter(x=>x.title);return {source:s[0],items,result:items.length?items.map((x,i)=>(i+1)+'. '+x.title+(x.detail?'\n'+x.detail:'')+'\n'+x.url).join('\n\n'):'No results returned by '+s[0]+'.'}
}
