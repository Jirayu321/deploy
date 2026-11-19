const { test } = require("node:test");
const assert = require("node:assert/strict");
const { serviceUpdateComplete } = require("./service-update");

test("only accept completed updates with every requested replica running the image", () => {
  const status = { image: "app:new@sha256:123", update: { State: "completed" }, mode: { Replicated: { Replicas: 1 } } };
  const tasks = [{ image: status.image, state: "Running 5 seconds ago" }];
  assert.equal(serviceUpdateComplete(status, tasks, "app:new"), true);
  assert.equal(serviceUpdateComplete({ ...status, update: { State: "updating" } }, tasks, "app:new"), false);
  assert.equal(serviceUpdateComplete(status, [{ ...tasks[0], state: "Preparing 5 seconds ago" }], "app:new"), false);
  assert.equal(serviceUpdateComplete(status, [{ ...tasks[0], image: "app:old" }], "app:new"), false);
  assert.equal(serviceUpdateComplete(status, [], "app:new"), false);
  assert.equal(serviceUpdateComplete(status, [...tasks, ...tasks], "app:new"), false);
  assert.throws(() => serviceUpdateComplete({ ...status, update: { State: "rollback_completed" } }, tasks, "app:new"), /rollback_completed/);
  assert.throws(() => serviceUpdateComplete({ ...status, image: "app:other" }, tasks, "app:new"), /differs/);
});
