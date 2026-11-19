const { test } = require("node:test");
const assert = require("node:assert/strict");
const { requestGitHub } = require("./build-version");

test("retry transient GitHub connections while preserving collision responses", async (t) => {
  const original = global.fetch;
  t.after(() => { global.fetch = original; });
  let calls = 0;
  const collision = { status: 422 };
  global.fetch = async () => {
    calls++;
    if (calls < 3) throw new TypeError("fetch failed");
    return collision;
  };
  assert.equal(await requestGitHub("https://api.github.com", { method: "POST" }), collision);
  assert.equal(calls, 3);
  calls = 0;
  global.fetch = async () => { calls++; return { status: 403 }; };
  assert.equal((await requestGitHub("https://api.github.com", {})).status, 403);
  assert.equal(calls, 1);
  calls = 0;
  global.fetch = async () => { calls++; throw new TypeError("fetch failed"); };
  await assert.rejects(requestGitHub("https://api.github.com", {}), /after 3 attempts/);
  assert.equal(calls, 3);
});
