// Copies the backend answers recorded in the prototype (../fmd-website/phone_prototype/p1-data.js) into data/.
// Every file keeps the backend's own response shape. Run: node tool/make_demo_data.mjs
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import vm from "node:vm";

const ctx = {};
vm.runInNewContext(readFileSync("../fmd-website/phone_prototype/p1-data.js", "utf8").replace("const P1DATA", "P1DATA"), ctx);
const D = JSON.parse(JSON.stringify(ctx.P1DATA));
const out = (name, v) => writeFileSync(`data/${name}`, JSON.stringify(v));

// GET /providers/{id} (PublicDentistProfile + photo_url) and the search card of each listed dentist.
// Photos are the bundled data/photos/{id}.jpg; the demo marks them `asset:` (see publicPhoto).
const photo = (id) => (existsSync(`data/photos/${id}.jpg`) ? `asset:data/photos/${id}.jpg` : null);
for (const [id, p] of Object.entries(D.profiles)) p.photo_url = p.has_photo ? photo(id) : null;
for (const [id, c] of Object.entries(D.cards)) if (c.photo_url) c.photo_url = photo(id);
out("dentists.json", { profiles: D.profiles, cards: D.cards });
// GET /providers answers, keyed "q|specialty|treatment|language|sort|page" (q lower-cased, spaces collapsed).
out("searches.json", D.searches);
// GET /providers/suggest answers, keyed by the typed text.
out("suggest.json", D.suggest);
// GET /me/address/pincode/{pin} and /me/address/reverse: [status, body].
out("address.json", D.address);
// Language catalogue for /reference/languages?q= (rows: code, name, native, aliases).
out("languages.json", D.languagesAll);
console.log("profiles", Object.keys(D.profiles).length, "searches", Object.keys(D.searches).length, "suggest", Object.keys(D.suggest).length);

// data/locations.json (public_id → clinic) comes from the backend's test directory,
// main-websie/server/__tests__/fixtures/search_directory.json, matched on registration number.
