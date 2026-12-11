// The machine-readable description of a release, attached to it as shvi-release.json, and the check of the game
// build registry (games/gta6/builds.json). The same format as the engine's manifest (modpapi/scripthook-vi,
// tools/release/release-manifest.ts), with product "ps5" and the engine release this one is built on.
//
//   bun tools/release/release-manifest.ts --check                     the registry is well formed
//   bun tools/release/release-manifest.ts --version 0.2.0 --dist dist  writes dist/shvi-release.json
//
// The shvi CLI and the release index on shvi.lol read the manifest to learn, without downloading a package,
// which engine release, plugin ABI and game builds a PS5 release goes with, and each asset's SHA-256.
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";

const ROOT = resolve(import.meta.dir, "../..");
const ENGINE = join(ROOT, "vendor", "scripthook-vi");
const args = process.argv.slice(2);
const opt = (name: string) => {
  const i = args.indexOf(`--${name}`);
  return i >= 0 ? args[i + 1] : undefined;
};

export const STATUSES = ["supported", "experimental", "dropped"] as const;
export interface GameBuild {
  id: string;
  platform: string;
  title_version: string;
  status: (typeof STATUSES)[number];
  since: string;
}

// Reads the registry and returns its builds; throws with every problem found.
export function loadBuilds(root = ROOT): GameBuild[] {
  const reg = JSON.parse(readFileSync(join(root, "games", "gta6", "builds.json"), "utf8")) as { schema: number; builds: GameBuild[] };
  const problems: string[] = [];
  if (reg.schema !== 1) problems.push(`schema is ${reg.schema}, this tool reads 1`);
  if (!reg.builds?.length) problems.push("no builds listed");
  const ids = new Set<string>();
  for (const b of reg.builds ?? []) {
    const at = `build "${b.id}"`;
    if (b.platform !== "ps5") problems.push(`${at}: platform must be ps5`);
    if (b.id !== `${b.platform}-${b.title_version}`) problems.push(`${at}: id must be <platform>-<title_version> (${b.platform}-${b.title_version})`);
    if (!/^\d{2}\.\d{3}\.\d{3}$/.test(b.title_version ?? "")) problems.push(`${at}: title_version must look like 01.002.001`);
    if (ids.has(b.id)) problems.push(`${at}: listed twice`);
    ids.add(b.id);
    if (!STATUSES.includes(b.status)) problems.push(`${at}: status "${b.status}" is not one of ${STATUSES.join(", ")}`);
    if (!/^\d+\.\d+\.\d+$/.test(b.since ?? "")) problems.push(`${at}: "since" must be a PS5 release x.y.z`);
  }
  if (problems.length) throw new Error(`games/gta6/builds.json:\n  ${problems.join("\n  ")}`);
  return reg.builds;
}

const abiPart = (name: string) => {
  const m = readFileSync(join(ENGINE, "sdk", "include", "shvi", "shvi.h"), "utf8").match(new RegExp(`#define\\s+${name}\\s+(\\d+)`));
  if (!m) throw new Error(`${name} not found in vendor/scripthook-vi/sdk/include/shvi/shvi.h (is the submodule checked out?)`);
  return m[1];
};

const PACKAGES: Record<string, { asset: (v: string) => string; layers?: string[] }> = {
  ps5: { asset: (v) => `scripthook-vi-${v}-ps5.zip`, layers: ["ps5"] },
  "sdk-ps5": { asset: (v) => `shvi-sdk-ps5-${v}.tar.gz` },
  "sdk-ps5-zip": { asset: (v) => `shvi-sdk-ps5-${v}.zip` },
};

export function buildManifest(version: string, dist: string) {
  const builds = loadBuilds();
  const fileVersion = readFileSync(join(ROOT, "version.txt"), "utf8").trim();
  if (fileVersion !== version) throw new Error(`version.txt says ${fileVersion}, the manifest is for ${version}`);
  const packages: Record<string, { asset: string; layers?: string[]; sha256: string; size: number }> = {};
  for (const [name, p] of Object.entries(PACKAGES)) {
    const asset = p.asset(version);
    const path = join(dist, asset);
    if (!existsSync(path)) throw new Error(`${path} is missing: build the packages first`);
    const data = readFileSync(path);
    packages[name] = { asset, ...(p.layers ? { layers: p.layers } : {}), sha256: new Bun.CryptoHasher("sha256").update(data).digest("hex"), size: data.length };
  }
  return {
    schema: 1,
    product: "ps5",
    version,
    engine: readFileSync(join(ENGINE, "version.txt"), "utf8").trim(),
    abi: `${abiPart("SHVI_ABI_MAJOR")}.${abiPart("SHVI_ABI_MINOR")}`,
    games: builds.filter((b) => b.status !== "dropped").map((b) => ({ id: b.id, platform: b.platform, title_version: b.title_version, status: b.status })),
    packages,
  };
}

function main() {
  if (args.includes("--check")) {
    const builds = loadBuilds();
    console.log(`games/gta6/builds.json: ${builds.length} build(s) ok (${builds.map((b) => `${b.id} ${b.status}`).join(", ")})`);
  } else {
    const version = opt("version") ?? readFileSync(join(ROOT, "version.txt"), "utf8").trim();
    const dist = resolve(opt("dist") ?? join(ROOT, "dist"));
    const manifest = buildManifest(version, dist);
    const out = join(dist, "shvi-release.json");
    writeFileSync(out, JSON.stringify(manifest, null, 2) + "\n");
    console.log(`${out}: ps5 ${manifest.version} on engine ${manifest.engine}, ABI ${manifest.abi}, games ${manifest.games.map((g) => g.id).join(", ")}, ${Object.keys(manifest.packages).length} packages`);
  }
}

if (import.meta.main) {
  try {
    main();
  } catch (e) {
    console.error(`error: ${(e as Error).message}`);
    process.exit(1);
  }
}
