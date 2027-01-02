import test from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { ZERO_SHA, reserveReleaseTag, resolveReleasePlan } from "./resolve-release.mjs";

const __dirname = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(__dirname, "../..");

function createRepo() {
  const dir = mkdtempSync(join(tmpdir(), "beep-release-test-"));
  const run = (...args) =>
    execFileSync("git", args, {
      cwd: dir,
      encoding: "utf8",
      env: {
        ...process.env,
        GIT_AUTHOR_NAME: "Test",
        GIT_AUTHOR_EMAIL: "test@example.com",
        GIT_COMMITTER_NAME: "Test",
        GIT_COMMITTER_EMAIL: "test@example.com",
      },
    }).trim();

  run("init", "-b", "main");

  const commitFile = (relPath, content, message) => {
    const full = join(dir, relPath);
    mkdirSync(dirname(full), { recursive: true });
    writeFileSync(full, content);
    run("add", relPath);
    run("commit", "-m", message);
    return run("rev-parse", "HEAD");
  };

  return {
    dir,
    run,
    commitFile,
    cleanup: () => rmSync(dir, { recursive: true, force: true }),
  };
}

test("pure CLI push bumps patch, runs CLI only, and marks release latest", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("cli/main.go", "package main\n", "init");
    repo.run("tag", "v0.3.4");
    const c1 = repo.commitFile("cli/main.go", "package main // fix\n", "🐛 [cli] Fix bug");

    const plan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c1,
    });
    assert.equal(plan.skip, false);
    assert.equal(plan.version, "0.3.5");
    assert.equal(plan.tag, "v0.3.5");
    assert.equal(plan.createTag, true);
    assert.equal(plan.runCli, true);
    assert.equal(plan.runIos, false);
    assert.equal(plan.makeLatest, true);
    assert.equal(plan.stale, false);
    assert.equal(plan.bump, "patch");
  } finally {
    repo.cleanup();
  }
});

test("pure iOS push runs iOS only, skips CLI, and does not mark release latest", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("ios/Beep/BeepApp.swift", "// v1\n", "init");
    repo.run("tag", "v0.3.4");
    const c1 = repo.commitFile("ios/Beep/BeepApp.swift", "// v2\n", "✨ [ios] Improve home");

    const plan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c1,
    });
    assert.equal(plan.skip, false);
    assert.equal(plan.version, "0.3.5");
    assert.equal(plan.runCli, false);
    assert.equal(plan.runIos, true);
    assert.equal(plan.makeLatest, false);
    assert.equal(plan.stale, false);
  } finally {
    repo.cleanup();
  }
});

test("pure Omarchy plugin push bumps patch, tags release, skips CLI/iOS, and does not mark latest", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("plugins/omarchy/manifest.json", '{"version":"0.3.4"}\n', "init");
    repo.run("tag", "v0.3.4");
    const c1 = repo.commitFile("plugins/omarchy/Panel.qml", "// updated\n", "✨ [omarchy] Update panel");

    const plan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c1,
    });
    assert.equal(plan.skip, false);
    assert.equal(plan.version, "0.3.5");
    assert.equal(plan.tag, "v0.3.5");
    assert.equal(plan.createTag, true);
    assert.equal(plan.runCli, false);
    assert.equal(plan.runIos, false);
    assert.equal(plan.makeLatest, false);
    assert.equal(plan.stale, false);
  } finally {
    repo.cleanup();
  }
});

test("shared resolve-version.sh change triggers both CLI and iOS and marks latest", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("scripts/resolve-version.sh", "#!/usr/bin/env bash\n", "init");
    repo.run("tag", "v0.3.4");
    const c1 = repo.commitFile("scripts/resolve-version.sh", "#!/usr/bin/env bash\n# v2\n", "🔧 Update version script");

    const plan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c1,
    });
    assert.equal(plan.skip, false);
    assert.equal(plan.runCli, true);
    assert.equal(plan.runIos, true);
    assert.equal(plan.makeLatest, true);
  } finally {
    repo.cleanup();
  }
});

test("docs, core, and release plumbing edits skip auto release", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("cli/main.go", "package main\n", "init");
    repo.run("tag", "v0.3.4");
    repo.commitFile("README.md", "# Beep\n", "📝 Update README");
    repo.commitFile("docs/notes.md", "# notes\n", "📝 Add docs note");
    repo.commitFile("core/app/models/user.rb", "class User; end\n", "✨ [core] Tweak user");
    repo.commitFile(".github/workflows/release.yml", "name: Release\n", "🔧 Update release workflow");
    const cLast = repo.commitFile(".github/scripts/resolve-release.mjs", "// tweak\n", "🔧 Update release script");

    const plan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: cLast,
      mainTip: cLast,
    });
    assert.equal(plan.skip, true);
  } finally {
    repo.cleanup();
  }
});

