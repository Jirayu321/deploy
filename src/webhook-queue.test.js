const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const vm = require('node:vm');
const crypto = require('node:crypto');
const source = fs.readFileSync(require.resolve('./server'), 'utf8')
  .replace('loadDotEnv(path.resolve(process.cwd(), ".env"));', '')
  .split('main().catch')[0];
const sha = 'a'.repeat(40), newer = 'b'.repeat(40);
function fixture(t, secret = 'test-secret') {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'deploy-webhook-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  const projects = ['uat', 'prod'].map(environment => ({ id: environment, environment, branch: environment, repo: 'https://github.com/test/app.git', image: 'test/app', service: environment }));
  projects.push({ ...projects[0], id: 'off', autoDeploy: { enabled: false } });
  const config = path.join(dir, 'config.json');
  fs.writeFileSync(config, JSON.stringify({ projects }));
  const ctx = vm.createContext({ require, process: { ...process, env: { DATA_DIR: dir, DEPLOY_CONFIG: config, WEBHOOK_SECRET: secret, ADMIN_TOKEN: 'admin', DISCORD_DEPLOY_NOTIFICATIONS: 'false' } }, console, Buffer, URL, AbortController, setTimeout, clearTimeout, setInterval, clearInterval });
  vm.runInContext(source + `\nconst realProcessQueue = processQueue; processQueue = async () => {}; capture = async () => "${sha}\\trefs/heads/uat";`, ctx);
  const run = code => vm.runInContext(code, ctx);
  function request(branch = 'uat', commit = sha, extra = {}) {
    const raw = Buffer.from(JSON.stringify({ ref: `refs/heads/${branch}`, after: commit, repository: { clone_url: projects[0].repo }, ...extra }));
    return { headers: { 'x-github-event': 'push', 'x-hub-signature-256': `sha256=${crypto.createHmac('sha256', 'test-secret').update(raw).digest('hex')}` }, async *[Symbol.asyncIterator]() { yield raw; } };
  }
  async function call(req, handler = 'handleGitHubWebhook') {
    const res = { writeHead(code) { this.code = code; }, end(body) { this.body = JSON.parse(body); } };
    ctx.req = req; ctx.res = res;
    await run(`${handler}(req, res)`);
    return res;
  }
  return { dir, projects, config, ctx, run, request, call };
}

