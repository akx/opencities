import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fresh } from "../../packages/opencities/src/engine/detail.ts";
import { looseOf } from "../scripts/loose.mjs";

test("a changed photo, or one drawn at another size, gets a new address, so an old copy is never drawn in its place", () => {
  const folder = mkdtempSync(join(tmpdir(), "loose-")), place = (photos) => writeFileSync(join(folder, "place.json"), JSON.stringify({ center: [60, 22], photos }));
  place([800, 1840, 4200]);
  assert.equal(looseOf(folder), null);
  writeFileSync(join(folder, "near.webp"), "one");
  const first = looseOf(folder);
  assert.equal(looseOf(folder), first);
  writeFileSync(join(folder, "near.webp"), "two");
  const second = looseOf(folder);
  place([1200, 5000, 10185]);
  assert.equal(new Set([first, second, looseOf(folder)]).size, 3);
  assert.equal(fresh("/near.webp", second), `/near.webp?v=${second}`);
  assert.equal(fresh("/near.webp"), "/near.webp");
  rmSync(folder, { recursive: true });
});
