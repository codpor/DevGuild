// Native Android QA through Playwright's Android shell transport.
// UIAutomator supplies control bounds; no app data is cleared.
// Setup: docs/pengujian-android-2026-10-19.md
const fs = require('node:fs');
const path = require('node:path');
const {createRequire} = require('node:module');
const requireTools = createRequire(path.resolve('.dart_tool/android-qa/package.json'));
const {_android} = requireTools('playwright');
const output = path.resolve(process.env.ANDROID_QA_OUTPUT || '.dart_tool/android-qa/artifacts');
fs.mkdirSync(output, {recursive: true});
const allowedPackages = ['com.devguild.devguild', 'com.google.android.documentsui', 'com.android.documentsui'];
const quote = value => "'" + String(value).replaceAll("'", "'\\''") + "'";
const decode = value => value.replace(/&quot;/g, '"').replace(/&apos;/g, "'")
  .replace(/&#10;/g, '\n').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
const pause = ms => new Promise(resolve => setTimeout(resolve, ms));

(async () => {
  const devices = await _android.devices();
  const device = process.env.ANDROID_SERIAL
    ? devices.find(d => d.serial() === process.env.ANDROID_SERIAL)
    : devices.length === 1 ? devices[0] : null;
  if (!device) throw new Error('Pilih satu perangkat dengan ANDROID_SERIAL.');
  console.log(`DEVICE ${device.model()} ${device.serial()}`);
  const shell = async command => (await device.shell(command)).toString();
  let sequence = 0;
  async function snapshot(name, attempt = 0) {
    const result = await shell('uiautomator dump /data/local/tmp/devguild-qa.xml');
    if (!result.includes('dumped')) {
      if (attempt < 2) {
        await pause(700);
        return snapshot(name, attempt + 1);
      }
      throw new Error(result);
    }
    const xml = await shell('cat /data/local/tmp/devguild-qa.xml');
    const nodes = [...xml.matchAll(/<node\b([^>]+)>/g)].map(match =>
      Object.fromEntries([...match[1].matchAll(/([\w-]+)="([^"]*)"/g)]
        .map(attribute => [attribute[1], decode(attribute[2])])));
    if (!nodes.some(node => allowedPackages.includes(node.package))) {
      if (attempt < 2) {
        await pause(700);
        return snapshot(name, attempt + 1);
      }
      throw new Error('DevGuild/pemilih berkas tidak berada di depan; hentikan untuk menjaga aplikasi lain.');
    }
    const isApp = nodes.some(node => node.package === 'com.devguild.devguild');
    if (isApp) fs.writeFileSync(path.join(output, `${name}.xml`), xml);
    const summary = nodes.filter(n => allowedPackages.includes(n.package) &&
      (n.text || n['content-desc'] || n.hint) &&
      (isApp || /devguild-qa|Tampilkan root|Show roots|Show navigation|Download|Unduhan|Recent|Search|Cancel|List view|Cari|Telusuri|Tutup|Batal/i.test([n.text, n['content-desc'], n.hint].join(' ')))).map(n =>
      `${n.class} | ${n.text} | ${n['content-desc']} | ${n.hint} | ${n.bounds}`).join('\n');
    fs.writeFileSync(path.join(output, `${name}.txt`), summary);
    if (!/^\d+-/.test(name) || process.env.ANDROID_QA_VERBOSE === '1') console.log(summary);
    return nodes;
  }
  const matches = (node, selector) => Object.entries(selector).every(([key, value]) => {
    const field = {desc: 'content-desc', clazz: 'class', res: 'resource-id'}[key.replace(/Re$/, '')]
      || key.replace(/Re$/, '');
    return key.endsWith('Re') ? new RegExp(value).test(node[field] || '') : node[field] === value;
  });
  try {
    if (process.env.ANDROID_QA_RESUME !== '1') {
      await shell('am start -W -n com.devguild.devguild/.MainActivity');
      await pause(1500);
    }
    const steps = process.argv[2]
      ? JSON.parse(fs.readFileSync(process.argv[2], 'utf8').replace(/^\uFEFF/, '')) : [];
    if (!Array.isArray(steps) || (process.argv[2] && !steps.length)) throw new Error('Expected a nonempty JSON array of QA steps.');
    for (const step of steps) {
      const name = `${String(++sequence).padStart(2, '0')}-${step.name || step.action}`;
      console.log(`STEP ${name}`);
      if (['tap', 'fill', 'assert'].includes(step.action)) {
        const nodes = await snapshot(name);
        const selector = { ...(!step.selector.package && !step.selector.packageRe ? {package: 'com.devguild.devguild'} : {}), ...step.selector };
        const found = nodes.filter(node => allowedPackages.includes(node.package) && matches(node, selector));
        if (step.action === 'assert') {
          if (step.absent ? found.length !== 0 : found.length === 0) throw new Error(`Assertion failed: ${JSON.stringify(step.selector)}`);
          console.log('PASS ' + (step.name || JSON.stringify(step.selector)));
          continue;
        }
        const node = step.index === undefined ? (found.length === 1 ? found[0] : null) : found[step.index];
        if (!node) throw new Error(`Expected unique control, found ${found.length}: ${JSON.stringify(step.selector)}`);
        const bounds = node.bounds.match(/\d+/g).map(Number);
        await shell(`input tap ${Math.round((bounds[0] + bounds[2]) / 2)} ${Math.round((bounds[1] + bounds[3]) / 2)}`);
        if (step.action === 'fill') {
          if (!/^[\x20-\x7e]+$/.test(step.value) || step.value.includes('%')) throw new Error('QA text must use printable ASCII without %.');
          // Let Flutter/IME establish focus before injecting keyboard events.
          await pause(350);
          if (node.text) {
            const count = node.text.length + 2;
            await shell('input keyevent 123 ' + Array(count).fill('112').join(' ') + ' ' + Array(count).fill('67').join(' '));
            await pause(100);
          }
          await shell('input text ' + quote(step.value.replaceAll(' ', '%s')));
          await pause(350);
          const imeState = await shell('dumpsys input_method');
          if (/\bmInputShown=true\b|\bmIsInputViewShown=true\b/.test(imeState)) {
            await shell('input keyevent 4');
          }
          const updated = await snapshot(name + '-filled');
          if (node.password !== 'true' && !updated.some(n => n.class === 'android.widget.EditText' && n.text === step.value)) {
            throw new Error('Isi field tidak sesuai nilai QA yang diminta.');
          }
        }
      } else if (step.action === 'key') {
        if (!/^[\w]+$/.test(step.key)) throw new Error('Invalid key');
        await shell('input keyevent ' + step.key);
      } else if (step.action === 'shell') {
        console.log(await shell(step.command));
      } else if (step.action === 'swipe') {
        if (!Array.isArray(step.points) || step.points.length !== 4 || !step.points.every(Number.isInteger)) throw new Error('Expected four integer coordinates');
        await shell('input swipe ' + step.points.join(' ') + ' 400');
      } else if (step.action !== 'snapshot') {
        throw new Error(`Unknown action: ${step.action}`);
      }
      await pause(700);
    }
    const name = path.basename(process.argv[2] || 'inspect', '.json');
    const finalNodes = await snapshot(name);
    if (finalNodes.some(node => node.package === 'com.devguild.devguild')) {
      await device.screenshot({path: path.join(output, name + '.png')});
      console.log('SCREENSHOT ' + path.join(output, name + '.png'));
    }
  } finally {
    await device.close();
  }
})().then(() => process.exit(0)).catch(error => {console.error(error.stack); process.exit(1);});
