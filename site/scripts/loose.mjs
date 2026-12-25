import { createHash } from "node:crypto";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

/** A short name for a place's photos and trees, which changes whenever one of them does or is drawn elsewhere. Null when it has none. */
export function looseOf(folder) {
  const files = readdirSync(folder).filter((f) => f === "trees.bin" || /^(near|mid|far|beyond)(-small)?\.webp$/.test(f)).sort();
  if (!files.length) return null;
  const hash = createHash("sha256"), place = join(folder, "place.json");
  if (existsSync(place)) { const { center, photos, photoSpots } = JSON.parse(readFileSync(place, "utf8")); hash.update(JSON.stringify([center, photos, photoSpots])); }
  for (const f of files) hash.update(f).update(readFileSync(join(folder, f)));
  return hash.digest("hex").slice(0, 12);
}
