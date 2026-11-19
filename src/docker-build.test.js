const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const { spawn } = require('node:child_process');

const source = fs.readFileSync(require.resolve('./server'), 'utf8');
const runSource = source.slice(source.indexOf('function run('), source.indexOf('function capture('));
const run = vm.runInNewContext(runSource + '\nrun;', {
  spawn, process, setTimeout, clearTimeout, setInterval, clearInterval,
  writeLog() {}, formatCommandForLog() {}
});

for (const code of [0, 7]) {
  test(`build output DONE still waits for client exit code ${code}`, async () => {
    let output = '';
    const client = `
      console.error('#12 unpacking to example:uat done');
      console.error('#12 DONE 16.7s');
      setTimeout(() => { console.log('client finished'); process.exitCode = ${code}; }, 100);
    `;
    const build = run(process.execPath, ['-e', client], {
      completionMarker: 'unpacking to example:uat',
      log: { write(chunk) { output += chunk; } },
      timeoutMs: 5000
    });
    if (code === 0) await build;
    else await assert.rejects(build, /exited with code 7/);
    assert.match(output, /client finished/);
  });
}
