#!/usr/bin/env node
"use strict";

// install-windows-mcp.js -- point the Windows global CodeGraph MCP at
// codegraph-mcp-guard (SMB read-only), without touching any other config.
//
// Why Node instead of PowerShell:
//   - Windows PowerShell 5.1 ConvertFrom-Json rejects JSON objects whose keys
//     differ only by case ("...flash[1M]" vs "...flash[1m]"), which real
//     ~/.claude.json files contain. Node's JSON.parse keeps them as distinct
//     keys, so no data is lost.
//   - The file is ASCII-only and encoding-independent; PS 5.1's ANSI reading
//     of BOM-less UTF-8 cannot break it.
//
// Usage:
//   node install-windows-mcp.js [--tree Y:\RK3562Android] [--apply]
//
// Dry-run by default. With --apply it backs up ~/.claude.json first.
//
// Exit: 0 ok; 1 error; 2 usage.

const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const crypto = require("node:crypto");

const argv = process.argv.slice(2);
let treeRoot = path.resolve(__dirname, "..", "..", "..");
let apply = false;
let patchCodex = true;

for (let i = 0; i < argv.length; i += 1) {
  const a = argv[i];
  if (a === "--tree" && argv[i + 1]) {
    treeRoot = path.resolve(argv[i + 1]);
    i += 1;
  } else if (a === "--apply") {
    apply = true;
  } else if (a === "--no-codex") {
    patchCodex = false;
  } else if (a === "-h" || a === "--help") {
    process.stdout.write(
      "usage: node install-windows-mcp.js [--tree <root>] [--apply] [--no-codex]\n"
    );
    process.exit(0);
  } else {
    process.stderr.write(`error: unknown argument ${a}\n`);
    process.exit(2);
  }
}

function die(msg) {
  process.stderr.write(`error: ${msg}\n`);
  process.exit(1);
}

function say(msg) {
  process.stdout.write(`${msg}\n`);
}

function plan(msg) {
  process.stdout.write(`[plan] ${msg}\n`);
}

function sha256(file) {
  return crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex");
}

const guardSrc = path.join(treeRoot, "features", ".harness", "bin", "codegraph-mcp-guard");
if (!fs.existsSync(guardSrc)) {
  die(`guard not found: ${guardSrc} (is the tree rooted correctly?)`);
}

const home = os.homedir();
const cfgPath = path.join(home, ".claude.json");
const localRoot = process.platform === "win32"
  ? (process.env.LOCALAPPDATA || path.join(home, "AppData", "Local"))
  : (process.env.XDG_CACHE_HOME || path.join(home, ".cache"));
const localDir = path.join(localRoot, "rk3562-harness");
const guardDst = path.join(localDir, "codegraph-mcp-guard.js");

say(`guard source : ${guardSrc}`);
say(`guard copy   : ${guardDst}`);
say(`claude config: ${cfgPath}`);

if (!fs.existsSync(cfgPath)) {
  die(`not found: ${cfgPath} (run claude once and log in first)`);
}

const guardNeedsCopy =
  !fs.existsSync(guardDst) || sha256(guardSrc) !== sha256(guardDst);
if (guardNeedsCopy) plan("update local guard copy (hash differs)");

let rawText;
try {
  rawText = fs.readFileSync(cfgPath, "utf8").replace(/^\uFEFF/, "");
} catch (error) {
  die(`cannot read ${cfgPath}: ${error.message}`);
}

let data;
try {
  data = JSON.parse(rawText);
} catch (error) {
  die(
    `cannot parse ${cfgPath}: ${error.message}\n` +
      "No changes were made. Back the file up and fix it manually."
  );
}

let cfgChanged = false;
let existing = null;
if (data.mcpServers && typeof data.mcpServers === "object") {
  existing = data.mcpServers.codegraph || null;
}

