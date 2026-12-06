'use strict';
(() => {
  const D=JSON.parse(document.getElementById('atlas-data').textContent);
  const $=id=>document.getElementById(id), NS='http://www.w3.org/2000/svg';
  const areas=D.areas, variables=D.variables, frames=D.area_frames;
  const years=frames.map(f=>f.time).sort((a,b)=>a.localeCompare(b,undefined,{numeric:true}));
  const lookups=new Map(frames.map(f=>[f.time,new Map(f.data.map(r=>[r.id,r]))]));
  const L=D.legend || {}, C=D.controls || {}, baseColors=['#edf4db','#c7dfb1','#8fc1a0','#4c9d91','#247577','#164c60'];
  const fonts={system:'system-ui,sans-serif',sans:'Arial,Helvetica,sans-serif',serif:'Georgia,serif',mono:'ui-monospace,monospace'};
  const font=fonts[D.style?.font_family] || fonts.system;
  document.body.style.fontFamily=font;
  $('title').style.fontFamily=fonts[D.style?.heading_family] || 'Georgia,serif';
  const camera=(()=>{if(!D.view)return {z:1,x:0,y:0};const b=D.view,w=30+(b.west+180)/360*940,e=30+(b.east+180)/360*940,n=92+(85-b.north)/145*380,s=92+(85-b.south)/145*380,z=Math.min(940/(e-w),460/(s-n));return {z,x:500-(w+e)/2*z,y:260-(n+s)/2*z};})();
  const state={times:[...D.comparison.times],variable:0,selected:new Set(),...camera};
  const svg=(tag,attrs={},text)=>{const e=document.createElementNS(NS,tag);for(const [k,v] of Object.entries(attrs))e.setAttribute(k,v);if(text!==undefined)e.textContent=text;if(tag==='text')e.setAttribute('font-family',font);return e;};
  const el=(tag,text)=>{const e=document.createElement(tag);if(text!==undefined)e.textContent=text;return e;};
  const variable=()=>variables[state.variable];
  const row=(a,side)=>lookups.get(state.times[side]).get(a.id) || {id:a.id,matched:false};
  const value=(a,side)=>row(a,side)[variable().key] ?? null;
  const status=(a,side)=>row(a,side).matched===false?'No dataset match':value(a,side)===null?'Unavailable observation':'Observed';
  function number(n,compact=false){if(n===null || n===undefined)return 'Unavailable';const f=variable().number_format,opts=compact?{notation:'compact',maximumFractionDigits:1}:{maximumFractionDigits:2};if(f?.style==='currency')Object.assign(opts,{style:'currency',currency:f.currency,currencyDisplay:'narrowSymbol'});if(!compact && f?.digits!=null)Object.assign(opts,{minimumFractionDigits:f.digits,maximumFractionDigits:f.digits});return new Intl.NumberFormat('en-US',opts).format(n);}
  const display=n=>n===null?'Unavailable':variable().type==='categorical'?String(n):number(n);
  const formatters=()=>variable().colors || baseColors;
  function color(a,side){const v=variable(),n=value(a,side);if(n===null)return v.missing_color || '#d8dbd7';if(v.type==='categorical')return formatters()[v.categories.indexOf(n)] || v.missing_color || '#d8dbd7';if(n===0 && v.zero_color)return v.zero_color;return formatters()[v.breaks.filter(b=>n>=b).length];}
  function entries(){const v=variable(),aliases=L.labels?.[v.source_column];let labels=v.type==='categorical'?v.categories:v.breaks.map((b,i)=>i===0?`<${number(b)}`:`${number(v.breaks[i-1])} to <${number(b)}`).concat(`≥${number(v.breaks.at(-1))}`);labels=labels.map((s,i)=>aliases?.[i] ?? s);if(v.type!=='categorical'&&v.zero_color)labels[v.breaks.filter(b=>0>=b).length]+=' (excluding zero)';return labels.map((label,i)=>({label,color:formatters()[i]})).concat(v.type!=='categorical'&&v.zero_color?[{label:v.zero_label || 'Recorded zero',color:v.zero_color}]:[]).concat([{label:L.missing_label || 'Unavailable or unmatched',color:v.missing_color || '#d8dbd7'}]);}
  function lines(text,max){const words=String(text).split(/\s+/).flatMap(w=>w.length>max?w.match(new RegExp(`.{1,${max}}`,'g')):[w]);const out=[];let line='';for(const w of words){if(line.length+w.length+1>max&&line){out.push(line);line='';}line+=(line?' ':'')+w;}if(line)out.push(line);return out;}
  function textBlock(parent,text,x,y,max=85,size=18){for(const line of lines(text,max)){parent.append(svg('text',{x,y,'font-size':size,fill:'#203d42'},line));y+=size*1.35;}return y;}
  function drawLegend(){const target=$('legend-items');target.replaceChildren();const v=variable(),items=entries();let h=10;
    if(L.type==='bar' && v.type!=='categorical'){
      const n=v.breaks.length+1,w=900/n;for(let i=0;i<n;i++)target.append(svg('rect',{x:20+i*w,y:10,width:w,height:22,fill:items[i].color}));
      const aliases=L.labels?.[v.source_column];const ticks=aliases || v.breaks.map(b=>number(b,true));
      ticks.forEach((t,i)=>textBlock(target,t,20+(aliases?i+.5:i+1)*w,55,18,14));
      h=92;h=textBlock(target,'Equal-width bands show fixed intervals, not a linear numeric scale.',20,h,105,14)+8;
      for(const item of items.slice(n)){target.append(svg('rect',{x:20,y:h-14,width:16,height:16,fill:item.color,stroke:'#9ca9a4'}));h=textBlock(target,item.label,46,h,105,15)+8;}
    } else {
      const columns=L.columns || 3,w=1160/columns;
      let y=24;for(let start=0;start<items.length;start+=columns){let next=y;items.slice(start,start+columns).forEach((item,j)=>{const x=20+j*w;target.append(svg('rect',{x,y:y-14,width:18,height:18,fill:item.color,stroke:'#9ca9a4'}));next=Math.max(next,textBlock(target,item.label,x+27,y,Math.max(10,Math.floor((w-40)/8)),15)+16);});y=next;}h=y;
    }
    target.setAttribute('viewBox',`0 0 1200 ${h}`);target.dataset.height=h;
    $('legend').hidden=L.visible===false;$('legend-title').textContent=L.title || `${v.label}${D.units?' ('+D.units+')':''}`;
    $('legend-note').textContent=[L.note, 'One scale for both periods. Missing values are not zero.'].filter(Boolean).join(' ');
  }
  function select(id,append=false){if(append){state.selected.has(id)?state.selected.delete(id):state.selected.add(id);}else if(state.selected.size===1&&state.selected.has(id))state.selected.clear();else state.selected=new Set([id]);render();}
  function draw(side){const prefix=side?'right':'left',map=$(prefix+'-map');map.replaceChildren();map.append(svg('title',{},`${D.title}, ${state.times[side]}`));map.append(svg('rect',{width:1000,height:520,fill:'#fafbf7'}));
    const defs=svg('defs'),clip=svg('clipPath',{id:prefix+'-clip'});clip.append(svg('rect',{width:1000,height:520}));defs.append(clip);map.append(defs);
    const viewport=svg('g',{'clip-path':`url(#${prefix}-clip)`}),scene=svg('g',{transform:`translate(${state.x} ${state.y}) scale(${state.z})`});viewport.append(scene);map.append(viewport);
    for(const a of areas){const chosen=state.selected.has(a.id),p=svg('path',{d:a.path,fill:color(a,side),stroke:chosen?'#b45d32':D.area_style?.border_color || '#ffffff','stroke-width':chosen?2:D.area_style?.border_width ?? .6,'fill-rule':'evenodd','vector-effect':'non-scaling-stroke','data-area':a.id,tabindex:0,role:'button','aria-pressed':String(chosen),'aria-label':`${a.label}, ${state.times[side]}: ${display(value(a,side))}. Select to compare.`});p.append(svg('title',{},`${a.label}: ${display(value(a,side))} ${D.units || ''}\n${status(a,side)}\n${row(a,side).notes || ''}`));p.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();e.stopPropagation();select(a.id,e.ctrlKey||e.metaKey);map.querySelector(`[data-area="${CSS.escape(a.id)}"]`)?.focus();}};scene.append(p);}
    $(prefix+'-title').textContent=state.times[side];$(prefix+'-coverage').textContent=`${areas.filter(a=>value(a,side)!==null).length} of ${areas.length} areas with data`;
  }
  const selectedAreas=()=>state.selected.size?areas.filter(a=>state.selected.has(a.id)):areas;
  const populationActive=()=>D.population_bars?.variable===variable().source_column;
  const populationRows=side=>populationActive()?D.population_bars.shares.filter(r=>r.time===state.times[side]):[];
  const percent=n=>(100*n).toFixed(1)+'%';
  function drawPopulation(side){const target=$(side?'right-population':'left-population'),rows=populationRows(side);target.toggleAttribute('hidden',!rows.length);target.replaceChildren();if(!rows.length)return;
    let y=textBlock(target,D.population_bars.title,20,25,95,19)+12;let x=20;
    for(const r of rows){const width=960*r.share,rect=svg('rect',{x,y,width,height:42,fill:r.color,'data-group':r.key});rect.append(svg('title',{},`${r.label}: ${new Intl.NumberFormat('en-US').format(r.population)} people (${percent(r.share)})`));target.append(rect);if(r.share>=.05){const rgb=r.color.replace('#','');let ink='#17252a';if(/^[0-9a-f]{6}$/i.test(rgb)){const vals=[0,2,4].map(i=>parseInt(rgb.slice(i,i+2),16));if(vals[0]*.299+vals[1]*.587+vals[2]*.114<145)ink='#ffffff';}target.append(svg('text',{x:x+width/2,y:y+28,'text-anchor':'middle','font-size':23,fill:ink,'font-weight':'bold'},percent(r.share)));}x+=width;}
    y=textBlock(target,'All ages. '+D.population_bars.denominator_label+': '+new Intl.NumberFormat('en-US').format(rows[0].denominator)+'.',20,y+68,110,15)+8;target.dataset.height=y;target.setAttribute('viewBox',`0 0 1000 ${y}`);
  }
  function populationDetails(){const active=populationActive();$('population-details').hidden=!active;if(!active)return;$('population-rows').replaceChildren();for(let i=0;i<2;i++)for(const r of populationRows(i)){const tr=el('tr');for(const s of [r.time,r.label,new Intl.NumberFormat('en-US').format(r.population),percent(r.share),new Intl.NumberFormat('en-US').format(r.denominator)])tr.append(el('td',s));$('population-rows').append(tr);}
    const coverage=state.times.map((t,i)=>{const r=populationRows(i)[0];return `${t}: ${new Intl.NumberFormat('en-US').format(r.unallocated_population)} people in the denominator are not allocated to the supplied records; ${r.missing_population_records} records have no population estimate.`;}).join(' ');
    $('population-note').textContent='Bars cover the full supplied population, including places without a map polygon. Selecting a country or zooming does not change their denominator. Gray includes unclassified values and population not allocated to the supplied country records. '+coverage+' '+D.population_bars.source;
  }
  function details(){const chosen=selectedAreas();$('detail-title').textContent=state.selected.size===1?chosen[0].label:state.selected.size?`${chosen.length} selected`:'All areas';
    if(state.selected.size===1){const a=chosen[0],values=state.times.map((t,i)=>`${t}: ${display(value(a,i))}${D.units?' '+D.units:''} (${status(a,i)})`);if(variable().type!=='categorical'){const ns=[value(a,0),value(a,1)];values.push(`Change (right minus left): ${ns.every(n=>n!==null)?number(ns[1]-ns[0]):'Unavailable'}${D.units?' '+D.units:''}`);} $('detail-values').textContent=values.join(' · ');}else $('detail-values').textContent='Select one area to see both values and, for numeric variables, their difference. Selection is shared between panels.';
    $('table-head').replaceChildren();const tr=el('tr');for(const title of ['Area',...state.times.map(t=>`${t} (${D.units || variable().label})`),...(variable().type!=='categorical'?['Change (right minus left)']:[])])tr.append(el('th',title));$('table-head').append(tr);$('rows').replaceChildren();
    for(const a of chosen){const tr=el('tr');tr.append(el('td',a.label));for(let i=0;i<2;i++){const td=el('td',`${display(value(a,i))}${value(a,i)===null?' ('+status(a,i)+')':''}`);td.title=row(a,i).notes || '';tr.append(td);}if(variable().type!=='categorical')tr.append(el('td',value(a,0)!==null&&value(a,1)!==null?number(value(a,1)-value(a,0)):'Unavailable'));$('rows').append(tr);}
  }
  function search(){const q=$('entity-search').value.trim().toLocaleLowerCase(),matches=q?areas.filter(a=>(a.label+' '+a.id).toLocaleLowerCase().includes(q)):[];$('search-results').replaceChildren();for(const a of matches){const b=el('button',a.label);b.onclick=()=>select(a.id);$('search-results').append(b);}$('search-status').textContent=q?`${matches.length} results. Choose an area to compare.`:'Search does not change the maps or CSV until you select a result.';}
  function render(){draw(0);draw(1);drawPopulation(0);drawPopulation(1);drawLegend();populationDetails();details();$('left-year').value=state.times[0];$('right-year').value=state.times[1];$('variable').value=String(state.variable);}
  for(const id of ['title','description','notice'])$(id).textContent=D[id] || '';
  for(const source of D.sources || [])$('sources').append(el('p',source));
  $('search-label').textContent=`Find ${D.entity_names || 'areas'}`;
  for(const [i,id] of ['left-year','right-year'].entries()){for(const year of years){const o=el('option',year);o.value=year;$(id).append(o);}$(id).onchange=()=>{const old=state.times[i],next=$(id).value;if(next===state.times[1-i])state.times[1-i]=old;state.times[i]=next;render();};}
  variables.forEach((v,i)=>{const o=el('option',v.label);o.value=String(i);$('variable').append(o);});$('variable').onchange=()=>{state.variable=Number($('variable').value);render();};
  $('swap-years').onclick=()=>{state.times.reverse();render();};$('clear-focus').onclick=()=>{state.selected.clear();render();};$('entity-search').oninput=search;
  const zoom=factor=>{const z=Math.max(camera.z*.5,Math.min(camera.z*32,state.z*factor)),r=z/state.z;state.x=500-(500-state.x)*r;state.y=260-(260-state.y)*r;state.z=z;draw(0);draw(1);};
  $('zoom-in').onclick=()=>zoom(1.35);$('zoom-out').onclick=()=>zoom(1/1.35);$('zoom-reset').onclick=()=>{Object.assign(state,camera);render();};
  $('reset').onclick=()=>{Object.assign(state,camera,{times:[...D.comparison.times],variable:0,selected:new Set()});$('entity-search').value='';search();render();};
  for(const id of ['left-map','right-map']){const map=$(id);let drag=null,moved=false;
    const point=e=>new DOMPoint(e.clientX,e.clientY).matrixTransform(map.getScreenCTM().inverse());
    map.onpointerdown=e=>{if(e.button!==0)return;const p=point(e);drag={p,x:state.x,y:state.y,id:e.pointerId,area:e.target.dataset.area};moved=false;map.setPointerCapture(e.pointerId);};
    map.onpointermove=e=>{if(!drag)return;const p=point(e),dx=p.x-drag.p.x,dy=p.y-drag.p.y;if(Math.abs(dx)+Math.abs(dy)>3)moved=true;if(moved){state.x=drag.x+dx;state.y=drag.y+dy;draw(0);draw(1);}};
    map.onpointerup=e=>{if(!drag)return;const a=drag.area;drag=null;if(map.hasPointerCapture(e.pointerId))map.releasePointerCapture(e.pointerId);if(!moved&&a)select(a,e.ctrlKey||e.metaKey);};map.onpointercancel=()=>{drag=null;};
    map.onwheel=e=>{e.preventDefault();zoom(e.deltaY<0?1.1:1/1.1);};map.addEventListener('wheel',map.onwheel,{passive:false});map.onwheel=null;
    map.onkeydown=e=>{const step=35;if(['ArrowLeft','ArrowRight','ArrowUp','ArrowDown','+','-'].includes(e.key)){e.preventDefault();if(e.key==='+')zoom(1.35);else if(e.key==='-')zoom(1/1.35);else {state.x+=e.key==='ArrowLeft'?step:e.key==='ArrowRight'?-step:0;state.y+=e.key==='ArrowUp'?step:e.key==='ArrowDown'?-step:0;draw(0);draw(1);map.focus();}}};
  }
  function save(blob,name){const url=URL.createObjectURL(blob),a=el('a');a.href=url;a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(url),10000);$('download-status').textContent=`Saved ${name}`;}
  const csv=x=>{let s=x==null?'':String(x);if(typeof x==='string' && /^[=+\-@\t\r]/.test(s))s="'"+s;return /[",\n\r]/.test(s)?'"'+s.replaceAll('"','""')+'"':s;};
  $('export-population').onclick=()=>{const fields=['time','variable','key','label','population','share','denominator','unallocated_population','missing_population_records','source'],rows=[fields,...[0,1].flatMap(i=>populationRows(i).map(r=>fields.map(f=>r[f])))];save(new Blob([rows.map(r=>r.map(csv).join(',')).join('\r\n')],{type:'text/csv;charset=utf-8'}),'population-shares.csv');};
  $('export-csv').onclick=()=>{const records=[['id','label','panel','time','variable','value','status','notes','units','notice','sources']];for(const a of selectedAreas())for(let i=0;i<2;i++)records.push([a.id,a.label,i?'right':'left',state.times[i],variable().label,value(a,i),status(a,i),row(a,i).notes || '',D.units,D.notice,(D.sources || []).join(' | ')]);save(new Blob([records.map(r=>r.map(csv).join(',')).join('\r\n')],{type:'text/csv;charset=utf-8'}),'comparison-data.csv');};
  $('export-json').onclick=()=>save(new Blob([JSON.stringify(D,null,2)],{type:'application/json'}),'atlas-data.json');
  function figure(title,subtitle){const root=svg('svg',{xmlns:NS,width:1600}),bg=svg('rect',{width:1600,height:'100%',fill:'#ffffff'});root.append(bg);let y=35;y=textBlock(root,title,30,y,90,26);y=textBlock(root,subtitle,30,y+5,120,18)+25;
    for(let i=0;i<2;i++){const x=30+i*790;root.append(svg('text',{x,y,'font-size':24,'font-weight':'bold'},state.times[i]));const clone=$(i?'right-map':'left-map').cloneNode(true);clone.setAttribute('x',x);clone.setAttribute('y',y+14);clone.setAttribute('width',750);clone.setAttribute('height',390);clone.removeAttribute('id');clone.removeAttribute('tabindex');clone.querySelectorAll('[tabindex]').forEach(e=>{e.removeAttribute('tabindex');e.removeAttribute('role');});root.append(clone);}
    if(populationActive()){let height=0;for(let i=0;i<2;i++){const original=$(i?'right-population':'left-population'),clone=original.cloneNode(true),h=Number(original.dataset.height)*.75;clone.removeAttribute('id');clone.setAttribute('x',30+i*790);clone.setAttribute('y',y+410);clone.setAttribute('width',750);clone.setAttribute('height',h);root.append(clone);height=Math.max(height,h);}y+=440+height;}else y+=440;
    if(state.selected.size)y=textBlock(root,'Selection: '+selectedAreas().map(a=>a.label).join(', '),30,y,140,16)+8;
    if(state.selected.size===1)y=textBlock(root,$('detail-values').textContent,30,y,140,16)+10;
    if(L.visible!==false){y=textBlock(root,$('legend-title').textContent,30,y,130,18)+10;const legend=$('legend-items').cloneNode(true);legend.removeAttribute('id');legend.setAttribute('x',30);legend.setAttribute('y',y);legend.setAttribute('width',1500);const h=Number($('legend-items').dataset.height)*1.25;legend.setAttribute('height',h);root.append(legend);y+=h+12;y=textBlock(root,$('legend-note').textContent,30,y,145,14)+8;}
    for(const line of [D.notice,...(D.sources || [])].filter(Boolean))y=textBlock(root,line,30,y+6,150,14);
    if(populationActive())y=textBlock(root,'Population bars cover all supplied records, including areas without a polygon. Selection and zoom do not change the bars. Gray includes unclassified or unallocated population. '+D.population_bars.source,30,y+6,150,14);
    y=textBlock(root,'Fixed geographic boundaries and one color scale across both periods. '+(D.view?`View: ${D.view.title || 'regional extent'}. `:'')+'offlineatlas '+D.package_version,30,y+12,150,14)+20;
    root.setAttribute('height',y);root.setAttribute('viewBox',`0 0 1600 ${y}`);return root;
  }
  let pending='svg',trigger=null;
  async function downloadFigure(){const title=$('figure-title').value,subtitle=$('figure-subtitle').value,root=figure(title,subtitle),blob=new Blob([new XMLSerializer().serializeToString(root)],{type:'image/svg+xml;charset=utf-8'});$('figure-dialog').close();trigger?.focus();
    if(pending==='svg')return save(blob,'comparison.svg');const url=URL.createObjectURL(blob);try{const img=new Image();img.src=url;await img.decode();const canvas=document.createElement('canvas');canvas.width=1600;canvas.height=Number(root.getAttribute('height'));canvas.getContext('2d').drawImage(img,0,0);const png=await new Promise(resolve=>canvas.toBlob(resolve,'image/png'));if(!png)throw Error('PNG creation failed');save(png,'comparison.png');}finally{URL.revokeObjectURL(url);}}
  for(const kind of ['svg','png'])$('export-'+kind).onclick=()=>{pending=kind;trigger=$('export-'+kind);$('figure-title').value=D.figure_export?.title ?? D.title;$('figure-subtitle').value=D.figure_export?.subtitle ?? `${variable().label} · ${state.times.join(' and ')}${D.units?' · '+D.units:''}`;if(D.figure_export?.prompt===false)downloadFigure().catch(e=>$('download-status').textContent=e.message);else $('figure-dialog').showModal();};
  $('figure-download').onclick=()=>downloadFigure().catch(e=>$('download-status').textContent=e.message);$('figure-cancel').onclick=()=>{$('figure-dialog').close();trigger?.focus();};$('figure-dialog').addEventListener('cancel',()=>trigger?.focus());
  for(const [key,selector] of Object.entries({variable:'#variable-control',search:'.comparison-search',selection:'#clear-focus',downloads:'.downloads',zoom:'.zoom',reset:'#reset'}))if(C.visible?.[key]===false)document.querySelector(selector).hidden=true;
  if(C.visible?.downloads===false)$('export-population').hidden=true;
  if(C.labels?.variable)$('variable-control').firstChild.textContent=C.labels.variable;
  // Move the single shared legend without changing its scale or contents.
  if(L.position==='above')document.querySelector('.comparison-maps').before($('legend'));
  window.offlineAtlas={snapshot:()=>({title:D.title,comparison:true,times:[...state.times],variable:variable().source_column,selected:[...state.selected],areaCount:areas.length,nodeCount:0,areasWithData:areas.filter(a=>value(a,0)!==null||value(a,1)!==null).length,camera:{z:state.z,x:state.x,y:state.y},areaValues:state.times.map((_,i)=>Object.fromEntries(areas.map(a=>[a.id,value(a,i)]))),populationShares:[0,1].map(populationRows)})};
  render();search();
})();
