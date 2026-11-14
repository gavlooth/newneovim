#!/usr/bin/env bun
// Preserve healthy docsets; install and repair official offline documentation.
import { Database } from "bun:sqlite";
import { createHash, randomUUID } from "node:crypto";
import {
  cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, realpathSync,
  renameSync, rmSync, statSync, writeFileSync,
} from "node:fs";
import { homedir } from "node:os";
import { basename, dirname, extname, isAbsolute, join, relative, resolve, sep } from "node:path";

const C3_SOURCE = "https://c3-lang.org/all/";
const LANGUAGES = ["Clojure", "Julia", "C3"];
const DASH_PREFIX = /^(?:<dash_entry_[^>]*>)+/;
type Entry = { id: number; name: string; type: string; path: string };
type Heading = { level: string; anchor: string; title: string };
type Page = { ids: Set<string>; headings: Heading[]; title: string };
type Provenance = Record<string, string | boolean | number>;

const sha256 = (data: string | Uint8Array) => createHash("sha256").update(data).digest("hex");

function decodeMarkup(text: string): string {
  const named: Record<string, string> = {
    amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: "\u00a0", para: "¶",
    ndash: "–", mdash: "—", hellip: "…", copy: "©", reg: "®", trade: "™",
    laquo: "«", raquo: "»", lsquo: "‘", rsquo: "’", ldquo: "“", rdquo: "”",
  };
  return text.replace(/&(#x[\da-f]+|#\d+|[a-z][\da-z]*);/gi, (entity, value: string) => {
    if (!value.startsWith("#")) return named[value] ?? entity;
    const point = value[1].toLowerCase() === "x" ? parseInt(value.slice(2), 16) : Number(value.slice(1));
    return point > 0 && point <= 0x10ffff && !(point >= 0xd800 && point <= 0xdfff)
      ? String.fromCodePoint(point) : "\ufffd";
  });
}

function command(args: string[]): string {
  const result = Bun.spawnSync(args, { stdout: "pipe", stderr: "pipe" });
  if (result.exitCode !== 0) {
    throw new Error(`${args[0]} failed: ${result.stderr.toString().trim()}`);
  }
  return result.stdout.toString();
}

async function download(url: string): Promise<Uint8Array> {
  for (let redirects = 0; redirects <= 8; redirects++) {
    if (new URL(url).protocol !== "https:") throw new Error(`Refusing non-HTTPS download: ${url}`);
    const response = await fetch(url, {
      headers: { "User-Agent": "offline-docsets/1.0" },
      redirect: "manual", signal: AbortSignal.timeout(120_000),
    });
    if ([301, 302, 303, 307, 308].includes(response.status)) {
      const location = response.headers.get("location");
      await response.body?.cancel();
      if (!location) throw new Error(`Redirect without a destination: ${url}`);
      url = new URL(location, url).href;
      continue;
    }
    if (!response.ok) throw new Error(`HTTP ${response.status}: ${url}`);
    return new Uint8Array(await response.arrayBuffer());
  }
  throw new Error(`Too many redirects: ${url}`);
}

function parsePage(text: string): Page {
  const page: Page = { ids: new Set(), headings: [], title: "" };
  let heading: { level: string; anchor: string; parts: string[] } | undefined;
  const title: string[] = [];
  new HTMLRewriter()
    .on("[id], [name]", {
      element(element) {
        for (const key of ["id", "name"]) {
          const value = element.getAttribute(key);
          if (value) page.ids.add(decodeMarkup(value));
        }
      },
    })
    .on("h1, h2, h3, h4, h5, h6", {
      element(element) {
        const current = { level: element.tagName, anchor: decodeMarkup(element.getAttribute("id") ?? ""), parts: [] as string[] };
        heading = current;
        element.onEndTag(() => {
          const title = decodeMarkup(current.parts.join("")).replaceAll("¶", "").replace(/\s+/g, " ").trim();
          if (current.anchor && title) page.headings.push({ level: current.level, anchor: current.anchor, title });
          heading = undefined;
        });
      },
      text(chunk) { heading?.parts.push(chunk.text); },
    })
    .on("title", { text(chunk) { title.push(chunk.text); } })
    .transform(text);
  page.title = decodeMarkup(title.join(""));
  return page;
}