test("push fails closed when before SHA is empty, all zeros, or unknown commit", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("cli/main.go", "v1\n", "init");
    const c1 = repo.commitFile("cli/main.go", "v2\n", "fix");

    for (const badBefore of ["", ZERO_SHA, "deadbeefdeadbeefdeadbeefdeadbeefdeadbeef"]) {
      assert.throws(
        () =>
          resolveReleasePlan({
            cwd: repo.dir,
            eventName: "push",
            refType: "branch",
            refName: "main",
            beforeSha: badBefore,
            targetSha: c1,
            mainTip: c1,
          }),
        /Invalid push before SHA|Unknown push before commit/
      );
    }

    // Sanity check: valid before succeeds
    const ok = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c1,
    });
    assert.equal(ok.skip, false);
  } finally {
    repo.cleanup();
  }
});

test("auto release honors [major] > [minor] > patch across before..sha and [skip release] on HEAD", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("cli/main.go", "v1\n", "init");
    repo.run("tag", "v0.3.4");
    repo.commitFile("cli/main.go", "v2\n", "✨ [cli] New feature [minor]");
    repo.commitFile("ios/Beep/BeepApp.swift", "v2\n", "💥 [ios] Breaking change [major]");
    const c3 = repo.commitFile("README.md", "docs\n", "📝 Update docs");

    const plan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c3,
      mainTip: c3,
    });
    assert.equal(plan.skip, false);
    assert.equal(plan.version, "1.0.0");
    assert.equal(plan.bump, "major");
    assert.equal(plan.runCli, true);
    assert.equal(plan.runIos, true);
    assert.equal(plan.makeLatest, true);

    const c4 = repo.commitFile("cli/main.go", "v3\n", "🔧 Chore [skip release]");
    const skipped = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c3,
      targetSha: c4,
      mainTip: c4,
    });
    assert.equal(skipped.skip, true);
  } finally {
    repo.cleanup();
  }
});

test("stale push without iOS scope is skipped and never updates latest", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("cli/main.go", "v1\n", "init");
    repo.run("tag", "v0.3.4");
    const c1 = repo.commitFile("cli/main.go", "v2\n", "🐛 [cli] Old CLI fix");
    const c2 = repo.commitFile("README.md", "docs\n", "📝 Newer commit on main");

    const plan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c2,
    });
    assert.equal(plan.skip, true);
    assert.equal(plan.stale, true);
    assert.equal(plan.runCli, false);
    assert.equal(plan.makeLatest, false);
    assert.match(plan.reason, /stale commit/);
  } finally {
    repo.cleanup();
  }
});

test("stale push with iOS scope disables CLI and latest, allowing iOS-only upload", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("cli/main.go", "v1\n", "init");
    repo.run("tag", "v0.3.4");
    repo.commitFile("cli/main.go", "v2\n", "✨ [cli] Feature");
    const c1 = repo.commitFile("ios/Beep/BeepApp.swift", "v2\n", "✨ [ios] Feature");
    const c2 = repo.commitFile("cli/main.go", "v3\n", "✨ [cli] Newer main commit");
    repo.run("tag", "v0.3.6", c2);

    // Case A: stale untagged commit with iOS scope
    const untaggedPlan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c2,
    });
    assert.equal(untaggedPlan.skip, false);
    assert.equal(untaggedPlan.stale, true);
    assert.equal(untaggedPlan.runCli, false);
    assert.equal(untaggedPlan.runIos, true);
    assert.equal(untaggedPlan.makeLatest, false);
    assert.equal(untaggedPlan.createTag, true);
    assert.equal(untaggedPlan.tag, "v0.3.7");

    // Case B: stale already-tagged commit re-run reuses its existing tag
    repo.run("tag", "v0.3.5", c1);
    const taggedPlan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "branch",
      refName: "main",
      beforeSha: c0,
      targetSha: c1,
      mainTip: c2,
    });
    assert.equal(taggedPlan.skip, false);
    assert.equal(taggedPlan.stale, true);
    assert.equal(taggedPlan.runCli, false);
    assert.equal(taggedPlan.runIos, true);
    assert.equal(taggedPlan.makeLatest, false);
    assert.equal(taggedPlan.createTag, false);
    assert.equal(taggedPlan.tag, "v0.3.5");
  } finally {
    repo.cleanup();
  }
});

