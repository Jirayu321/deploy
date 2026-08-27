const crypto = require("node:crypto");
const fs = require("node:fs");
const fsp = require("node:fs/promises");
const http = require("node:http");
const path = require("node:path");
const { spawn } = require("node:child_process");

loadDotEnv(path.resolve(process.cwd(), ".env"));

const env = {
  host: process.env.HOST || "0.0.0.0",
  port: Number(process.env.PORT || 7010),
  adminToken: process.env.ADMIN_TOKEN || "",
  webhookSecret: process.env.WEBHOOK_SECRET || "",
  deployConfig: path.resolve(process.env.DEPLOY_CONFIG || "./config/deployments.json"),
  dataDir: path.resolve(process.env.DATA_DIR || "./data"),
  publicDir: path.resolve(process.env.PUBLIC_DIR || "./public"),
  logRetention: Number(process.env.LOG_RETENTION || 50),
  discordWebhookUrl: process.env.DISCORD_WEBHOOK_URL || "",
  deployNotifications: process.env.DISCORD_DEPLOY_NOTIFICATIONS !== "false",
  deployBaseUrl: process.env.DEPLOY_BASE_URL || "",
  sshHost: process.env.DEPLOY_HOST || "",
  sshUser: process.env.DEPLOY_USER || "deploy",
  sshPort: process.env.DEPLOY_PORT || "22",
  sshPassword: process.env.DEPLOY_PASSWORD || "",
  sshHostKey: process.env.DEPLOY_SSH_HOSTKEY || "",
  plinkPath: process.env.PLINK_PATH || "C:\\Program Files\\PuTTY\\plink.exe"
};

const state = {
  queue: [],
  running: false,
  jobs: [],
  updates: new Map()
};

const deploymentStateFile = path.join(env.dataDir, "deployments.json");

async function readDeploymentState() {
  try {
    return JSON.parse(await fsp.readFile(deploymentStateFile, "utf8"));
  } catch (error) {
    if (error.code === "ENOENT") return {};
    throw error;
  }
}

async function saveSuccessfulDeployment(job, commit, details = {}) {
  await fsp.mkdir(env.dataDir, { recursive: true });
  const deployments = await readDeploymentState();
  deployments[job.projectId] = {
    commit,
    imageTag: job.imageTag,
    deployedAt: new Date().toISOString(),
    jobId: job.id,
    branch: job.ref,
    commitAuthor: details.commitAuthor || "",
    commitDate: details.commitDate || "",
    commitMessage: details.commitMessage || ""
  };
  const tempFile = `${deploymentStateFile}.tmp`;
  await fsp.writeFile(tempFile, `${JSON.stringify(deployments, null, 2)}\n`, "utf8");
  await fsp.rename(tempFile, deploymentStateFile);
}

function loadDotEnv(file) {
  if (!fs.existsSync(file)) return;
  const lines = fs.readFileSync(file, "utf8").split(/\r?\n/);
  for (const line of lines) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#") || !trimmed.includes("=")) continue;
    const [key, ...parts] = trimmed.split("=");
    if (!process.env[key]) process.env[key] = parts.join("=").trim();
  }
}

function sendJson(res, status, body) {
  res.writeHead(status, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store"
  });
  res.end(JSON.stringify(body, null, 2));
}

function sendText(res, status, body, contentType = "text/plain; charset=utf-8") {
  res.writeHead(status, { "content-type": contentType });
  res.end(body);
}

function requireAuth(req, res) {
  if (!env.adminToken) {
    sendJson(res, 500, { error: "ADMIN_TOKEN is not configured" });
    return false;
  }
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : "";
  if (!safeEqual(token, env.adminToken)) {
    sendJson(res, 401, { error: "unauthorized" });
    return false;
  }
  return true;
}

function safeEqual(a, b) {
  const aa = Buffer.from(String(a));
  const bb = Buffer.from(String(b));
  if (aa.length !== bb.length) return false;
  return crypto.timingSafeEqual(aa, bb);
}

async function readBody(req) {
  const chunks = [];
  for await (const chunk of req) chunks.push(chunk);
  return Buffer.concat(chunks);
}

async function readConfig() {
  const raw = await fsp.readFile(env.deployConfig, "utf8");
  const config = JSON.parse(raw);
  const defaults = config.defaults || {};
  const projects = (config.projects || []).map((project) => ({ ...defaults, ...project }));
  return { ...config, projects };
}

function publicProject(project) {
  const update = state.updates.get(project.id) || null;
  return {
    id: project.id,
    name: project.name,
    group: project.group || "Other",
    environment: project.environment || "prod",
    deploymentMode: project.deploymentMode || "manual",
    localPath: project.localPath || "",
    repo: project.repo || "",
    branch: project.branch,
    image: project.image,
    tagPrefix: project.tagPrefix,
    context: project.context,
    dockerfile: project.dockerfile,
    service: project.service,
    stackFile: project.stackFile,
    stackName: project.stackName,
    healthCheckUrl: project.healthCheckUrl,
    domainHealthCheckUrls: project.domainHealthCheckUrls || [],
    remoteHealthCheckUrls: project.remoteHealthCheckUrls || [],
    healthCheckRetries: project.healthCheckRetries ?? 6,
    healthCheckDelayMs: project.healthCheckDelayMs ?? 5000,
    updateCheck: project.updateCheck || {},
    autoDeploy: project.autoDeploy || {},
    cleanupPolicy: project.cleanupPolicy || {},
    disabled: Boolean(project.disabled),
    disabledReason: project.disabledReason || "",
    update
  };
}

