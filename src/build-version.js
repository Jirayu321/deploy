const path = require("node:path");
const { pathToFileURL } = require("node:url");
const { spawnSync } = require("node:child_process");

function githubToken(cwd) {
  if (process.env.GH_TOKEN || process.env.GITHUB_TOKEN) return process.env.GH_TOKEN || process.env.GITHUB_TOKEN;
  // Read git's credential helper without logging credentials.
  const result = spawnSync("git", ["credential", "fill"], {
    cwd, input: "protocol=https\nhost=github.com\n\n", encoding: "utf8", timeout: 30_000,
    env: { ...process.env, GIT_TERMINAL_PROMPT: "0", GCM_INTERACTIVE: "never" }
  });
  const token = result.status === 0 && result.stdout.match(/^password=(.+)$/m)?.[1].trim();
  if (!token) throw new Error("Build reservation needs GH_TOKEN, GITHUB_TOKEN, or a GitHub Git credential with Contents: write permission");
  return token;
}

async function reserveBuildVersion(cwd, sha, repo) {
  const match = /^https:\/\/github\.com\/([^/]+\/[^/]+?)(?:\.git)?\/?$/.exec(repo || "");
  if (!match) throw new Error("Build reservation requires a GitHub HTTPS project.repo");
  const token = githubToken(cwd);
  // Reuse CI's atomic ref creation and collision retries.
  const { reserveGitHub } = await import(pathToFileURL(path.join(cwd, "scripts", "build-version.mjs")).href);
  return reserveGitHub({ repository: match[1], token, sha,
    request: requestGitHub });
}

async function requestGitHub(url, options) {
  for (let attempt = 1; attempt <= 3; attempt++) {
    try {
      return await fetch(url, { ...options, signal: AbortSignal.timeout(15_000) });
    } catch (error) {
      if (attempt === 3) throw new Error(`GitHub build reservation connection failed after 3 attempts: ${error.cause?.code || error.message}`);
      // Retrying a ref creation is safe: an existing ref returns 422 and CI's allocator advances.
    }
  }
}

module.exports = { reserveBuildVersion, requestGitHub };
