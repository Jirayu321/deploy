function serviceUpdateComplete(status, tasks, expectedImage) {
  const image = (value) => value.split("@sha256:")[0];
  if (image(status.image) !== expectedImage) throw new Error(`Service image differs from ${expectedImage}`);
  const update = status.update?.State;
  if (update && update !== "updating" && update !== "completed") {
    throw new Error(`Swarm update ${update}: ${status.update.Message || ""}`);
  }
  const expected = status.mode.Replicated?.Replicas ?? tasks.length;
  return update === "completed" && tasks.length === expected && tasks.every((task) =>
    image(task.image) === expectedImage && task.state.startsWith("Running "));
}

module.exports = { serviceUpdateComplete };