function plistXML(file: string): string {
  const bytes = readFileSync(file);
  const xml = bytes.subarray(0, 6).toString() === "bplist"
    ? command(["plutil", "-convert", "xml1", "-o", "-", file]) : bytes.toString("utf8");
  if (!/<plist\b/.test(xml) || !/<dict\b/.test(xml)) throw new Error(`Unsupported property list: ${file}`);
  return xml;
}

function plistString(xml: string, key: string, fallback: string): string {
  const match = xml.match(new RegExp(`<key>\\s*${key}\\s*</key>\\s*<string>([\\s\\S]*?)</string>`));
  return match ? decodeMarkup(match[1]) : fallback;
}

function setPlistValue(xml: string, key: string, value: string): string {
  const pattern = new RegExp(`(<key>\\s*${key}\\s*</key>\\s*)(?:<string>[\\s\\S]*?</string>|<(?:true|false)\\s*/>)`);
  if (pattern.test(xml)) return xml.replace(pattern, (_, prefix: string) => prefix + value);
  return xml.replace(/<dict\s*>/, (start) => `${start}\n<key>${key}</key>${value}`);
}

function inside(root: string, file: string): boolean {
  const path = relative(root, file);
  return path !== ".." && !path.startsWith(`..${sep}`) && !isAbsolute(path);
}

function inspect(docset: string) {
  const resources = join(docset, "Contents/Resources");
  const docs = realpathSync(join(resources, "Documents"));
  const info = plistXML(join(docset, "Contents/Info.plist"));
  const db = new Database(join(resources, "docSet.dsidx"), { readonly: true });
  let rows: Entry[];
  try { rows = db.query("SELECT id,name,type,path FROM searchIndex").all() as Entry[]; }
  finally { db.close(); }
  if (!rows.length) throw new Error(`Empty search index: ${docset}`);
  const pages = new Map<string, Page>();
  let decorated = 0;
  for (const entry of rows) {
    const path = entry.path.replace(DASH_PREFIX, "");
    decorated += Number(path !== entry.path);
    const hash = path.indexOf("#");
    const file = hash < 0 ? path : path.slice(0, hash);
    const anchor = hash < 0 ? "" : path.slice(hash + 1);
    const candidate = resolve(docs, decodeURIComponent(file));
    if (!existsSync(candidate)) throw new Error(`Missing indexed document: ${entry.name}: ${path}`);
    const target = realpathSync(candidate);
    if (!inside(docs, target) || !statSync(target).isFile()) {
      throw new Error(`Invalid indexed document: ${entry.name}: ${path}`);
    }
    let page = pages.get(target);
    if (!page) {
      page = parsePage(readFileSync(target, "utf8"));
      pages.set(target, page);
    }
    if (anchor && !page.ids.has(anchor) && !page.ids.has(decodeURIComponent(anchor))) {
      throw new Error(`Missing indexed anchor: ${entry.name}: ${path}`);
    }
  }
  const landing = join(docs, plistString(info, "dashIndexFilePath", "index.html"));
  if (!existsSync(landing) || !statSync(landing).isFile()) throw new Error(`Missing landing page: ${landing}`);
  return { rows, decorated, pages: pages.size, title: parsePage(readFileSync(landing, "utf8")).title };
}

async function prebuilt(name: string, destination: string): Promise<Provenance> {
  const source = `https://kapeli.com/feeds/${name}.xml`;
  const feed = new TextDecoder().decode(await download(source));
  const field = (tag: string) => {
    const value = feed.match(new RegExp(`<${tag}>([\\s\\S]*?)</${tag}>`))?.[1];
    if (!value) throw new Error(`Missing ${tag} in ${source}`);
    return decodeMarkup(value.trim());
  };
  // The feed advertises HTTP mirrors; request the same archives over HTTPS.
  const url = field("url").replace(/^http:/, "https:");
  const archive = join(dirname(destination), `${name}.tgz`);
  const bytes = await download(url);
  writeFileSync(archive, bytes);
  const expected = `${name}.docset`;
  for (const member of command(["bsdtar", "-tzf", archive]).split("\n").filter(Boolean)) {
    const path = member.replace(/^(?:\.\/)+/, "");
    if (path === ".") continue;
    if (isAbsolute(path) || path.split("/").includes("..") || (path !== expected && !path.startsWith(`${expected}/`))) {
      throw new Error(`Unsafe archive member: ${member}`);
    }
  }
  const unpacked = join(dirname(destination), "unpacked");
  mkdirSync(unpacked);
  // libarchive's default extraction rejects traversal through symlinks and '..'.
  command(["bsdtar", "-xzf", archive, "-C", unpacked, "--no-same-owner", "--no-same-permissions"]);
  renameSync(join(unpacked, expected), destination);
  return { source, archive: url, version: field("version"), archive_sha256: sha256(bytes) };
}

