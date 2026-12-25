'use strict';
const board=document.getElementById('board'),ctx=board.getContext('2d'),color=document.getElementById('color'),width=document.getElementById('width'),status=document.getElementById('status'),pointer=document.getElementById('pointer');
let history=[],stroke=null;
const coords=e=>{const r=board.getBoundingClientRect();return [(e.clientX-r.left)*board.width/r.width,(e.clientY-r.top)*board.height/r.height]};
function renderStroke(s){if(!s.points.length)return;ctx.strokeStyle=s.color;ctx.fillStyle=s.color;ctx.lineWidth=s.width;ctx.lineCap='round';ctx.lineJoin='round';ctx.beginPath();ctx.moveTo(...s.points[0]);for(const p of s.points.slice(1))ctx.lineTo(...p);if(s.points.length===1){ctx.arc(s.points[0][0],s.points[0][1],s.width/2,0,Math.PI*2);ctx.fill()}else ctx.stroke()}
function refresh(){ctx.clearRect(0,0,board.width,board.height);for(const s of history)renderStroke(s);if(stroke)renderStroke(stroke);board.dataset.strokes=String(history.length);status.textContent=history.length+' stroke'+(history.length===1?'':'s')+' · editable'}
board.addEventListener('pointerdown',e=>{if(e.button!==0)return;board.setPointerCapture(e.pointerId);stroke={color:color.value,width:Number(width.value),points:[coords(e)]};refresh()});
board.addEventListener('pointermove',e=>{if(!stroke)return;stroke.points.push(coords(e));refresh()});
function finish(){if(stroke){history.push(stroke);stroke=null;refresh()}}
board.addEventListener('pointerup',finish);board.addEventListener('pointercancel',finish);
document.getElementById('undo').onclick=()=>{history.pop();refresh()};
document.getElementById('clear').onclick=()=>{if(history.length&&confirm('Clear this whiteboard?')){history=[];refresh()}};
document.getElementById('save').onclick=()=>{const copy=document.createElement('canvas');copy.width=board.width;copy.height=board.height;const c=copy.getContext('2d');c.fillStyle='white';c.fillRect(0,0,copy.width,copy.height);c.drawImage(board,0,0);const a=document.createElement('a');a.href=copy.toDataURL('image/png');a.download='leo-whiteboard.png';a.click()};
window.leoBoard={pen(c,w){if(/^#[0-9a-f]{6}$/i.test(c))color.value=c;width.value=String(Math.max(1,Math.min(16,w)))},pointer(x,y,show=true){pointer.hidden=!show;pointer.style.left=(x/board.width*100)+'%';pointer.style.top=(y/board.height*100)+'%'},stats(){return {strokes:history.length,editing:!!stroke,ink:ctx.getImageData(0,0,board.width,board.height).data.filter((_,i)=>i%4===3).some(v=>v>0)}}};
refresh();