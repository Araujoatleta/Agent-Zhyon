"use strict";
(() => {
const $ = id => document.getElementById(id);
const bridge = window.webkit?.messageHandlers?.linux;
const send = (kind, value = "") => bridge?.postMessage({kind,value});
const enc = new TextEncoder(), dec = new TextDecoder();
const maxFile = bridge ? 4194304 : 1048576, maxTotal = 3 * maxFile, maxItems=bridge?512:128;
const bytes = s => Uint8Array.from(atob(s), c => c.charCodeAt(0));
function base64(buffer) {
    let s = "";
    for(let i=0;i<buffer.length;i+=16384) s+=String.fromCharCode(...buffer.subarray(i,i+16384));
    return btoa(s);
}
const key = "axyon.linux.mnt.v1";
const nonce = () => Array.from(crypto.getRandomValues(new Uint32Array(3)), n => n.toString(16)).join("");
const fail = text => { $("notice").hidden = !text; $("notice").textContent = text || ""; };
const err = e => fail(e.message || String(e));
const status = (s, ok=false) => { $("status").textContent=s; $("status").className=ok?"ready":""; };
let vm, active = null, booted=false, initialized=false, frozen=false, bootTimer;
let files = [], dirty=false, editing="", context="", pendingAI=false, prevPage="shell";
let bootText="", initial=[], original="", suggestion="", abortTimer;
function page(name) {
    if(prevPage==="genesis" && name!=="genesis" && !genesis.leave())return false;
    if(dirty && name!=="edit" && !confirm("Descartar as alterações do editor?")) return false;
    dirty = false;
    for(const s of document.querySelectorAll("main>section")) s.hidden=s.id!==name;
    for(const b of document.querySelectorAll("nav button"))
        b.setAttribute("aria-pressed",String(b.dataset.page===(name==="edit"?"files":name)));
    prevPage=name;
    document.querySelector("main").classList.toggle("inGenesis",name==="genesis");
    if(name==="genesis")genesis.open();
    if(name==="preview") preview();
    if(name==="tasks") drawTask();
    return true;
}
const valid = path => typeof path==="string" && enc.encode(path).length<=240 &&
    path.split("/").length<=8 && path.split("/").every(p=>p && p!=="." && p!==".." &&
    !/[\x00-\x1f\x7f\\\u202a-\u202e\u2066-\u2069]/.test(p) && !p.startsWith(".axyon-"));
const disk = () => vm.fs9p;
const fmt = n => n<1024 ? n+" B" : Math.ceil(n/1024)+" KiB";
function inventory() {
    const fs = disk(), result=[];
    let size=0;
    function visit(path) {
        for(const item of fs.read_dir("/"+path) || []) {
            const name=path+item;
            if(active && name===active.script) continue;
            if(!valid(name)) throw Error("Nome ou caminho não suportado em /mnt. Renomeie o arquivo.");
            const inode=fs.GetInode(fs.SearchPath("/"+name).id);
            const type=inode.mode & 0xf000;
            if(type!==0x8000 && type!==0x4000) continue;
            const dir=type===0x4000;
            size+=dir?0:inode.size;
            if(result.length>=maxItems || size>maxTotal || (!dir && inode.size>maxFile))
                throw Error("Limite de /mnt atingido. Reduza os arquivos antes de fechar. A cópia anterior foi preservada.");
            result.push({name,dir,size:dir?0:inode.size,mode:inode.mode & 511});
            if(dir) visit(name+"/");
        }
    }
    visit("");
    return result;
}
async function write(path, data, dir=false, mode) {
    if(!valid(path) || data.length>maxFile) throw Error("Use um caminho relativo válido e no máximo "+fmt(maxFile)+".");
    const fs=disk(), parts=path.split("/");
    let parent=0;
    for(let i=0;i<parts.length;i++) {
        const name=parts[i], last=i===parts.length-1;
        let id=fs.Search(parent,name);
        if(id===-1) id=(!last || dir) ? fs.CreateDirectory(name,parent) : await fs.CreateBinaryFile(name,parent,data);
        else if(last && !dir) {
            if((fs.GetInode(id).mode & 0xf000)!==0x8000) throw Error("Escolha outro nome de arquivo.");
            await fs.ChangeSize(id,data.length);
            await fs.Write(id,0,data.length,data);
        }
        const inode=fs.GetInode(id);
        if((!last || dir) && (inode.mode & 0xf000)!==0x4000) throw Error("Caminho inválido.");
        if(last && Number.isInteger(mode)) inode.mode=(inode.mode & ~511)|(mode&511);
        parent=id;
    }
}
async function persist() {
    const snapshot=inventory();
    for(const f of snapshot) if(!f.dir) f.data=base64(await vm.read_file("/"+f.name));
    const data=JSON.stringify(snapshot);
    files=snapshot.filter(f=>!f.dir);
    renderFiles();
    if(bridge) await send("save",data);
    else localStorage.setItem(key,data);
}
async function put(name, data) {
    if(active || !booted) throw Error("Aguarde o Linux ficar disponível.");
    const others=inventory().filter(f=>f.name!==name);
    if(others.length>=maxItems || others.reduce((s,f)=>s+f.size,0)+data.length>maxTotal)
        throw Error("Espaço de /mnt insuficiente.");
    await write(name,data);
    await persist();
}
function renderFiles() {
    const old=$("pick").value;
    $("list").replaceChildren(); $("pick").replaceChildren();
    $("size").textContent=fmt(files.reduce((s,f)=>s+f.size,0));
    for(const f of files) {
        const b=document.createElement("button"), small=document.createElement("small");
        b.textContent=f.name; small.textContent=fmt(f.size); b.append(small);
        b.onclick=()=>openFile(f); $("list").append(b);
        $("pick").add(new Option(f.name,f.name));
    }
    if(files.some(f=>f.name===old)) $("pick").value=old;
    renderSources();
    if(!files.length) $("list").textContent="Pasta vazia. Crie um arquivo ou importe um documento.";
    if(prevPage==="preview") preview();
}
function openFile(f) {
    if(!page("edit")) return;
    editing=f?.name || ""; $("filename").value=editing;
    original=f?.data || "";
    let binary=false, value="";
    try { value=new TextDecoder("utf-8",{fatal:true}).decode(bytes(original)); binary=value.includes("\0"); }
    catch {binary=true}
    $("text").value=binary?"Arquivo binário. Use Exportar para abrir em outro aplicativo.":value;
    $("text").disabled=$("save").disabled=$("show").disabled=$("analyze").disabled=$("testFile").disabled=binary;
    $("filename").disabled=binary;
    if(!f) $("filename").focus();
}
function preview() {
    $("chart").hidden=true;
    const f=files.find(x=>x.name===$("pick").value);
    $("open").disabled=!f;
    const text=f?dec.decode(bytes(f.data)):"Crie um arquivo ou toque em Gerar relatório no Terminal.";
    const escape = s => s.replaceAll("&","&amp;").replaceAll("<","&lt;").replaceAll(">","&gt;");
    let html="<pre>"+escape(text)+"</pre>";
    if(f && /\.html?$/i.test(f.name)) {
        // Render a passive document. No iframe, links, scripts, form submission or native bridge.
        const template=document.createElement("template");
        template.innerHTML=text;
        const tags=new Set("H1 H2 H3 H4 P PRE STRONG EM UL OL LI BR HR TABLE THEAD TBODY TR TH TD DIV SPAN B I CODE BLOCKQUOTE SMALL".split(" "));
        for(const e of template.content.querySelectorAll("*")) {
            if(!tags.has(e.tagName) || e.namespaceURI!=="http://www.w3.org/1999/xhtml") e.remove();
            else for(const a of Array.from(e.attributes)) e.removeAttribute(a.name);
        }
        html=template.innerHTML;
    } else if(f && /\.csv$/i.test(f.name)) {
        const rows=csvRows(text);
        drawChart(rows);
        html="<table>"+rows.map((row,i)=>{
            const t=i?"td":"th";
            return "<tr>"+row.map(c=>"<"+t+">"+escape(c)+"</"+t+">").join("")+"</tr>";
        }).join("")+"</table>";
    }
    $("frame").srcdoc='<!doctype html><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="default-src \'none\';style-src \'unsafe-inline\'"><style>body{padding:12px;font:15px/1.55 system-ui;color:#211d39;overflow-wrap:anywhere}h1{font-size:24px;color:#5532a2}h2{font-size:17px}pre{white-space:pre-wrap}th,td{text-align:left;padding:9px;border-bottom:1px solid #e4e0f2}th{background:#eeeafe}table{border-collapse:collapse;width:100%}</style>'+html;
}
function row(cmd) {
    const el=document.createElement("article"), b=document.createElement("button");
    b.className="cmd"; b.textContent=cmd; b.onclick=()=>fill(cmd);
    const output=document.createElement("pre"), exit=document.createElement("div");
    el.append(b,output,exit);
    const root=$("terminal");
    if(root.children.length>=30) root.firstChild.remove();
    root.append(el); root.scrollTop=root.scrollHeight;
    return {output,exit};
}
function controls() {
    $("go").disabled=!booted || !!active;
    $("go").hidden=!!active;
    $("halt").hidden=!active;
    $("command").disabled=!!active;
    for(const b of document.querySelectorAll("#shortcuts button, #files .row button")) b.disabled=!!active || !booted;
    drawTask();
}
function ready() {
    status("Em execução · x86 · 96 MiB",true);
    controls();
}
const clean = s => s.replace(/\x1b\[[0-9;?]*[a-zA-Z]/g,"").replace(/[\x00-\x08\x0b-\x1f\x7f]/g,"");
function output(b) {
    const a=active;
    if(!a) {
        if(!booted) {
            bootText=(bootText+String.fromCharCode(b)).slice(-180);
            if(!initialized && bootText.endsWith("~% ")) {
                initialized=true;
                setTimeout(()=>init().catch(e=>{status("Falha na inicialização");err(e)}),20);
            }
        }
        return;
    }
    if(a.finishing) return;
    if(b===30) { a.marker=""; a.collect=true; return; }
    if(a.collect) {
        if(b===31) {
            if(a.marker.startsWith(a.id+":")) {
                a.finishing=true;
                void finish(a,Number(a.marker.slice(a.id.length+1)));
            }
            a.collect=false;
        } else if(a.marker.length<64) a.marker+=String.fromCharCode(b);
        else a.collect=false;
        return;
    }
    if(a.buf.length<32768) a.buf.push(b);
    else a.short=true;
    if(!a.paint) a.paint=setTimeout(()=>{a.paint=null;paint(a)},140);
}
function paint(a) {
    a.output.textContent=clean(dec.decode(new Uint8Array(a.buf))).trim()+(a.short?"\n[saída limitada a 32 KiB]":"");
    $("terminal").scrollTop=$("terminal").scrollHeight;
}
async function finish(a,code) {
    clearTimeout(a.timer); clearTimeout(a.paint); clearTimeout(abortTimer);
    paint(a);
    a.exit.className=code===0?"exit":"exit fail";
    a.exit.textContent=(code===0?"✓ Concluído":"Saída "+code)+" · "+((performance.now()-a.start)/1000).toFixed(2)+" s";
    const fs=disk(), slot=fs.Search(0,a.script);
    if(slot>=0) fs.Unlink(0,a.script);
    let warning="";
    try { await persist() } catch(e) { warning="Falha ao salvar. "+(e.message||e); fail(warning); }
    active=null; ready();
    $("terminal").scrollTop=$("terminal").scrollHeight;
    a.done({code,output:a.output.textContent,warning});
}
function stop() {
    if(!active || active.finishing) return;
    vm.serial0_send("\x03");
    clearTimeout(abortTimer);
    const a=active;
    abortTimer=setTimeout(async()=>{
        if(active!==a || a.finishing) return;
        a.finishing=true; clearTimeout(a.timer);
        await vm.stop();
        booted=false; active=null; controls(); status("Interrompido · reinicie pelo ⓘ");
        a.done({error:"Comando interrompido. Reinicie o Linux."});
    },1500);
}
async function run(cmd) {
    if(!booted || active || frozen || !cmd.trim() || cmd.length>12000 || cmd.includes("\0"))
        return {error:"Linux ocupado, comando vazio ou inválido."};
    if(dirty) return {error:"Salve o editor antes de executar."};
    fail("");
    const id=nonce(), script=".axyon-"+id;
    const a=active={id,script,buf:[],start:performance.now(),...row(cmd)};
    controls(); status("Executando em /mnt…");
    try {
        await vm.create_file("/"+script,enc.encode(cmd+"\n"));
        return await new Promise(done=>{
            a.done=done;
            a.timer=setTimeout(stop,25000);
            vm.serial0_send("sh /mnt/"+script+" </dev/null; printf '\\036"+id+":%d\\037' $?\n");
        });
    } catch(e) { active=null; ready(); return {error:String(e)}; }
}
async function init() {
    clearTimeout(bootTimer);
    // Wait for a serial acknowledgement so the setup line cannot leak into the first command.
    bootText="";
    // Install in the ephemeral guest before mounting any user data. No native iOS execution.
    const tools={musl:"/lib/ld-musl-i386.so.1",ffi:"/lib/libffi.so.8",mpy:"/bin/micropython",qjs:"/bin/qjs"};
    const install=[];
    for(const [key,path] of Object.entries(tools)){
        await vm.create_file("/.axyon-"+key,bytes(images[key]));
        install.push("cp .axyon-"+key+" "+path);
    }
    install.push("chmod 755 /lib/ld-musl-i386.so.1 /bin/micropython /bin/qjs","rm .axyon-musl .axyon-ffi .axyon-mpy .axyon-qjs");
    vm.serial0_send("stty -echo; export PS1='' TERM=dumb; cd /mnt && "+install.join(" && ")+" && printf '\\036OK\\037'\n");
    for(let i=0;i<500 && !bootText.includes("\x1eOK\x1f");i++) await new Promise(r=>setTimeout(r,50));
    if(!bootText.includes("\x1eOK\x1f")) throw Error("O shell não respondeu. Reinicie pelo ⓘ.");
    for(const f of initial) await write(f.name, bytes(f.data||""),f.dir,f.mode);
    initial=[];
    booted=true;
    const res=await run("uname -sr; busybox | head -1; pwd");
    if(res.code!==0 || !res.output.includes("Linux 6.8")) throw Error("O kernel não respondeu como esperado.");
    send("ready",res.output);
}
function launch(data) {
    if(vm) return;
    try {
        initial=JSON.parse(data || "[]");
        if(!Array.isArray(initial)) throw Error("Disco inválido.");
        const wasm_fn=async imports=>{
            let module;
            try {module=await WebAssembly.instantiate(bytes(images.wasm),imports)}
            catch {module=await WebAssembly.instantiate(bytes(images.fallback),imports)}
            return module.instance.exports;
        };
        const blob=s=>({buffer:bytes(s).buffer});
        status("Iniciando Linux · x86 · 96 MiB");
        controls();
        bootTimer=setTimeout(()=>{if(!booted)status("Sem resposta · reinicie pelo ⓘ")},75000);
        vm=new V86({wasm_fn,bios:blob(images.bios),vga_bios:blob(images.vga),bzimage:blob(images.linux),
            memory_size:96<<20,filesystem:{},cmdline:"tsc=reliable random.trust_cpu=on",
            autostart:true,disable_keyboard:true,disable_mouse:true,disable_speaker:true});
        vm.add_listener("serial0-output-byte",output);
    } catch(e) {status("Falha ao abrir o Linux");err(e)}
}
function fill(text) {
    $("command").value=text; $("command").style.height="auto";
    $("command").style.height=Math.min(125,$("command").scrollHeight+2)+"px";
}
async function submit() {
    const cmd=$("command").value;
    if(!cmd.trim() || active || !booted) return;
    fill("");
    const res=await run(cmd);
    if(res.error) fail(res.error);
}
$("run").onsubmit=e=>{e.preventDefault();void submit()};
$("command").oninput=()=>{const c=$("command");c.style.height="auto";c.style.height=Math.min(125,c.scrollHeight+2)+"px"};
$("command").onkeydown=e=>{if(e.key==="Enter"&&!e.shiftKey&&!e.isComposing){e.preventDefault();void submit()}};
$("halt").onclick=stop;
$("clear").onclick=()=>$("terminal").replaceChildren();
for(const b of document.querySelectorAll("nav button")) b.onclick=()=>page(b.dataset.page);
for(const b of document.querySelectorAll("[data-command]")) b.onclick=()=>{fill(b.dataset.command);void submit()};
$("report").onclick=async()=>{
    const name="sistema-"+Date.now()+".html";
    const res=await run("{ echo '<h1>Linux no iPhone</h1><h2>Kernel</h2>'; uname -srm; echo '<h2>Memória</h2>'; free -m | awk '/^Mem:/ {print $2, \"MiB totais ·\", $3, \"MiB usados ·\", $4, \"MiB livres\"}'; echo '<h2>Espaço de trabalho</h2>'; pwd; } > "+name);
    if(res.code===0 && !res.warning) { $("pick").value=name; page("preview"); }
    if(res.error) fail(res.error);
};
$("info").onclick=()=>$("about").showModal();
$("close").onclick=()=>$("about").close();
$("restart").onclick=()=>{if(confirm("Reiniciar e recuperar a última cópia salva de /mnt?"))location.reload()};
$("new").onclick=()=>openFile();
$("upload").onclick=()=>bridge?send("import"):$("file").click();
async function receive(name,data) {
    if(!valid(name) || data.length>4*Math.ceil(maxFile/3)) throw Error("Nome inválido ou arquivo acima de "+fmt(maxFile)+".");
    if(dirty) throw Error("Salve o editor antes de importar.");
    if(files.some(f=>f.name===name) && !confirm("Substituir "+name+"?")) return;
    await put(name,bytes(data)); page("files"); fail("");
}
$("file").onchange=async()=>{
    try {
        const f=$("file").files[0];
        if(!f) return;
        if(f.size>maxFile) throw Error("Arquivo acima de 1 MiB.");
        await receive(f.name,base64(new Uint8Array(await f.arrayBuffer())));
    } catch(e) {err(e)} finally {$("file").value=""}
};
$("back").onclick=()=>page("files");
$("open").onclick=()=>openFile(files.find(f=>f.name===$("pick").value));
$("pick").onchange=preview;
$("text").oninput=$("filename").oninput=()=>{dirty=true};
$("save").onclick=async()=>{
    try {
        const name=$("filename").value.trim();
        if(files.some(f=>f.name===name && (name!==editing || f.data!==original)) && !confirm("Substituir "+name+"?")) return;
        await put(name,enc.encode($("text").value)); dirty=false; $("pick").value=name; page("files");fail("");
    } catch(e) {err(e)}
};
$("show").onclick=async()=>{await $("save").onclick(); if(prevPage==="files")page("preview")};
$("testFile").onclick=async()=>{
    const name=$("filename").value.trim();
    const interpreter=new Map([["py","micropython"],["js","qjs"],["lua","lua"],["sh","sh"]]).get(name.split(".").pop().toLowerCase());
    if(!interpreter)return fail("Dê ao arquivo uma extensão .py, .js, .lua ou .sh.");
    await $("save").onclick();
    if(prevPage==="files" && page("shell"))fill(interpreter+" './"+name.replaceAll("'","'\\''")+"'");
};
$("export").onclick=()=>{
    const name=$("filename").value.trim().split("/").pop() || "nota.txt";
    const data=$("text").disabled?original:base64(enc.encode($("text").value));
    if(bridge) send("export",{name,data});
    else {
        const a=document.createElement("a");
        a.href=URL.createObjectURL(new Blob([bytes(data)])); a.download=name; a.click();
        setTimeout(()=>URL.revokeObjectURL(a.href),30000);
    }
};
$("analyze").onclick=async()=>{
    const text=$("text").value, name=$("filename").value;
    await $("save").onclick();
    if(prevPage!=="files")return;
    sources=[];context=text.slice(0,3800);
    $("context").textContent="Trecho de "+name+" · toque para remover ×";
    $("question").value="Resuma este documento em português.";
    page("brain");
};
$("context").onclick=()=>{sources=[];context="";$("context").textContent=""};
function ask(mode) {
    if(ticket) return fail("Aguarde a tarefa local.");
    if(pendingAI || !$("question").value.trim() || !bridge) return;
    pendingAI=true;drawTask();
    usedSources=sources.slice();
    $("review").hidden=true; $("saveAnswer").hidden=true; $("cancel").hidden=false;
    $("answer").textContent="Pensando neste iPhone…";
    send("ask",{mode,question:$("question").value,context});
}
$("ask").onclick=()=>ask("answer");
$("suggest").onclick=()=>ask("command");
$("cancel").onclick=()=>send("cancel");
$("review").onclick=()=>{if(page("shell")) fill(suggestion)};
function reply(text,isCommand,token="",failed=false) {
    if(token) return stepReply(token,text,failed);
    pendingAI=false; $("cancel").hidden=true;drawTask();
    $("saveAnswer").hidden=failed || !text;
    $("answer").textContent=text;
    suggestion=text.replace(/^ *\x60\x60\x60[^\n]*\n?/,"").replace(/\x60\x60\x60\s*$/,"").trim();
    $("review").hidden=!isCommand || !suggestion;
}
function model(name) {
    agentName=name;
    drawTask();
    $("model").textContent=name || "Selecione um modelo";
    $("ask").disabled=$("suggest").disabled=!name;
    $("advice").textContent=name?"Só neste aparelho. Sugestões ficam no editor até você executar.":"No AXYON, abra Cérebro local e selecione um modelo instalado.";
}
/* task module */
/* genesis module */
window.linux={launch,run,receive,reply,model,stop,page,history:loadHistory,protectedRun,report:()=>$("report").onclick(),
    enter:()=>page("genesis"), leave:()=>prevPage==="genesis"?page("shell"):true,
    suspend:async()=>{if(vm && !active && booted){frozen=true;await vm.stop()}},
    resume:()=>{if(frozen){frozen=false;vm.run()}}};
window.addEventListener("unhandledrejection",e=>err(e.reason));
window.addEventListener("error",e=>fail(e.message));
controls(); model("");
if(bridge) send("loaded");
else {
    try{loadHistory(localStorage.getItem(key+".job"),Number(localStorage.getItem(key+".time")));launch(localStorage.getItem(key))}
    catch(e){err(e)}
}
})();
