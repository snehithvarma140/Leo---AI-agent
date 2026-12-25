const patterns=[
 ['email',/\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/gi],
 ['phone',/(?<!\w)(?:\+91[\s-]?)?[6-9]\d{9}(?!\w)/g],
 ['id',/(?<!\d)\d{4}[\s-]\d{4}[\s-]\d{4}(?!\d)/g],
 ['card',/(?<!\d)(?:\d[ -]?){13,19}(?!\d)/g],
 ['token',/\b(?:sk-[A-Za-z0-9_-]{12,}|sb_secret_[A-Za-z0-9_-]+|AIza[A-Za-z0-9_-]{20,}|AQ\.[A-Za-z0-9_-]{20,}|gsk_[A-Za-z0-9_-]{20,}|gh[pousr]_[A-Za-z0-9_]{20,})\b/g],
 ['credential',/\b(?:password|passcode|api[ _-]?key|secret|token)\s*[:=]\s*[^\s,;]{4,}/gi]
];
export function redact(input){let text=String(input??'');const counts={};for(const [kind,re] of patterns){text=text.replace(re,()=>{counts[kind]=(counts[kind]||0)+1;return '[REDACTED_'+kind.toUpperCase()+']'})}return {text,counts,total:Object.values(counts).reduce((a,b)=>a+b,0)}}
export function assertNoSensitive(text){if(redact(text).total)throw Error('Sensitive-looking data was detected. Remove it before sending data outside this device.')}
export function publicUrl(raw){let url;try{url=new URL(String(raw))}catch{throw Error('Invalid URL; use an explicit https URL.')}if(!['https:','http:'].includes(url.protocol)||url.username||url.password)throw Error('Only ordinary public HTTP(S) pages are permitted.');
 const h=url.hostname.toLowerCase().replace(/\.$/,'');if(!h.includes('.')||h==='localhost'||h.endsWith('.localhost')||h.endsWith('.local')||h.endsWith('.internal')||h.startsWith('[')||/^\d[\d.]+$/.test(h)||url.port&& !['80','443'].includes(url.port))throw Error('Private, numeric, or nonstandard-port destinations are blocked.');
 assertNoSensitive(decodeURIComponent(url.href));return url.href}
export function cleanText(v,max=5500){return redact(String(v??'').replace(/\s+/g,' ').slice(0,max)).text}