function makeJob(project, options = {}) {
  const now = new Date();
  const id = `${now.toISOString().replace(/[-:.TZ]/g, "")}-${project.id}`;
  const ref = options.ref || project.branch;
  const shortSha = options.after ? String(options.after).slice(0, 12) : "";
  const tag = options.tag || `${project.tagPrefix || project.branch}-${shortSha || id.slice(0, 14)}`;
  const baseImage = (project.image || "").split(":")[0];
  return {
    id,
    projectId: project.id,
    ref,
    imageTag: `${baseImage}:${tag}`,
    status: "queued",
    queuedAt: now.toISOString(),
    startedAt: "",
    finishedAt: "",
    error: "",
    logPath: "",
    project
  };
}

async function enqueueDeploy(projectId, options = {}) {
  const config = await readConfig();
  const project = config.projects.find((item) => item.id === projectId);
  if (!project) throw new Error(`Unknown project: ${projectId}`);
  if (project.disabled) throw new Error(`Project ${project.id} is disabled: ${project.disabledReason || "not ready"}`);
  validateProject(project);
  const job = makeJob(project, options);
  state.queue.push(job);
  state.jobs.unshift(summarizeJob(job));
  state.jobs = state.jobs.slice(0, env.logRetention);
  void notifyDeploy(job, "queued");
  processQueue();
  return summarizeJob(job);
}

function validateProject(project) {
  for (const key of ["id", "branch", "image"]) {
    if (!project[key]) throw new Error(`Project ${project.id || "(missing id)"} missing ${key}`);
  }
  if (!project.localPath && !project.repo) throw new Error(`Project ${project.id} needs localPath or repo`);
  if (!project.service && !(project.stackFile && project.stackName)) {
    throw new Error(`Project ${project.id} needs service or stackFile + stackName`);
  }
}

function summarizeJob(job) {
  return {
    id: job.id,
    projectId: job.projectId,
    ref: job.ref,
    imageTag: job.imageTag,
    status: job.status,
    queuedAt: job.queuedAt,
    startedAt: job.startedAt,
    finishedAt: job.finishedAt,
    error: job.error,
    logPath: job.logPath
  };
}

function refreshJobSummary(job) {
  const index = state.jobs.findIndex((item) => item.id === job.id);
  if (index >= 0) state.jobs[index] = summarizeJob(job);
}

function findJob(id) {
  return state.jobs.find((job) => job.id === id);
}

async function processQueue() {
  if (state.running) return;
  const job = state.queue.shift();
  if (!job) return;
  state.running = true;
  try {
    await runDeploy(job);
  } finally {
    state.running = false;
    processQueue();
  }
}

