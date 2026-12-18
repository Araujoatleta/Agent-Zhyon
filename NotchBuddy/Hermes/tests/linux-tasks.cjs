/* Run after Linux/package.py with playwright installed. No remote resources or model needed. */
const {chromium,webkit}=require(process.env.PLAYWRIGHT_PATH||'playwright');
const assert=require('node:assert/strict');
const path=require('node:path');
const {pathToFileURL}=require('node:url');
(async()=>{
 const browser=await (process.argv.includes('--webkit')?webkit:chromium).launch();
 try {
  const p=await browser.newPage({viewport:{width:393,height:685},deviceScaleFactor:2});
  const requests=[],errors=[];
  p.on('pageerror',e=>{errors.push(e.message);console.error(e.message)});
  p.setDefaultTimeout(95000);
  await p.route(/^https?:/,r=>{requests.push(r.request().url());return r.abort()});
  const boot=async()=>{
    await p.waitForSelector(".exit");
    assert.match(await p.innerText('#terminal'),/Linux 6.8/);
    await p.click('[data-page=tasks]');
  };
  await p.goto(pathToFileURL(path.resolve(__dirname,'../build/LinuxDesktop/desktop.html')).href);
  await boot();
  await p.click('#sales');
  await p.click('#approve');
  await p.waitForFunction(()=>document.getElementById('script').value.includes('io.lines'));
  console.log("First stage OK");
  await p.reload();await boot();
  assert.match(await p.inputValue('#script'),/io.lines/);
  await p.click('#approve');
  await p.waitForFunction(()=>document.querySelector("#progress").textContent.includes("Encerrada") || document.querySelector("#progress").textContent.includes("Pausada"));
  console.log(await p.innerText('#job'));
  await p.getByRole("button",{name:/totais.csv/}).click({timeout:5000});
  assert.deepEqual(await p.locator(".barLine strong").allTextContents(),["107","54","35"]);
  await p.click('[data-page=tasks]');
  await p.click('#saveLog');
  await p.waitForSelector("#preview:not([hidden])");
  await p.click('[data-page=tasks]');
  p.once('dialog',d=>d.accept());
  await Promise.all([p.waitForEvent("load"),p.click("#restore")]);
  await boot();
  const result=await p.evaluate(()=>linux.run("ls -A | grep -v '^.axyon-' || true"));
  assert.equal(result.output,"");
  assert.deepEqual(errors,[]);assert.deepEqual(requests,[]);
  console.log("Resume, Lua aggregation, chart, journal, restore and offline execution passed.");
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