async function c3(destination: string): Promise<Provenance> {
  const docs = join(destination, "Contents/Resources/Documents");
  mkdirSync(docs, { recursive: true });
  const file = join(docs, "index.html");
  const source = existsSync(file) ? readFileSync(file) : await download(C3_SOURCE);
  const text = new TextDecoder().decode(source);
  const page = parsePage(text);
  const sections = page.headings.filter((heading) => heading.level === "h1").map((heading) => heading.anchor);
  const navigation = (value: string) => {
    if (!value || /^(?:#|mailto:|tel:)/.test(value)) return value;
    const target = new URL(value, C3_SOURCE);
    if (target.hostname === "c3-lang.org") {
      const slug = target.pathname.replace(/^\/+|\/+$/g, "").replaceAll("/", "-");
      let candidates = target.hash ? [slug + "-" + target.hash.slice(1)]
        : sections.filter((anchor) => anchor === slug || anchor.startsWith(slug + "-"));
      if (!slug || slug === "all") candidates = [target.hash.slice(1) || "section-2"];
      for (const anchor of candidates) if (page.ids.has(decodeURIComponent(anchor))) return "#" + anchor;
    }
    return target.href;
  };
  let articles = 0;
  const rewritten = await new HTMLRewriter()
    .on("article", { element() { articles++; } })
    .on("article script, article style", { element(element) { element.remove(); } })
    .on("article a[href]", { element(element) {
      element.setAttribute("href", navigation(decodeMarkup(element.getAttribute("href")!)));
    } })
    .on("article img[src]", { async element(element) {
      const url = new URL(decodeMarkup(element.getAttribute("src")!), C3_SOURCE).href;
      const path = "assets/" + sha256(url) + extname(new URL(url).pathname);
      mkdirSync(join(docs, "assets"), { recursive: true });
      writeFileSync(join(docs, path), await download(url));
      element.setAttribute("src", path);
    } })
    .transform(new Response(text)).text();
  const article = rewritten.match(/<article\b[^>]*>[\s\S]*?<\/article\s*>/i)?.[0];
  if (articles !== 1 || !article) throw new Error("Official C3 page must contain one article; its layout may have changed");
  // Presentation only: reference text, examples, tables and IDs remain upstream's.
  const stylesheet = `
    :root { color-scheme: light dark; }
    body { font: 17px/1.65 system-ui,sans-serif; max-width: 100ch; margin: auto; padding: 2rem; }
    a { color: light-dark(#075db6,#82baff); overflow-wrap: anywhere; }
    pre { overflow: auto; padding: 1rem; background: light-dark(#f1f3f5,#22272e); }
    code { font-family: ui-monospace,monospace; }
    table { border-collapse: collapse; display: block; overflow: auto; }
    td,th { border: 1px solid #8888; padding: .4rem .7rem; }
    h1,h2,h3,h4,h5,h6 { line-height: 1.3; scroll-margin-top: 1rem; }
    .admonition { border-left: .25rem solid #888; padding-left: 1rem; }
    img,svg { max-width: 100%; }
  `;
  writeFileSync(file, '<!doctype html><html lang="en"><head><meta charset="utf-8">'
    + '<meta name="viewport" content="width=device-width,initial-scale=1">'
    + '<title>Single Page Docs - C3 Programming Language</title>'
    + `<style>${stylesheet}</style></head><body>${article}</body></html>`);
  const index = join(docs, "../docSet.dsidx");
  if (!existsSync(index)) {
    const db = new Database(index, { create: true });
    try {
      db.exec("CREATE TABLE searchIndex(id INTEGER PRIMARY KEY, name TEXT, type TEXT, path TEXT)");
      db.exec("CREATE UNIQUE INDEX anchor ON searchIndex(name,type,path)");
      const insert = db.query("INSERT OR IGNORE INTO searchIndex(name,type,path) VALUES (?, 'Guide', ?)");
      db.transaction(() => {
        for (const { title, anchor } of parsePage(article).headings) insert.run(title, `index.html#${anchor}`);
      })();
    } finally { db.close(); }
  }
  const infoFile = join(destination, "Contents/Info.plist");
  let info = existsSync(infoFile) ? plistXML(infoFile) : '<?xml version="1.0" encoding="UTF-8"?>'
    + '<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>c3</string>'
    + '<key>CFBundleName</key><string>C3</string><key>DocSetPlatformFamily</key><string>c3</string>'
    + '<key>isDashDocset</key><true/></dict></plist>';
  info = setPlistValue(info, "dashIndexFilePath", "<string>index.html</string>");
  info = setPlistValue(info, "DashDocSetBlocksOnlineResources", "<true/>");
  writeFileSync(infoFile, info);
  return { source: C3_SOURCE, version: "rolling official single-page documentation",
    original_html_sha256: sha256(source),
    presentation: "self-contained official article; original reference text and anchor IDs" };
}

async function main() {
  let root = join(process.env.XDG_DATA_HOME ?? join(homedir(), ".local/share"), "Zeal/Zeal/docsets");
  let check = false;
  const languages: string[] = [];
  const args = process.argv.slice(2);
  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === "--check") check = true;
    else if (arg === "--docsets-dir") {
      if (!args[i + 1]) throw new Error("--docsets-dir requires a path");
      root = args[++i];
    } else if (arg === "--help" || arg === "-h") {
      console.log("Usage: bun scripts/install-docsets.ts [--check] [--docsets-dir PATH] [Clojure Julia C3]");
      return;
    } else if (LANGUAGES.includes(arg)) languages.push(arg);
    else throw new Error(`Unknown argument: ${arg}`);
  }
  root = resolve(root === "~" ? homedir() : root.startsWith("~/") ? join(homedir(), root.slice(2)) : root);
  if (!check) mkdirSync(root, { recursive: true });
  for (const name of languages.length ? languages : LANGUAGES) {
    const existing = join(root, `${name}.docset`);
    if (existsSync(existing)) {
      const result = inspect(existing);
      const repairedC3 = name !== "C3" || existsSync(join(existing, "Contents/Resources/offline-source.json"));
      if (check || (!result.decorated && repairedC3)) {
        console.log(`${name}: ${result.rows.length} entries, ${result.pages} indexed HTML pages, ${result.decorated} Dash-decorated paths; ${result.title}`);
        continue;
      }
    } else if (check) throw new Error(`Docset not installed: ${existing}`);
    const temporary = mkdtempSync(join(dirname(root), "offline-docsets-"));
    try {
      const stage = join(temporary, `${name}.docset`);
      let provenance: Provenance;
      if (existsSync(existing)) {
        cpSync(existing, stage, { recursive: true });
        provenance = { source: `https://kapeli.com/feeds/${name}.xml`, reused_existing: true };
      } else provenance = name !== "C3" ? await prebuilt(name, stage) : {};
      if (name === "C3") provenance = await c3(stage);
      const db = new Database(join(stage, "Contents/Resources/docSet.dsidx"));
      try {
        const paths = db.query("SELECT id,path FROM searchIndex").all() as Pick<Entry, "id" | "path">[];
        const update = db.query("UPDATE searchIndex SET path=? WHERE id=?");
        db.transaction(() => {
          for (const { id, path } of paths) {
            const clean = path.replace(DASH_PREFIX, "");
            if (clean !== path) update.run(clean, id);
          }
        })();
      } finally { db.close(); }
      writeFileSync(join(stage, "Contents/Resources/offline-source.json"), JSON.stringify(provenance, null, 2) + "\n");
      const result = inspect(stage);
      if (existsSync(existing)) {
        const backup = join(dirname(root), "docset-backups", randomUUID().replaceAll("-", ""), basename(existing));
        mkdirSync(dirname(backup), { recursive: true });
        renameSync(existing, backup);
        try { renameSync(stage, existing); }
        catch (error) { renameSync(backup, existing); throw error; }
        console.log(`Original preserved: ${backup}`);
      } else renameSync(stage, existing);
      console.log(`${name}: installed ${result.rows.length} entries, ${result.pages} indexed HTML pages; ${result.title}`);
      console.log(JSON.stringify(provenance));
    } finally { rmSync(temporary, { recursive: true, force: true }); }
  }
}

await main();
