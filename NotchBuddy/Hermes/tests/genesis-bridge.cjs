/* UI protocol regression. Native storage and PDF generation are separately exercised in simulator.sh. */
const {webkit}=require(process.env.PLAYWRIGHT_PATH||"playwright");
const path=require("node:path"),{pathToFileURL}=require("node:url"),assert=require("node:assert/strict");
(async()=>{
 const browser=await webkit.launch();
 try {
  const p=await browser.newPage({viewport:{width:390,height:680}});
  const messages=[],errors=[],requests=[];
  let data=null,version=0;
  p.on("pageerror",e=>errors.push(e.message));
  p.setDefaultTimeout(20000);
  await p.route(/^https?:/,r=>{requests.push(r.request().url());return r.abort()});
  await p.exposeFunction("native",async({kind,value})=>{
   if(kind!=="genesis")return true;
   messages.push(value);
   switch(value.op){
    case "load":return JSON.stringify({data,version:String(version)});
    case "commit":assert.equal(value.version,String(version));data=JSON.parse(value.json);return String(++version);
    case "context":return JSON.stringify([{title:"Sala",text:"Portas 2",ref:"room-test"}]);
    case "ask":return value.title.startsWith("Crie um formulário")?
     JSON.stringify({name:"Projeto local",fields:["Cliente","Local"],stages:["Visita","Entrega"]}):"Parecer "+messages.length;
    case "hermes":return "ok";
    default:throw Error("Unexpected action "+value.op);
   }
  });
  await p.addInitScript(()=>{
   if(window!==window.top)return;
   window.webkit={messageHandlers:{linux:{postMessage:async message=>{
    if(message.kind==="loaded"){linux.model("Modelo de teste");return true}
    return window.native(message);
   }}}};
  });
  await p.goto(pathToFileURL(path.resolve(__dirname,"../build/LinuxDesktop/desktop.html")).href);
  p.on("dialog",d=>d.accept());
  const click=s=>p.click("#"+s),name=s=>p.getByRole("button",{name:s,exact:true}).click();
  await click("hub");await click("gCreate");await p.fill("#gGoal","Visita de análise");
  await name("Sugerir estrutura");
  await p.waitForFunction(()=>document.querySelector("#gName").value==="Projeto local");
  await click("gBuild");await click("gNew");await p.fill("#gValue0","Cliente A");
  await p.fill("#gNotes","privado");await click("gSubmit");await click("gSources");
  await name("Ambientes");await name("Anexar");
  await p.getByText("Anexos · 1",{exact:true}).waitFor();
  await name("‹ Voltar");await click("gTeam");await name("Rodada completa");
  await p.waitForFunction(()=>document.querySelectorAll("#gBody pre").length===3);
  const asks=messages.filter(x=>x.op==="ask");
  assert.equal(asks.length,4);
  assert.match(asks[1].context,/Portas 2/);
  assert.match(asks[2].context,/Parecer \d/);
  assert.ok(!messages.some(x=>x.op==="hermes"));
  await name("‹ Voltar");await name("Rascunho no Hermes");
  await p.getByText("Volte ao Chat para revisar o rascunho.").waitFor();
  const draft=messages.find(x=>x.op==="hermes");
  assert.match(draft.text,/Cliente A/);assert.doesNotMatch(draft.text,/privado|Portas/);
  assert.deepEqual(errors,[]);assert.deepEqual(requests,[]);
  console.log("Declarative generation, room evidence, sequential review and draft privacy passed with test model");
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
