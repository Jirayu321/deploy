const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(require.resolve('./server'), 'utf8');
const functionSource = source.slice(source.indexOf('function formatCommandForLog('), source.indexOf('async function withHealthCheckRetry('));

test('command logs mask secrets embedded in remote service env updates', () => {
  const format = vm.runInNewContext(functionSource + '\nformatCommandForLog;', {
    process: { env: { GOOGLE_CLIENT_SECRET: 'client-secret-value', GOOGLE_REFRESH_TOKEN: 'refresh-token-value' } }
  });
  const result = format('plink', ['-pw', 'ssh-password', "'docker' 'service' 'update' '--env-add' 'GOOGLE_CLIENT_SECRET=client-secret-value' '--env-add' 'GOOGLE_REFRESH_TOKEN=refresh-token-value' 'backend'"]);
  assert.equal(result.includes('client-secret-value'), false);
  assert.equal(result.includes('refresh-token-value'), false);
  assert.equal(result.includes('ssh-password'), false);
  assert.ok(result.includes('GOOGLE_CLIENT_SECRET=***'));
  assert.ok(result.includes('GOOGLE_REFRESH_TOKEN=***'));
  assert.ok(result.endsWith("'backend'"));
});