test("reserveReleaseTag handles parallel race by bumping patch and retrying", () => {
  const bareDir = mkdtempSync(join(tmpdir(), "beep-release-remote-"));
  const repoA = createRepo();
  const repoB = createRepo();
  try {
    execFileSync("git", ["init", "--bare", "-b", "main"], { cwd: bareDir, stdio: "ignore" });
    repoA.run("remote", "add", "origin", bareDir);
    repoB.run("remote", "add", "origin", bareDir);

    const c0 = repoA.commitFile("cli/main.go", "v1\n", "init");
    repoA.run("push", "-u", "origin", "main");
    repoA.run("tag", "v0.3.4", c0);
    repoA.run("push", "origin", "refs/tags/v0.3.4");

    // Both clones fetch v0.3.4 before racing on v0.3.5
    repoB.run("fetch", "origin", "main");
    repoB.run("checkout", "-B", "main", "origin/main");
    repoB.run("fetch", "origin", "--tags");

    const cA = repoA.commitFile("cli/main.go", "v2\n", "commit A");
    repoA.run("push", "origin", "main");
    const resA = reserveReleaseTag({ cwd: repoA.dir, tag: "v0.3.5", sha: cA });
    assert.deepEqual(resA, { tag: "v0.3.5", version: "0.3.5", created: true });

    // repoB still thinks v0.3.5 is free and tries to reserve it for a different commit
    const cB = repoB.commitFile("ios/Beep/BeepApp.swift", "v2\n", "commit B");
    const resB = reserveReleaseTag({ cwd: repoB.dir, tag: "v0.3.5", sha: cB });
    assert.deepEqual(resB, { tag: "v0.3.6", version: "0.3.6", created: true });

    // Re-running reserveReleaseTag for the same SHA is idempotent
    const resBRepeat = reserveReleaseTag({ cwd: repoB.dir, tag: "v0.3.6", sha: cB });
    assert.deepEqual(resBRepeat, { tag: "v0.3.6", version: "0.3.6", created: false });
  } finally {
    rmSync(bareDir, { recursive: true, force: true });
    repoA.cleanup();
    repoB.cleanup();
  }
});

test("manual workflow_dispatch protects releases/latest on stale refs and lower explicit versions", () => {
  const repo = createRepo();
  try {
    const c0 = repo.commitFile("cli/main.go", "v1\n", "init");
    repo.run("tag", "v0.3.4");
    const c1 = repo.commitFile("cli/main.go", "v2\n", "newer");

    const minorPlan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "workflow_dispatch",
      targetSha: c1,
      mainTip: c1,
      inputBump: "minor",
      inputIos: "always",
    });
    assert.equal(minorPlan.skip, false);
    assert.equal(minorPlan.version, "0.4.0");
    assert.equal(minorPlan.runCli, true);
    assert.equal(minorPlan.runIos, true);
    assert.equal(minorPlan.makeLatest, true);

    const staleDispatch = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "workflow_dispatch",
      targetSha: c0,
      mainTip: c1,
      inputBump: "patch",
      inputIos: "skip",
    });
    assert.equal(staleDispatch.skip, false);
    assert.equal(staleDispatch.stale, true);
    assert.equal(staleDispatch.runIos, false);
    assert.equal(staleDispatch.makeLatest, false);

    const lowerExplicit = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "workflow_dispatch",
      targetSha: c1,
      mainTip: c1,
      inputVersion: "0.3.3",
      inputIos: "skip",
    });
    assert.equal(lowerExplicit.skip, false);
    assert.equal(lowerExplicit.version, "0.3.3");
    assert.equal(lowerExplicit.makeLatest, false);
  } finally {
    repo.cleanup();
  }
});

test("manual tag push sets makeLatest only when tag >= highest semver tag", () => {
  const repo = createRepo();
  try {
    repo.commitFile("cli/main.go", "v1\n", "init");
    repo.run("tag", "v0.5.0");
    repo.run("tag", "v0.4.0");

    const latestTagPlan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "tag",
      refName: "v0.5.0",
    });
    assert.equal(latestTagPlan.skip, false);
    assert.equal(latestTagPlan.createTag, false);
    assert.equal(latestTagPlan.makeLatest, true);

    const olderTagPlan = resolveReleasePlan({
      cwd: repo.dir,
      eventName: "push",
      refType: "tag",
      refName: "v0.4.0",
    });
    assert.equal(olderTagPlan.skip, false);
    assert.equal(olderTagPlan.createTag, false);
    assert.equal(olderTagPlan.makeLatest, false);
  } finally {
    repo.cleanup();
  }
});

test("workflow YAML enforces channel isolation and no top-level release concurrency", () => {
  const releaseYml = readFileSync(join(REPO_ROOT, ".github/workflows/release.yml"), "utf8");
  const iosYml = readFileSync(join(REPO_ROOT, ".github/workflows/ios-release.yml"), "utf8");

  // No top-level concurrency in release.yml
  assert.doesNotMatch(releaseYml, /^concurrency:/m);

  // publish job has its own concurrency and does not depend on ios
  const publishMatch = releaseYml.match(/^  publish:\n([\s\S]*?)(?=^  \w+:|\Z)/m);
  assert.ok(publishMatch, "publish job not found in release.yml");
  const publishBlock = publishMatch[1];
  assert.match(publishBlock, /group:\s*release-cli-main/);
  assert.match(publishBlock, /needs:\s*\[plan,\s*cli\]/);
  assert.doesNotMatch(publishBlock, /needs:.*ios/);

  // ios job depends only on plan (not publish)
  const iosMatch = releaseYml.match(/^  ios:\n([\s\S]*)$/m);
  assert.ok(iosMatch, "ios job not found in release.yml");
  const iosBlock = iosMatch[1];
  assert.match(iosBlock, /needs:\s*\[plan\]/);
  assert.doesNotMatch(iosBlock, /needs:.*publish/);

  // ios-release.yml has its own ios-testflight concurrency lock
  assert.match(iosYml, /group:\s*ios-testflight/);
});
