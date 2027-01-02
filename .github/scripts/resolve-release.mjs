import { appendFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { pathToFileURL } from "node:url";

const STRICT_SEMVER_RE = /^v?(\d+)\.(\d+)\.(\d+)$/;
const FLEX_SEMVER_RE = /^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?$/;
const BUMP_RANK = { patch: 0, minor: 1, major: 2 };
export const ZERO_SHA = "0000000000000000000000000000000000000000";

export function parseSemver(version) {
  const m = STRICT_SEMVER_RE.exec(String(version || "").trim());
  return m ? [Number(m[1]), Number(m[2]), Number(m[3])] : null;
}

export function isValidVersion(version) {
  return FLEX_SEMVER_RE.test(String(version || "").trim());
}

export function normalizeVersion(version) {
  return String(version || "")
    .trim()
    .replace(/^v/, "");
}

export function cmpSemver(a, b) {
  for (let i = 0; i < 3; i++) {
    if (a[i] !== b[i]) return a[i] - b[i];
  }
  return 0;
}

export function fmtSemver([maj, min, pat]) {
  return `${maj}.${min}.${pat}`;
}

export function bumpSemver([maj, min, pat], kind) {
  if (kind === "major") return [maj + 1, 0, 0];
  if (kind === "minor") return [maj, min + 1, 0];
  return [maj, min, pat + 1];
}

export function isCliPath(file) {
  return (
    file.startsWith("cli/") ||
    file === ".goreleaser.yaml" ||
    file === ".github/workflows/cli-release.yml" ||
    file === "scripts/resolve-version.sh"
  );
}

export function isIosPath(file) {
  return (
    file.startsWith("ios/") ||
    file === "scripts/ios-lib.sh" ||
    file === "scripts/ios-xcodegen.sh" ||
    file === "scripts/resolve-ios-version.sh" ||
    file === "scripts/resolve-version.sh" ||
    file === ".github/workflows/ios-release.yml"
  );
}

export function isOmarchyPath(file) {
  return file.startsWith("plugins/omarchy/");
}

export function isReleasePath(file) {
  return isCliPath(file) || isIosPath(file) || isOmarchyPath(file);
}

export function hasSkipRelease(subject) {
  return /\[skip release\]/i.test(String(subject || ""));
}

export function detectBumpFromMessage(message) {
  const text = String(message || "");
  if (/\[major\]/i.test(text)) return "major";
  if (/\[minor\]/i.test(text)) return "minor";
  return "patch";
}

export function pickHigherBump(a, b) {
  return (BUMP_RANK[b] ?? 0) > (BUMP_RANK[a] ?? 0) ? b : a;
}

function git(args, cwd) {
  return execFileSync("git", args, {
    cwd,
    encoding: "utf8",
    stdio: ["ignore", "pipe", "pipe"],
  }).trim();
}

function gitOk(args, cwd) {
  try {
    execFileSync("git", args, { cwd, stdio: "ignore" });
    return true;
  } catch {
    return false;
  }
}

export function listSemverTags(cwd, { mergedRef = null } = {}) {
  const args = ["tag", "--list", "v*"];
  if (mergedRef) {
    args.push("--merged", mergedRef);
  }
  const out = git(args, cwd);
  if (!out) return [];
  const tags = [];
  for (const line of out.split(/\r?\n/)) {
    const tag = line.trim();
    const semver = parseSemver(tag);
    if (semver && tag === `v${fmtSemver(semver)}`) {
      tags.push({ tag, semver });
    }
  }
  tags.sort((a, b) => cmpSemver(b.semver, a.semver));
  return tags;
}

function getCommitChangedFiles(hash, cwd) {
  const hasParent = gitOk(["rev-parse", "--verify", `${hash}^1`], cwd);
  const out = hasParent
    ? git(["diff", "--name-only", `${hash}^1`, hash], cwd)
    : git(["diff-tree", "--no-commit-id", "--name-only", "-r", "--root", hash], cwd);
  return out
    ? out
        .split(/\r?\n/)
        .map((s) => s.trim())
        .filter(Boolean)
    : [];
}

function parseLogRecords(raw) {
  if (!raw) return [];
  return raw
    .split("\x1e")
    .map((entry) => entry.replace(/^\n+/, ""))
    .filter(Boolean)
    .map((entry) => {
      const [hash = "", subject = "", body = ""] = entry.split("\x1f");
      return { hash: hash.trim(), subject: subject.trim(), body };
    });
}

export function collectUnreleasedChanges(cwd, baseTag, targetSha) {
  const range = baseTag ? `${baseTag}..${targetSha}` : targetSha;

  const firstParentRaw = git(
    ["log", "--first-parent", "--format=%H%x1f%s%x1f%B%x1e", range],
    cwd
  );
  const firstParentCommits = parseLogRecords(firstParentRaw);

  const changedFiles = new Set();
  for (const commit of firstParentCommits) {
    if (hasSkipRelease(commit.subject)) continue;
    for (const file of getCommitChangedFiles(commit.hash, cwd)) {
      changedFiles.add(file);
    }
  }

  const allRaw = git(["log", "--format=%H%x1f%s%x1f%B%x1e", range], cwd);
  const allCommits = parseLogRecords(allRaw);

  let bump = "patch";
  for (const commit of allCommits) {
    if (hasSkipRelease(commit.subject)) continue;
    bump = pickHigherBump(bump, detectBumpFromMessage(commit.body));
  }

  return {
    commitCount: firstParentCommits.length,
    changedFiles: [...changedFiles],
    bump,
  };
}

export function collectPushChanges(cwd, beforeSha, targetSha) {
  const cleanedBefore = String(beforeSha || "").trim();
  if (!cleanedBefore || cleanedBefore === ZERO_SHA) {
    throw new Error(`Invalid push before SHA: ${cleanedBefore || "(empty)"}`);
  }
  if (!gitOk(["cat-file", "-e", `${cleanedBefore}^{commit}`], cwd)) {
    throw new Error(`Unknown push before commit: ${cleanedBefore}`);
  }

  const diffOut = git(["diff", "--name-only", cleanedBefore, targetSha], cwd);
  const changedFiles = diffOut
    ? diffOut
        .split(/\r?\n/)
        .map((s) => s.trim())
        .filter(Boolean)
    : [];

  const allRaw = git(
    ["log", "--format=%H%x1f%s%x1f%B%x1e", `${cleanedBefore}..${targetSha}`],
    cwd
  );
  const allCommits = parseLogRecords(allRaw);

  let bump = "patch";
  for (const commit of allCommits) {
    if (hasSkipRelease(commit.subject)) continue;
    bump = pickHigherBump(bump, detectBumpFromMessage(commit.body));
  }

  return {
    commitCount: allCommits.length,
    changedFiles,
    bump,
  };
}

function resolveMainTip(cwd, mainTip) {
  const cleaned = String(mainTip || "").trim();
  if (cleaned) {
    return git(["rev-parse", cleaned], cwd);
  }
  if (gitOk(["rev-parse", "--verify", "refs/remotes/origin/main"], cwd)) {
    return git(["rev-parse", "refs/remotes/origin/main"], cwd);
  }
  return null;
}

function makeSkipPlan({ sha, version = "", tag = "", bump = "patch", stale = false, reason }) {
  return {
    skip: true,
    version,
    tag,
    createTag: false,
    runCli: false,
    runIos: false,
    makeLatest: false,
    stale,
    sha,
    bump,
    reason,
  };
}

export function resolveReleasePlan({
  cwd = process.cwd(),
  eventName = process.env.GITHUB_EVENT_NAME || "push",
  refType = process.env.GITHUB_REF_TYPE || "",
  ref = process.env.GITHUB_REF || "",
  refName = process.env.GITHUB_REF_NAME || "",
  targetSha = process.env.TARGET_SHA || "",
  beforeSha = process.env.BEFORE_SHA || "",
  mainTip = process.env.MAIN_TIP || "",
  inputBump = process.env.INPUT_BUMP || "patch",
  inputVersion = process.env.INPUT_VERSION || "",
  inputIos = process.env.INPUT_IOS || "always",
} = {}) {
  const sha = targetSha
    ? git(["rev-parse", targetSha], cwd)
    : git(["rev-parse", "HEAD"], cwd);
  const resolvedMainTip = resolveMainTip(cwd, mainTip);
  const allTags = listSemverTags(cwd);
  const highestTag = allTags[0] || null;
  const mergedTags = listSemverTags(cwd, { mergedRef: sha });
  const baseTag = mergedTags[0] || null;

  // 1. Manual git push of a v* tag
  const isTagPush =
    eventName === "push" &&
    (refType === "tag" ||
      ref.startsWith("refs/tags/") ||
      (!refType && !ref && refName.startsWith("v")));
  if (isTagPush) {
    const cleaned = normalizeVersion(refName);
    if (!isValidVersion(cleaned)) {
      throw new Error(`Invalid release tag: ${refName} (expected vX.Y.Z)`);
    }
    const semver = parseSemver(cleaned);
    const makeLatest = Boolean(
      semver && (!highestTag || cmpSemver(semver, highestTag.semver) >= 0)
    );
    return {
      skip: false,
      version: cleaned,
      tag: `v${cleaned}`,
      createTag: false,
      runCli: true,
      runIos: true,
      makeLatest,
      stale: false,
      sha,
      bump: "manual-tag",
      reason: `manual tag push v${cleaned} (latest=${makeLatest})`,
    };
  }

  // 2. Manual workflow_dispatch
  if (eventName === "workflow_dispatch") {
    let version;
    let bump = inputBump || "patch";
    if (!["patch", "minor", "major"].includes(bump)) {
      throw new Error(`Invalid bump input: ${bump}`);
    }

    if (inputVersion && inputVersion.trim()) {
      version = normalizeVersion(inputVersion);
      if (!isValidVersion(version)) {
        throw new Error(`Invalid explicit version: ${inputVersion}`);
      }
      if (gitOk(["rev-parse", "--verify", `refs/tags/v${version}`], cwd)) {
        throw new Error(`Tag v${version} already exists`);
      }
      bump = "explicit";
    } else {
      const base = highestTag ? highestTag.semver : [0, 0, 0];
      version = fmtSemver(bumpSemver(base, bump));
    }

    let runIos = true;
    if (inputIos === "skip") {
      runIos = false;
    } else if (inputIos === "auto") {
      const changes = collectUnreleasedChanges(cwd, baseTag?.tag || null, sha);
      runIos = changes.changedFiles.some(isIosPath);
    }

    const stale = Boolean(resolvedMainTip && sha !== resolvedMainTip);
    const targetSemver = parseSemver(version);
    const lowerThanHighest = Boolean(
      highestTag && (!targetSemver || cmpSemver(targetSemver, highestTag.semver) < 0)
    );
    const runCli = true;
    const makeLatest = !stale && !lowerThanHighest && runCli;

    return {
      skip: false,
      version,
      tag: `v${version}`,
      createTag: true,
      runCli,
      runIos,
      makeLatest,
      stale,
      sha,
      bump,
      reason: `manual workflow_dispatch (${bump}, stale=${stale}, latest=${makeLatest})`,
    };
  }

  // 3. Automatic release on push to main
  const changes = collectPushChanges(cwd, beforeSha, sha);

  const headSubject = git(["log", "-1", "--format=%s", sha], cwd);
  if (hasSkipRelease(headSubject)) {
    return makeSkipPlan({
      sha,
      reason: "HEAD commit subject contains [skip release]",
    });
  }

  const cliChanged = changes.changedFiles.some(isCliPath);
  const iosChanged = changes.changedFiles.some(isIosPath);
  const omarchyChanged = changes.changedFiles.some(isOmarchyPath);
  const stale = Boolean(resolvedMainTip && sha !== resolvedMainTip);

  const headTags = git(["tag", "--points-at", sha], cwd)
    .split(/\r?\n/)
    .map((t) => t.trim())
    .filter((t) => parseSemver(t) !== null)
    .sort((a, b) => cmpSemver(parseSemver(b), parseSemver(a)));

  if (!cliChanged && !iosChanged && !omarchyChanged) {
    return makeSkipPlan({
      sha,
      bump: changes.bump,
      stale,
      reason: `no release-affecting files changed in ${beforeSha.slice(0, 7)}..${sha.slice(0, 7)}`,
    });
  }

  if (stale) {
    if (!iosChanged) {
      return makeSkipPlan({
        sha,
        bump: changes.bump,
        stale: true,
        reason: `stale commit ${sha.slice(0, 7)} != origin/main (${resolvedMainTip.slice(0, 7)}) and no iOS scope`,
      });
    }

    if (headTags.length > 0) {
      const existingTag = headTags[0];
      return {
        skip: false,
        version: normalizeVersion(existingTag),
        tag: existingTag,
        createTag: false,
        runCli: false,
        runIos: true,
        makeLatest: false,
        stale: true,
        sha,
        bump: changes.bump,
        reason: `stale iOS-only re-run reusing ${existingTag}`,
      };
    }

    const base = highestTag ? highestTag.semver : [0, 0, 0];
    const nextVersion = fmtSemver(bumpSemver(base, changes.bump));
    return {
      skip: false,
      version: nextVersion,
      tag: `v${nextVersion}`,
      createTag: true,
      runCli: false,
      runIos: true,
      makeLatest: false,
      stale: true,
      sha,
      bump: changes.bump,
      reason: `stale iOS-only release at ${sha.slice(0, 7)} (latest=false)`,
    };
  }

  if (headTags.length > 0) {
    return makeSkipPlan({
      sha,
      version: normalizeVersion(headTags[0]),
      tag: headTags[0],
      reason: `HEAD is already tagged as ${headTags[0]}`,
    });
  }

  if (highestTag && gitOk(["merge-base", "--is-ancestor", sha, highestTag.tag], cwd)) {
    return makeSkipPlan({
      sha,
      reason: `commit ${sha.slice(0, 7)} is already an ancestor of ${highestTag.tag}`,
    });
  }

  const base = highestTag ? highestTag.semver : [0, 0, 0];
  const nextVersion = fmtSemver(bumpSemver(base, changes.bump));
  const matchedFiles = changes.changedFiles.filter(isReleasePath);

  return {
    skip: false,
    version: nextVersion,
    tag: `v${nextVersion}`,
    createTag: true,
    runCli: cliChanged,
    runIos: iosChanged,
    makeLatest: cliChanged,
    stale: false,
    sha,
    bump: changes.bump,
    reason: `matched ${matchedFiles.slice(0, 5).join(", ")} (bump=${changes.bump}, cli=${cliChanged}, ios=${iosChanged}, omarchy=${omarchyChanged}, latest=${cliChanged})`,
  };
}

export function reserveReleaseTag({
  cwd = process.cwd(),
  tag,
  sha,
  remote = "origin",
  allowBump = true,
  maxAttempts = 20,
}) {
  let candidateTag = tag;
  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    if (gitOk(["rev-parse", "-q", "--verify", `refs/tags/${candidateTag}`], cwd)) {
      const existingSha = git(["rev-list", "-n", "1", candidateTag], cwd);
      if (existingSha === sha) {
        git(["push", remote, `refs/tags/${candidateTag}`], cwd);
        return {
          tag: candidateTag,
          version: normalizeVersion(candidateTag),
          created: false,
        };
      }
      if (!allowBump) {
        throw new Error(
          `Tag ${candidateTag} already points to ${existingSha.slice(0, 7)}, not ${sha.slice(0, 7)}`
        );
      }
      const parsed = parseSemver(candidateTag);
      if (!parsed) {
        throw new Error(`Cannot bump non-semver tag: ${candidateTag}`);
      }
      candidateTag = `v${fmtSemver(bumpSemver(parsed, "patch"))}`;
      continue;
    }

    git(
      [
        "-c",
        "user.name=github-actions[bot]",
        "-c",
        "user.email=41898282+github-actions[bot]@users.noreply.github.com",
        "tag",
        "-a",
        candidateTag,
        "-m",
        `Release ${candidateTag}`,
        sha,
      ],
      cwd
    );

    try {
      git(["push", remote, `refs/tags/${candidateTag}`], cwd);
      return {
        tag: candidateTag,
        version: normalizeVersion(candidateTag),
        created: true,
      };
    } catch {
      git(["tag", "-d", candidateTag], cwd);
      git(["fetch", remote, "--tags", "--force"], cwd);
      if (!allowBump) {
        if (gitOk(["rev-parse", "-q", "--verify", `refs/tags/${candidateTag}`], cwd)) {
          const existingSha = git(["rev-list", "-n", "1", candidateTag], cwd);
          if (existingSha === sha) {
            return {
              tag: candidateTag,
              version: normalizeVersion(candidateTag),
              created: false,
            };
          }
        }
        throw new Error(`Failed to reserve explicit tag ${candidateTag} on ${remote}`);
      }
    }
  }

  throw new Error(`Failed to reserve release tag after ${maxAttempts} attempts (last: ${candidateTag})`);
}

function writeGitHubOutput(plan) {
  if (!process.env.GITHUB_OUTPUT) return;
  const lines = [
    `skip=${plan.skip}`,
    `version=${plan.version}`,
    `tag=${plan.tag}`,
    `create_tag=${plan.createTag}`,
    `run_cli=${plan.runCli}`,
    `run_ios=${plan.runIos}`,
    `make_latest=${plan.makeLatest}`,
    `stale=${plan.stale}`,
    `sha=${plan.sha}`,
    `bump=${plan.bump}`,
  ];
  appendFileSync(process.env.GITHUB_OUTPUT, `${lines.join("\n")}\n`);
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const plan = resolveReleasePlan();
  if (!plan.skip && plan.createTag && process.env.RESERVE_TAG === "true") {
    const reserved = reserveReleaseTag({
      tag: plan.tag,
      sha: plan.sha,
      allowBump: plan.bump !== "explicit",
    });
    plan.tag = reserved.tag;
    plan.version = reserved.version;
    plan.createTag = false;
  }
  console.log(
    plan.skip
      ? `Skipping release: ${plan.reason}`
      : `Planned release ${plan.tag} at ${plan.sha.slice(0, 7)}: ${plan.reason}`
  );
  writeGitHubOutput(plan);
}