async function runDeploy(job) {
  const logDir = path.join(env.dataDir, "logs");
  const reposDir = path.join(env.dataDir, "repos");
  await fsp.mkdir(logDir, { recursive: true });
  await fsp.mkdir(reposDir, { recursive: true });

  job.status = "running";
  job.startedAt = new Date().toISOString();
  job.logPath = path.join(logDir, `${job.id}.log`);
  refreshJobSummary(job);
  await notifyDeploy(job, "running");

  const log = fs.createWriteStream(job.logPath, { flags: "a" });
  const repoDir = path.join(reposDir, safePathName(job.project.id));

  try {
    writeLog(log, `Starting deploy ${job.id}`);
    writeLog(log, `Project: ${job.projectId}`);
    writeLog(log, `Image: ${job.imageTag}`);
    writeLog(log, `Ref: ${job.ref}`);

    let sourceDir = repoDir;
    if (job.project.localPath) {
      sourceDir = path.resolve(job.project.localPath);
      if (!fs.existsSync(path.join(sourceDir, ".git"))) throw new Error(`localPath is not a git repo: ${sourceDir}`);
      if (job.project.pullBeforeBuild !== false) {
        writeLog(log, `Fetching & pulling latest commits for ref '${job.ref}' in localPath: ${sourceDir}`);
        if (job.project.repo) {
          await run("git", ["fetch", "origin", job.ref], { cwd: sourceDir, log }).catch((e) => writeLog(log, `Git fetch warning: ${e.message}`));
        } else {
          await run("git", ["fetch", "--all", "--prune"], { cwd: sourceDir, log }).catch((e) => writeLog(log, `Git fetch warning: ${e.message}`));
        }
        await run("git", ["checkout", job.ref], { cwd: sourceDir, log }).catch((e) => writeLog(log, `Git checkout warning: ${e.message}`));
        if (job.project.repo) {
          await run("git", ["pull", "--ff-only", "origin", job.ref], { cwd: sourceDir, log }).catch((e) => writeLog(log, `Git pull warning: ${e.message}`));
        } else {
          await run("git", ["pull", "--ff-only"], { cwd: sourceDir, log }).catch((e) => writeLog(log, `Git pull warning: ${e.message}`));
        }
      }
    } else {
      if (!fs.existsSync(path.join(repoDir, ".git"))) {
        await run("git", ["clone", job.project.repo, repoDir], { log });
      } else if (job.project.pullBeforeBuild !== false) {
        await run("git", ["fetch", "--all", "--prune"], { cwd: repoDir, log });
      }

      await run("git", ["checkout", job.ref], { cwd: repoDir, log });
      if (job.project.pullBeforeBuild !== false) {
        await run("git", ["pull", "--ff-only"], { cwd: repoDir, log });
      }
    }

    const actualSha = (await capture("git", ["rev-parse", "HEAD"], { cwd: sourceDir, log })).trim();
    const shortSha = actualSha.slice(0, 12);
    const baseImage = (job.project.image || "").split(":")[0];
    job.imageTag = `${baseImage}:${job.project.tagPrefix || job.project.branch}-${shortSha}`;
    refreshJobSummary(job);
    writeLog(log, `Commit: ${actualSha}`);
    writeLog(log, `Resolved image: ${job.imageTag}`);

    const contextDir = path.resolve(sourceDir, job.project.context || ".");
    const dockerfile = path.resolve(sourceDir, job.project.dockerfile || "Dockerfile");
    const buildArgs = ["build", "-t", job.imageTag, "-f", dockerfile];
    if (job.project.platform) buildArgs.push("--platform", job.project.platform);
    if (job.project.dockerBuildTarget) buildArgs.push("--target", job.project.dockerBuildTarget);
    for (const arg of job.project.dockerBuildArgs || []) buildArgs.push("--build-arg", expandEnvArg(arg));
    buildArgs.push(contextDir);

    await run("docker", ["version", "--format", "{{.Server.Version}}"], { log, timeoutMs: 15_000, operation: "Docker engine check" });
    await run("docker", buildArgs, {
      log,
      timeoutMs: 20 * 60 * 1000,
      operation: "Docker build",
      completionMarker: `unpacking to ${job.imageTag}`
    });
    await run("docker", ["push", job.imageTag], { log, timeoutMs: 10 * 60 * 1000, operation: "Docker image push" });

    const serviceExists = job.project.service
      ? await captureRemoteCommand(`docker service inspect ${shellQuote(job.project.service)} --format '{{.ID}}'`).then(() => true).catch(() => false)
      : false;

    if (job.project.service) {
      if (!serviceExists) {
        throw new Error(`Swarm service '${job.project.service}' does not exist on remote server. Please check the service name in configuration.`);
      }
      await runRemoteDocker(["service", "update", "--force", "--image", job.imageTag, "--with-registry-auth", job.project.service], { log });
      await runRemoteDocker(["service", "ps", job.project.service, "--format", "{{.Name}} {{.Node}} {{.CurrentState}} {{.Error}}"], { log });
    } else if (job.project.stackFile && job.project.stackName) {
      const stackFile = path.resolve(sourceDir, job.project.stackFile);
      let stackConfig = await fsp.readFile(stackFile, "utf8");
      stackConfig = stackConfig.replace(/\$\{[A-Z][A-Z0-9_]*_IMAGE\}/g, job.imageTag);
      await runRemoteDocker(["stack", "deploy", "-c", "-", "--with-registry-auth", job.project.stackName], {
        log,
        input: stackConfig
      });
    }

    for (const command of job.project.postUpdateCommands || []) {
      await runShell(command, { cwd: repoDir, log });
    }

    const hcRetries = Number(job.project.healthCheckRetries ?? 6);
    const hcDelayMs = Number(job.project.healthCheckDelayMs ?? 5000);
    const softDomainHC = job.project.softDomainHealthCheck !== false;

    for (const url of job.project.domainHealthCheckUrls || []) {
      await withHealthCheckRetry(
        () => run("curl", ["-fsSL", "--connect-timeout", "5", "--max-time", "15", url], { log }),
        url,
        { log, retries: hcRetries, delayMs: hcDelayMs, soft: softDomainHC }
      );
    }
    for (const url of job.project.remoteHealthCheckUrls || []) {
      await withHealthCheckRetry(
        () => runRemoteCommand(`curl -fsSL --connect-timeout 5 --max-time 15 ${shellQuote(url)}`, { log }),
        url,
        { log, retries: hcRetries, delayMs: hcDelayMs, soft: false }
      );
    }
    if (job.project.healthCheckUrl) {
      await withHealthCheckRetry(
        () => run("curl", ["-fsSL", "--connect-timeout", "5", "--max-time", "15", job.project.healthCheckUrl], { log }),
        job.project.healthCheckUrl,
        { log, retries: hcRetries, delayMs: hcDelayMs, soft: softDomainHC }
      );
    }
    const cleanup = job.project.cleanupPolicy || {};
    if (cleanup.localBuilderPrune !== false) {
      await run("docker", ["builder", "prune", "-f", "--filter", `until=${cleanup.builderPruneUntil || "24h"}`], { log });
    }

    let commitAuthor = "";
    let commitDate = "";
    let commitMessage = "";
    const commitLog = (await capture("git", ["log", "-1", "--format=%H%n%an%n%aI%n%s"], { cwd: sourceDir, log }).catch(() => "")).trim();
    if (commitLog) {
      const parts = commitLog.split("\n");
      commitAuthor = parts[1] || "";
      commitDate = parts[2] || "";
      commitMessage = parts.slice(3).join("\n") || "";
    }

    await saveSuccessfulDeployment(job, actualSha, { commitAuthor, commitDate, commitMessage });
    checkProjectUpdate(job.project).then((up) => state.updates.set(job.project.id, up)).catch(() => {});
    job.status = "success";
    writeLog(log, "Deploy finished successfully");
    await notifyDeploy(job, "success", { log });
  } catch (error) {
    job.status = "failed";
    job.error = error.message;
    writeLog(log, `Deploy failed: ${error.message}`);
    await notifyDeploy(job, "failed", { log });
  } finally {
    job.finishedAt = new Date().toISOString();
    refreshJobSummary(job);
    log.end();
  }
}

