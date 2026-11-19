const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const { spawn } = require('node:child_process');
const source = fs.readFileSync(require.resolve('./server'), 'utf8');
const captureSource = source.slice(source.indexOf('function capture('), source.indexOf('function runShell('));
const capture = vm.runInNewContext(captureSource + '\ncapture;', { spawn, process, setTimeout, clearTimeout, writeLog() {}, formatCommandForLog() {} });
test('capture times out a client that never closes, and preserves success and errors', async () => {
  await assert.rejects(capture(process.execPath, ['-e', 'setInterval(()=>{},1000)'], { timeoutMs: 100 }), /timed out/);
  assert.equal(await capture(process.execPath, ['-e', 'process.stdout.write("ok")'], { timeoutMs: 2000 }), 'ok');
  await assert.rejects(capture(process.execPath, ['-e', 'process.exit(3)'], { timeoutMs: 2000 }), /code 3/);
});
