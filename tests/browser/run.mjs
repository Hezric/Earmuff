import { AsyncLocalStorage } from "node:async_hooks";
import { mkdirSync, mkdtempSync, statSync } from "node:fs";
import { join } from "node:path";
import { chromium, expect as pwExpect } from "@playwright/test";
import { createServer } from "vite-plus";
import { registerGeometryTests } from "./geometry.spec.js";
import { registerPresentationTests } from "./presentation.spec.js";

mkdirSync("playwright-results", { recursive: true });
const OUTPUT_DIR = mkdtempSync(join("playwright-results", "run-"));
const executablePath = process.env.HEZRIC_TEST_CHROME?.trim();
const infoStorage = new AsyncLocalStorage();

// Keep polling tight without relaxing any assertion or timeout.
const expect = new Proxy(pwExpect, {
  get(target, prop, receiver) {
    if (prop === "poll") {
      return (fn, options) => target.poll(fn, { intervals: [25], ...options });
    }
    return Reflect.get(target, prop, receiver);
  },
});

const collected = [];
const scopeStack = [{ prefix: [], use: {} }];

function test(title, fn, needsPage = true) {
  const scope = scopeStack[scopeStack.length - 1];
  collected.push({
    title: [...scope.prefix, title].join(" › "),
    use: { ...scope.use },
    needsPage,
    fn,
  });
}
test.describe = (title, fn) => {
  const parent = scopeStack[scopeStack.length - 1];
  scopeStack.push({ prefix: [...parent.prefix, title], use: { ...parent.use } });
  try {
    fn();
  } finally {
    scopeStack.pop();
  }
};
test.use = (options) => {
  Object.assign(scopeStack[scopeStack.length - 1].use, options);
};
test.info = () => {
  const info = infoStorage.getStore();
  if (!info) throw new Error("test.info() called outside a running test");
  return info;
};

registerGeometryTests(test, expect);
registerPresentationTests((title, fn) => test(title, fn, false), expect, OUTPUT_DIR);

const slug = (name) =>
  name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "")
    .slice(0, 80);

const started = performance.now();

// Overlap in-process Vite dev server startup (no watcher/HMR) with single bundled headless Chromium launch.
let server;
let browser;
try {
  const startup = await Promise.allSettled([
    createServer({
      server: { host: "127.0.0.1", port: 0, strictPort: false, watch: null, hmr: false },
      logLevel: "error",
    }).then(async (s) => {
      server = s;
      await s.listen();
      await s.warmupRequest("/src/main.js");
    }),
    chromium.launch({
      headless: true,
      ...(executablePath ? { executablePath, chromiumSandbox: true } : {}),
      args: ["--disable-extensions", "--disable-background-networking", "--mute-audio"],
    }).then(instance => { browser = instance; }),
  ]);
  for (const result of startup) if (result.status === "rejected") throw result.reason;
  const address = server.httpServer.address();
  const baseURL = `http://127.0.0.1:${address.port}`;

  const results = await Promise.all(
    collected.map(async (entry, index) => {
      const testDir = join(OUTPUT_DIR, `${String(index + 1).padStart(2, "0")}-${slug(entry.title)}`);
      const info = {
        title: entry.title,
        project: { use: { baseURL } },
        outputPath: (...segments) => {
          mkdirSync(testDir, { recursive: true });
          return join(testDir, ...segments);
        },
        attach: async (name, { path }) => {
          const file = statSync(path);
          if (!file.isFile() || !file.size) throw new Error(`Missing screenshot: ${name}`);
        },
      };
      const t0 = performance.now();
      return infoStorage.run(info, async () => {
        let context;
        try {
          if (entry.needsPage) {
            context = await browser.newContext({ baseURL, ...entry.use });
            await context.addInitScript(() => {
              const original = window.setInterval;
              window.setInterval = (fn, ms, ...rest) =>
                original(fn, ms === 1000 ? 40 : ms, ...rest);
            });
            const page = await context.newPage();
            await entry.fn({ page, browser, context }, info);
          } else {
            await entry.fn({ browser }, info);
          }
          return { title: entry.title, ok: true, ms: Math.round(performance.now() - t0) };
        } catch (error) {
          return { title: entry.title, ok: false, ms: Math.round(performance.now() - t0), error };
        } finally {
          if (context) await context.close();
        }
      });
    }),
  );

  let failed = 0;
  for (const r of results) {
    if (r.ok) {
      console.log(`  ok  ${r.title} (${r.ms}ms)`);
    } else {
      failed++;
      console.error(`  FAIL ${r.title} (${r.ms}ms)\n${r.error?.stack || r.error}`);
    }
  }
  const totalMs = Math.round(performance.now() - started);
  console.log(`\n  ${results.length - failed} passed, ${failed} failed (${totalMs}ms)`);
  if (failed > 0) process.exitCode = 1;
} finally {
  await Promise.all([browser?.close(), server?.close()]);
}