function safePathName(value) {
  return String(value).replace(/[^a-zA-Z0-9._-]/g, "_");
}

function writeLog(stream, message) {
  if (stream) stream.write(`[${new Date().toISOString()}] ${message}\n`);
}

function formatCommandForLog(command, args) {
  const masked = [];
  for (let i = 0; i < args.length; i += 1) {
    const current = String(args[i]);
    if ((current === "-pw" || current === "--password") && i + 1 < args.length) {
      masked.push(current, "***");
      i += 1;
      continue;
    }
    if (current === "--build-arg" && i + 1 < args.length) {
      const next = String(args[i + 1]);
      const eq = next.indexOf("=");
      const name = eq >= 0 ? next.slice(0, eq) : next;
      masked.push(current, eq >= 0 ? `${name}=***` : "***");
      i += 1;
      continue;
    }
    masked.push(current);
  }
  return `$ ${command} ${masked.join(" ")}`;
}

async function withHealthCheckRetry(fn, label, options = {}) {
  const retries = Number(options.retries ?? 6);
  const delayMs = Number(options.delayMs ?? 5000);
  const log = options.log;
  const isSoft = Boolean(options.soft);

  let lastError;
  for (let attempt = 1; attempt <= retries; attempt++) {
    try {
      await fn();
      if (attempt > 1) {
        writeLog(log, `Health check passed on attempt ${attempt}/${retries} for ${label}`);
      }
      return;
    } catch (error) {
      lastError = error;
      if (attempt < retries) {
        writeLog(log, `Health check attempt ${attempt}/${retries} failed for ${label}: ${error.message}. Retrying in ${Math.round(delayMs / 1000)}s...`);
        await new Promise((resolve) => setTimeout(resolve, delayMs));
      }
    }
  }
  if (isSoft) {
    writeLog(log, `[WARNING] Health check failed for ${label}: ${lastError ? lastError.message : "Timeout"}. Continuing deployment because soft health check is enabled.`);
    return;
  }
  throw lastError;
}

function run(command, args, options = {}) {
  return new Promise((resolve, reject) => {
    writeLog(options.log, formatCommandForLog(command, args));
    const configuredTimeoutMs = Number(options.timeoutMs ?? env.commandTimeoutMs);
    const timeoutMs = Number.isFinite(configuredTimeoutMs) && configuredTimeoutMs > 0 ? configuredTimeoutMs : 15 * 60 * 1000;
    const operation = options.operation || command;
    let settled = false;
    let lastOutputAt = Date.now();
    let outputTail = "";
    const settle = (error) => {
      if (settled) return;
      settled = true;
      clearTimeout(timeout);
      clearInterval(heartbeat);
      if (error) reject(error);
      else resolve();
    };
    const child = spawn(command, args, {
      cwd: options.cwd || process.cwd(),
      env: process.env,
      shell: false
    });
    const onOutput = (data) => {
      lastOutputAt = Date.now();
      const text = data.toString();
      outputTail = (outputTail + text).slice(-16_384);
      if (options.log) options.log.write(data);
      if (options.completionMarker) {
        const markerIndex = outputTail.lastIndexOf(options.completionMarker);
        const complete = markerIndex >= 0 && /#\d+ DONE \d+(?:\.\d+)?s/.test(outputTail.slice(markerIndex));
        if (complete) {
          writeLog(options.log, `${operation} reported completion; ending stalled Docker client.`);
          child.kill();
          settle();
        }
      }
    };
    child.stdout.on("data", onOutput);
    child.stderr.on("data", onOutput);
    if (options.input !== undefined) child.stdin.end(options.input);
    else child.stdin.end();
    const heartbeat = setInterval(() => {
      const silentSeconds = Math.floor((Date.now() - lastOutputAt) / 1000);
      writeLog(options.log, `${operation} is still running (${silentSeconds}s since last output)`);
    }, 30_000);
    const timeout = setTimeout(() => {
      writeLog(options.log, `${operation} timed out after ${Math.round(timeoutMs / 1000)}s; stopping command.`);
      child.kill();
      settle(new Error(`${operation} timed out after ${Math.round(timeoutMs / 1000)}s`));
    }, timeoutMs);
    child.on("error", (error) => settle(error));
    child.on("close", (code) => {
      if (code === 0) settle();
      else settle(new Error(`${operation} exited with code ${code}`));
    });
  });
}

function capture(command, args, options = {}) {
  return new Promise((resolve, reject) => {
    writeLog(options.log, formatCommandForLog(command, args));
    let output = "";
    const child = spawn(command, args, {
      cwd: options.cwd || process.cwd(),
      env: process.env,
      shell: false
    });
    child.stdout.on("data", (data) => {
      output += data.toString();
      if (options.log) options.log.write(data);
    });
    child.stderr.on("data", (data) => { if (options.log) options.log.write(data); });
    if (options.input !== undefined) child.stdin.end(options.input);
    else child.stdin.end();
    child.on("error", reject);
    child.on("close", (code) => {
      if (code === 0) resolve(output);
      else reject(new Error(`${command} exited with code ${code}`));
    });
  });
}

