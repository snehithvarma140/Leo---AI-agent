import {chromium} from 'playwright-core';
import {fileURLToPath,pathToFileURL} from 'node:url';
import {selectedBrowser} from './browser.mjs';
const pagePath=fileURLToPath(new URL('../public/whiteboard.html',import.meta.url));
const circle=(cx,cy,r,n=32)=>Array.from({length:n+1},(_,i)=>[cx+r*Math.cos(i/n*2*Math.PI),cy+r*Math.sin(i/n*2*Math.PI)]);
const line=(color,points,width=4)=>({color,points,width});
const closed=(points)=>[...points,points[0]];
const house=[line('#d97706',closed([[260,290],[440,145],[620,290]]),6),line('#344256',closed([[300,290],[580,290],[580,490],[300,490]]),6),line('#344256',closed([[410,490],[410,380],[470,380],[470,490]])),line('#0284c7',closed([[332,325],[395,325],[395,378],[332,378]])),line('#0284c7',closed([[485,325],[548,325],[548,378],[485,378]]))];
const tree=[line('#81572c',closed([[725,485],[755,485],[755,353],[725,353]]),5),line('#15803d',circle(740,320,83,24),6)];
const sun=[line('#eab308',circle(755,140,45,24),5),...Array.from({length:8},(_,i)=>{const a=i*Math.PI/4;return line('#eab308',[[755+60*Math.cos(a),140+60*Math.sin(a)],[755+80*Math.cos(a),140+80*Math.sin(a)]],4)})];
export const supportedDrawings=['landscape','house','tree','sun','circle','rectangle','triangle','flower','car','smiley'];
export function drawingFor(subject='something'){
 const t=subject.trim().toLowerCase().replace(/^(?:a|an|the)\s+/,'').replace(/[.!?]+$/,'').trim();
 if(['something','anything','a picture','picture','a sketch','sketch','landscape','something nice','anything nice'].includes(t))return {name:'house and sunny landscape',strokes:[line('#16a34a',[[95,490],[870,490]],6),...house,...tree,...sun]};
 if(t==='house')return {name:t,strokes:house};if(t==='tree')return {name:t,strokes:tree};if(t==='sun')return {name:t,strokes:sun};
 if(t==='circle')return {name:t,strokes:[line('#2563eb',circle(480,300,120),6)]};
 if(t==='rectangle'||t==='square')return {name:t,strokes:[line('#2563eb',closed([[320,180],[640,180],[640,420],[320,420]]),6)]};
 if(t==='triangle')return {name:t,strokes:[line('#7c3aed',closed([[480,135],[300,435],[660,435]]),6)]};
 if(t==='flower')return {name:t,strokes:[line('#16a34a',[[480,330],[480,490]],6),line('#16a34a',[[480,420],[405,380],[480,440]]),line('#d97706',circle(480,280,45,24)),...Array.from({length:6},(_,i)=>line('#db2777',circle(480+70*Math.cos(i*Math.PI/3),280+70*Math.sin(i*Math.PI/3),40,20),5))]};
 if(t==='car')return {name:t,strokes:[line('#2563eb',closed([[240,360],[300,360],[370,250],[590,250],[660,360],[720,360],[720,440],[240,440]]),6),line('#263241',circle(340,445,48,24),7),line('#263241',circle(620,445,48,24),7),line('#0284c7',[[365,265],[365,350],[595,350],[595,265]],4)]};
 if(t==='smiley'||t==='smiley face'||t==='happy face')return {name:'smiley',strokes:[line('#d97706',circle(480,300,150),6),line('#263241',circle(430,260,10,12),6),line('#263241',circle(530,260,10,12),6),line('#263241',Array.from({length:17},(_,i)=>[480+80*Math.cos(i*Math.PI/16),310+70*Math.sin(i*Math.PI/16)]),6)]};
 throw Error('Whiteboard can draw: '+supportedDrawings.join(', ')+'. Specify one, or say draw something.');
}
export function whiteboardIntent(raw,active=false){
 const t=String(raw).trim().replace(/^(?:(?:hey leo|leo|please|can you|could you|would you)[, ]+)+/i,'').replace(/[.!?]+$/,'');
 const open=t.match(/^(?:open|launch|start|show|create)\s+(?:a |the |my )?(?:(?:chrome|edge)\s+)?(?:whiteboard|white board)(?:\s+(?:in|on|using)\s+(?:(?:google|microsoft)\s+)?(?:chrome|edge|browser))?(?:\s+(?:and(?: then)?|then)\s+draw\s+(.+))?$/i);
 if(open)return {browser:/\bedge\b/i.test(t)?'edge':'chrome',subject:open[1]||null,open:true};
 const draw=t.match(/^draw\s+(.+?)(?:\s+(?:on|in)\s+(?:the |my |a )?(?:whiteboard|white board)(?:\s+(?:in|on)\s+(?:chrome|edge))?)?$/i);
 if(draw&&(active||/white ?board/i.test(t)))return {browser:/\bedge\b/i.test(t)?'edge':'chrome',subject:draw[1],open:!active};
 return null;
}
export class WhiteboardSession{
 constructor(preference='chrome'){this.preference=preference}
 get active(){return !!this.page&&!this.page.isClosed()}
 async start(){if(this.active){await this.page.bringToFront();return}
  this.browser=await chromium.launch({executablePath:selectedBrowser(this.preference),headless:false,args:['--disable-extensions','--no-first-run']});
  const context=await this.browser.newContext({viewport:{width:1120,height:780},acceptDownloads:true,serviceWorkers:'block'});
  await context.route(/^https?:\/\//,r=>r.abort());
  this.page=await context.newPage();await this.page.goto(pathToFileURL(pagePath).href,{waitUntil:'load',timeout:12000});await this.page.waitForFunction(()=>Boolean(window.leoBoard),null,{timeout:5000});await this.page.bringToFront()
 }
 async draw(drawing,checkpoint=async()=>{}){const p=this.page;const before=await p.evaluate(()=>window.leoBoard.stats());const box=await p.locator('#board').boundingBox();if(!box)throw Error('Whiteboard canvas is not visible.');const [sx,sy]=[box.width/960,box.height/600];const pt=([x,y])=>[box.x+x*sx,box.y+y*sy];
  try{for(const stroke of drawing.strokes){await checkpoint();await p.evaluate(({color,width,xy})=>{window.leoBoard.pen(color,width);window.leoBoard.pointer(...xy)}, {color:stroke.color,width:stroke.width,xy:stroke.points[0]});await p.mouse.move(...pt(stroke.points[0]));await p.mouse.down();try{for(const xy of stroke.points.slice(1)){await checkpoint();await p.mouse.move(...pt(xy));await p.evaluate(xy=>window.leoBoard.pointer(...xy),xy)}}finally{await p.mouse.up()}}}finally{await p.evaluate(()=>window.leoBoard.pointer(0,0,false))}
  const after=await p.evaluate(()=>window.leoBoard.stats());if(after.strokes-before.strokes!==drawing.strokes.length||!after.ink)throw Error('Drawing could not be verified on canvas.');return {strokes:after.strokes-before.strokes,total:after.strokes}
 }
}
