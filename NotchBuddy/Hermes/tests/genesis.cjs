const {webkit,chromium}=require(process.env.PLAYWRIGHT_PATH||"playwright");
const path=require("node:path"),{pathToFileURL}=require("node:url"),assert=require("node:assert/strict");
(async()=>{
 const b=await (process.argv.includes("--webkit")?webkit:chromium).launch();
 try{
 const p=await b.newPage({viewport:{width:393,height:675},deviceScaleFactor:2});
 const errors=[],external=[];
 p.on("pageerror",e=>{console.log(e.message);errors.push(e.message)});
 await p.route(/^https?:/,r=>{external.push(r.request().url());return r.abort()});
 p.setDefaultTimeout(9000);
 const click=s=>p.click("#"+s),name=s=>p.getByRole("button",{name:s,exact:true}).click();
 const snap=async s=>{if(process.env.SCREEN_DIR)await p.screenshot({path:path.join(process.env.SCREEN_DIR,s+".png")})};
 await p.goto(pathToFileURL(path.resolve(__dirname,"../build/LinuxDesktop/desktop.html")).href);
 await click("hub");await p.waitForSelector("#gCreate");await snap("home");
 await click("gCreate");
 assert.equal(await p.locator("#gBody option").count(),30);
 await click("gBuild");await click("gNew");
 await p.fill("#gValue0","Ateliê Aurora");await p.fill("#gValue1","Split 12.000 BTU");
 await p.fill("#gNotes","Valor reservado para a equipe");
 await p.fill(".gDesc","Higienização");await p.fill(".gQty","2");await p.fill(".gPrice","250,50");await p.fill("#gCost","170,50");
 await click("gSubmit");await p.waitForSelector("#gAdvance");await snap("detail");
 assert.match(await p.innerText("#gBody"),/330,50/);
 await click("gAdvance");await p.waitForSelector("#gAdvance");
 await click("gScenario");await snap("scenario");
 assert.match(await p.innerText(".gChart"),/31\.728,00/);
 await name("‹ Voltar");await click("gProposal");
 const doc=await p.inputValue("#gDocument");assert.match(doc,/501,00/);assert.doesNotMatch(doc,/reservado|170,50/);
 await p.reload();await click("hub");await p.locator(".gTile").filter({hasText:"Climatização"}).first().click();
 await p.locator(".gTile").filter({hasText:"Ateliê Aurora"}).click();
 await name("Versões · 1");p.once("dialog",d=>d.accept());await name("Restaurar versão");
 assert.match(await p.innerText("#gAdvance"),/Orçamento/);
 await click("gHome");await name("Busca");await p.fill("#gSearch","atelie");
 assert.equal(await p.locator(".gTile").count(),1);
 assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth),393);
 assert.deepEqual(errors,[]);assert.deepEqual(external,[]);
 console.log("30 schemas, money, proposal redaction, forecast, stage, reload, restore, local search and network isolation OK");
 }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