function runShell(command, options = {}) {
  return new Promise((resolve, reject) => {
    writeLog(options.log, `$ ${command}`);
    const child = spawn(command, {
      cwd: options.cwd || process.cwd(),
      env: process.env,
      shell: true
    });
    child.stdout.on("data", (data) => { if (options.log) options.log.write(data); });
    child.stderr.on("data", (data) => { if (options.log) options.log.write(data); });
    if (options.input !== undefined) child.stdin.end(options.input);
    else child.stdin.end();
    child.on("error", reject);
    child.on("close", (code) => {
      if (code === 0) resolve();
      else reject(new Error(`shell command exited with code ${code}`));
    });
  });
}

function notificationWebhook(project) {
  if (!env.deployNotifications || project.discordNotifications === false) return "";
  return project.discordWebhookUrl || env.discordWebhookUrl;
}

async function notifyDeploy(job, event, options = {}) {
  const webhookUrl = notificationWebhook(job.project);
  if (!webhookUrl) return;

  const status = {
    queued: { title: "Deploy queued", color: 5793266 },
    running: { title: "Deploy started", color: 3447003 },
    success: { title: "Deploy completed", color: 5763719 },
    failed: { title: "Deploy failed", color: 15548997 }
  }[event] || { title: `Deploy ${event}`, color: 9807270 };

  const fields = [
    { name: "Project", value: job.project.name || job.projectId, inline: true },
    { name: "Status", value: job.status, inline: true },
    { name: "Ref", value: job.ref || "-", inline: true },
    { name: "Image", value: codeBlock(job.imageTag), inline: false },
    { name: "Job", value: codeBlock(job.id), inline: false }
  ];

  if (job.project.service) fields.push({ name: "Swarm service", value: codeBlock(job.project.service), inline: false });
  if (job.project.stackName) fields.push({ name: "Swarm stack", value: codeBlock(job.project.stackName), inline: true });
  if (job.project.healthCheckUrl) fields.push({ name: "Health check", value: job.project.healthCheckUrl, inline: false });
  if (job.startedAt && job.finishedAt) fields.push({ name: "Duration", value: `${durationSeconds(job)}s`, inline: true });
  if (job.error) fields.push({ name: "Error", value: codeBlock(job.error.slice(0, 900)), inline: false });

  const dashboardUrl = env.deployBaseUrl ? env.deployBaseUrl.replace(/\/$/, "") : "";
  const payload = {
    username: "Deploy System",
    embeds: [
      {
        title: `${status.title}: ${job.project.name || job.projectId}`,
        description: dashboardUrl ? `[Open deploy dashboard](${dashboardUrl})` : "Self-hosted deploy runner",
        color: status.color,
        fields,
        timestamp: new Date().toISOString(),
        footer: { text: "Deploy System" }
      }
    ]
  };

  try {
    await postDiscord(webhookUrl, payload);
  } catch (error) {
    const message = `Discord notification failed: ${error.message}`;
    if (options.log) writeLog(options.log, message);
    else console.warn(message);
  }
}

async function postDiscord(webhookUrl, payload) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 10000);
  try {
    const response = await fetch(webhookUrl, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(payload),
      signal: controller.signal
    });
    if (!response.ok) throw new Error(`Discord returned HTTP ${response.status}`);
  } finally {
    clearTimeout(timeout);
  }
}

