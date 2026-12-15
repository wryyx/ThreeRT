// The render tests' groups (an id up to its slash) for one shard of <of>, the larger groups dealt first to the shard
// with the fewest tests; or, with `files <group>`, the group's test files.   node groups.ts <shard> <of> | files <group/>
import { readdirSync } from "node:fs";
import { join } from "node:path";

const dir = join(process.cwd(), "tests/render");
const tests: { file: string; id: string }[] = [];
for (const file of readdirSync(dir).filter((f) => f.endsWith(".ts") && f !== "lib.ts").sort()) {
  tests.push({ file, id: ((await import(join(dir, file))) as { test: { id: string } }).test.id });
}
const [a, b] = process.argv.slice(2);
if (a === "files") {
  for (const t of tests) if (t.id.startsWith(b)) console.log(t.file);
} else {
  const count = new Map<string, number>();
  for (const t of tests) count.set(t.id.split("/")[0] + "/", (count.get(t.id.split("/")[0] + "/") ?? 0) + 1);
  const bins = Array.from({ length: Number(b) }, () => ({ n: 0, groups: [] as string[] }));
  for (const [g, n] of [...count].sort((x, y) => y[1] - x[1] || x[0].localeCompare(y[0]))) {
    const bin = bins.reduce((m, x) => (x.n < m.n ? x : m));
    bin.n += n;
    bin.groups.push(g);
  }
  console.log(bins[Number(a)].groups.join("\n"));
}
