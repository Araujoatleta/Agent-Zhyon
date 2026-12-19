// Loaded into the private desktop scope. Only user gestures may start a proposed command.
let job=null, agentName="", ticket="", stamp=0, saving=false, taskRunning=false;
const journalKey=key+".job";
function loadHistory(json,date) {
    stamp=date;
    if(json) {
        try {
            const saved=JSON.parse(json);
            if(Array.isArray(saved.steps) && saved.steps.length<=5 && typeof saved.goal==="string") {
                job=saved;
                if(job.state==="review") $("script").value=job.script;
                if(["planning","running"].includes(job.state)) {
                    job.state="paused";
                    job.note="Interrompida. Confira os arquivos antes de continuar.";
                    job.script="";
                }
            }
        } catch {fail("Não foi possível ler a última tarefa.")}
    }
    drawTask();
}
async function record() {
    drawTask();
    const json=job?JSON.stringify(job):"";
    if(bridge) await send("journal",json);
    else localStorage.setItem(journalKey,json);
}
async function checkpoint() {
    if(bridge) await send("checkpoint");
    else {
        localStorage.setItem(key+".before",localStorage.getItem(key)||"[]");
        localStorage.setItem(key+".time",String(Date.now()));
    }
    stamp=Date.now();
}
async function protectedRun(cmd,backup=true) {
    if(active || saving || dirty || !booted || frozen) return {error:"Aguarde o Linux ou salve o editor."};
    saving=true;
    try {
        if(backup) await checkpoint();
        return await run(cmd);
    } catch(e) {return {error:String(e)}}
    finally {saving=false; drawTask()}
}
$("restore").onclick=async()=>{
    if(active || saving || ticket || taskRunning || dirty || !stamp || !booted) return;
    if(!confirm("Substituir todos os arquivos de /mnt pela cópia anterior? Alterações posteriores serão perdidas.")) return;
    saving=true;
    try {
        if(job) {job.state="done";job.note="Registro anterior à restauração.";job.script="";await record()}
        if(bridge) await send("restore");
        else localStorage.setItem(key,localStorage.getItem(key+".before"));
        location.reload();
    } catch(e) {saving=false;err(e)}
};
function node(tag,text,cls="") {
    const el=document.createElement(tag);
    el.textContent=text;el.className=cls;return el;
}
function drawTask() {
    const busy=!!(ticket || active || saving || taskRunning || pendingAI || !booted);
    $("startCard").hidden=$("recipes").hidden=!!job;
    $("job").hidden=!job;
    $("agentModel").textContent=agentName || "Modelo não selecionado";
    $("plan").disabled=busy || !agentName;
    $("sales").disabled=$("audit").disabled=busy;
    $("restore").disabled=busy || !stamp;
    $("copyStatus").textContent=stamp?"Cópia de /mnt · "+new Date(stamp).toLocaleString("pt-BR"):"Sem cópia de recuperação";
    if(!job)return;
    const state=job.state, reviewing=state==="review";
    $("progress").textContent=({review:"Revisão",running:"Executando",planning:"Planejando",paused:"Pausada",done:"Encerrada"})[state]+" · "+job.steps.length+" de "+job.limit;
    $("objective").textContent=job.goal;
    $("summary").textContent=job.note;
    $("proposal").hidden=$("approve").hidden=!reviewing;
    $("approve").disabled=$("resetTask").disabled=busy;
    $("stopTask").hidden=!ticket && !taskRunning;
    $("retryPlan").hidden=!!job.recipe || busy || !agentName || job.steps.length>=job.limit || state==="done";
    $("saveLog").hidden=busy || !job.steps.length && state!=="done";
    $("teach").hidden=busy || !job.steps.length || job.steps.some(s=>s.code!==0);
    $("steps").replaceChildren();
    for(const [i,s] of job.steps.entries()) {
        const card=node("details","");
        card.open=i===job.steps.length-1 && !reviewing;
        card.append(node("summary",(i+1)+". "+s.label+" · "+s.status,s.code===0?"ok":"bad"),
            node("pre",s.out+"\n\n$ "+s.cmd));
        $("steps").append(card);
        for(const name of s.changed) {
            const b=node("button","↗ "+name,"artifact");
            b.disabled=!files.some(f=>f.name===name) || !!active;
            b.onclick=()=>{$("pick").value=name;page("preview")};
            $("steps").append(b);
        }
    }
}
function createTask(goal,recipe="") {
    job={goal,recipe,state:"paused",note:"",script:"",steps:[],limit:recipe==="sales"?2:recipe?1:5,
        folder:"tarefa-"+nonce().slice(0,10)};
    $("taskPane").scrollTop=0;
}
function review(script,note) {
    job.state="review";job.note=note;
    $("script").value=job.script=script;
    record().catch(err);
}
function recipeStep() {
    const dir=job.folder;
    if(job.recipe==="recorded") {
        review(job.commands[job.steps.length],"Processo salvo · confira nomes, dados e destinos antes de executar.");
        return;
    }
    if(job.recipe==="audit") {
        review("set -e\nmkdir "+dir+"\ndu -ak . | grep -v '/[.]axyon-' | sort -rn > "+dir+"/inventario.txt\nhead -20 "+dir+"/inventario.txt","Tamanho em KiB. O inventário ficará em "+dir+".");
    } else if(!job.steps.length) {
        review("set -e\nmkdir "+dir+"\ncd "+dir+"\nprintf 'Categoria;Valor\\nLivros;75\\nCafé;20\\nTransporte;54\\nCafé;15\\nLivros;32\\n' > dados.csv\ncat dados.csv","Etapa 1 · Criar dados de exemplo em uma pasta nova.");
    } else {
        review("set -e\ncd "+dir+"\nlua - > totais.csv <<'LUA'\nlocal t={}\nfor line in io.lines('dados.csv') do\n  local k,v=line:match('^([^;]+);(%d+)$')\n  if k then t[k]=(t[k] or 0)+tonumber(v) end\nend\nprint('Categoria;Total')\nfor k,v in pairs(t) do print(k..';'..v) end\nLUA\ncat totais.csv","Etapa 2 · Agrupar por categoria com Lua. Abra totais.csv para ver o gráfico.");
    }
}
for(const id of ["sales","audit"]) $(id).onclick=()=>{
    createTask(id==="sales"?"Despesas por categoria":"Inventário de /mnt",id);recipeStep();
};
function pauseTask(note) {
    job.state="paused";job.note=note;job.script="";
    record().catch(err);
}
async function planStep() {
    if(!job || !bridge || !agentName || ticket || pendingAI || job.steps.length>=job.limit)return;
    job.state="planning";job.note="O modelo local está avaliando os resultados…";job.script="";
    const token=ticket=nonce();
    const previous=job.steps.slice().reverse().map(s=>s.status+"\n"+s.cmd.slice(0,500)+"\n"+s.out.slice(-1200)+"\n"+s.changed.join(", ")).join("\n").slice(0,2600);
    const data="Etapa "+(job.steps.length+1)+" de 5. Arquivos em /mnt: "+JSON.stringify(files.map(f=>f.name)).slice(0,850)+"\nHistórico, mais recente primeiro:\n"+previous;
    try {
        await record();
        if(ticket!==token)return;
        await send("ask",{mode:"step",question:job.goal,context:data,token});
    } catch(e) {if(ticket===token){ticket="";pauseTask(String(e))}}
}
function stepReply(token,text,failed) {
    if(token!==ticket || !job)return;
    ticket="";
    if(failed)return pauseTask(text);
    const answer=text.trim();
    if(/^FINAL\s+/i.test(answer)) {
        job.state="done";job.note="Conclusão da IA local\n"+answer.replace(/^FINAL\s+/i,"").slice(0,5000);
        record().catch(err);return;
    }
    const cmd=answer.replace(/^EXEC\s*\n/i,"").replace(/^\x60{3}(?:bash|sh|shell)?\s*\n/i,"").replace(/\n\x60{3}$/,"").trim();
    if(!/^(EXEC\s*\n|\x60{3})/i.test(answer) || !safeScript(cmd))return pauseTask("Revise a resposta do modelo.\n"+answer.slice(0,4000));
    if(job.steps.some(s=>s.cmd===cmd))return pauseTask("O modelo repetiu uma etapa. Reformule o pedido.");
    review(cmd,"Proposta da IA local · etapa "+(job.steps.length+1));
}
const safeScript=cmd=>cmd && cmd.length<=4096 && !/[\x00-\x08\x0b-\x1f\x7f\u202a-\u202e\u2066-\u2069]/.test(cmd);
$("plan").onclick=()=>{
    const goal=$("goal").value.trim();
    if(!goal)return fail("Descreva a tarefa antes de planejar.");
    fail("");createTask(goal);planStep();
};
$("retryPlan").onclick=planStep;
$("resetTask").onclick=()=>{
    if(!confirm("Apagar o registro desta tarefa? Os arquivos serão mantidos."))return;
    job=null;$("goal").value="";record().catch(err);
};
$("stopTask").onclick=()=>{
    if(ticket){send("cancel");ticket="";pauseTask("Planejamento interrompido.")}
    else if(taskRunning){job.stop=true;stop()}
};
$("script").oninput=()=>{if(job) job.script=$("script").value};
$("approve").onclick=async()=>{
    if(!job || job.state!=="review" || taskRunning || active || saving || dirty || !booted || job.steps.length>=job.limit)return;
    const cmd=$("script").value.trim();
    if(!safeScript(cmd))return fail("Script vazio, longo ou com caracteres de controle.");
    const before=new Map(files.map(f=>[f.name,f.data]));
    taskRunning=true;job.state="running";job.note="Executando no Linux…";job.stop=false;
    try {
        await record();
        if(job.stop)return pauseTask("Execução cancelada.");
        const res=await protectedRun(cmd,!job.steps.length);
        const changed=files.filter(f=>before.get(f.name)!==f.data).map(f=>f.name);
        const removed=[...before.keys()].filter(name=>!files.some(f=>f.name===name));
        const out=(res.error || res.output || "").slice(0,4000)+(removed.length?"\nRemovidos: "+removed.join(", "):"");
        job.steps.push({cmd,changed,out,code:res.code??-1,status:res.code===0?"OK":"erro "+(res.code??""),label:"Linux"});
        job.script="";
        if(res.warning || res.error || job.stop || (job.recipe && res.code!==0))return pauseTask(res.warning || res.error || "Tarefa interrompida. Confira a saída.");
        if(job.steps.length>=job.limit) {
            job.state="done";job.note=job.recipe?"Abra um dos arquivos acima.":"Limite de cinco etapas atingido. Confira a saída.";
            await record();
        } else if(job.recipe)recipeStep();
        else await planStep();
    } catch(e) {pauseTask(String(e))}
    finally {taskRunning=false;drawTask()}
};
async function saveNote(text) {
    try {
        const name="registro-"+nonce().slice(0,10)+".txt";
        await put(name,enc.encode(text));
        $("pick").value=name;page("preview");
    } catch(e) {err(e)}
}
$("saveLog").onclick=()=>saveNote([job.goal,...job.steps.map(s=>s.status+"\n$ "+s.cmd+"\n"+s.out+"\n"+s.changed.join("\n")),job.note].join("\n\n"));
$("saveAnswer").onclick=()=>saveNote($("answer").textContent+(usedSources.length?"\n\nFontes fornecidas\n"+usedSources.join("\n"):""));
let sources=[],usedSources=[];
function renderSources() {
    const list=$("papers");
    const selected=new Set([...list.querySelectorAll("input:checked")].map(el=>el.value));
    list.replaceChildren();
    for(const f of files.filter(f=>/^web-[\w-]+\.txt$/.test(f.name))) {
        const [url,title]=dec.decode(bytes(f.data.slice(0,4096))).split("\n");
        if(!/^https:\/\//.test(url))continue;
        const label=node("label",""),check=node("input","");
        check.type="checkbox";check.value=f.name;check.checked=selected.has(f.name);
        label.append(check,node("span",(title||f.name).slice(0,100)+" · "+url.slice(0,100)));
        list.append(label);
    }
    $("sources").hidden=!list.children.length;
    if(!list.children.length)$("clippings").hidden=true;
}
$("sources").onclick=()=>{$("clippings").hidden=!$("clippings").hidden};
$("compare").onclick=()=>{
    if(pendingAI || ticket)return fail("Aguarde o modelo local.");
    const picks=[...$("papers").querySelectorAll("input:checked")];
    if(!picks.length || picks.length>4)return fail("Escolha de uma a quatro páginas.");
    sources=[];
    context=picks.map((check,i)=>{
        const f=files.find(f=>f.name===check.value);
        const [url,title,...body]=dec.decode(bytes(f.data)).split("\n");
        sources.push("["+(i+1)+"] "+title+" — "+url);
        return ("["+(i+1)+"] "+title.slice(0,120)+"\n"+body.join("\n")).slice(0,Math.floor(3750/picks.length));
    }).join("\n\n");
    $("context").textContent=picks.length+" fonte(s) · toque para remover ×";
    $("question").value="Resuma as fontes, cite cada afirmação com [1], [2] conforme o trecho e destaque divergências e limitações. Use só o material fornecido.";
    $("answer").textContent="";$("saveAnswer").hidden=$("review").hidden=true;
    fail("");page("brain");
};
function csvRows(text) {
    const header=text.split(/\r?\n/,1)[0].replace(/"[^"]*"/g,"");
    const delim=header.includes(";")?";":header.includes("\t")?"\t":",";
    const rows=[];let row=[], value="", quoted=false;
    for(let i=0;i<=text.length && rows.length<250;i++) {
        const c=text[i]??"\n";
        if(c==='"') {
            if(quoted && text[i+1]==='"'){value+='"';i++}
            else quoted=!quoted;
        } else if(!quoted && (c===delim || c==="\n")) {
            if(row.length<20)row.push(value.trim());
            value="";
            if(c==="\n"){if(row.some(Boolean))rows.push(row);row=[]}
        } else value+=c;
    }
    return rows;
}
function drawChart(rows) {
    const chart=$("chart");
    chart.replaceChildren();
    if(rows.length<2)return;
    const values=rows.slice(1).map(row=>{
        const raw=(row[1]||"").replace(/^R\$\s*/,"");
        const n=Number(raw.includes(",")?raw.replaceAll(".","").replace(",","."):raw);
        return {label:row[0],n:raw?n:NaN};
    });
    if(values.some(v=>!Number.isFinite(v.n)))return;
    values.sort((a,b)=>Math.abs(b.n)-Math.abs(a.n));
    const max=Math.abs(values[0].n)||1;
    chart.hidden=false;
    chart.append(node("small",(rows[0][1]||"Valores")+" · "+Math.min(6,values.length)+" maiores em módulo · até 249 linhas"));
    for(const v of values.slice(0,6)) {
        const line=node("div","","barLine"),rail=node("div","","rail"),bar=node("div","","bar");
        bar.style.width=(100*Math.abs(v.n)/max)+"%";
        if(v.n<0)bar.classList.add("negative");
        rail.append(bar);line.append(node("span",v.label),rail,node("strong",v.n.toLocaleString("pt-BR")));chart.append(line);
    }
}