function codeBlock(value) {
  const text = String(value || "-").replace(/```/g, "'''");
  return `\`\`\`${text}\`\`\``;
}

function durationSeconds(job) {
  const started = Date.parse(job.startedAt);
  const finished = Date.parse(job.finishedAt);
  if (!Number.isFinite(started) || !Number.isFinite(finished)) return 0;
  return Math.max(0, Math.round((finished - started) / 1000));
}


function expandEnvArg(arg) {
  const text = String(arg);
  const eq = text.indexOf("=");
  if (eq < 0) return text;
  const key = text.slice(0, eq);
  const value = text.slice(eq + 1);
  if (value.startsWith("env:")) return `${key}=${process.env[value.slice(4)] || ""}`;
  if (value === "auto") return `${key}=${process.env[key] || ""}`;
  return text;
}

function shellQuote(value) {
  return `'${String(value).replace(/'/g, `'"'"'`)}'`;
}

function runRemoteDocker(args, options = {}) {
  return runRemoteCommand(["docker", ...args].map(shellQuote).join(" "), options);
}

function runRemoteCommand(command, options = {}) {
  if (!env.sshHost) throw new Error("DEPLOY_HOST is not configured");
  const target = `${env.sshUser}@${env.sshHost}`;
  const args = ["-ssh", target, "-P", String(env.sshPort), "-batch"];
  if (env.sshHostKey) args.push("-hostkey", env.sshHostKey);
  if (env.sshPassword) args.push("-pw", env.sshPassword);
  args.push(command);
  return run(env.plinkPath, args, options);
}

function captureRemoteCommand(command) {
  if (!env.sshHost) return Promise.resolve("");
  const target = `${env.sshUser}@${env.sshHost}`;
  const args = ["-ssh", target, "-P", String(env.sshPort), "-batch"];
  if (env.sshHostKey) args.push("-hostkey", env.sshHostKey);
  if (env.sshPassword) args.push("-pw", env.sshPassword);
  args.push(command);
  return capture(env.plinkPath, args, {});
}


const cronState = {
  enabled: process.env.CRON_ENABLED === "true",
  intervalMinutes: Number(process.env.CRON_INTERVAL_MINUTES || 15),
  lastRun: null,
  nextRun: null,
  history: [],
  timer: null
};

function scheduleCronTimer() {
  if (cronState.timer) clearInterval(cronState.timer);
  if (!cronState.enabled) {
    cronState.nextRun = null;
    return;
  }
  const intervalMs = cronState.intervalMinutes * 60 * 1000;
  cronState.nextRun = new Date(Date.now() + intervalMs).toISOString();
  cronState.timer = setInterval(() => {
    runCronCheck().catch((err) => console.error("[Cron] Execution error:", err.message));
  }, intervalMs);
}

async function runCronCheck() {
  const now = new Date();
  cronState.lastRun = now.toISOString();
  if (cronState.enabled) {
    cronState.nextRun = new Date(now.getTime() + cronState.intervalMinutes * 60 * 1000).toISOString();
  }

  const config = await readConfig();
  const updates = await checkUpdates(true);
  const autoDeployed = [];
  const errors = [];

  for (const update of updates) {
    if (!update.updateAvailable) continue;
    const project = config.projects.find((p) => p.id === update.projectId);
    if (!project || project.disabled) continue;

    if (project.autoDeploy && project.autoDeploy.enabled) {
      if (project.environment === "prod" && !project.autoDeploy.allowProd) {
        console.log(`[Cron] Auto-deploy skipped for prod project: ${project.id}`);
        continue;
      }
      try {
        console.log(`[Cron] Enqueuing auto-deploy for project: ${project.id}`);
        await enqueueDeploy(project.id, { trigger: "cron", after: update.remote?.commit });
        autoDeployed.push(project.id);
      } catch (err) {
        console.error(`[Cron] Auto-deploy failed for project ${project.id}:`, err.message);
        errors.push({ projectId: project.id, error: err.message });
      }
    }
  }

  const record = {
    id: `cron-${now.getTime()}`,
    timestamp: now.toISOString(),
    checkedCount: updates.length,
    updatesFoundCount: updates.filter((u) => u.updateAvailable).length,
    autoDeployed,
    errors
  };
  cronState.history.unshift(record);
  cronState.history = cronState.history.slice(0, 50);
  return record;
}

async function checkUpdates(notify = false, targetProjectId = null) {
  const config = await readConfig();
  const updates = [];
  const projects = targetProjectId ? config.projects.filter((p) => p.id === targetProjectId) : config.projects;
  for (const project of projects) {
    const update = await checkProjectUpdate(project).catch((error) => ({
      projectId: project.id,
      checkedAt: new Date().toISOString(),
      error: error.message,
      status: "check-failed",
      statusMessage: `Update check failed: ${error.message}`,
      updateAvailable: false
    }));
    state.updates.set(project.id, update);
    updates.push(update);
    if (notify && update.updateAvailable && project.updateCheck?.notifyDiscord !== false) {
      await notifyUpdateAvailable(project, update);
    }
  }
  return updates;
}

async function checkProjectUpdate(project) {
  const checkedAt = new Date().toISOString();
  let repoDir = project.localPath ? path.resolve(project.localPath) : "";
  const reposDir = path.join(env.dataDir, "repos");
  const cachedRepoDir = path.join(reposDir, safePathName(project.id));

  if (!repoDir || !fs.existsSync(path.join(repoDir, ".git"))) {
    if (fs.existsSync(path.join(cachedRepoDir, ".git"))) {
      repoDir = cachedRepoDir;
    }
  }

  let local = null;
  let remote = null;

  if (repoDir && fs.existsSync(path.join(repoDir, ".git"))) {
    if (project.repo) {
      await capture("git", ["fetch", "origin", project.branch], { cwd: repoDir }).catch(() => {});
    } else {
      await capture("git", ["fetch", "--all", "--prune"], { cwd: repoDir }).catch(() => {});
    }

    const localBranch = (await capture("git", ["branch", "--show-current"], { cwd: repoDir }).catch(() => "")).trim() || project.branch;
    const localLog = (await capture("git", ["log", "-1", "--format=%H%n%an%n%aI%n%s"], { cwd: repoDir }).catch(() => "")).trim();
    if (localLog) {
      const parts = localLog.split("\n");
      const commit = parts[0] || "";
      const author = parts[1] || "";
      const date = parts[2] || "";
      const message = parts.slice(3).join("\n") || "";
      const dirty = Boolean((await capture("git", ["status", "--porcelain"], { cwd: repoDir }).catch(() => "")).trim());
      local = { branch: localBranch, commit, author, date, message, dirty };
    }

    const remoteLog = (await capture("git", ["log", "-1", "--format=%H%n%an%n%aI%n%s", `origin/${project.branch}`], { cwd: repoDir }).catch(() => "")).trim();
    if (remoteLog) {
      const parts = remoteLog.split("\n");
      const commit = parts[0] || "";
      const author = parts[1] || "";
      const date = parts[2] || "";
      const message = parts.slice(3).join("\n") || "";
      remote = { commit, author, date, message };
    } else {
      const remoteLine = await capture("git", ["ls-remote", "origin", project.branch], { cwd: repoDir }).catch(() => "");
      const hash = remoteLine.trim().split(/\s+/)[0] || "";
      if (hash) remote = { commit: hash, author: "", date: "", message: "" };
    }
  } else if (project.repo) {
    const remoteLine = await capture("git", ["ls-remote", project.repo, project.branch]).catch(() => "");
    const hash = remoteLine.trim().split(/\s+/)[0] || "";
    if (hash) remote = { commit: hash, author: "", date: "", message: "" };
  }

  const runningImage = project.service
    ? await captureRemoteCommand(`docker service inspect ${shellQuote(project.service)} --format '{{.Spec.TaskTemplate.ContainerSpec.Image}}'`).then((x) => x.trim()).catch(() => "")
    : "";
  const deployments = await readDeploymentState();
  const deployed = deployments[project.id] || null;
  const remoteCommit = remote?.commit || "";
  const deployedCommit = deployed?.commit || "";
  const localCommit = local?.commit || "";
  const normalizeImageReference = (image) =>
    String(image || "").trim().replace(/@sha256:[a-f0-9]+$/i, "");
  const runningMatchesRecord = Boolean(
    deployed?.imageTag &&
    normalizeImageReference(runningImage) === normalizeImageReference(deployed.imageTag)
  );
  let status = "unknown";
  let statusMessage = "Deployment status has not been verified";
  if (!remoteCommit) { status = "check-failed"; statusMessage = "Unable to read the latest Git commit"; }
  else if (!deployedCommit) { status = "pending-deploy"; statusMessage = "No commit-aware deployment record yet"; }
  else if (remoteCommit !== deployedCommit) { status = "pending-deploy"; statusMessage = `New code waiting to deploy (${remoteCommit.slice(0, 7)})`; }
  else if (project.service && !runningMatchesRecord) { status = "deployment-drift"; statusMessage = "Running service does not match the last deployment"; }
  else { status = "up-to-date"; statusMessage = "Deployed - no code update waiting"; }
  const localStatus = !localCommit ? "unknown" : localCommit === remoteCommit ? "up-to-date" : "behind-or-diverged";
  const updateAvailable = status === "pending-deploy";
  return { projectId: project.id, checkedAt, local, remote, deployed, runningImage, runningMatchesRecord, localStatus, status, statusMessage, updateAvailable };
}

async function notifyUpdateAvailable(project, update) {
  const webhookUrl = notificationWebhook(project);
  if (!webhookUrl) return;
  const payload = {
    username: "Deploy System",
    embeds: [{
      title: `Update available: ${project.name || project.id}`,
      description: "New commit available on remote repository.",
      color: 16753920,
      fields: [
        { name: "Environment", value: project.environment || "prod", inline: true },
        { name: "Mode", value: project.deploymentMode || "manual", inline: true },
        { name: "Local", value: codeBlock(update.local?.commit || "-"), inline: true },
        { name: "Remote", value: codeBlock(update.remote?.commit || "-"), inline: true },
        { name: "Running image", value: codeBlock(update.runningImage || "-"), inline: false }
      ],
      timestamp: new Date().toISOString(),
      footer: { text: "Deploy System" }
    }]
  };
  await postDiscord(webhookUrl, payload).catch((error) => console.warn(`Discord update notification failed: ${error.message}`));
}
function verifyGitHubSignature(req, rawBody) {
  if (!env.webhookSecret) return true;
  const signature = req.headers["x-hub-signature-256"] || "";
  const expected = `sha256=${crypto.createHmac("sha256", env.webhookSecret).update(rawBody).digest("hex")}`;
  return safeEqual(signature, expected);
}

async function handleGitHubWebhook(req, res) {
  const rawBody = await readBody(req);
  if (!verifyGitHubSignature(req, rawBody)) {
    sendJson(res, 401, { error: "invalid signature" });
    return;
  }

  const event = req.headers["x-github-event"];
  if (event !== "push") {
    sendJson(res, 202, { ignored: true, reason: `unsupported event ${event}` });
    return;
  }

  const payload = JSON.parse(rawBody.toString("utf8"));
  const branch = String(payload.ref || "").replace("refs/heads/", "");
  const repoSsh = payload.repository && payload.repository.ssh_url;
  const repoHttps = payload.repository && payload.repository.clone_url;
  const config = await readConfig();
  const matches = config.projects.filter((project) => {
    return project.branch === branch && (project.repo === repoSsh || project.repo === repoHttps);
  });

  const jobs = [];
  for (const project of matches) {
    jobs.push(await enqueueDeploy(project.id, { ref: branch, after: payload.after }));
  }

  sendJson(res, 202, { queued: jobs.length, jobs });
}

async function serveStatic(req, res) {
  const url = new URL(req.url, "http://localhost");
  const pathname = url.pathname === "/" ? "/index.html" : url.pathname;
  const filePath = path.resolve(env.publicDir, `.${pathname}`);
  const relative = path.relative(env.publicDir, filePath);
  if (relative.startsWith("..") || path.isAbsolute(relative)) {
    sendText(res, 403, "forbidden");
    return;
  }
  try {
    const data = await fsp.readFile(filePath);
    const type = filePath.endsWith(".html") ? "text/html; charset=utf-8" : "application/octet-stream";
    sendText(res, 200, data, type);
  } catch {
    sendText(res, 404, "not found");
  }
}

async function router(req, res) {
  try {
    const url = new URL(req.url, "http://localhost");

    if (req.method === "GET" && url.pathname === "/api/health") {
      sendJson(res, 200, { ok: true, running: state.running, queued: state.queue.length });
      return;
    }

    if (req.method === "GET" && url.pathname === "/api/projects") {
      if (!requireAuth(req, res)) return;
      const config = await readConfig();
      sendJson(res, 200, { projects: config.projects.map(publicProject) });
      return;
    }

    if (req.method === "POST" && (url.pathname === "/api/check-updates" || url.pathname === "/api/updates/check")) {
      if (!requireAuth(req, res)) return;
      const body = JSON.parse((await readBody(req)).toString("utf8") || "{}");
      const updates = await checkUpdates(Boolean(body.notify), body.projectId || null);
      sendJson(res, 200, { updates });
      return;
    }

    
    if (req.method === "GET" && url.pathname === "/api/cron/status") {
      if (!requireAuth(req, res)) return;
      sendJson(res, 200, {
        enabled: cronState.enabled,
        intervalMinutes: cronState.intervalMinutes,
        lastRun: cronState.lastRun,
        nextRun: cronState.nextRun,
        history: cronState.history
      });
      return;
    }

    if (req.method === "POST" && url.pathname === "/api/cron/toggle") {
      if (!requireAuth(req, res)) return;
      const body = JSON.parse((await readBody(req)).toString("utf8") || "{}");
      if (typeof body.enabled === "boolean") cronState.enabled = body.enabled;
      if (typeof body.intervalMinutes === "number" && body.intervalMinutes > 0) {
        cronState.intervalMinutes = body.intervalMinutes;
      }
      scheduleCronTimer();
      sendJson(res, 200, {
        enabled: cronState.enabled,
        intervalMinutes: cronState.intervalMinutes,
        lastRun: cronState.lastRun,
        nextRun: cronState.nextRun
      });
      return;
    }

    if (req.method === "POST" && url.pathname === "/api/cron/run-now") {
      if (!requireAuth(req, res)) return;
      const record = await runCronCheck();
      sendJson(res, 200, { record });
      return;
    }

    const autoDeployMatch = url.pathname.match(/^\/api\/projects\/([^/]+)\/auto-deploy$/);
    if (req.method === "POST" && autoDeployMatch) {
      if (!requireAuth(req, res)) return;
      const projectId = decodeURIComponent(autoDeployMatch[1]);
      const body = JSON.parse((await readBody(req)).toString("utf8") || "{}");
      const rawCfg = JSON.parse(await fsp.readFile(env.deployConfig, "utf8"));
      const targetProj = rawCfg.projects.find((p) => p.id === projectId);
      if (targetProj) {
        if (!targetProj.autoDeploy) targetProj.autoDeploy = {};
        targetProj.autoDeploy.enabled = Boolean(body.enabled);
        await fsp.writeFile(env.deployConfig, JSON.stringify(rawCfg, null, 2), "utf8");
      }
      sendJson(res, 200, { projectId, autoDeployEnabled: Boolean(body.enabled) });
      return;
    }

    
    if (req.method === "POST" && (url.pathname === "/api/cleanup/local" || url.pathname === "/api/cleanup")) {
      if (!requireAuth(req, res)) return;
      const builderOutput = await capture("docker", ["builder", "prune", "-f", "--filter", "until=24h"]).catch((err) => err.message);
      const imageOutput = await capture("docker", ["image", "prune", "-f"]).catch((err) => err.message);
      sendJson(res, 200, { ok: true, builderOutput, imageOutput });
      return;
    }

    if (req.method === "GET" && url.pathname === "/api/jobs") {
      if (!requireAuth(req, res)) return;
      sendJson(res, 200, { running: state.running, queued: state.queue.length, jobs: state.jobs });
      return;
    }

    const logMatch = url.pathname.match(/^\/api\/jobs\/([^/]+)\/log$/);
    if (req.method === "GET" && logMatch) {
      if (!requireAuth(req, res)) return;
      const job = findJob(decodeURIComponent(logMatch[1]));
      if (!job || !job.logPath) {
        sendJson(res, 404, { error: "job log not found" });
        return;
      }
      const logPath = path.resolve(job.logPath);
      const logRoot = path.resolve(env.dataDir, "logs");
      const relative = path.relative(logRoot, logPath);
      if (relative.startsWith("..") || path.isAbsolute(relative)) {
        sendJson(res, 403, { error: "invalid log path" });
        return;
      }
      const log = await fsp.readFile(logPath, "utf8");
      sendJson(res, 200, { job, log });
      return;
    }

    if (req.method === "POST" && url.pathname === "/api/deploy") {
      if (!requireAuth(req, res)) return;
      const body = JSON.parse((await readBody(req)).toString("utf8") || "{}");
      const job = await enqueueDeploy(body.project, { ref: body.ref, tag: body.tag });
      sendJson(res, 202, { job });
      return;
    }

    if (req.method === "POST" && url.pathname === "/webhooks/github") {
      await handleGitHubWebhook(req, res);
      return;
    }

    if (req.method === "GET") {
      await serveStatic(req, res);
      return;
    }

    sendJson(res, 404, { error: "not found" });
  } catch (error) {
    sendJson(res, 500, { error: error.message });
  }
}

async function main() {
  await fsp.mkdir(path.join(env.dataDir, "logs"), { recursive: true });
  await fsp.mkdir(path.join(env.dataDir, "repos"), { recursive: true });

  const server = http.createServer(router);
  server.listen(env.port, env.host, () => {
    console.log(`Deploy System listening on http://${env.host}:${env.port}`);
    checkUpdates(false).catch((err) => console.error("[Startup] Initial update check failed:", err.message));
  });
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});


