// Preserve any custom keys already on the entry (env, cwd, timeouts, ...).
function guardEntry(previous) {
  const base = previous && typeof previous === "object" ? previous : {};
  return {
    ...base,
    type: "stdio",
    command: "node",
    args: [guardDst],
    alwaysLoad: base.alwaysLoad === undefined ? true : base.alwaysLoad,
  };
}
const server = guardEntry(existing);
const already = !!(
  existing &&
  existing.command === "node" &&
  Array.isArray(existing.args) &&
  existing.args.some(
    (arg) => String(arg).replace(/\\/g, "/").toLowerCase() ===
      guardDst.replace(/\\/g, "/").toLowerCase()
  )
);

if (already) {
  say("[ OK ] global codegraph already points at the guard");
} else {
  const desc = existing
    ? `${existing.command || "?"} ${(existing.args || []).join(" ")}`
    : "<none>";
  plan(`replace global mcpServers.codegraph: ${desc} -> node "${guardDst}"`);
  cfgChanged = true;
}

// Remove project-scoped codegraph overrides under the shared tree so they
// inherit the global guard. Windows paths are case-insensitive.
const treeKey = treeRoot.replace(/[\\/]+$/, "").replace(/\//g, "\\").toLowerCase();
const projectFixes = [];
if (data.projects && typeof data.projects === "object") {
  for (const [name, proj] of Object.entries(data.projects)) {
    const norm = name.replace(/\//g, "\\").toLowerCase();
    if (!(norm === treeKey || norm.startsWith(treeKey + "\\"))) continue;
    if (proj && proj.mcpServers && typeof proj.mcpServers === "object" &&
        Object.prototype.hasOwnProperty.call(proj.mcpServers, "codegraph")) {
      const cur = proj.mcpServers.codegraph;
      const curArgs = cur && Array.isArray(cur.args) ? cur.args : [];
      const isGuard = !!(
        cur && cur.command === "node" &&
        curArgs.some(
          (arg) => String(arg).replace(/\\/g, "/").toLowerCase() ===
            guardDst.replace(/\\/g, "/").toLowerCase()
        )
      );
      if (!isGuard) {
        const desc = cur ? `${cur.command || "?"} ${curArgs.join(" ")}` : "<none>";
        plan(`repoint project override to the guard: ${name} [${desc}]`);
        projectFixes.push(name);
        cfgChanged = true;
      }
    }
    if (proj && Array.isArray(proj.disabledMcpServers) &&
        proj.disabledMcpServers.includes("codegraph")) {
      say(`[WARN] ${name} has codegraph in disabledMcpServers; review manually`);
    }
  }
} else {
  say("[INFO] no project scopes in ~/.claude.json");
}

// Codex global config: repoint [mcp_servers.codegraph] to the guard, keeping
// other keys in that section (timeouts, env, ...). TOML basic strings need
// backslashes doubled.
function tomlString(p) {
  return `"${p.replace(/\\/g, "\\\\").replace(/"/g, '\\"')}"`;
}

function patchCodexToml(text) {
  const header = /^[ \t]*\[mcp_servers\.codegraph\][ \t]*$/m;
  const found = header.exec(text);
  if (!found) return { text, changed: false, reason: "no [mcp_servers.codegraph] section" };

  const start = found.index;
  const afterHeader = start + found[0].length;
  const rest = text.slice(afterHeader);
  const nextSection = rest.search(/\n[ \t]*\[/);
  const sectionEnd = nextSection === -1 ? text.length : afterHeader + nextSection;
  const section = text.slice(start, sectionEnd);

  const oldCmd = /^[ \t]*command[ \t]*=[ \t]*"([^"]*)"/m.exec(section);
  const oldArgs = /^[ \t]*args[ \t]*=[ \t]*\[([\s\S]*?)\]/m.exec(section);
  const already =
    oldCmd && oldCmd[1] === "node" &&
    oldArgs && oldArgs[1].includes("codegraph-mcp-guard");
  if (already) return { text, changed: false, reason: "already points at the guard" };

  let body = section.slice(found[0].length);
  // Remove single-line command and (possibly multi-line) args entries.
  body = body.replace(/^[ \t]*command[ \t]*=[ \t]*"[^"]*"[ \t]*\r?\n?/gm, "");
  body = body.replace(/^[ \t]*args[ \t]*=[ \t]*\[[\s\S]*?\][ \t]*\r?\n?/gm, "");
  body = body.replace(/^\s*\n/, "");

  const newSection =
    `[mcp_servers.codegraph]\n` +
    `command = "node"\n` +
    `args = [${tomlString(guardDst)}]\n` +
    body;
  return {
    text: text.slice(0, start) + newSection + text.slice(sectionEnd),
    changed: true,
    oldCommand: oldCmd ? oldCmd[1] : "<none>",
  };
}

const codexGlobal = path.join(home, ".codex", "config.toml");
let codexChanged = false;
let codexTextOut = "";
if (patchCodex && fs.existsSync(codexGlobal)) {
  let codexText = "";
  try {
    codexText = fs.readFileSync(codexGlobal, "utf8").replace(/^﻿/, "");
  } catch (error) {
    say(`[WARN] cannot read ~/.codex/config.toml: ${error.message}`);
  }
  if (codexText) {
    const patched = patchCodexToml(codexText);
    if (patched.changed) {
      plan(`update Codex global [mcp_servers.codegraph]: command=${patched.oldCommand} -> node "${guardDst}"`);
      codexTextOut = patched.text;
      codexChanged = true;
    } else {
      say(`[ OK ] ~/.codex/config.toml: ${patched.reason}`);
    }
  }
} else if (!patchCodex) {
  say("[INFO] --no-codex: skipped ~/.codex/config.toml");
}

if (!cfgChanged && !guardNeedsCopy && !codexChanged) {
  say("No changes needed.");
  process.exit(0);
}

if (!apply) {
  say("");
  say("Dry-run only. Re-run with --apply to write (backs up config files first).");
  process.exit(0);
}

// ---------------------------------------------------------------- apply

const stamp = new Date()
  .toISOString()
  .replace(/[-:T]/g, "")
  .replace(/\..*$/, "");

if (guardNeedsCopy) {
  fs.mkdirSync(localDir, { recursive: true });
  fs.copyFileSync(guardSrc, guardDst);
  say(`copied guard -> ${guardDst}`);
}

if (cfgChanged) {
  const backup = `${cfgPath}.bak-${stamp}`;
  fs.copyFileSync(cfgPath, backup);
  say(`backup: ${backup}`);

  if (!data.mcpServers || typeof data.mcpServers !== "object") data.mcpServers = {};
  data.mcpServers.codegraph = server;

  for (const name of projectFixes) {
    const proj = data.projects[name];
    if (proj && proj.mcpServers && typeof proj.mcpServers === "object") {
      proj.mcpServers.codegraph = guardEntry(proj.mcpServers.codegraph);
    }
  }

  const tmp = `${cfgPath}.tmp-${stamp}`;
  fs.writeFileSync(tmp, `${JSON.stringify(data, null, 2)}\n`, "utf8");
  fs.renameSync(tmp, cfgPath);
  say(`wrote ${cfgPath}`);
}

if (codexChanged) {
  const backup = `${codexGlobal}.bak-${stamp}`;
  fs.copyFileSync(codexGlobal, backup);
  say(`backup: ${backup}`);
  fs.writeFileSync(codexGlobal, codexTextOut, "utf8");
  say(`wrote ${codexGlobal}`);
}

say("");
say("Local-disk projects are unaffected: without .smb-tree the guard runs");
say("`codegraph serve --mcp` (writable, watcher enabled) in that workspace.");
say("");
say("Next steps:");
say("  1. Close every Claude/Codex session opened under Y:\\RK3562Android leaf dirs.");
say("  2. Reopen at Y:\\RK3562Android (the tree root is recommended).");
say("  3. Verify: claude mcp get codegraph  (command=node, args=...codegraph-mcp-guard.js)");
say("  4. On the Linux server: bash features/.harness/bin/cg-audit");