test('signed UAT push queues automatically; redelivery does not duplicate', async t => {
  const f = fixture(t);
  assert.equal((await f.call(f.request())).code, 202);
  assert.equal((await f.call(f.request())).body.queued, 1);
  assert.equal(f.run('state.queue.length'), 1);
  assert.equal(f.run('state.queue[0].status'), 'queued');
  assert.equal(f.run('state.queue[0].commit'), sha);
  assert.equal(f.run('state.queue[0].trigger'), 'webhook');
});
test('missing secret rejects, invalid signature rejects', async t => {
  const f = fixture(t, '');
  assert.equal((await f.call(f.request())).code, 503);
  const g = fixture(t);
  const req = g.request(); req.headers['x-hub-signature-256'] = 'bad';
  assert.equal((await g.call(req)).code, 401);
  assert.equal(g.run('state.queue.length'), 0);
});
test('PRD awaits authenticated approval of the exact commit', async t => {
  const f = fixture(t);
  await f.call(f.request('prod'));
  const job = f.run('state.queue[0]');
  assert.equal(job.status, 'pending_approval');
  const req = { url: `/api/jobs/${job.id}/approve`, method: 'POST', headers: {} };
  assert.equal((await f.call(req, 'router')).code, 401);
  req.headers.authorization = 'Bearer admin';
  assert.equal((await f.call(req, 'router')).code, 200);
  assert.equal(job.status, 'queued');
  assert.equal(job.commit, sha);
  assert.equal((await f.call(req, 'router')).code, 409);
});
test('new push supersedes old approval; obsolete approval cannot run', async t => {
  const f = fixture(t);
  await f.call(f.request('prod'));
  const old = f.run('state.queue[0].id');
  f.run(`capture = async () => '${newer}\\trefs/heads/prod'`);
  await f.call(f.request('prod', newer));
  assert.equal(f.run('state.queue.length'), 1);
  assert.equal(f.run('state.queue[0].status'), 'pending_approval');
  assert.equal(f.run('state.jobs[1].status'), 'superseded');
  assert.equal((await f.call({ method: 'POST', url: `/api/jobs/${old}/approve`, headers: { authorization: 'Bearer admin' } }, 'router')).code, 409);
  assert.equal((await f.call(f.request('prod'))).body.ignored, true);
});
test('queue survives restart, interrupted deployment requires review', async t => {
  const f = fixture(t);
  await f.call(f.request());
  await f.call(f.request('prod'));
  f.run('state.queue[0].status = "running"; persistQueue(); state.queue = []; state.jobs = []; restoreQueue();');
  assert.equal(f.run('state.queue.length'), 2);
  assert.equal(f.run('state.queue.every(job => job.status === "pending_approval")'), true);
  await f.call(f.request('prod'));
  assert.equal(f.run('state.queue.length'), 2);
});
test('tags and deleted branches are ignored; disabled automation is skipped', async t => {
  const f = fixture(t);
  assert.equal((await f.call(f.request('uat', sha, { deleted: true }))).body.ignored, true);
  assert.equal((await f.call(f.request('uat', sha, { ref: 'refs/tags/v1' }))).body.ignored, true);
  await f.call(f.request());
  assert.equal(f.run('state.queue.some(job => job.projectId === "off")'), false);
});
test('worker skips approval jobs and cancellation is durable', async t => {
  const f = fixture(t);
  await f.call(f.request('prod'));
  await f.call(f.request());
  f.run('runDeploy = async job => { job.status = "success"; refreshJobSummary(job); };');
  await f.run('realProcessQueue()');
  assert.equal(f.run('state.queue.length'), 1);
  assert.equal(f.run('state.queue[0].projectId'), 'prod');
  const id = f.run('state.queue[0].id');
  await f.call({ method: 'POST', url: `/api/jobs/${id}/cancel`, headers: { authorization: 'Bearer admin' } }, 'router');
  f.run('restoreQueue()');
  assert.equal(f.run('state.queue.length'), 0);
});
test('cron applies same UAT/PRD approval policy even with legacy allowProd', async t => {
  const f = fixture(t);
  f.projects[1].autoDeploy = { enabled: true, allowProd: true };
  fs.writeFileSync(f.config, JSON.stringify({ projects: f.projects }));
  f.run(`checkUpdates = async () => ['uat','prod','off'].map(projectId => ({ projectId, updateAvailable: true, remote: { commit: '${sha}' } }));`);
  await f.run('runCronCheck()');
  assert.equal(f.run('state.queue.find(job => job.projectId === "prod").status'), 'pending_approval');
  assert.equal(f.run('state.queue.find(job => job.projectId === "uat").status'), 'queued');
  assert.equal(f.run('state.queue.length'), 2);
});
for (const scenario of ['exact', 'dirty', 'mismatch']) {
  test(`pinned checkout: ${scenario}`, async t => {
    const f = fixture(t);
    const localPath = path.join(f.dir, 'repo');
    fs.mkdirSync(path.join(localPath, '.git'), { recursive: true });
    f.ctx.project = { ...f.projects[0], localPath, pullBeforeBuild: false };
    f.ctx.commands = [];
    f.ctx.expected = sha;
    f.ctx.scenario = scenario;
    f.run(`capture = async (command, args) => args[0] === 'status' ? (scenario === 'dirty' ? ' M app.js' : '') : scenario === 'mismatch' ? '${newer}' : expected;
      run = async (command, args) => { commands.push([command, ...args]); if (command === 'docker') throw new Error('stop before Docker'); };
      const pinnedJob = makeJob(project, { trigger: 'webhook', after: expected });
      pinnedJob.controller = new AbortController();`);
    await f.run('runDeploy(pinnedJob)');
    // Wait for the log stream to close before removing the temporary directory on Windows.
    await new Promise(resolve => setTimeout(resolve, 30));
    const commands = JSON.parse(JSON.stringify(f.ctx.commands));
    if (scenario === 'dirty') {
      assert.match(f.run('pinnedJob.error'), /clean source/);
      assert.deepEqual(commands, []);
    } else {
      assert.deepEqual(commands.slice(0, 2), [['git','fetch','origin',sha], ['git','checkout','--detach',sha]]);
      if (scenario === 'mismatch') {
        assert.match(f.run('pinnedJob.error'), /does not match/);
        assert.equal(commands.some(command => command[0] === 'docker'), false);
      } else {
        assert.equal(commands[2][0], 'docker');
        assert.match(f.run('pinnedJob.imageTag'), /aaaaaaaaaaaa$/);
      }
    }
  });
}
test('returning branch to deployed SHA removes obsolete waiting job', async t => {
  const f = fixture(t);
  await f.call(f.request('prod'));
  f.run('state.queue[0].status = "success"; refreshJobSummary(state.queue[0]); state.queue = [];');
  await f.run(`enqueueDeploy('prod', { trigger: 'webhook', after: '${newer}' })`);
  await f.run(`enqueueDeploy('prod', { trigger: 'webhook', after: '${sha}' })`);
  assert.equal(f.run('state.queue.length'), 0);
  await f.run(`enqueueDeploy('prod', { trigger: 'webhook', after: '${newer}' })`);
  f.run('state.queue[0].status = "success"; refreshJobSummary(state.queue[0]); state.queue = [];');
  await f.run(`enqueueDeploy('prod', { trigger: 'webhook', after: '${sha}' })`);
  assert.equal(f.run('state.queue[0].status'), 'pending_approval');
});
test('local manager runs Docker and health checks locally; SSH remains explicit', async t => {
  const f = fixture(t);
  f.ctx.commands = [];
  f.run('run = async (...args) => commands.push(args); capture = async (...args) => { commands.push(args); return "ok"; }; env.deployTarget = "local";');
  await f.run('runRemoteCommand("docker service ls", { timeoutMs: 1000 })');
  assert.equal(await f.run('captureRemoteCommand("docker info")'), 'ok');
  assert.deepEqual(JSON.parse(JSON.stringify(f.ctx.commands[0].slice(0, 2))), ['bash', ['-lc', 'docker service ls']]);
  f.run('env.deployTarget = "ssh"; env.sshHost = "";');
  assert.throws(() => f.run('runRemoteCommand("docker info")'), /DEPLOY_HOST/);
});
