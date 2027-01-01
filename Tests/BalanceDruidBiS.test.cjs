const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const args = process.argv.slice(2);
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require(args[0] && !args[0].startsWith("--") ? args.shift() : "fengari");
const auditOptions = ["--guide", "--wowtbc", "--feral-guide", "--feral-wowtbc", "--resto-guide", "--resto-wowtbc",
  "--tank-guide", "--tank-wowtbc", "--ret-guide", "--ret-wowtbc", "--prot-guide", "--prot-wowtbc",
  "--holy-guide", "--holy-wowtbc"];
assert(args.length === 0 || (args.length === 2 && auditOptions.includes(args[0])),
  `Usage: node BalanceDruidBiS.test.cjs [fengari] [${auditOptions.join(" | ")}] [snapshot-file | -]`);
const addon = path.resolve(__dirname, "..");
const state = lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);

function execute(source, label) {
  try {
    const status = lauxlib.luaL_dostring(state, to_luastring(source));
    if (status !== lua.LUA_OK) throw new Error(`${label}: ${to_jsstring(lua.lua_tostring(state, -1))}`);
    const result = lua.lua_tostring(state, -1);
    if (result) return to_jsstring(result);
  } finally {
    lua.lua_settop(state, 0);
  }
}

function load(relative) {
  const source = fs.readFileSync(path.join(addon, relative), "utf8");
  execute(`assert(load(${JSON.stringify(source)}, ${JSON.stringify(`@${relative}`)}))("FictiveFixesForever", addonTable)`, relative);
}

function text(html) {
  const entities = { amp: "&", apos: "'", quot: '"', nbsp: " ", rsquo: "’", ndash: "–", lt: "<", gt: ">" };
  return html.replace(/<br\s*\/?\s*>/gi, " ").replace(/<[^>]+>/g, "")
    .replace(/&(#x[\da-f]+|#\d+|\w+);/gi, (_, key) => {
      if (key.startsWith("#x")) return String.fromCodePoint(parseInt(key.slice(2), 16));
      if (key.startsWith("#")) return String.fromCodePoint(Number(key.slice(1)));
      assert(key in entities, `Unrecognized HTML entity: ${key}`);
      return entities[key];
    }).replace(/\s+/g, " ").trim();
}

function guideAudit(html) {
  const labels = {
    "Head Armor": "Head", "Shoulder Armor": "Shoulders", "Back Armor": "Back", "Chest Armor": "Chest",
    "Wrist Armor": "Wrists", "Hand Armor": "Hands", "Waist Armor": "Waist", "Leg Armor": "Legs", "Feet Armor": "Feet",
    "Neck Jewelry": "Neck", "Ring Jewelry": "Rings", Trinkets: "Trinkets", "One-Handed Weapons": "1H Weapons",
    "Two-Handed Weapons": "2H Weapons", Offhands: "Offhands", Idols: "Idols",
  };
  const contents = /<h3\b[^>]*>([\s\S]*?)<\/h3>|<table\b[^>]*>([\s\S]*?)<\/table>/gi;
  const itemLink = /<a\b[^>]*href="(?:https:\/\/www\.wowhead\.com)?\/forever\/item=(\d+)[^"]*"[^>]*>([\s\S]*?)<\/a>/gi;
  const expected = [];
  const reals = new Map();
  const sets = [];
  const situations = [];
  const setLabels = {Wrist: "Wrists", Weapon: "2H Weapons", Idol: "Idols",
    "Ring 1": "Rings", "Ring 2": "Rings", "Trinket 1": "Trinkets", "Trinket 2": "Trinkets"};
  let heading;
  const seenSections = new Set();
  let skipDuplicateSection = false;
  const article = html.replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi, "");
  for (const [, title, table] of article.matchAll(contents)) {
    if (title) {
      heading = text(title);
      const isGuideSection = /^(?:Best in Slot |Reals Vendor |Situational Items )/.test(heading);
      skipDuplicateSection = isGuideSection && seenSections.has(heading);
      if (isGuideSection && !skipDuplicateSection) seenSections.add(heading);
      continue;
    }
    if (skipDuplicateSection) continue;
    const rows = [...table.matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(([, row]) =>
      [...row.matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/gi)].map(([, cell]) => cell));
    if (!rows.length) continue;
    const columns = rows.shift().map(text).join("|");
    if (columns === "Item|Slot|Reals" && heading?.startsWith("Reals Vendor")) {
      for (const [item, , price] of rows) {
        const [[, id]] = [...item.matchAll(itemLink)];
        reals.set(Number(id), Number(text(price)));
      }
    }
    if (!heading && columns === "Slot|Item|Source") {
      sets.push(rows.flatMap(([slotCell, itemCell, sourceCell]) => {
        const slot = text(slotCell);
        const source = text(sourceCell);
        const links = [...itemCell.matchAll(itemLink)];
        assert(links.length === 1 || (links.length === 2 && ["Ring 1", "Weapon"].includes(slot)));
        const sources = links.length === 1 ? [source] : slot === "Ring 1" ? source.split(" or ")
          : source.split(" or ").map((part, i) => i === 0 ? part + " Exalted" : part);
        return links.map(([, id, name], i) => [slot, setLabels[slot] ?? slot, Number(id), text(name),
          links.length === 1 ? "" : ["Alliance", "Horde"][i], sources[i]].join("\t"));
      }));
    }
    if (columns === "Situation|Item|Source|Item Type" && heading?.startsWith("Situational Items")) {
      const slotLabels = {Trinket: "Trinkets", Feet: "Feet", Chest: "Chest", "Main Hand": "1H Weapons", "Off Hand": "Offhands"};
      for (const [situation, itemCell, sourceCell, slotCell] of rows) {
        const slot = slotLabels[text(slotCell)];
        assert(slot, `Unknown situational slot: ${text(slotCell)}`);
        const links = [...itemCell.matchAll(itemLink)];
        const source = text(sourceCell);
        const sources = links.length === 1 ? [source] : source.split(" or ");
        assert(links.length && sources.length === links.length);
        for (const [i, [link, id, name]] of links.entries()) {
          const after = text(itemCell.slice(links[i].index + link.length, links[i + 1]?.index));
          const faction = after.match(/^\((Alliance|Horde)\)/)?.[1] ?? "";
          situations.push(["Situational Items", text(situation), slot, Number(id), text(name), faction, sources[i]].join("\t"));
        }
      }
    }
    if (columns !== "Rank|Item|Source") continue;
    const label = labels[heading?.match(/^Best in Slot (.+) for Balance Druid in WoW: Forever$/)?.[1]];
    assert(label, `Unrecognized gear heading: ${heading}`);
    for (const [rank, itemCell, sourceCell] of rows) {
      const rankText = text(rank);
      const source = text(sourceCell);
      const links = [...itemCell.matchAll(itemLink)];
      assert(links.length, `No item links for ${label} ${rankText}: ${text(itemCell)}`);
      const items = links.map(([link, id, name], i) => {
        const after = text(itemCell.slice(links[i].index + link.length, links[i + 1]?.index));
        const suffix = after.startsWith("of Magic") ? " of Magic" : "";
        return [Number(id), text(name) + suffix, after.match(/^\((Alliance|Horde)\)/)?.[1] ?? "", suffix];
      });
      const companion = text(itemCell).includes(" (with ") ? items.pop().slice(0, 2) : ["", ""];
      let sources = [];
      if (items.length === 3) {
        const split = source.match(/^(.+) \\(Alliance\\) or (.+) \\(Horde\\), and (.+)$/)
          ?? source.match(/^(.+) or (.+), and (.+)$/);
        assert(split, `Unexpected three-item source in ${label}: ${source}`);
        sources = split.slice(1);
      } else if (items.length === 2) {
        const split = items[0][2]
          ? source.match(/^(.+) or (.+) (Exalted|Revered|Honored)$/)
          : source.match(/^(.+) and (.+)$/);
        assert(split, `Unexpected paired source in ${label}: ${source}`);
        sources = items[0][2] ? [`${split[1]} ${split[3]}`, `${split[2]} ${split[3]}`] : split.slice(1);
      }
      for (const [i, item] of items.entries()) expected.push([label, rankText, source, ...item, sources[i] ?? "", ...companion].join("\t"));
    }
  }
  assert(expected.length > 0 && reals.size > 0, "No ranked gear or Reals tables found; pass the Wowhead guide's HTML source");
  const actual = execute(`
    local data = addonTable.BiSGuides["druid-balance"].wowhead
    local records = {}
    for _, slot in ipairs(data.slots) do
      for _, row in ipairs(slot.rows) do
        local companion = row.companion or {"", ""}
        for _, item in ipairs(row[3]) do
          records[#records + 1] = table.concat({slot.label, row[1], row[2], item[1], item[2],
            item.faction or "", item.suffix or "", item.source or "", companion[1], companion[2]}, "\\t")
        end
      end
    end
    return table.concat(records, "\\n")
  `, "read bundled gear rows").split("\n");
  assert.deepEqual(actual, expected, "Gear rows differ from Wowhead (slot, rank, source, ID, name, faction, suffix, per-item source, companion)");
  const names = [...html.matchAll(/\[tab name=\\"([^"\\]+)\\"\]/g)].map(([, name]) => name);
  assert.equal(sets.length, 2, "Expected two published Balance gear sets");
  assert.equal(names.length, sets.length, "Expected a name for each Balance gear set");
  const setPicks = execute(`
    local rows = {}
    for _, set in ipairs(addonTable.BiSGuides["druid-balance"].wowhead.sets) do
      for _, pick in ipairs(set.picks) do
        local item = pick[3]
        rows[#rows + 1] = table.concat({set.name, pick[1], pick[2], item[1], item[2], item.faction or "", pick[4]}, "\\t")
      end
    end
    return table.concat(rows, "\\n")
  `, "read bundled Balance gear sets").split("\n");
  assert(situations.length, "No Balance situational gear found");
  assert.deepEqual(setPicks, [...sets.flatMap((rows, i) => rows.map(row => names[i] + "\t" + row)), ...situations],
    "Balance gear sets or situational picks differ from Wowhead (set, position, slot, ID, name, faction, source)");
  const vendor = execute(`
    local prices = {}
    for id, price in pairs(addonTable.BiSGuides["druid-balance"].wowhead.reals) do prices[#prices + 1] = id .. ":" .. price end
    return table.concat(prices, "\\n")
  `, "read bundled Reals prices").split("\n").sort();
  assert.deepEqual(vendor, [...reals].map(([id, price]) => `${id}:${price}`).sort());
  const updated = html.match(/"dateModified"\s*:\s*"(\d{4}-\d{2}-\d{2})T/)?.[1];
  assert(updated, "No revision date found in the Wowhead guide's HTML");
  const snapshot = execute('return addonTable.BiSGuides["druid-balance"].wowhead.updated', "read bundled guide revision");
  assert.equal(snapshot, updated, "Review the updated guide before changing its bundled revision");
  console.log(`Wowhead ${updated}: ${actual.length} ranked picks across ${new Set(actual.map(line => line.split("\t")[0])).size} slots, ${setPicks.length - situations.length} picks across two sets, ${situations.length} situational picks, and ${vendor.length} Reals prices match.`);
}

function rankedGuideAudit(html, resto = false) {
  const key = resto ? "druid-restoration" : "druid-feral-dps";
  const spec = resto ? "Restoration" : "Feral";
  const slots = {
    "Head Armor": "Head", "Shoulder Armor": "Shoulders", "Back Armor": "Back", "Chest Armor": "Chest",
    "Wrist Armor": "Wrists", "Hand Armor": "Hands", "Waist Armor": "Waist", "Leg Armor": "Legs", "Feet Armor": "Feet",
    "Neck Jewelry": "Neck", "Ring Jewelry": "Rings", Trinkets: "Trinkets", Weapons: "2H Weapons", Idols: "Idols",
    "One-Handed Weapons": "1H Weapons", "Two-Handed Weapons": "2H Weapons", Offhands: "Offhands",
  };
  const tabStart = html.indexOf(resto ? "[tabs name=gear-sets]" : "[tabs uniform=true name=talent_builds]");
  assert(tabStart >= 0, `Missing ${spec} gear set tabs`);
  const setTabs = html.slice(tabStart);
  const tabPattern = resto ? /\[tab name=\\"([^"\\]+)\\"\]/g : /\[tab name=\\"([^"\\]+)\\" icon=/g;
  const setCount = 3;
  const setNames = [...setTabs.matchAll(tabPattern)].slice(0, setCount)
    .map(match => resto ? match[1].replace(/^Pre-Raid /, "") : match[1]);
  const reals = [];
  const slug = name => name.toLowerCase().replace(/'/g, "").replace(/ /g, "-");
  const expectedRanks = [], expectedSets = [];
  let set = 0;
  for (const section of html.split(/<h3\b[^>]*>/i)) {
    const heading = section.match(/^Best in Slot (.+?) for (Feral|Restoration) Druid in WoW: Forever<\/h3>/);
    for (const table of section.matchAll(/<table\b[^>]*>([\s\S]*?)<\/table>/gi)) {
      const [columns, ...rows] = table[1].split(/<\/tr>/i).filter(row => /<tr\b/i.test(row)).map(row =>
        [...row.matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/gi)].map(cell => cell[1]));
      const header = columns?.map(text).join("|");
      if (header !== "Rank|Item|Source" && header !== "Slot|Name|Source" && !(resto && header === "Item|Source")) continue;
      const isSet = header === "Slot|Name|Source";
      if (isSet) assert(setNames[set++], "Gear table without a corresponding Wowhead set tab");
      else assert(heading?.[2] === spec && slots[heading[1]], `Unknown ${spec} gear slot: ${heading?.[1]}`);
      let order = 0;
      for (const [rankOrSlot, itemCell, sourceCell] of rows) {
        if (text(itemCell) === "-") continue;
        const links = [...itemCell.matchAll(/item=(\d+)\/([^"?]+)(?:\?bonus=(\d+))?"[^>]*>([^<]+)<\/a>/g)];
        assert(links.length, `No item link in ${text(itemCell)}`);
        const source = text(sourceCell ?? "");
        order++;
        const token = resto && !isSet && /<\/a>\s*\(<a href="\/forever\/item=/.test(itemCell) ? links.pop() : null;
        links.forEach(([, id, itemSlug, bonus, label], index) => {
          const suffix = resto ? (text(itemCell).endsWith(" of Healing") ? " of Healing" : "")
            : (bonus || text(itemCell).endsWith(" of the Tiger") ? " of the Tiger" : "");
          const name = bonus ? itemSlug : text(label) + suffix;
          if (isSet) {
            const position = text(rankOrSlot);
            const slot = ({"Ring 1": "Rings", "Ring 2": "Rings", "Trinket 1": "Trinkets", "Trinket 2": "Trinkets",
              Wrist: "Wrists", "Main Hand": resto && id !== "266153" ? "1H Weapons" : "2H Weapons", "Off Hand": "Offhands", Ranged: "Idols"})[position] ?? position;
            expectedSets.push([setNames[set - 1], position, slot, id, name, suffix, source]);
          } else {
            const itemSource = links.length === 1 ? "" : resto ? text(sourceCell.split(/<br\b[^>]*>/i)[index])
              : source.split(/\s*\/\s*/)[index];
            const faction = resto && links.length > 1 ? ({"Illiyana Moonblaze": "Alliance", "Kelm Hargunth": "Horde"})[itemSource] : "";
            expectedRanks.push([slots[heading[1]], order, text(rankOrSlot), id, name, suffix, bonus ?? "",
              bonus ? text(itemCell) : "", source, itemSource, faction, token?.[1] ?? "", token ? text(token[4]) : ""]);
            const cost = resto && source.match(/^Pix Xizzix\s*\((\d+)\s*\)$/);
            if (cost) reals.push(`${id}:${cost[1]}`);
          }
        });
      }
    }
  }
  assert(expectedRanks.length && set === setCount, `Missing ranked rows or gear sets; pass the current Wowhead ${spec} guide HTML source`);
  const actualRanks = execute(`
    local data = addonTable.BiSGuides[${JSON.stringify(key)}].${resto ? "phase1" : "wowhead"}
    local records = {}
    for _, slot in ipairs(data.slots) do
      for position, row in ipairs(slot.rows) do
        for _, item in ipairs(row[3]) do
          records[#records + 1] = table.concat({slot.label, position, row[1], item[1], item[2], item.suffix or "",
            item.bonus or "", item.publishedName or "", row[2], item.source or "", ${resto ? 'item.faction or ""' : '""'},
            item.token and item.token[1] or "", item.token and item.token[2] or ""}, "\\t")
        end
      end
    end
    return table.concat(records, "\\n")
  `, `read ${spec} slot rankings`).split("\n").map(line => {
    const fields = line.split("\t");
    if (fields[6]) {
      assert(fields[4].endsWith(fields[5]) && fields[5]);
      fields[4] = slug(fields[4].slice(0, -fields[5].length));
    }
    return fields;
  });
  const actualSets = execute(`
    local records = {}
    local pack = addonTable.BiSGuides[${JSON.stringify(key)}]
    for _, data in ipairs({pack.phase1, pack.wowhead}) do
      for _, set in ipairs(data.sets) do
        ${resto ? "" : 'if data == pack.wowhead and set.name ~= "Recommended Pre-BiS" then break end'}
        for _, pick in ipairs(set.picks) do
          records[#records + 1] = table.concat({set.name, pick[1], pick[2], pick[3][1], pick[3][2],
            pick[3].suffix or "", pick[4]}, "\\t")
        end
      end
    end
    return table.concat(records, "\\n")
  `, `read ${spec} gear sets`).split("\n");
  assert.deepEqual(actualRanks, expectedRanks.map(row => row.map(String)), `${spec} Wowhead slot ranks differ`);
  assert.deepEqual(actualSets, expectedSets.map(row => row.join("\t")), `${spec} Wowhead set placements differ`);
  if (resto) {
    assert(reals.length, "Missing Wowhead Restoration Reals prices");
    const actualReals = execute(`
      local prices = {}
      for id, price in pairs(addonTable.BiSGuides["druid-restoration"].phase1.reals) do prices[#prices + 1] = id .. ":" .. price end
      return table.concat(prices, "\\n")
    `, "read Restoration Reals prices").split("\n");
    assert.deepEqual(actualReals.sort(), reals.sort());
    const updated = html.match(/"dateModified"\s*:\s*"(\d{4}-\d{2}-\d{2})T/)?.[1];
    for (const edition of ["phase1", "wowhead"]) {
      assert.equal(execute(`return addonTable.BiSGuides["druid-restoration"].${edition}.updated`, "read Restoration guide revision"), updated);
    }
  }
  const references = expectedRanks.filter(row => row[11]).length;
  console.log(`Wowhead ${spec}: ${actualRanks.length} ranked picks, ${actualSets.length} gear-set placements, sources, and suffixes match${resto ? `; ${references} Tier 1 token references and ${reals.length} Reals prices match` : ""}.`);
}

function tankGuideAudit(html) {
  const slots = {
    Weapons: "2H Weapons", "Head Armor": "Head", "Shoulder Armor": "Shoulders", "Back Armor": "Back",
    "Chest Armor": "Chest", "Wrist Armor": "Wrists", "Hand Armor": "Hands", "Waist Armor": "Waist",
    "Leg Armor": "Legs", "Feet Armor": "Feet", Rings: "Rings", "Neck Jewelry": "Neck", Idols: "Idols", Trinkets: "Trinkets",
  };
  const placements = {1: ["Head"], 2: ["Neck"], 3: ["Shoulders"], 5: ["Chest"], 6: ["Waist"], 7: ["Legs"],
    8: ["Feet"], 9: ["Wrists"], 10: ["Hands"], 11: ["Ring 1", "Rings"], 12: ["Ring 2", "Rings"],
    13: ["Trinket 1", "Trinkets"], 14: ["Trinket 2", "Trinkets"], 15: ["Back"], 16: ["Main Hand", "2H Weapons"], 18: ["Idols"]};
  const sourceText = value => value.replace(/\s+\/\s+/g, " ");
  const suffixText = label => ` of ${label === "Stamina" ? "" : "the "}${label}`;
  const expectedRanks = [], expectedNiches = [], expectedSet = [], prices = [];
  for (const section of html.split(/<h3\b[^>]*>/i)) {
    const heading = section.match(/^Best (?:in Slot )?(.+?) for Feral Druid Tanks in WoW: Forever<\/h3>/);
    for (const table of section.matchAll(/<table\b[^>]*>([\s\S]*?)<\/table>/gi)) {
      const [columns, ...rows] = [...table[1].matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(row =>
        [...row[1].matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/gi)].map(cell => cell[1]));
      const header = columns?.map(text).join("|");
      if (header !== "Rank|Item|Source" && header !== "Niche|Item|Source") continue;
      const slot = slots[heading?.[1]];
      assert(slot, `Unknown Feral Tank slot: ${heading?.[1]}`);
      rows.forEach(([rankCell, itemCell, sourceCell], index) => {
        const links = [...itemCell.matchAll(/href="[^"]*\/item=(\d+)\/[^"?]+(?:\?bonus=(\d+))?"[^>]*>([\s\S]*?)<\/a>/g)];
        assert(links.length, `Missing Tank item link: ${text(itemCell)}`);
        const source = text(sourceCell);
        const token = sourceCell.match(/href="[^"]*\/item=(\d+)\/[^"]+"[^>]*>([\s\S]*?)<\/a>/);
        const niche = header.startsWith("Niche");
        const [tier, ...qualifier] = text(rankCell.replace(/](?=<span)/, " ")).split(" ");
        const rank = (tier.toUpperCase() === "BIS" ? "BiS" : tier) + (qualifier.length ? ` - ${qualifier.join(" ")}` : "");
        for (const [linkIndex, link] of links.entries()) {
          const [anchor, id, bonus, label] = link;
          const name = text(label);
          const part = links.length > 1 ? sourceCell.split(/<br\b[^>]*>/i)[linkIndex] : "";
          const itemSource = text(part);
          const faction = /side_horde|Warsong Outriders|The Defilers|Revantusk/.test(part) || id === "12544" ? "Horde"
            : /side_alliance|Silverwing Sentinels|The League of Arathor|Saving Sharpbeak/.test(part) || ["20059", "260205"].includes(id) ? "Alliance" : "";
          if (niche) {
            expectedNiches.push([text(rankCell), slot, id, name, sourceText(itemSource || source), faction].join("\t"));
            continue;
          }
          const rolls = text(itemCell.slice(link.index + anchor.length)).match(/^\((.*)\)$/)?.[1];
          const suffixes = rolls ? rolls.split(/,\s*/).map(suffixText).join(",") : "";
          expectedRanks.push([slot, index + 1, rank, id, name, suffixes, bonus ?? "", sourceText(source), itemSource, faction,
            token?.[1] ?? "", token ? text(token[2]) : ""].join("\t"));
          const price = source.match(/^(\d+) Tarnished Undermine Real$/);
          if (price) prices.push(`${id}:${price[1]}`);
        }
      });
    }
  }
  const tabs = new Map([...html.matchAll(/<button\b[^>]*data-href="#(bis-sets-[^"]+)"[^>]*>(.*?)<\/button>/g)]
    .map(([, id, label]) => [id, text(label)]));
  const panels = html.split(/id="tab-(bis-sets-[^"]+)"/);
  assert.equal(tabs.size, 3, "Save all three Feral Tank build tabs");
  for (let i = 1; i < panels.length; i += 2) {
    const tab = tabs.get(panels[i]);
    assert(tab, `Unknown Tank gear pane: ${panels[i]}`);
    const before = expectedSet.length;
    for (const card of panels[i + 1].split(/<div class="wow-gear-slot"\s/).slice(1)) {
      const item = card.match(/<a class="wow-gear-slot-name"([^>]*)>([^<]*)<\/a>/);
      if (!item) continue;
      const [, attributes, label] = item;
      const id = attributes.match(/href="[^"]*\/item=(\d+)\//)?.[1];
      if (!id) continue;
      const number = card.match(/data-slot-id="(\d+)"/)?.[1];
      assert(placements[number], `Unknown Feral Tank gear planner slot: ${number}`);
      const [position, group = position] = placements[number];
      const name = text(label);
      const suffix = name.match(/ of the Champion$/)?.[0] ?? "";
      const bonus = attributes.match(/bonus=(\d+)/)?.[1] ?? "";
      expectedSet.push([tab, position, group, id, name, suffix, bonus, id === "20071" ? "Alliance" : ""].join("\t"));
    }
    assert(expectedSet.length > before, `Open ${tab} and wait for the gear planner to load`);
  }
  assert(expectedRanks.length && expectedSet.length && expectedNiches.length && prices.length,
    "Save the rendered Wowhead Tank guide content after all gear planners load");
  const data = 'local pack = addonTable.BiSGuides["druid-feral-tank"]; local guide = pack.phase1';
  const actualRanks = execute(`${data}
    local records = {}
    for _, slot in ipairs(guide.slots) do
      for index, row in ipairs(slot.rows) do
        for _, item in ipairs(row[3]) do
          records[#records + 1] = table.concat({slot.label, index, row[1], item[1], item[2],
            item.suffix and table.concat(item.suffix, ",") or "", item.bonus or "", (row[2]:gsub(" / ", " ")),
            item.source or "", item.faction or "", item.token and item.token[1] or "", item.token and item.token[2] or ""}, "\\t")
        end
      end
    end
    return table.concat(records, "\\n")
  `, "read Feral Tank slot rankings").split("\n");
  const actualSet = execute(`${data}
    local records = {}
    for _, mode in ipairs({guide, pack.wowhead}) do
      for _, set in ipairs(mode.sets) do
        if not set.contextLabel then
          for _, pick in ipairs(set.picks) do
            local item = pick[3]
            records[#records + 1] = table.concat({set.name, pick[1], pick[2], item[1], item[2], item.suffix or "", item.bonus or "", item.faction or ""}, "\\t")
          end
        end
      end
    end
    return table.concat(records, "\\n")
  `, "read Feral Tank gear planners").split("\n");
  const actualNiches = execute(`${data}
    local records = {}
    for _, pick in ipairs(guide.sets[3].picks) do
      records[#records + 1] = table.concat({pick[1], pick[2], pick[3][1], pick[3][2], (pick[4]:gsub(" / ", " ")), pick[3].faction or ""}, "\\t")
    end
    return table.concat(records, "\\n")
  `, "read Feral Tank situational trinkets").split("\n");
  const actualPrices = execute(`${data}
    local records = {}
    for id, price in pairs(guide.reals) do records[#records + 1] = id .. ":" .. price end
    return table.concat(records, "\\n")
  `, "read Feral Tank Reals prices").split("\n");
  assert.deepEqual(actualRanks, expectedRanks, "Feral Tank Wowhead rank, ID, suffix, faction, or source differs");
  assert.deepEqual(actualSet, expectedSet, "Feral Tank embedded Wowhead set differs");
  assert.deepEqual(actualNiches, expectedNiches, "Feral Tank situational Wowhead trinkets differ");
  assert.deepEqual(actualPrices.filter(row => prices.some(price => price.split(":")[0] === row.split(":")[0])).sort(), prices.sort());
  console.log(`Wowhead Feral Tank: ${actualRanks.length} ranked picks, ${actualSet.length} set placements, ${actualNiches.length} situational trinkets, and ${prices.length} published Reals prices match.`);
}

function retributionGuideAudit(html) {
  const labels = {head: "Head", shoulder: "Shoulders", back: "Back", chest: "Chest", wrist: "Wrists", hand: "Hands",
    waist: "Waist", leg: "Legs", feet: "Feet", neck: "Neck", ring: "Rings", trinket: "Trinkets",
    "two-hand-weapon": "2H Weapons", libram: "Relics"};
  const positions = {1: "Head", 2: "Neck", 3: "Shoulders", 5: "Chest", 6: "Waist", 7: "Legs", 8: "Feet", 9: "Wrists",
    10: "Hands", 11: "Ring 1", 12: "Ring 2", 13: "Trinket 1", 14: "Trinket 2", 15: "Back", 16: "Main Hand", 18: "Relics"};
  const names = new Map([...html.matchAll(/<button\b[^>]*data-href="#(best-in-slot-sets-[^"]+)"[^>]*>([\s\S]*?)<\/button>/gi)]
    .map(m => [m[1], text(m[2])]));
  const modes = {"pre-raid": "wowhead", "unsealed-wrath": "phase1", shockadin: "phase1.alternate"};
  const prices = new Set();
  const panels = html.split(/<div\b[^>]*id="tab-/i).slice(1);
  for (const [mode, field] of Object.entries(modes)) {
    const ranks = [], sets = [], indexes = new Map();
    for (const panel of panels) {
      const id = panel.slice(0, panel.indexOf('"'));
      if (names.has(id)) {
        const name = names.get(id);
        const build = name.startsWith("Pre-Raid:") ? "pre-raid" : name.endsWith("(UW)") ? "unsealed-wrath" : "shockadin";
        if (mode !== build) continue;
        assert.match(panel, /<section class="gear-planner"[^>]*data-tab="gear"/, `Load ${name} before saving HTML`);
        const start = sets.length;
        for (const card of panel.split(/<div class="wow-gear-slot"\s/).slice(1)) {
          const item = card.match(/<a class="wow-gear-slot-name"[^>]*href="[^"]*\/forever\/item=(\d+)\/[^"?]+"[^>]*>([^<]*)<\/a>/);
          if (!item) continue;
          const pos = positions[card.match(/data-slot-id="(\d+)"/)?.[1]];
          assert(pos, `Unknown ${name} position`);
          const slot = pos.startsWith("Ring") ? "Rings" : pos.startsWith("Trinket") ? "Trinkets" : pos === "Main Hand" ? "2H Weapons" : pos;
          sets.push([name, pos, slot, item[1], text(item[2])].join("\t"));
        }
        assert.equal(sets.length - start, 16, `Incomplete ${name} Gear pane`);
        continue;
      }
      const section = id.match(/^(.+)-rankings-(.+)$/);
      if (!section) continue;
      const slot = labels[section[1]];
      const scope = section[2] === "pre-raid-fast-shockadin" ? "pre-raid" : section[2];
      assert(slot && modes[scope], `Unknown Retribution table: ${id}`);
      if (scope !== mode) continue;
      const table = panel.match(/<table\b[^>]*>([\s\S]*?)<\/table>/i);
      assert(table, `Missing ${id} table`);
      const [header, ...rows] = [...table[1].matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(row =>
        [...row[1].matchAll(/<t[dh]\b[^>]*>([\s\S]*?)<\/t[dh]>/gi)].map(m => m[1]));
      assert.deepEqual(header.map(text), ["Rank", "Item", "Source"]);
      for (const [rank, items, source] of rows) {
        const index = (indexes.get(slot) ?? 0) + 1;
        indexes.set(slot, index);
        const picks = items.split(/<br\b[^>]*>/i);
        const sources = source.split(/<br\b[^>]*>/i).map(text);
        assert(picks.length === 1 || sources.length === 1 || picks.length === sources.length);
        picks.forEach((cell, i) => {
          const item = cell.match(/href="[^"]*\/forever\/item=(\d+)\//);
          assert(item, `Missing ${id} item in row ${index}`);
          const faction = cell.match(/side_(alliance|horde)\.gif/i)?.[1];
          const name = text(cell);
          ranks.push([slot, index, text(rank), item[1], name, sources.join(" / "),
            picks.length > 1 && sources.length > 1 ? sources[i] : "", faction ? faction[0].toUpperCase() + faction.slice(1) : "",
            name.match(/ of Healing$/)?.[0] ?? ""].join("\t"));
          const price = text(source).match(/(\d+)x Tarnished Undermine Real$/);
          if (price) prices.add(`${item[1]}:${price[1]}`);
        });
      }
    }
    assert.equal(indexes.size, Object.keys(labels).length);
    assert.equal(sets.length, mode === "pre-raid" ? 48 : 16);
    const data = `local guide = addonTable.BiSGuides["paladin-retribution"].${field}`;
    const bundled = execute(`${data}
      local rows = {}
      for _, slot in ipairs(guide.slots) do
        for i, row in ipairs(slot.rows) do
          for _, item in ipairs(row[3]) do
            rows[#rows + 1] = table.concat({slot.label, i, row[1], item[1], item[2], row[2], item.source or "",
              item.faction or "", item.suffix or ""}, "\\t")
          end
        end
      end
      for _, set in ipairs(guide.sets) do
        for _, pick in ipairs(set.picks) do
          rows[#rows + 1] = table.concat({set.name, pick[1], pick[2], pick[3][1], pick[3][2]}, "\\t")
        end
      end
      return table.concat(rows, "\\n")
    `, `read Retribution ${mode}`).split("\n");
    assert.deepEqual(bundled, [...ranks, ...sets], `Retribution ${mode} rankings or sets differ`);
    console.log(`Wowhead Retribution ${mode}: ${ranks.length} ranked picks, ${sets.length} set placements match.`);
  }
  const bundledPrices = execute(`
    local prices = {}
    for id, cost in pairs(addonTable.BiSGuides["paladin-retribution"].wowhead.reals) do prices[#prices + 1] = id .. ":" .. cost end
    return table.concat(prices, "\\n")
  `, "read Retribution Reals prices").split("\n");
  assert.deepEqual(bundledPrices.sort(), [...prices].sort());
  console.log(`Wowhead Retribution: ${prices.size} Reals prices match.`);
}

function protectionGuideAudit(html) {
  const spec = "Protection";
  html = html.replace(/<noscript\b[^>]*>[\s\S]*?<\/noscript>/gi, "");
  const slots = {
    "Head Armor": "Head", "Shoulder Armor": "Shoulders", "Back Armor": "Back", "Chest Armor": "Chest",
    "Wrist Armor": "Wrists", "Hand Armor": "Hands", "Waist Armor": "Waist", "Leg Armor": "Legs", "Feet Armor": "Feet",
    "Neck Jewelry": "Neck", "Ring Jewelry": "Rings", "Offensive Trinkets": "Trinkets", "Defensive Trinkets": "Trinkets", Librams: "Relics",
    "One-Handed Weapons": "1H Weapons", Shields: "Offhands",
  };
  const rankings = [], builds = [], prices = [];
  let trinketRows = 0;
  for (const section of html.split(/<h3\b[^>]*>/i)) {
    const heading = section.match(new RegExp(`^Best in Slot (.+?) for ${spec} Paladin in WoW: Forever</h3>`));
    if (!heading) continue;
    const slot = slots[heading[1]];
    assert(slot, `Unknown ${spec} slot: ${heading[1]}`);
    const table = section.match(/<table\b[^>]*>([\s\S]*?)<\/table>/i);
    assert(table, `Missing ranked table for ${slot}`);
    const [columns, ...rows] = [...table[1].matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(row =>
      [...row[1].matchAll(/<t[dh]\b[^>]*>([\s\S]*?)<\/t[dh]>/gi)].map(cell => cell[1]));
    assert.deepEqual(columns.map(text), ["Rank", "Item", "Source"]);
    for (const [index, [rank, items, source]] of rows.entries()) {
      const link = items.match(/href="[^"]*\/forever\/item=(\d+)\//);
      assert(link, `Missing item in ${heading[1]} row ${index + 1}`);
      assert.equal((items.match(/href="[^"]*\/forever\/item=/g) ?? []).length, 1);
      const name = text(items);
      const suffix = name.match(/ of the Defender$/)?.[0] ?? "";
      const sourceText = source.split(/<br\b[^>]*>/i).map(text).join(" / ");
      const order = slot === "Trinkets" ? ++trinketRows : index + 1;
      rankings.push([slot, order, text(rank), link[1], name, sourceText, suffix].join("\t"));
      const cost = sourceText.match(/^(\d+)x? Tarnished Undermine Real$/);
      if (cost) prices.push(`${link[1]}:${cost[1]}`);
    }
  }
  const gearSlots = {1: "Head", 2: "Neck", 3: "Shoulders", 5: "Chest", 6: "Waist", 7: "Legs", 8: "Feet",
    9: "Wrists", 10: "Hands", 11: "Ring 1", 12: "Ring 2", 13: "Trinket 1", 14: "Trinket 2", 15: "Back",
    16: "Main Hand", 17: "Off Hand", 18: "Relics"};
  const tabPrefix = /<div\b[^>]*id="tab-bis-lists-/i;
  const tabLabels = {"defensive-balanced": "Defensive/Balanced", "standard-offensive": "Standard Offensive",
    "soc-offensive": "SoC Offensive", "shockprot-offensive": "Shockprot Offensive",
    "pre-raid-bis": "Pre-Raid BIS", "budget-pre-raid": "Budget Pre-Raid"};
  const foundBuilds = [];
  for (const tab of html.split(tabPrefix).slice(1)) {
    const name = tabLabels[tab.slice(0, tab.indexOf('"'))];
    assert(name, "Unknown Protection gear tab");
    foundBuilds.push(name);
    const gear = tab.match(/<section class="gear-planner"[^>]*data-tab="gear"[^>]*>/i);
    assert(gear, `Load the ${name} Gear pane before saving HTML`);
    const picks = [];
    for (const card of tab.slice(gear.index + gear[0].length).split(/<div class="wow-gear-slot"\s/).slice(1)) {
      const anchor = card.match(/<a class="wow-gear-slot-name"[^>]*href="[^"]*\/forever\/item=(\d+)\/[^"?]+"[^>]*>([^<]*)<\/a>/);
      if (!anchor) continue;
      const position = gearSlots[card.match(/data-slot-id="(\d+)"/)?.[1]];
      assert(position, "Unknown Protection gear planner position");
      const group = position.startsWith("Ring") ? "Rings" : position.startsWith("Trinket") ? "Trinkets"
        : position === "Main Hand" ? "1H Weapons" : position === "Off Hand" ? "Offhands" : position;
      const itemName = text(anchor[2]);
      picks.push([name, position, group, anchor[1], itemName, itemName.match(/ of the Defender$/)?.[0] ?? ""].join("\t"));
    }
    assert.equal(picks.length, 17, `Incomplete ${name} Gear pane in snapshot`);
    builds.push(...picks);
  }
  assert.deepEqual(foundBuilds, Object.values(tabLabels));
  assert(rankings.length && prices.length, `Save the rendered ${spec} guide with all Gear panes loaded`);
  const data = `local pack = addonTable.BiSGuides["paladin-protection"]
    local guide = pack.phase1`;
  const actualRanks = execute(`${data}
    local records = {}
    for _, slot in ipairs(guide.slots) do
      for index, row in ipairs(slot.rows) do
        for _, item in ipairs(row[3]) do
          records[#records + 1] = table.concat({slot.label, index, row[1], item[1], item[2], row[2],
            item.suffix or ""}, "\\t")
        end
      end
    end
    return table.concat(records, "\\n")
  `, `read ${spec} slot rankings`).split("\n");
  const actualBuilds = execute(`${data}
    local records = {}
    for _, guideData in ipairs({guide, pack.wowhead}) do
      for _, set in ipairs(guideData.sets) do
        for _, pick in ipairs(set.picks) do
          records[#records + 1] = table.concat({set.name, pick[1], pick[2], pick[3][1], pick[3][2], pick[3].suffix or ""}, "\\t")
        end
      end
    end
    return table.concat(records, "\\n")
  `, `read ${spec} builds`).split("\n");
  const actualPrices = execute(`${data}
    local rows = {}
    for id, price in pairs(guide.reals) do rows[#rows + 1] = id .. ":" .. price end
    return table.concat(rows, "\\n")
  `, `read ${spec} Reals prices`).split("\n");
  assert.deepEqual(actualRanks, rankings, `${spec} Wowhead Phase 1 slot ranks, sources, or suffixes differ`);
  assert.deepEqual(actualBuilds, builds, `${spec} Wowhead builds differ`);
  const publishedIds = new Set(prices.map(price => price.split(":")[0]));
  assert.deepEqual(actualPrices.filter(row => publishedIds.has(row.split(":")[0])).sort(), prices.sort());
  console.log(`Wowhead ${spec}: ${rankings.length} ranked picks, ${builds.length} set placements, and ${prices.length} published Reals prices match.`);
}

function holyGuideAudit(html) {
  const slots = {
    "Head Armor": "Head", "Shoulder Armor": "Shoulders", "Back Armor": "Back", "Chest Armor": "Chest",
    "Wrist Armor": "Wrists", "Hand Armor": "Hands", "Waist Armor": "Waist", "Leg Armor": "Legs", "Feet Armor": "Feet",
    "Neck Jewelry": "Neck", "Ring Jewelry": "Rings", Trinkets: "Trinkets", Weapons: "Weapons", "Shields and Offhands": "Offhands", Librams: "Relics",
  };
  function tables(section) {
    return [...section.matchAll(/<table\b[^>]*>([\s\S]*?)<\/table>/gi)].map(table =>
      [...table[1].matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(row =>
        [...row[1].matchAll(/<t[dh]\b[^>]*>([\s\S]*?)<\/t[dh]>/gi)].map(cell => cell[1])));
  }
  function items(cell) {
    const links = [...cell.matchAll(/<a\b[^>]*href="[^"]*\/forever\/item=(\d+)\/[^"?]+"[^>]*>([\s\S]*?)<\/a>/gi)];
    assert(links.length, `Missing Holy gear item link: ${text(cell)}`);
    return links.map(([, id, name]) => [id, text(name)]);
  }
  const ranked = [], prices = [];
  assert.match(html, /Raid Best In Slot Gear for Holy Paladin in WoW: Forever/);
  const sections = html.replace(/<noscript\b[^>]*>[\s\S]*?<\/noscript>/gi, "").split(/<h3\b[^>]*>/i);
  for (const section of sections.slice(1)) {
    const heading = section.match(/^Best in Slot (.+?) for Holy Paladin in WoW: Forever<\/h3>/);
    if (!heading) continue;
    const slot = slots[heading[1]];
    assert(slot, `Unknown Holy ranked slot: ${heading[1]}`);
    const [columns, ...rows] = tables(section)[0];
    assert.deepEqual(columns.map(text), ["Rank", "Item", "Source"]);
    for (const [index, [rank, cell, source]] of rows.entries()) {
      const token = /href="[^"]*\/forever\/item=/.test(source) ? items(source)[0] : ["", ""];
      const variants = items(cell);
      for (const [indexInRow, [id, name]] of variants.entries()) {
        const faction = /Lamellar|Darkspear|Battle Healer/.test(name) ? "Horde" :
          /Luminous|Theramore|Caretaker/.test(name) ? "Alliance" : "";
        let variantSource = "";
        if (variants.length > 1) {
          const [, factions, standing] = text(source).match(/^(.+) (\(\w+\))$/);
          variantSource = factions.split("/")[indexInRow] + " " + standing;
        }
        ranked.push([slot, index + 1, text(rank), id, name, text(source), faction, variantSource, ...token].join("\t"));
        const price = text(source).match(/^Pix Xizzix \(Stranglethorn Vale\): (\d+)$/);
        if (price) prices.push(`${id}:${price[1]}`);
      }
    }
  }
  const raid = html.split(/<h2\b[^>]*id="pre-raid-best-in-slot-gear"[^>]*>/i)[1]?.split(/<h3\b[^>]*>Best in Slot /i, 1)[0];
  assert(raid, "Save the rendered Holy raid guide with the Gear pane loaded");
  const gear = tables(raid).find(([header]) => header?.map(text).join("|") === "Slot|Name|Source");
  assert(gear, "Missing Holy raid Gear table");
  const placementGroups = {Wrist: "Wrists", "Ring 1": "Rings", "Ring 2": "Rings", "Trinket 1": "Trinkets",
    "Trinket 2": "Trinkets", "Main Hand": "Weapons", "Off Hand": "Offhands", Ranged: "Relics"};
  const build = gear.slice(1).map(([label, cell, source]) => {
    const position = text(label);
    const [[id, name]] = items(cell);
    return [position, placementGroups[position] ?? position, id, name, text(source)].join("\t");
  });
  const plannerPositions = {1: "Head", 2: "Neck", 3: "Shoulders", 5: "Chest", 6: "Waist", 7: "Legs", 8: "Feet",
    9: "Wrist", 10: "Hands", 11: "Ring 1", 12: "Ring 2", 13: "Trinket 1", 14: "Trinket 2", 15: "Back",
    16: "Main Hand", 17: "Off Hand", 18: "Ranged"};
  const planner = raid.split(/<div class="wow-gear-slot"\s/).slice(1).flatMap(card => {
    const item = card.match(/<a class="wow-gear-slot-name"[^>]*href="[^"]*\/forever\/item=(\d+)\//);
    if (!item) return [];
    const position = plannerPositions[card.match(/data-slot-id="(\d+)"/)?.[1]];
    assert(position, "Unknown Holy gear planner position");
    return [`${position}:${item[1]}`];
  });
  assert.deepEqual(planner.sort(), build.map(row => {
    const [position, , id] = row.split("\t");
    if (position === "Legs") {
      assert.equal(id, "278414", "Review Holy Gear table and planner legs when either changes");
      return "Legs:278967"; // The planner uses Kilt of Eternal Devotion instead of Miststalker Leggings.
    }
    return `${position}:${id}`;
  }).sort(), "Holy Gear table and embedded planner disagree");
  const data = 'local guide = addonTable.BiSGuides["paladin-holy"].phase1';
  const actualRanks = execute(`${data}
    local rows = {}
    for _, slot in ipairs(guide.slots) do
      for position, row in ipairs(slot.rows) do
        for _, item in ipairs(row[3]) do
          rows[#rows + 1] = table.concat({slot.label, position, row[1], item[1], item[2], row[2],
            item.faction or "", item.source or "", item.token and item.token[1] or "", item.token and item.token[2] or ""}, "\\t")
        end
      end
    end
    return table.concat(rows, "\\n")
  `, "read Holy Wowhead slot ranks").split("\n");
  const actualBuild = execute(`${data}
    local rows = {}
    for _, pick in ipairs(guide.sets[1].picks) do
      rows[#rows + 1] = table.concat({pick[1], pick[2], pick[3][1], pick[3][2], pick[4]}, "\\t")
    end
    return table.concat(rows, "\\n")
  `, "read Holy Wowhead build").split("\n");
  const actualPrices = execute(`${data}
    local rows = {}
    for _, slot in ipairs(guide.slots) do
      for _, row in ipairs(slot.rows) do
        for _, item in ipairs(row[3]) do
          local price = addonTable.BiSGuides["paladin-holy"].wowhead.reals[item[1]]
          if price then rows[#rows + 1] = item[1] .. ":" .. price end
        end
      end
    end
    return table.concat(rows, "\\n")
  `, "read Holy Wowhead Reals prices").split("\n");
  assert.deepEqual(actualRanks, ranked, "Holy Wowhead rank, ID, name, or source differs");
  assert.deepEqual(actualBuild, build, "Holy Wowhead build differs");
  assert.deepEqual(actualPrices.sort(), prices.sort());
  console.log(`Wowhead Holy Phase 1: ${ranked.length} ranked picks, ${build.length} build placements, and ${prices.length} Reals prices match.`);
}

function wowtbcAudit(json, variant = "balance") {
  const { spec, bisList, gearData } = JSON.parse(json).result.pageContext;
  const className = ["retribution", "protection", "holy"].includes(variant) ? "paladin" : "druid";
  assert.equal(spec, `${variant.replace(" ", "-")}-${className}`);
  assert.equal(bisList.class, className);
  assert.equal(bisList.spec, variant);
  const key = `${className}-${variant.replace(" ", "-")}`;
  const items = new Map(gearData.map(item => [item.id, item]));
  const ids = new Set();
  const modes = ["pre-raid", "pre-raid-realistic", ...(bisList.t1 ? ["t1"] : [])];
  const placements = modes.map(view => {
    const phase = bisList[view];
    const groups = Object.entries(phase.gear);
    if (variant === "balance" && phase.offHandOptions) {
      assert(!phase.gear["off hand"], "Conditional off-hands must not replace an equipped off-hand");
      const weapon = groups.findIndex(([slot]) => slot === "weapon");
      groups.splice(weapon + 1, 0, ["off hand", phase.offHandOptions]);
    }
    return groups;
  });
  const expected = placements.flatMap((groups, mode) =>
    groups.flatMap(([slot, gear]) => gear.map(pick => {
      const item = items.get(pick.id);
      assert.equal(pick.name, item.name);
      ids.add(item.id);
      return [mode + 1, slot, pick.alternative ? "Alternative" : "BiS", item.id, item.name,
        item.source ?? "", item.source_type ?? "", item.slot === "two-hand" ? "2H" : "",
        item.other_stats?.requirement !== item.source ? item.other_stats?.requirement ?? "" : ""].join("\t");
    })));
  const actual = execute(`
    local guide = addonTable.BiSGuides[${JSON.stringify(key)}].wowtbc
    local rows = {}
    for mode, list in ipairs(guide.lists) do
      for _, placement in ipairs(list) do
        for index = 2, #placement do
          local id = placement[index]
          local item = guide.items[id]
          rows[#rows + 1] = table.concat({mode, placement[1], index == 2 and not placement.alternativesOnly and "BiS" or "Alternative",
            id, item[1], item[2], item[3] or "", item.twoHanded and "2H" or "", item.requirement or ""}, "\\t")
        end
      end
    end
    return table.concat(rows, "\\n")
  `, "read bundled WoWTBC.gg rows").split("\n");
  assert.deepEqual(actual, expected, "WoWTBC.gg gear differs in mode, placement, rank, ID, name, or acquisition");
  if (variant === "balance") {
    execute(`
      local catalog = addonTable.BiS.Catalog.GetCatalog("druid-balance")
      local head
      for _, slot in ipairs(catalog.slots) do if slot.label == "Head" then head = slot; break end end
      assert(catalog.guideViews.t1Rank and head.t1Rank[1][1].item[1] == 278457,
        "Balance T1 should be available and keep its published #1 head pick")
      assert(catalog.items[278457].badgeLabels[4] == "WoWTBC T1 #1: BiS",
        "Balance T1 should add its own item badge")
      local circlet = catalog.items[278940]
      assert(circlet.order.t1Rank[1] == 9 and not circlet.order.wowtbcRank
        and circlet.wowtbcSource:find("Del'lynar Songwood", 1, true),
        "Keep the confirmed raid drop out of Pre-Raid and show its boss in T1")
      local grimoire = catalog.items[17067]
      assert(grimoire.badgeLabels[4] == "WoWTBC T1 #1: Alt" and not grimoire.order.wowtbcRank,
        "The first conditional off-hand is not T1 BiS or a Pre-Raid pick")
    `, "check Balance T1 catalog labels");
  }
  if (variant.startsWith("feral ") || className === "paladin") {
    const wowheadIds = execute(`
      local ids = {}
      for _, slot in ipairs(addonTable.BiSGuides[${JSON.stringify(key)}].wowhead.slots) do
        for _, row in ipairs(slot.rows) do
          for _, item in ipairs(row[3]) do ids[#ids + 1] = item[1] end
        end
      end
      return table.concat(ids, ",")
    `, "identify Wowhead picks in the vendor metadata").split(",").map(Number);
    const prices = [...new Set([...ids, ...wowheadIds])].flatMap(id => {
      const match = items.get(id)?.source_type?.match(/^(\d+) Tarnished Undermine Real$/);
      return match ? [`${id}:${match[1]}`] : [];
    }).sort();
    const bundled = execute(`
      local prices = {}
      for id, price in pairs(addonTable.BiSGuides[${JSON.stringify(key)}].wowhead.reals) do prices[#prices + 1] = id .. ":" .. price end
      return table.concat(prices, "\\n")
    `, "read bundled Reals prices").split("\n").filter(row => items.has(Number(row.split(":")[0]))).sort();
    assert(prices.length);
    assert.deepEqual(bundled, prices);
    console.log(`WoWTBC.gg ${className} ${variant}: ${prices.length} Reals prices match.`);
  }
  const modeNames = ["Pre-Raid", "Realistic", ...(bisList.t1 ? ["T1"] : [])];
  const counts = placements.map((groups, i) => `${groups.reduce((count, [, gear]) => count + gear.length, 0)} ${modeNames[i]}`);
  console.log(`WoWTBC.gg ${className} ${variant}: ${counts.join(", ")} placements (${ids.size} distinct items) match.`);
}

try {
  execute(`
    local function noop() end
    function MakeLink(id, name) return "|cffffffff|Hitem:" .. id .. "|h[" .. name .. "]|h|r" end
    local items = {[226773] = {"Feralheart Cowl", 4}, [10250] = {"Master's Hat", 2}, [22267] = {"Spellweaver's Turban", 3}}
    items[20069] = {"Ironbark Staff", 4}
    items[280027] = {"Crownroar Chestplate", 3}
    ITEM_QUALITY_COLORS = {
      [2] = {r = 0.12, g = 1, b = 0},
      [3] = {r = 0, g = 0.44, b = 0.87},
      [4] = {r = 0.64, g = 0.21, b = 0.93},
    }
    cached, inventory, chat = {}, {}, {}
    C_Item = {
      GetItemInfo = function(id)
        if cached[id] then
          local name, quality = table.unpack(items[id])
          return name, MakeLink(id, name), quality
        end
      end,
      GetItemInfoInstant = function(value)
        local id = tonumber(value) or tonumber(value:match("|Hitem:(%d+)"))
        return id, nil, nil, id == 20069 and "INVTYPE_2HWEAPON" or "INVTYPE_WEAPON", id == 226773 and 133153
      end,
    }
    function GetInventorySlotInfo(slot) return slot, "slot texture" end
    function GetInventoryItemLink(_, slot, extra)
      assert(not extra)
      return inventory[slot]
    end
    Enum = {TooltipDataType = {Item = 1}}
    callbacks = {}
    TooltipDataProcessor = {AddTooltipPostCall = function(_, callback) callbacks[#callbacks + 1] = callback end}
    function PlainLines(tooltip)
      return (table.concat(tooltip.lines, ", "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    end
    function Hover(tooltip, id, name, appended)
      tooltip.lines, tooltip.name, tooltip.primary = {}, name, {id = id}
      local data = appended and {id = id} or tooltip.primary
      for _, callback in ipairs(callbacks) do callback(tooltip, data) end
      return PlainLines(tooltip)
    end
    ChatFrameUtil = {InsertLink = function(link) chat[#chat + 1] = link end}
    function IsModifiedClick() return shift end
    function IsShiftKeyDown() return shift end
    function UnitClass() return "Druid", playerClass or "DRUID" end
    MenuUtil = {CreateContextMenu = function(owner, generate)
      guideMenu = {radios = {}, titles = {}}
      function guideMenu:CreateTitle(title) self.titles[#self.titles + 1] = title end
      function guideMenu:CreateRadio(label, isSelected, choose, key)
        self.radios[label] = {selected = function() return isSelected(key) end, click = function() choose(key) end}
      end
      generate(owner, guideMenu)
    end}
    local function setters(widget, keys)
      for key in keys:gmatch("%S+") do
        widget["Set" .. key] = function(self, value) self[key] = value end
      end
      return widget
    end
    local origin = {
      TOPLEFT = {0, 1}, TOPRIGHT = {1, 1}, BOTTOMLEFT = {0, 0}, BOTTOMRIGHT = {1, 0},
      LEFT = {0, 0.5}, RIGHT = {1, 0.5}, CENTER = {0.5, 0.5}, TOP = {0.5, 1}, BOTTOM = {0.5, 0},
    }
    local function extent(coords, size)
      if coords[0] and coords[1] then return coords[0], coords[1] - coords[0] end
      size = size or 0
      for fraction, value in pairs(coords) do return value - fraction * size, size end
      return 0, size
    end
    local function uncolor(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local function region(parent)
      local frame = setters({parent = parent, scripts = {}, points = {}, children = {}, regions = {}, shown = true},
        "Width Height FrameStrata FrameLevel HighlightTexture Texture Text Orientation ThumbTexture ClipsChildren Scale Spacing Movable Alpha Enabled MaxLines JustifyV")
      function frame:SetSize(width, height)
        if self.Width == width and self.Height == height then return end
        self.Width, self.Height = width, height
        self:Fire("OnSizeChanged", width, height)
      end
      function frame:SetPoint(point, target, relative, x, y)
        if type(target) ~= "table" then target, relative, x, y = self.parent, point, target, relative end
        self.points[point] = {target, relative, x or 0, y or 0}
      end
      function frame:ClearAllPoints() self.points = {}; self.allPoints = nil end
      function frame:SetAllPoints(target) self.allPoints = target or self.parent end
      function frame:GetScale() return self.Scale or 1 end
      function frame:GetEffectiveScale() return self:GetScale() * (self.parent and self.parent:GetEffectiveScale() or 1) end
      function frame:GetFrameLevel() return self.FrameLevel or 1 end
      function frame:GetRect()
        if self.allPoints then return self.allPoints:GetRect() end
        local xs, ys = {}, {}
        for point, anchor in pairs(self.points) do
          local l, b, w, h = anchor[1]:GetRect()
          local ratio = anchor[1]:GetEffectiveScale() / self:GetEffectiveScale()
          local from, to = origin[point], origin[anchor[2]]
          xs[from[1]], ys[from[2]] = (l + w * to[1]) * ratio + anchor[3], (b + h * to[2]) * ratio + anchor[4]
        end
        local l, w = extent(xs, self.Width)
        local height = self.Height
        if not height and self.MaxLines then
          local lines = math.max(1, math.ceil(self:GetStringWidth() / math.max(1, w)))
          height = math.min(self.MaxLines, lines) * self.fontSize
        end
        local b, h = extent(ys, height)
        return l, b, w, h
      end
      function frame:GetLeft() return self:GetRect() end
      function frame:GetBottom() local _, bottom = self:GetRect(); return bottom end
      function frame:GetTop() local _, bottom, _, height = self:GetRect(); return bottom + height end
      function frame:GetWidth() local _, _, w = self:GetRect(); return w end
      function frame:GetHeight() local _, _, _, h = self:GetRect(); return h end
      function frame:GetSize() return self:GetWidth(), self:GetHeight() end
      function frame:GetText() return self.Text end
      function frame:SetFont(_, size) self.fontSize = size end
      function frame:GetStringWidth() return #uncolor(self.Text) * self.fontSize * 0.6 end
      function frame:GetStringHeight()
        local width, height = self:GetWidth(), 0
        for line in (uncolor(self.Text) .. "\\n"):gmatch("([^\\n]*)\\n") do
          height = height + math.max(1, math.ceil(#line * self.fontSize / (2 * width))) * (self.fontSize + (self.Spacing or 0))
        end
        return height
      end
      function frame:SetTextColor(r, g, b) self.TextColor = {r, g, b} end
      function frame:SetVertexColor(...) self.tint = {...} end
      function frame:SetAtlas(atlas) self.atlas = atlas end
      function frame:SetDesaturated(value) self.desaturated = value end
      function frame:GetRight() return self:GetLeft() + self:GetWidth() end
      frame.Raise, frame.SetAltArrowKeyMode = noop, noop
      function frame:SetParent(parent)
        for i, child in ipairs(self.parent.children) do
          if child == self then table.remove(self.parent.children, i); break end
        end
        self.parent = parent
        parent.children[#parent.children + 1] = self
      end
      function frame:GetPoint(point)
        local key = next(self.points)
        return key, table.unpack(self.points[key])
      end
      function frame:GetTextColor() return table.unpack(self.TextColor) end
      function frame:SetScript(event, callback) self.scripts[event] = callback end
      function frame:HookScript(event, callback)
        local original = self.scripts[event]
        self:SetScript(event, function(self, ...)
          if original then original(self, ...) end
          callback(self, ...)
        end)
      end
      function frame:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
      function frame:UnregisterEvent(event) self.events[event] = nil end
      function frame:IsMouseOver() return self.mouseOver == true end
      function frame:DispatchEvent(event)
        if self.events and self.events[event] then self:Fire("OnEvent", event) end
      end
      function frame:Fire(event, ...)
        if event == "OnClick" and self.Enabled == false then return end
        if self.scripts[event] then self.scripts[event](self, ...) end
      end
      function frame:RegisterForClicks(...) self.clicks = {...} end
      function frame:SetMouseClickEnabled(enabled) self.mouseClick = enabled end
      function frame:SetMouseMotionEnabled(enabled) self.mouseMotion = enabled end
      function frame:StartMoving() assert(self.Movable); self.moving = true end
      function frame:SetResizable(value) self.resizable = value end
      function frame:SetResizeBounds(...) self.resizeBounds = {...} end
      function frame:StartSizing(point) assert(self.resizable); self.sizing = point end
      function frame:DragSize(width, height)
        assert(self.sizing == "BOTTOMRIGHT", "Drag the bottom-right corner")
        local minWidth, minHeight, maxWidth, maxHeight = table.unpack(self.resizeBounds)
        self:SetSize(math.min(maxWidth, math.max(minWidth, width)), math.min(maxHeight, math.max(minHeight, height)))
      end
      function frame:StopMovingOrSizing() self.moving, self.sizing = false, nil end
      function frame:IsShown() return self.shown end
      function frame:IsVisible()
        local left, bottom, width, height = self:GetRect()
        local right, top = left + width, bottom + height
        local frame = self
        while frame do
          if not frame:IsShown() then return false end
          if frame.ClipsChildren then
            local x, y, w, h = frame:GetRect()
            left, right = math.max(left, x), math.min(right, x + w)
            bottom, top = math.max(bottom, y), math.min(top, y + h)
          end
          frame = frame.parent
        end
        return right > left and top > bottom
      end
      function frame:SetShown(shown)
        if self.shown == shown then return end
        self.shown = shown
        self:Fire(shown and "OnShow" or "OnHide")
      end
      function frame:Show() self:SetShown(true) end
      function frame:Hide() self:SetShown(false) end
      function frame:SetMinMaxValues(min, max) self.min, self.max = min, max end
      function frame:GetValue() return self.value or 0 end
      function frame:SetValue(value)
        self.value = math.max(self.min, math.min(self.max, value))
        self:Fire("OnValueChanged", self.value)
      end
      function frame:CreateTexture()
        local child = region(self)
        self.regions[#self.regions + 1] = child
        return child
      end
      function frame:SetColorTexture(r, g, b, a) self.rgba = {r, g, b, a or 1} end
      frame.CreateFontString, frame.CreateMaskTexture = frame.CreateTexture, frame.CreateTexture
      for method in ("AddMaskTexture SetJustifyH SetWordWrap EnableMouse EnableMouseWheel "
          .. "SetClampedToScreen RegisterForDrag SetTextInsets SetAutoFocus ClearFocus HighlightText"):gmatch("%S+") do
        frame[method] = noop
      end
      function frame:SetTexCoord(...) self.texCoords = {...} end
      return frame
    end
    UIParent = region()
    UIParent:SetSize(1300, 900)
    local function tooltip(width, height)
      local frame = region(UIParent)
      frame:SetSize(width, height)
      frame:Hide()
      function frame:SetOwner(owner, anchor)
        self.owner, self.anchor, self.lines = owner, anchor, {}
        self:ClearAllPoints()
      end
      function frame:SetText(value) self.title = value end
      function frame:SetHyperlink(value) self.link = value end
      function frame:AddLine(value) self.lines[#self.lines + 1] = value end
      function frame:IsOwned(owner) return self.owner == owner end
      function frame:GetItem() return self.name, self.link end
      function frame:GetPrimaryTooltipData() return self.primary end
      function frame:Rebuild() Hover(self, self.primary.id, self.name) end
      function frame:IsForbidden() return self.forbidden end
      return frame
    end
    GameTooltip, ItemRefTooltip = tooltip(250, 140), tooltip(250, 140)
    ShoppingTooltip1, ShoppingTooltip2 = tooltip(190, 100), tooltip(165, 100)
    GameTooltip.shoppingTooltips = {ShoppingTooltip1, ShoppingTooltip2}
    TooltipComparisonManager = {}
    function TooltipComparisonManager:AnchorShoppingTooltips(primaryShown, secondaryShown)
      local first, second = table.unpack(self.tooltip.shoppingTooltips)
      first:SetShown(primaryShown)
      second:SetShown(secondaryShown)
      first:ClearAllPoints()
      first:SetPoint("TOPLEFT", self.tooltip, "TOPRIGHT")
      second:ClearAllPoints()
      second:SetPoint("TOPLEFT", first, "TOPRIGHT")
    end
    GameTooltip:SetScript("OnHide", function()
      ShoppingTooltip1:Hide()
      ShoppingTooltip2:Hide()
      TooltipComparisonManager.tooltip = nil
    end)
    SOUNDKIT = {UI_EPICLOOT_TOAST = 1}
    soundCount = 0
    function PlaySound(kit, channel)
      assert(kit == SOUNDKIT.UI_EPICLOOT_TOAST and channel == "SFX", "Use the WoW loot chime and respect the sound-effects settings")
      soundCount = soundCount + 1
    end
    function CreateFrame(kind, name, parent)
      local frame = region(parent)
      if kind == "EditBox" then
        function frame:SetFont(fontFile, size, flags)
          assert(type(fontFile) == "string" and type(size) == "number" and type(flags) == "string",
            "EditBox:SetFont requires a font file, height, and flags")
          self.fontSize = size
        end
        function frame:SetMaxLetters(value) self.maxLetters = value end
        function frame:SetText(text)
          self.Text = self.maxLetters and self.maxLetters > 0 and text:sub(1, self.maxLetters) or text
          self.selection = nil
          if not self.deferTextChanged then self:Fire("OnTextChanged", false) end
        end
        function frame:GetText() return self.Text or "" end
        function frame:TypeText(text)
          self.Text = text
          self:Fire("OnTextChanged", true)
        end
        function frame:SetFocus() self.focused = true; self:Fire("OnEditFocusGained") end
        function frame:ClearFocus() self.focused, self.selection = false, nil end
        function frame:HighlightText() self.selection = self.Text end
        function frame:HasFocus() return self.focused end
      end
      if parent then parent.children[#parent.children + 1] = frame end
      if name then _G[name] = frame end
      return frame
    end
    function hooksecurefunc(object, key, callback)
      if type(object) == "string" then object, key, callback = _G, object, key end
      local original = object[key]
      object[key] = function(...)
        original(...)
        callback(...)
      end
    end
    local function mockRewardsFrame(parent)
      local rewards = CreateFrame("Frame", nil, parent)
      rewards:SetSize(290, 130)
      rewards:SetPoint("CENTER")
      rewards.RewardButtons = {}
      return rewards
    end
    questDetails = CreateFrame("Frame", nil, UIParent)
    questDetails:SetSize(300, 150)
    questDetails:SetPoint("CENTER")
    QuestInfoRewardsFrame = mockRewardsFrame(questDetails)
    mapQuestDetails = CreateFrame("Frame", nil, UIParent)
    mapQuestDetails:SetSize(300, 150)
    mapQuestDetails:SetPoint("CENTER")
    mapQuestDetails:Hide()
    MapQuestInfoRewardsFrame = mockRewardsFrame(mapQuestDetails)
    QuestInfoFrame = {rewardsFrame = QuestInfoRewardsFrame}
    questRewards = {
      {"choice", "item", 1, 21318, "Earth Warder's Gloves"},
      {"reward", "item", 1, 226773, "Feralheart Cowl"},
      {"choice", "currency", 1},
    }
    local function questReward(kind, index)
      for _, reward in ipairs(questRewards) do
        if reward[1] == kind and reward[2] == "item" and reward[3] == index then return reward end
      end
    end
    function GetQuestItemInfo(kind, index)
      local reward = questReward(kind, index)
      if reward then return reward[5], nil, 1, nil, true, reward[4] end
    end
    function GetQuestItemLink(kind, index)
      local reward = questReward(kind, index)
      if reward and reward[5] then return MakeLink(reward[4], reward[5]) end
    end
    QUEST_TEMPLATE_MAP_DETAILS = {questLog = true}
    QUEST_TEMPLATE_MAP_REWARDS = {questLog = true, map = true}
    QUEST_TEMPLATE_LOG = {questLog = true}
    questLogRewards = {
      {"choice", "currency", 1},
      {"choice", "item", 1, 21318, "Earth Warder's Gloves"},
      {"reward", "item", 1, 226773, "Feralheart Cowl"},
    }
    function GetQuestLogChoiceInfo(position, questID)
      assert(questID == 9000)
      local reward = questLogRewards[position]
      if reward and reward[1] == "choice" and reward[2] == "item" then return reward[5], nil, 1, nil, true, reward[4] end
    end
    local function logRewardItem(kind, index, questID)
      assert(questID == 9000)
      for _, reward in ipairs(questLogRewards) do
        if reward[1] == kind and reward[2] == "item" and reward[3] == index then return reward end
      end
    end
    function GetQuestLogRewardInfo(index, questID)
      local reward = logRewardItem("reward", index, questID)
      if reward then return reward[5], nil, 1, nil, true, reward[4] end
    end
    function GetQuestLogItemLink(kind, index, questID)
      local reward = logRewardItem(kind, index, questID)
      if reward and reward[5] then return MakeLink(reward[4], reward[5]) end
    end
    function QuestInfo_ShowRewards()
      local rewards = QuestInfoFrame.rewardsFrame
      local buttons = rewards.RewardButtons
      local entries = QuestInfoFrame.questLog and questLogRewards or questRewards
      rewards:SetShown(#entries > 0)
      for position, reward in ipairs(entries) do
        local button = buttons[position]
        if not button then
          local compact = rewards == MapQuestInfoRewardsFrame
          local size = compact and 30 or 39
          button = CreateFrame("Button", nil, rewards)
          button.smallItemButton = compact
          button:SetPoint("TOPLEFT", 0, (1 - position) * (size + 3))
          button:SetSize(137, size)
          button.Icon = button:CreateTexture()
          button.Icon:SetPoint("LEFT")
          button.Icon:SetSize(size, size)
          button.GetID = function(self) return self.id end
          buttons[position] = button
        end
        button.type, button.objectType, button.id = table.unpack(reward, 1, 3)
        button.questID = QuestInfoFrame.questLog and 9000 or nil
        button:Show()
      end
      for position = #entries + 1, #buttons do buttons[position]:Hide() end
    end
    local showTemplateRewards = QuestInfo_ShowRewards
    function QuestInfo_Display(template)
      QuestInfoFrame.questLog = template and template.questLog
      local rewards = template and template.map and MapQuestInfoRewardsFrame or QuestInfoRewardsFrame
      if QuestInfoFrame.rewardsFrame ~= rewards then QuestInfoFrame.rewardsFrame:Hide() end
      QuestInfoFrame.rewardsFrame = rewards
      if template == QUEST_TEMPLATE_MAP_DETAILS then return end
      showTemplateRewards()
    end
    QuestInfo_Display()
    local timers = {}
    C_Timer = {After = function(_, callback) timers[#timers + 1] = callback end}
    function C_Timer.NewTimer(delay, callback)
      return {Cancel = function(self) self.cancelled = true end, delay = delay, callback = callback}
    end
    function GetTime() return 100 end
    function time() return 10000 end
    function date() return "21:30" end
    function GetInstanceInfo() return "Hyjal Summit", "raid" end
    function RunQuestTimers()
      local pending = timers
      timers = {}
      for _, callback in ipairs(pending) do callback() end
    end
    questTitleData = {
      [9001] = {choices = {false, {21318, "Earth Warder's Gloves"}}},
      [9002] = {reward = {226773, "Feralheart Cowl"}, pending = true},
      [9003] = {choices = {{123, "Unlisted item"}}},
      [9004] = {choices = {false, {10250, "Master's Hat of the Owl"}}},
    }
    local questTitles = {[9001] = "Winterfall Activity", [9002] = "Feralheart Quest", [9004] = "Random Roll Quest"}
    questLoadRequests = {}
    C_QuestLog = {
      GetTitleForQuestID = function(id) return questTitles[id] end,
      RequestLoadQuestByID = function(id) questLoadRequests[id] = true end,
    }
    screenNotices = {}
    LOOT_ITEM_SELF = "You receive loot: %s"
    LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d"
    LOOT_ITEM_PUSHED_SELF = "You receive item: %s"
    LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE = "[Bonus + loot] %2$d × %1$s."
    function HaveQuestData(questID) return questTitleData[questID] and not questTitleData[questID].pending end
    function GetNumQuestLogChoices(questID, includeCurrencies)
      assert(includeCurrencies and questTitleData[questID], "Query the reward choices of the unopened quest by ID")
      return #(questTitleData[questID].choices or {})
    end
    function GetQuestLogChoiceInfoLootType(index, questID)
      return questTitleData[questID].choices[index] and 0 or 1
    end
    function GetNumQuestLogRewards(questID) return questTitleData[questID].reward and 1 or 0 end
    local logChoiceInfo, logRewardInfo, logItemLink = GetQuestLogChoiceInfo, GetQuestLogRewardInfo, GetQuestLogItemLink
    function GetQuestLogChoiceInfo(index, questID)
      local data = questTitleData[questID]
      if not data then return logChoiceInfo(index, questID) end
      local reward = assert(data.choices[index], "A currency is not an item")
      return reward[2], nil, 1, nil, true, reward[1]
    end
    function GetQuestLogRewardInfo(index, questID)
      local data = questTitleData[questID]
      if not data then return logRewardInfo(index, questID) end
      local reward = data.reward
      if index == 1 and reward then return reward[2], nil, 1, nil, true, reward[1] end
    end
    function GetQuestLogItemLink(kind, index, questID)
      local data = questTitleData[questID]
      if not data then return logItemLink(kind, index, questID) end
      local reward = kind == "choice" and data.choices[2] or data.reward
      if index == 1 and reward and reward[2] then return MakeLink(reward[1], reward[2]) end
    end
    local function questTitleRow(text, y, inset)
      local row = CreateFrame("Button", nil, UIParent)
      row:SetSize(250, 22)
      row:SetPoint("TOPLEFT", 100, -y)
      local label = row:CreateFontString()
      label:SetPoint("TOPLEFT", inset, -3)
      label:SetSize(200, 12)
      label:SetText(text)
      return row, label
    end
    questTitle, questTitleText = questTitleRow("Winterfall Activity", 50, 31)
    questTitle.Text = questTitleText
    questTitle:SetHeight(46)
    questMarker = CreateFrame("Button", nil, UIParent)
    questMarker:SetSize(18, 18)
    questMarker:SetPoint("TOPLEFT", questTitle, "TOPLEFT", 6, -4)
    local nextQuestRow = questTitleRow("Another quest", 0, 31)
    local contents = {
      FindButtonByQuestID = function(_, id) assert(id == questTitle.questID); return questMarker end,
      Layout = function()
        nextQuestRow:SetPoint("TOPLEFT", questTitle, "BOTTOMLEFT", 0, 6 - (questTitle.bottomPadding or 0))
      end,
    }
    nextMapQuest = nextQuestRow
    local function questRows(_, previous)
      if not previous then return questTitle end
    end
    QuestScrollFrame = {Contents = contents, titleFramePool = {EnumerateActive = function() return questRows end}}
    function QuestLogQuests_Update(questID, height)
      questTitle.questID = questID
      if height then questTitle:SetHeight(height) end
      contents:Layout()
    end
    QuestLogQuests_Update(9001)
    nativeTitle, nativeTitleText = questTitleRow("Guaranteed reward quest", 90, 0)
    nativeTitle.HeaderText, nativeTitle.poiQuestID = nativeTitleText, 9002
    nativeMarker = CreateFrame("Button", nil, UIParent)
    nativeMarker:SetSize(18, 18)
    nativeMarker:SetPoint("TOPRIGHT", nativeTitleText, "TOPLEFT", -7, 5)
    nativeTitle.poiButton = nativeMarker
    QuestObjectiveTracker = {firstBlock = nativeTitle, EndLayout = noop}
    questieTitle, questieTitleText = questTitleRow("Winterfall Activity", 130, 23)
    questieTitle.label, questieTitle.Quest, questieTitle.mode = questieTitleText, {Id = 9001}, "quest"
    questieRecipeTitle, questieRecipeTitleText = questTitleRow("Elixir of Nature Power", 150, 23)
    questieRecipeTitle.label, questieRecipeTitle.mode = questieRecipeTitleText, "quest"
    questieRecipeTitle.onClickMode, questieRecipeTitle.Recipe = "recipe", {}
    local builder = {AddTitle = function(options) questieTitleText:SetText(options.text) end}
    local combatJobs = {}
    function InCombatLockdown() return inCombat end
    function FinishCombat()
      inCombat = nil
      for _, job in ipairs(combatJobs) do job() end
      combatJobs = {}
    end
    local questieModules = {
      QuestieTracker = {Update = function(_, id, mode)
        questieTitle.Quest.Id = id or questieTitle.Quest.Id
        assert(not inCombat, "Questie may only redraw quest lines outside combat")
        questieTitle.mode = mode or questieTitle.mode
        builder.AddTitle({text = "|cff88ff88Winterfall Activity|r", clickMode = questieTitle.mode, target = questieTitle.Quest})
      end},
      TrackerLinePool = {ForEachQuestTitleLine = function(callback)
        if questieTitle.mode == "quest" then
          callback(questieTitle)
          callback(questieRecipeTitle)
        end
      end},
      LineBuilder = builder,
      QuestieCombatQueue = {Queue = function(_, job) combatJobs[#combatJobs + 1] = job; return true end},
    }
    QuestieLoader = {ImportModule = function(_, name) return questieModules[name] end}
    local function mockBag(name, bagID)
      local bag = CreateFrame("Frame", name, UIParent)
      bag.items = {CreateFrame("Button", nil, bag)}
      local button = bag.items[1]
      button:SetSize(37, 37)
      button.Icon = button:CreateTexture()
      button.Icon:SetAllPoints(button)
      button.GetBagID = function() return bagID end
      button.GetID = function() return 1 end
      bag.EnumerateValidItems = function(self) return ipairs(self.items) end
      bag.UpdateItems = noop
      return bag, button
    end
    defaultBag, defaultSlot = mockBag("ContainerFrame1", 0)
    combinedBag, combinedSlot = mockBag("ContainerFrameCombinedBags", 3)
    ContainerFrameContainer = {ContainerFrames = {defaultBag}}
    MerchantFrame = CreateFrame("Frame", nil, UIParent)
    MerchantFrame:Hide()
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4
    combinedBag:Hide()
    bagItems = {[0] = {itemID = 226773, itemLink = MakeLink(226773, "Feralheart Cowl")}}
    function GetNumLootItems() return #lootSlots end
    function GetLootSlotLink(slot) return lootSlots[slot] end
    function GetLootRollItemLink() return rollLink end
    LOOT_ITEM = "%s receives loot: %s."
    lootSlots = {}
    GroupLootFrame1 = CreateFrame("Frame", nil, UIParent)
    function GroupLootFrame1:IsProtected() return false end
    C_Container = {
      GetContainerItemID = function(bagID) return bagItems[bagID] and bagItems[bagID].itemID end,
      GetContainerItemLink = function(bagID) return bagItems[bagID] and bagItems[bagID].itemLink end,
    }
    function LoadMockBaganator()
      local frames, listen = {}, nil
      function AddMockBaganatorSlot(info, bagID)
        local slot = CreateFrame("Button", nil, UIParent)
        slot:SetSize(37, 37)
        slot.icon = slot:CreateTexture()
        slot.icon:SetAllPoints(slot)
        if bagID then
          slot.GetBagID = function() return bagID end
          slot.GetID = function() return 1 end
        end
        slot.widgetContainer = CreateFrame("Frame", nil, slot)
        slot.widgetContainer:SetAllPoints()
        slot.itemLevel = slot.widgetContainer:CreateFontString()
        slot.itemLevel:SetPoint("TOPLEFT", slot, "TOPLEFT", 2, -2)
        slot.itemLevel:SetSize(14, 10)
        slot.SetItemDetails = function(self, details)
          self.BGR = details
          self.itemLevel:SetText(details.itemID and "63" or "")
        end
        slot:SetItemDetails(info)
        local frame = {regionType = "ItemButton", region = slot}
        frames[#frames + 1] = frame
        local original = slot.SetItemDetails
        if listen then listen(frame) end
        return slot, original
      end
      BaganatorSlot = AddMockBaganatorSlot(bagItems[0], 0)
      Baganator = {API = {Skins = {
        GetAllFrames = function() return frames end,
        RegisterListener = function(callback) listen = callback end,
      }}}
    end
    STANDARD_TEXT_FONT = "test font"
    unpack = table.unpack
    function wipe(values) for key in pairs(values) do values[key] = nil end end
    UISpecialFrames = {}
    chats, events, messages = {}, {}, {}
    Addon = {
      db = {
        char = {}, profile = {},
        RegisterCallback = function() end,
        UnregisterCallback = function(_, event)
          assert(type(event) == "string", "CallbackHandler requires an event name when disabling BiS")
        end,
      },
      NewModule = function(_, name)
        assert(name == "BiS")
        Module = {
          RegisterEvent = function(self, event, method) events[event] = self[method] end,
          UnregisterEvent = function(_, event) events[event] = nil end,
        }
        return Module
      end,
      GetModule = function(_, name)
        if (name == "BiS") then return Module end
        assert(name == "HerbPanel" or name == "AlchemyProfits")
        return {IsEnabled = function() return false end, Open = function() end}
      end,
      RegisterChatCommand = function(_, command, callback) chats[command] = callback end,
      UnregisterChatCommand = function(_, command) chats[command] = nil end,
      Print = function(_, text) messages[#messages + 1] = text end,
    }
    addonTable = {Addon = Addon}
    function LibStub() end
  `, "mock WoW frames and item APIs");
  const bisDir = "Modules/BiS";
  const manifest = fs.readFileSync(path.join(addon, bisDir, "BiS.xml"), "utf8");
  const scripts = Array.from(manifest.matchAll(/<Script\s+file="([^"]+)"\s*\/>/g),
    ([, file]) => `${bisDir}/${file.replaceAll("\\", "/")}`);
  const runtimeStart = scripts.indexOf(`${bisDir}/Catalog.lua`);
  assert(runtimeStart > 0, "Load the guide files before the BiS runtime");
  for (const script of scripts.slice(0, runtimeStart)) load(script);
  if (args.length) {
    load(scripts[runtimeStart]);
    const snapshot = fs.readFileSync(args[1] === "-" ? 0 : args[1], "utf8");
    if (args[0] === "--guide") guideAudit(snapshot);
    else if (args[0] === "--feral-guide" || args[0] === "--resto-guide") rankedGuideAudit(snapshot, args[0] === "--resto-guide");
    else if (args[0] === "--tank-guide") tankGuideAudit(snapshot);
    else if (args[0] === "--ret-guide") retributionGuideAudit(snapshot);
    else if (args[0] === "--prot-guide") protectionGuideAudit(snapshot);
    else if (args[0] === "--holy-guide") holyGuideAudit(snapshot);
    else wowtbcAudit(snapshot, ({"--feral-wowtbc": "feral dps", "--resto-wowtbc": "restoration", "--tank-wowtbc": "feral tank",
      "--ret-wowtbc": "retribution", "--prot-wowtbc": "protection", "--holy-wowtbc": "holy"})[args[0]]);
    return;
  }
  const runtime = scripts.slice(runtimeStart);
  const loadBiS = () => { for (const script of runtime) load(script); };
  execute(`
    addonTable.BiSGuides["shaman-enhancement"] = {
      class = "SHAMAN", className = "Shaman", spec = "Enhancement",
      wowtbc = {
        guide = "https://example.test/enhancement",
        items = {
          [226773] = {"Fixture Hood", "Fixture vendor"},
          [13964] = {"Fixture Sword", "Fixture boss"},
        },
        lists = {[2] = {{"head", 226773}, {"weapon", 13964}, {"off hand", 13964}}},
      },
    }
  `, "register alternate guide fixtures");
  loadBiS();
  load("Core/Options.lua");
  execute(`
    do
      local show = Module.ShowLootAlert
      function Module:ShowLootAlert(message, ...)
        show(self, message, ...)
        local card = self.alertCards[1]
        assert(card:IsVisible() and card.message == message, "Display the newest alert on screen")
        screenNotices[#screenNotices + 1] = message
      end
    end
    local function has(text, value) return text:find(value, 1, true) end
    local function colorOf(card) return table.concat(card.name.TextColor, ",") end
    cached[22267] = true
    WOW_PROJECT_CAMELOT, WOW_PROJECT_ID = 5, 2
    Module:OnEnable()
    Module.options.args.open.func()
    assert(not chats.fffbis and not Module.window and has(messages[1], "only on WoW Forever"))
    WOW_PROJECT_ID = WOW_PROJECT_CAMELOT
    do
      local group, primary, points = 1, 1, {0, 0, 0}
      C_SpecializationInfo = {
        GetActiveSpecGroup = function() return group end,
        GetSpecialization = function(_, _, activeGroup)
          assert(activeGroup == group, "Look up the active talent group")
          return primary
        end,
        GetSpecializationInfo = function(index, _, _, _, _, activeGroup)
          assert(activeGroup == group, "Read fallback points from the active group")
          return index, nil, nil, nil, nil, nil, points[index]
        end,
      }
      Module:OnEnable()
      CharacterFrame = CreateFrame("Frame", nil, UIParent)
      PaperDollFrame = CreateFrame("Frame", nil, CharacterFrame)
      CharacterFrame:SetSize(500, 500)
      PaperDollFrame:SetSize(500, 500)
      for _, name in ipairs({"HeadSlot", "NeckSlot", "BackSlot", "Trinket0Slot", "MainHandSlot", "Finger0Slot", "Finger1Slot", "HandsSlot", "FeetSlot", "ShirtSlot"}) do
        local slot = CreateFrame("Button", "Character" .. name, PaperDollFrame)
        slot:SetSize(32, 32)
        slot:SetPoint("CENTER")
      end
      CharacterFrame:Hide()
      inventory.HeadSlot = MakeLink(278457, "Starsong Circlet")
      inventory.NeckSlot = MakeLink(12103, "Star of Mystaria")
      inventory.BackSlot = MakeLink(272411, "Arcanoweave Cloak")
      inventory.Trinket0Slot = MakeLink(278419, "Old Gloomlurker Eye")
      inventory.MainHandSlot = MakeLink(20069, "Ironbark Staff")
      inventory.Finger0Slot = MakeLink(22339, "Rune Band of Wizardry")
      inventory.HandsSlot = MakeLink(281003, "Grovekeeper Grips")
      inventory.FeetSlot = MakeLink(278966, "Footpads of Secret Trysts")
      events.PLAYER_LOGIN(Module)
      assert(not CharacterHeadSlot.regions[1], "Do not build rank labels while the character frame is closed")
      CharacterFrame:Show()
      local head = assert(CharacterHeadSlot.regions[1])
      local weapon = assert(CharacterMainHandSlot.regions[1])
      local ring = assert(CharacterFinger0Slot.regions[1])
      local hands = assert(CharacterHandsSlot.regions[1])
      local feet = assert(CharacterFeetSlot.regions[1])
      local gold, purple, green, silver = "1,0.94,0.42", "0.8,0.56,1", "0.56,0.89,0.69", "0.78,0.81,0.86"
      local function expectTag(label, text, tint)
        assert(label:IsShown() and label.Text == text, "Expected " .. text .. ", got " .. tostring(label.Text))
        local star = label.raidBiSStar
        if tint then
          assert(star and star:IsShown() and table.concat(star.tint, ",") == tint, "Wrong star for " .. text)
          assert(star.atlas == "PetJournal-FavoritesIcon" and star.desaturated == (tint ~= gold),
            "Keep the Alchemy star's gold shading only for raid BiS")
          assert(star:GetWidth() == 20 and star:GetHeight() == 20)
          local point, relative, anchor, x, y = star:GetPoint()
          assert(point == "BOTTOM" and relative == label and anchor == "TOP" and x == 0 and y == 0,
            "Center the star directly above the rank")
        else
          assert(not star or not star:IsShown(), "Unexpected star for " .. text)
        end
      end
      expectTag(head, "BiS", gold)
      expectTag(CharacterNeckSlot.regions[1], "T1 #8", purple)
      expectTag(CharacterBackSlot.regions[1], "T1 #3", purple)
      expectTag(CharacterTrinket0Slot.regions[1], "SIT")
      expectTag(weapon, "T1#3", purple)
      -- Wowhead ranks these higher than WoWTBC T1 #7 and #3.
      expectTag(hands, "T1 #5", purple)
      expectTag(feet, "T1 #2", purple)
      local function expectLabel(label, point, relativeTo, relativePoint, x, y)
        local actualPoint, actualRelative, actualAnchor, actualX, actualY = label:GetPoint()
        assert(actualPoint == point and actualRelative == relativeTo and actualAnchor == relativePoint
          and actualX == x and actualY == y, "Keep the two-row tag aligned with its equipment slot")
      end
      expectLabel(head, "CENTER", CharacterHeadSlot, "RIGHT", 29, -8)
      expectLabel(hands, "CENTER", CharacterHandsSlot, "LEFT", -29, -8)
      expectLabel(feet, "CENTER", CharacterFeetSlot, "LEFT", -29, -8)
      expectLabel(weapon, "BOTTOM", CharacterMainHandSlot, "TOP", 0, 5)
      assert(head.fontSize == 11 and weapon.fontSize == 10 and ring.fontSize == 11)
      assert(table.concat(head.TextColor, ",") == gold)
      expectTag(ring, "T1 #4", purple)
      assert(not CharacterFinger1Slot.regions[1] and not CharacterShirtSlot.regions[1], "Skip empty and cosmetic slots")
      inventory.MainHandSlot = MakeLink(18048, "Mastersmith's Hammer")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      expectTag(weapon, "PRE", green)
      inventory.HeadSlot = MakeLink(278615, "Crown of the Hollow Queen")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      expectTag(head, "T1 #2", purple)
      assert(table.concat(head.TextColor, ",") == purple)
      inventory.HeadSlot = MakeLink(226786, "Feralheart Headdress")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      expectTag(head, "PRE #2", silver)
      inventory.HeadSlot = MakeLink(270123, "Ragnar's Favorite Hat")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      expectTag(head, "R #8")
      for _, pick in ipairs({
        {278280, "Tempestwing Circlet", "T1 #4", "1,0.72,0.3"},
        {10250, "Master's Hat of Magic", "T1 #6", "0.92,0.26,0.28"},
      }) do
        inventory.HeadSlot = MakeLink(pick[1], pick[2])
        events.PLAYER_EQUIPMENT_CHANGED(Module)
        assert(head.Text == pick[3] and table.concat(head.TextColor, ",") == pick[4])
      end
      inventory.HeadSlot = MakeLink(10250, "Master's Hat of the Owl")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      assert(head.Text == "Unlisted" and table.concat(head.TextColor, ",") == "0.68,0.74,0.81",
        "Unlisted gear stays muted instead of using the red color for listed gear")
      inventory.HeadSlot = MakeLink(278457, "Starsong Circlet")
      group, primary = 2, 3
      events.ACTIVE_TALENT_GROUP_CHANGED(Module)
      assert(head.Text == "Unlisted", "The active talent tree wins over the tracked Balance guide even without point totals")
      inventory.HeadSlot = MakeLink(280977, "Grovekeeper Cover")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      expectTag(head, "BiS", gold)
      inventory.HeadSlot = MakeLink(226786, "Feralheart Headdress")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      expectTag(head, "T1 #7", purple)
      inventory.HeadSlot = MakeLink(278457, "Starsong Circlet")
      primary = nil
      events.PLAYER_TALENT_UPDATE(Module)
      assert(not head:IsShown(), "Do not guess a spec when the game provides neither a tree nor points")
      points = {40, 0, 11}
      events.PLAYER_TALENT_UPDATE(Module)
      head:SetSize(20, 12)
      assert(head:IsVisible() and head.Text == "BiS")
      CharacterFrame:Hide()
      assert(not head:IsVisible(), "Closing the character frame hides its rank labels")
      inventory.HeadSlot = MakeLink(278615, "Crown of the Hollow Queen")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      CharacterFrame:Show()
      assert(head:IsVisible() and head.Text == "T1 #2", "Reopening the character frame refreshes gear changed while closed")
      PaperDollFrame:Hide()
      assert(not head:IsVisible(), "Other character tabs do not show gear ranks")
      inventory.HeadSlot, inventory.MainHandSlot, inventory.Finger0Slot = nil, nil, nil
      inventory.HandsSlot, inventory.FeetSlot = nil, nil
      inventory.NeckSlot, inventory.BackSlot, inventory.Trinket0Slot = nil, nil, nil
      PaperDollFrame:Show()
      assert(not head:IsShown() and not head.raidBiSStar:IsShown() and not weapon:IsShown() and not ring:IsShown()
        and not hands:IsShown() and not hands.raidBiSStar:IsShown() and not feet:IsShown() and not feet.raidBiSStar:IsShown(),
        "Reopening clears removed gear and its stars")
      PaperDollFrame:Hide()
      C_SpecializationInfo = nil
    end
    local function bagTag(button)
      return (button.widgetContainer or button).children[1]
    end
    local function bagLabel(button)
      local tag = bagTag(button)
      return tag and tag:IsShown() and tag.label.Text:match("|c%x%x%x%x%x%x%x%x(.-)|r")
    end
    local DRUID_ICON_COORDS, PALADIN_ICON_COORDS = {0.75, 1, 0, 0.25}, {0, 0.25, 0.5, 0.75}
    local function hasClassIcon(tag, classToken, expectedCoords)
      local icon = tag and tag.classIcon
      local point = icon and icon.points.BOTTOMRIGHT
      if not (tag and tag.badgeClass == classToken and icon and icon:IsShown()
          and icon.parent ~= tag and icon.Texture and icon.Texture:find("CHARACTERCREATE", 1, true)
          and point and point[1] == tag.badgeIconAnchor and point[1] ~= tag
          and point[2] == "BOTTOMRIGHT" and point[3] == -1 and point[4] == 1) then
        return false
      end
      for index, value in ipairs(expectedCoords) do
        if not icon.texCoords or icon.texCoords[index] ~= value then return false end
      end
      return true
    end
    local SPEC_ICON_TEXTURES = {
      Balance = "Interface\\\\Icons\\\\Spell_Nature_StarFall",
      ["Feral DPS"] = "Interface\\\\Icons\\\\Ability_Druid_CatForm",
      ["Feral Tank"] = "Interface\\\\Icons\\\\Ability_Racial_BearForm",
      Restoration = "Interface\\\\Icons\\\\Spell_Nature_HealingTouch",
    }
    local SPEC_ICON_POINTS = {
      topLeft = "TOPLEFT", topRight = "TOPRIGHT",
      bottomLeft = "BOTTOMLEFT", bottomRight = "BOTTOMRIGHT",
    }
    local function hasSpecIcons(tag, specs, placement, maxSize)
      if not tag or tag.specIconCount ~= #specs then return false end
      local pointName = SPEC_ICON_POINTS[placement]
      for index, spec in ipairs(specs) do
        local icon = tag.specIcons and tag.specIcons[index]
        local point = icon and pointName and icon.points[pointName]
        if not (icon and icon:IsShown() and tag.specIconSpecs[index] == spec
            and icon.Texture == SPEC_ICON_TEXTURES[spec] and icon:GetWidth() > 0
            and icon:GetWidth() <= maxSize and point and point[1] == tag.badgeIconAnchor
            and point[2] == pointName) then
          return false
        end
      end
      return true
    end
    do
      local tracker = QuestieLoader:ImportModule("QuestieTracker")
      local function questieHasBadge()
        return questieTitleText.Text:match("^|cff%x%x%x%x%x%x%[(%w+)%]|r |cff88ff88Winterfall Activity|r$")
      end
      assert(bagLabel(questTitle) == "PRE" and questieHasBadge() == "PRE",
        "Match the unopened quest on the map and put the Questie badge inline without changing the title color")
      assert(questieRecipeTitleText:GetText() == "Elixir of Nature Power",
        "Ignore recipe title lines that have no quest metadata")
      assert(not bagLabel(nativeTitle), "An uncached quest must wait for actual reward data")
      local function expectBesideTitle(row, text)
        local tag = assert(bagTag(row))
        local x, _, width, height = tag:GetRect()
        assert(width > 18 and height > 10 and tag.label.fontSize > 8,
          "Make quest title badges more readable than the item badge")
        assert(x + width < text:GetLeft() and not tag.mouseClick and not tag.mouseMotion,
          "Quest title badges must stay out of the quest text and leave the row clickable")
      end
      local function expectUnderMarker()
        local tag = assert(bagTag(questTitle))
        assert(tag:GetTop() < questMarker:GetBottom(), "Keep the whole badge below the map question mark")
        assert(tag:GetBottom() >= nextMapQuest:GetTop(), "Leave room under the badge for the next row")
        expectBesideTitle(questTitle, questTitleText)
      end
      expectUnderMarker()
      QuestLogQuests_Update(9001, 25)
      local function expectCompactBadge()
        local tag = assert(bagTag(questTitle))
        assert(bagLabel(questTitle) == "PRE" and tag:GetBottom() >= nextMapQuest:GetTop()
          and tag:GetTop() < questMarker:GetTop() and tag:GetRight() < questTitleText:GetLeft()
          and not tag.mouseClick and not tag.mouseMotion,
          "Keep the compact badge clear of the next row and title without covering the whole marker")
        assert(questTitle.bottomPadding == nil and nextMapQuest:GetTop() == questTitle:GetBottom() + 6,
          "Do not change Blizzard's quest row padding to fit the badge")
      end
      expectCompactBadge()
      questMarker:Hide()
      QuestLogQuests_Update(9001)
      expectBesideTitle(questTitle, questTitleText)
      assert(nextMapQuest:GetTop() == questTitle:GetBottom() + 6, "A hidden marker must not leave a gap between rows")
      questMarker:Show()
      QuestLogQuests_Update(9001)
      expectCompactBadge()
      QuestLogQuests_Update(9001, 46)
      expectUnderMarker()
      questTitleData[9001].reward = {278457, "Starsong Circlet"}
      Module:OnQuestTitleDataChanged()
      RunQuestTimers()
      assert(bagLabel(questTitle) == "T1" and questieHasBadge() == "T1", "A later raid reward outranks a pre-raid choice")
      questTitleData[9001].reward = nil
      Module:OnQuestTitleDataChanged()
      RunQuestTimers()
      assert(bagLabel(questTitle) == "PRE" and questieHasBadge() == "PRE", "Reused quest titles must drop a stale T1 label")
      tracker:Update(9002)
      assert(not questieHasBadge(), "Uncached rewards must not tag the Questie title")
      inCombat = true
      questTitleData[9002].pending = false
      events.QUEST_DATA_LOAD_RESULT(Module, "QUEST_DATA_LOAD_RESULT", 9002, true)
      RunQuestTimers()
      assert(bagLabel(nativeTitle) == "T1", "The native tracker must update when a guaranteed reward loads")
      expectBesideTitle(nativeTitle, nativeTitleText)
      assert(bagTag(nativeTitle):GetLeft() + bagTag(nativeTitle):GetWidth() < nativeMarker:GetLeft(),
        "The larger Blizzard tracker badge must not cover the quest marker")
      assert(not questieHasBadge(), "Do not redraw protected Questie rows in combat")
      FinishCombat()
      assert(questieHasBadge() == "T1", "Show the newly loaded Questie badge after combat")
      QuestLogQuests_Update(9003)
      assert(not bagLabel(questTitle) and questieHasBadge(), "Recycling a list row must not keep the previous quest's badge")
      assert(nextMapQuest:GetTop() == questTitle:GetBottom() + 6, "Recycled map rows must not retain badge padding")
      tracker:Update(9001, "objective")
      assert(not questieHasBadge(), "Questie objective and zone rows must not inherit quest title badges")
      nativeTitle.poiQuestID = 9003
      QuestObjectiveTracker:EndLayout()
      assert(not bagLabel(nativeTitle), "Recycled native tracker blocks must not retain old badges")
      QuestLogQuests_Update(9004)
      assert(not bagLabel(questTitle), "An unlisted suffix with a matching base ID must not mark the quest")
      questTitleData[9004].choices[2][2] = "Master's Hat of Magic"
      events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 10250, true)
      RunQuestTimers()
      assert(bagLabel(questTitle) == "T1", "Reward refresh must use the item-only link index for suffix checks")
      QuestLogQuests_Update(9001)
      tracker:Update(9001, "quest")
      nativeTitle.poiQuestID = 9002
      QuestObjectiveTracker:EndLayout()
      Module:OnDisable()
      assert(not bagLabel(questTitle) and not bagLabel(nativeTitle) and not questieHasBadge(),
        "Disabling BiS must clear title badges on all three surfaces")
      Module:OnEnable()
      assert(bagLabel(questTitle) == "PRE" and bagLabel(nativeTitle) == "T1" and questieHasBadge())
    end
    do
      local function fire(event, ...)
        events[event](Module, event, ...)
      end
      assert(not Module.window and #screenNotices == 0, "Loading or refreshing badges must not send a quest notice")
      fire("QUEST_ACCEPTED", 9003)
      fire("QUEST_ACCEPTED", 9001)
      RunQuestTimers()
      assert(#screenNotices == 1 and has(screenNotices[1], "PRE quest: Winterfall Activity") and has(screenNotices[1], "Earth Warder's Gloves"),
        "Only accepting the quest with a guide choice should show a notice, naming the quest and reward")
      fire("QUEST_LOG_UPDATE")
      fire("QUEST_DATA_LOAD_RESULT", 9001, true)
      RunQuestTimers()
      assert(#screenNotices == 1, "Repeated quest data events must not announce an accepted quest twice")

      questTitleData[9002].pending = true
      fire("QUEST_ACCEPTED", 9002)
      RunQuestTimers()
      assert(#screenNotices == 1 and questLoadRequests[9002], "Request uncached quest data without guessing at its rewards")
      questTitleData[9002].pending = false
      fire("QUEST_DATA_LOAD_RESULT", 9002, true)
      RunQuestTimers()
      assert(#screenNotices == 2 and has(screenNotices[2], "T1 quest: Feralheart Quest") and has(screenNotices[2], "Feralheart Cowl"),
        "Announce the guaranteed reward once its quest data is ready")

      questTitleData[9004].choices[2][2] = "Master's Hat of the Owl"
      fire("QUEST_ACCEPTED", 9004)
      RunQuestTimers()
      assert(#screenNotices == 2, "A quest reward with the wrong suffix must not announce")
      questTitleData[9004].choices[2][2] = nil
      fire("QUEST_ACCEPTED", 9004)
      RunQuestTimers()
      assert(#screenNotices == 2, "Wait for an uncached quest reward roll")
      questTitleData[9004].choices[2][2] = "Master's Hat of Magic"
      fire("GET_ITEM_INFO_RECEIVED", 10250, true)
      RunQuestTimers()
      assert(#screenNotices == 3 and has(screenNotices[3], "Master's Hat of Magic"), "Announce the guide roll when the link loads")

      for _, cancel in ipairs({"QUEST_REMOVED", "QUEST_DATA_LOAD_RESULT"}) do
        questTitleData[9002].pending = true
        fire("QUEST_ACCEPTED", 9002)
        RunQuestTimers()
        fire(cancel, 9002, false)
        questTitleData[9002].pending = false
        fire("QUEST_LOG_UPDATE")
        RunQuestTimers()
        assert(#screenNotices == 3, "Removed quests and failed data loads must not produce stale notices")
      end

      local cowl = MakeLink(226773, "Feralheart Cowl")
      local magic = MakeLink(10250, "Master's Hat of Magic")
      fire("CHAT_MSG_LOOT", "Party member receives loot: " .. cowl)
      fire("CHAT_MSG_LOOT", "You create: " .. cowl .. ".")
      fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(10250, "Master's Hat of the Owl")))
      fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(4338, "Mageweave Cloth")))
      RunQuestTimers()
      assert(#screenNotices == 3, "Only personal loot of a matching guide item should alert")
      fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(cowl))
      fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF_MULTIPLE:format(magic, 2))
      fire("CHAT_MSG_LOOT", "[Bonus + loot] 3 × " .. cowl .. ".")
      fire("CHAT_MSG_LOOT", LOOT_ITEM_PUSHED_SELF:format(cowl))
      RunQuestTimers()
      assert(#screenNotices == 7 and screenNotices[4] == "T1 loot: Feralheart Cowl"
        and screenNotices[5] == "T1 loot: Master's Hat of Magic" and screenNotices[6] == screenNotices[4]
        and screenNotices[7] == screenNotices[4], "Single, stacked, localized and delivered loot notices should show the item name once")

      local gloves = MakeLink(21318, "Earth Warder's Gloves")
      local glovesChat = LOOT_ITEM_PUSHED_SELF:format(gloves:gsub("|cffffffff", "|cnIQ2:")) .. "."
      fire("CHAT_MSG_LOOT", glovesChat)
      RunQuestTimers()
      assert(#screenNotices == 8 and has(screenNotices[8], "Earth Warder's Gloves"),
        "The turn-in's punctuated self-receipt still alerts if only chat is delivered")
      fire("QUEST_LOOT_RECEIVED", 9001, MakeLink(123, "Unlisted choice"), 1)
      fire("QUEST_LOOT_RECEIVED", 9004, MakeLink(10250, "Master's Hat of the Owl"), 1)
      RunQuestTimers()
      assert(#screenNotices == 8, "The item granted, not an available choice or a different roll, determines the alert")
      fire("QUEST_LOOT_RECEIVED", 9001, gloves, 1)
      RunQuestTimers()
      local rewardNotice = "PRE quest reward: Earth Warder's Gloves"
      assert(#screenNotices == 9 and screenNotices[9] == rewardNotice, "Receiving the chosen quest reward must alert without loot chat")
      fire("CHAT_MSG_LOOT", glovesChat)
      fire("QUEST_LOOT_RECEIVED", 9001, gloves, 1)
      fire("QUEST_LOOT_RECEIVED", 9002, cowl, 1)
      fire("CHAT_MSG_LOOT", LOOT_ITEM_PUSHED_SELF:format(cowl))
      fire("CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(cowl))
      RunQuestTimers()
      assert(#screenNotices == 12 and screenNotices[10] == rewardNotice
        and screenNotices[11] == "T1 quest reward: Feralheart Cowl" and screenNotices[12] == "T1 loot: Feralheart Cowl",
        "Coalesce the two event orders without suppressing a second acquisition of the same item")
      fire("QUEST_LOOT_RECEIVED", 9001, gloves, 1)
      Module:OnDisable()
      Module:OnEnable()
      RunQuestTimers()
      assert(#screenNotices == 12 and soundCount == #screenNotices and not (Module.alertCards and Module.alertCards[1]),
        "Play one chime per visible notice, not for deduplicated loot or notices canceled when BiS is disabled")
    end
    local function expectCenteredTag(button, anchor)
      local icon = anchor or button
      local tag = bagTag(button)
      local x, y, w, h = icon:GetRect()
      local tx, ty, tw, th = tag:GetRect()
      local scale = tag:GetEffectiveScale() / icon:GetEffectiveScale()
      assert(math.abs((tx + tw / 2) * scale - (x + w / 2)) < 0.01
        and math.abs((ty + th / 2) * scale - (y + h / 2)) < 0.01, "The tier should be centered on the icon")
      tw, th = tw * scale, th * scale
      if anchor then
        assert(tw >= w * 0.7 and tw < w and th >= h * 0.4 and th < h * 0.55,
          "Quest reward badges must be easy to spot without obscuring most of the icon")
      else
        assert(tw < w and th <= h / 3, "Bag badges should stay compact")
      end
    end
    assert(bagLabel(defaultSlot) == "T1", "Enabling BiS must label items in a bag already open")
    local redBorder = bagTag(defaultSlot).regions[1].rgba
    assert(redBorder[1] > 0.8 and redBorder[2] < 0.35 and redBorder[3] < 0.35)
    expectCenteredTag(defaultSlot)
    local rewardButtons = QuestInfoRewardsFrame.RewardButtons
    local choice, guaranteed, currency = table.unpack(rewardButtons)
    assert(bagLabel(choice) == "PRE" and bagLabel(guaranteed) == "T1" and not bagLabel(currency),
      "An open quest must label guide choices and guaranteed items, not currencies sharing their index")
    expectCenteredTag(choice, choice.Icon)
    expectCenteredTag(guaranteed, guaranteed.Icon)
    local rewardTag = bagTag(choice)
    assert(table.concat(rewardTag.regions[1].rgba, ",") == "0.92,0.26,0.28,1", "Rank five uses the lower-rank border")
    questRewards[1][4], questRewards[1][5] = 13360, "Gift of the Elven Magi"
    QuestInfo_ShowRewards()
    assert(bagLabel(choice) == "T1" and table.concat(rewardTag.regions[1].rgba, ",") == "1,0.72,0.3,1",
      "A reused reward button must switch to the orange T1 #4 border, not green PRE #1")
    questRewards[1][4], questRewards[1][5] = 21318, "Earth Warder's Gloves"
    QuestInfo_ShowRewards()
    assert(not rewardTag.mouseClick and not rewardTag.mouseMotion and not rewardTag.vendorGuard,
      "A quest badge must leave reward selection and hover alone")
    local badgeStyle = Module.options.args.badgeStyle
    assert(badgeStyle.get() == "center" and badgeStyle.values.center and badgeStyle.values.topLeft and badgeStyle.values.bottomLeft,
      "Offer a default center label and two corner layouts in the Best in Slot options")
    badgeStyle.set(nil, "topLeft")
    local topTag, topPoint = bagTag(defaultSlot), bagTag(defaultSlot).points.TOPLEFT
    local questTopTag, questTopPoint = bagTag(choice), bagTag(choice).points.TOPLEFT
    assert(Addon.db.profile.bisBadgeStyle == "topLeft" and topPoint[1] == defaultSlot.Icon
      and topPoint[2] == "TOPLEFT" and topPoint[3] == 1 and topPoint[4] == -1
      and hasClassIcon(topTag, "DRUID", DRUID_ICON_COORDS)
      and questTopPoint[1] == choice.Icon and questTopPoint[2] == "TOPLEFT"
      and hasClassIcon(questTopTag, "DRUID", DRUID_ICON_COORDS),
      "Move separate tier labels to the upper-left while keeping class icons at lower-right")
    badgeStyle.set(nil, "bottomLeft")
    local bottomTag, bottomPoint = bagTag(defaultSlot), bagTag(defaultSlot).points.BOTTOMLEFT
    assert(bottomPoint[1] == defaultSlot.Icon and bottomPoint[2] == "BOTTOMLEFT"
      and hasClassIcon(bottomTag, "DRUID", DRUID_ICON_COORDS), "Place the tier label at the lower-left")
    badgeStyle.set(nil, "center")
    assert(bagTag(defaultSlot).points.CENTER[1] == defaultSlot.Icon
      and bagTag(choice).points.CENTER[1] == choice.Icon, "Restore the centered tier label")
    local cowlSpecs = addonTable.BiS.Catalog.GetClassItemSpecs("DRUID", 226773, MakeLink(226773, "Feralheart Cowl"))
    assert(#cowlSpecs == 2 and cowlSpecs[1] == "Balance" and cowlSpecs[2] == "Restoration"
      and hasSpecIcons(bagTag(defaultSlot), cowlSpecs, "topRight", 10)
      and hasSpecIcons(bagTag(guaranteed), cowlSpecs, "topRight", 10)
      and hasClassIcon(bagTag(defaultSlot), "DRUID", DRUID_ICON_COORDS),
      "A shared Druid item shows each matching spec icon while keeping the class icon separate")
    local allSpecs = {"Balance", "Feral DPS", "Feral Tank", "Restoration"}
    addonTable.BiS.Widgets.SetSpecBadgeIcons(rewardTag, choice, allSpecs, "topRight", 14)
    addonTable.BiS.Widgets.SetBadgeShown(rewardTag, true)
    assert(hasSpecIcons(rewardTag, allSpecs, "topRight", 14) and rewardTag.specIcons[1]:GetWidth() < 14,
      "All four spell icons map correctly and multiple icons shrink to fit the row")
    local placementOption = Module.options.args.specIconPlacement
    local sizeOption = Module.options.args.specIconSize
    assert(placementOption.get() == "topRight" and sizeOption.get() == 10
      and placementOption.values.topLeft and placementOption.values.bottomRight,
      "Expose the default spec icon position and a saved size slider")
    placementOption.set(nil, "bottomRight")
    assert(hasSpecIcons(bagTag(defaultSlot), cowlSpecs, "bottomRight", 10)
      and not bagTag(defaultSlot).classIcon:IsShown(), "Lower spec icons replace the class icon to avoid overlap")
    sizeOption.set(nil, 14)
    assert(Addon.db.profile.bisSpecIconPlacement == "bottomRight" and Addon.db.profile.bisSpecIconSize == 14
      and hasSpecIcons(bagTag(defaultSlot), cowlSpecs, "bottomRight", 14), "Apply and save the spec icon size")
    placementOption.set(nil, "topLeft")
    assert(hasSpecIcons(bagTag(defaultSlot), cowlSpecs, "topLeft", 14)
      and bagTag(defaultSlot).classIcon:IsShown(), "Restore the class icon for upper placements")
    sizeOption.set(nil, 10)
    placementOption.set(nil, "topRight")
    do
      QuestInfo_Display(QUEST_TEMPLATE_MAP_DETAILS)
      QuestInfo_Display(QUEST_TEMPLATE_MAP_REWARDS)
      mapQuestDetails:Show()
      local logCurrency, logChoice, logGuaranteed = table.unpack(MapQuestInfoRewardsFrame.RewardButtons)
      assert(not bagLabel(logCurrency) and bagLabel(logChoice) == "PRE" and bagLabel(logGuaranteed) == "T1",
        "The map quest log must tag both reward types even when a currency precedes the first item choice")
      assert(bagTag(logChoice):IsVisible(), "Log badges must appear when the quest details open after rendering")
      expectCenteredTag(logChoice, logChoice.Icon)
      expectCenteredTag(logGuaranteed, logGuaranteed.Icon)
      local logTag = bagTag(logChoice)
      assert(not logTag.mouseClick and not logTag.mouseMotion and not logTag.vendorGuard)
      questLogRewards[2][4], questLogRewards[2][5] = 123, "Unlisted item"
      QuestInfo_Display(QUEST_TEMPLATE_MAP_REWARDS)
      assert(not bagLabel(logChoice) and bagLabel(logGuaranteed) == "T1", "Changing quests must remove an obsolete badge")
      questLogRewards[2][4], questLogRewards[2][5] = 10250, nil
      QuestInfo_Display(QUEST_TEMPLATE_MAP_REWARDS)
      assert(not bagLabel(logChoice), "Do not tag a random roll before its link is available")
      questLogRewards[2][5] = "Master's Hat of Magic"
      events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 10250, true)
      assert(bagLabel(logChoice) == "T1" and bagTag(logChoice) == logTag,
        "Loaded data must update the same icon using the item-only link index")
      questLogRewards[2][4], questLogRewards[2][5] = 21318, "Earth Warder's Gloves"
      mapQuestDetails:Hide()
      questDetails:Hide()
      QuestInfo_Display(QUEST_TEMPLATE_LOG)
      questDetails:Show()
      assert(not bagLabel(choice) and bagLabel(guaranteed) == "PRE" and bagLabel(currency) == "T1",
        "The popup log must refresh shared NPC reward buttons for the current quest")
      assert(bagTag(guaranteed):IsVisible())
      expectCenteredTag(guaranteed, guaranteed.Icon)
    end
    questRewards = {{"choice", "item", 1, 123, "Unlisted item"}}
    QuestInfo_Display()
    assert(not bagLabel(choice) and not bagLabel(guaranteed), "Selecting a different quest must clear recycled and unused badges")
    assert(not bagLabel(currency), "Leaving the popup log must clear badges from unused NPC reward buttons")
    questRewards[1][4] = nil
    QuestInfo_ShowRewards()
    assert(not bagLabel(choice), "Missing item data must not be tagged")
    questRewards[1][4], questRewards[1][5] = 21318, "Earth Warder's Gloves"
    QuestInfo_ShowRewards()
    assert(bagLabel(choice) == "PRE" and bagTag(choice) == rewardTag, "An item update must tag newly available data without adding another overlay")
    questRewards[1][4], questRewards[1][5] = 10250, "Master's Hat of the Owl"
    QuestInfo_ShowRewards()
    assert(not bagLabel(choice), "Wrong random suffix must not be tagged")
    questRewards[1][5] = "Master's Hat of Magic"
    QuestInfo_ShowRewards()
    assert(bagLabel(choice) == "T1", "The recommended random suffix must be tagged")
    questRewards[1][5] = nil
    QuestInfo_ShowRewards()
    assert(not bagLabel(choice), "Wait for the NPC reward's item link before matching its roll")
    questRewards[1][5] = "Master's Hat of Magic"
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 10250, true)
    assert(bagLabel(choice) == "T1", "A loaded roll must update the visible NPC reward without reopening the quest")
    questRewards[1][4], questRewards[1][5] = 21318, "Earth Warder's Gloves"
    QuestInfo_Display()
    LoadMockBaganator()
    events.ADDON_LOADED(Module, "ADDON_LOADED", "Baganator")
    assert(bagLabel(BaganatorSlot) == "T1", "Enabling BiS must label items already shown by Baganator")
    expectCenteredTag(BaganatorSlot)
    local itemLevel = BaganatorSlot.itemLevel
    local _, levelBottom = itemLevel:GetRect()
    local _, tagBottom, _, tagHeight = bagTag(BaganatorSlot):GetRect()
    assert(itemLevel:IsShown() and itemLevel.Text == "63" and tagBottom + tagHeight < levelBottom,
      "The tier overlay must leave room for the default item level")
    local newBaganatorSlot = AddMockBaganatorSlot({})
    newBaganatorSlot:SetItemDetails(bagItems[0])
    assert(bagLabel(newBaganatorSlot) == "T1", "New Baganator buttons must also get the centered overlay")
    newBaganatorSlot:SetItemDetails({itemID = 21318, itemLink = MakeLink(21318, "Earth Warder's Gloves")})
    assert(bagLabel(newBaganatorSlot) == "PRE", "A cached bank button must update its tier when reused")
    newBaganatorSlot:SetItemDetails({})
    assert(not bagLabel(newBaganatorSlot), "Recycled Baganator buttons must clear the overlay")
    local function setBagItem(bagID, id, name)
      bagItems[bagID] = id and {itemID = id, itemLink = name and MakeLink(id, name)} or nil
      if bagID == 0 then
        defaultBag:UpdateItems()
        BaganatorSlot:SetItemDetails(bagItems[0] or {})
      else
        combinedBag:UpdateItems()
      end
    end
    local bagCheckCount = 0
    local function expectDefaultLabels(label)
      bagCheckCount = bagCheckCount + 1
      if label then
        for _, slot in ipairs({defaultSlot, BaganatorSlot}) do
          local tag = bagTag(slot)
          assert(tag.label:GetStringWidth() + 2 <= tag:GetWidth() and tag:GetWidth() <= 24, "Keep the tier inside a compact badge")
        end
      end
      assert(bagLabel(defaultSlot) == label and bagLabel(BaganatorSlot) == label,
        "Check " .. bagCheckCount .. ": expected " .. tostring(label) .. " tags, got " .. tostring(bagLabel(defaultSlot)) .. "/" .. tostring(bagLabel(BaganatorSlot))
          .. " for item " .. tostring(bagItems[0] and bagItems[0].itemID) .. ":" .. tostring(bagItems[0] and bagItems[0].itemLink))
    end
    setBagItem(0, 22267, "Spellweaver's Turban")
    expectDefaultLabels("T1")
    setBagItem(0, 10250, "Master's Hat of the Owl")
    expectDefaultLabels(false)
    setBagItem(0, 10250)
    expectDefaultLabels(false)
    setBagItem(0, 10250, "Master's Hat of Magic")
    expectDefaultLabels("T1")
    setBagItem(0, 13404, "Mask of the Unforgiven")
    expectDefaultLabels("T1")
    setBagItem(0, 123, "Unlisted item")
    expectDefaultLabels(false)
    setBagItem(0, 226773, "Feralheart Cowl")
    setBagItem(0)
    expectDefaultLabels(false)
    setBagItem(0, 226773, "Feralheart Cowl")
    defaultBag:Hide()
    combinedBag:Show()
    setBagItem(3, 226773, "Feralheart Cowl")
    assert(bagLabel(combinedSlot) == "T1", "Combined bags must use the button's actual bag ID")
    defaultBag:Show()
    local function merchant(open)
      MerchantFrame:SetShown(open)
      local event = open and "MERCHANT_SHOW" or "MERCHANT_CLOSED"
      events[event](Module, event)
    end
    local function tryClick(slot, mouseButton)
      local tag = bagTag(slot)
      local guard = tag and tag.vendorGuard
      if not (guard and guard.mouseClick and guard:IsVisible()) then return "bag" end
      assert(not guard.mouseMotion and guard.allPoints == slot, "Guard should intercept the entire slot without taking hover")
      guard:Fire("OnMouseDown", mouseButton)
      assert(has(messages[#messages], "vendor protection"))
      return "guard"
    end
    local function expectClicksOnSlots(target)
      for _, slot in ipairs({defaultSlot, BaganatorSlot}) do
        assert(tryClick(slot, "RightButton") == target, "Check direct sale click")
        assert(tryClick(slot, "LeftButton") == target, "Check item pickup before a drag sale")
      end
    end
    local cachedBaganatorSlot = AddMockBaganatorSlot(bagItems[0])
    expectClicksOnSlots("bag")
    merchant(true)
    expectClicksOnSlots("guard")
    assert(bagLabel(choice) == "PRE" and not rewardTag.vendorGuard, "A vendor must not block reward selection")
    assert(tryClick(combinedSlot, "RightButton") == "guard")
    assert(tryClick(cachedBaganatorSlot, "RightButton") == "bag", "Cached items cannot be sold")
    setBagItem(0, 10250, "Master's Hat of the Owl")
    expectClicksOnSlots("bag")
    setBagItem(0, 10250, "Master's Hat of Magic")
    expectClicksOnSlots("guard")
    setBagItem(0, 10250)
    expectClicksOnSlots("bag")
    bagItems[0].itemLink = MakeLink(10250, "Master's Hat of Magic")
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 10250, true)
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    setBagItem(0, 18727, "Crimson Felt Hat")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    local tbcTooltip = Hover(GameTooltip, 18727, "Crimson Felt Hat")
    assert(has(tbcTooltip, "Balance Druid · T1:") and not has(tbcTooltip, "WoWTBC Pre-Raid")
      and not has(tbcTooltip, "WoWTBC Realistic") and has(tbcTooltip, "WoWTBC #10: Alternative")
      and has(tbcTooltip, "PRE: #3: Alternative") and has(table.concat(GameTooltip.lines), "|cff61c2ff#3: Alternative|r")
      and has(tbcTooltip, "Do not sell") and not has(tbcTooltip, "Wowhead:"),
      "Keep class heading, guide ranks, and warning on the item tooltip: " .. tbcTooltip)
    do
      local wraps = Hover(GameTooltip, 226775, "Feralheart Wraps")
      assert(wraps:find("^ , FictiveFixesForever, Balance Druid") and has(wraps, "Restoration Druid")
        and not wraps:find("FictiveFixesForever", 5, true), "One spaced heading must cover both specs: " .. wraps)
      local cloak = Hover(GameTooltip, 272411, "Arcanoweave Cloak")
      assert(has(cloak, "Balance Druid · T1:,   Wowhead #3: Pre-BiS,   WoWTBC #3: Alternative,   PRE: #1: BiS"), cloak)
      local staff = Hover(GameTooltip, 20069, "Ironbark Staff")
      assert(has(staff, "Balance Druid · T1:,   Wowhead #3: Pre-BiS,   WoWTBC #6: Alternative"), staff)
      Hover(GameTooltip, 278551, "Matron's Call")
      assert(has(table.concat(GameTooltip.lines), "|cffcc8fff#2: Great|r"), "Second place uses purple regardless of rating")
      local dagger = "Gift of the Elven Magi"
      local current = "Restoration Druid · T1:,   Wowhead #4: Good,   WoWTBC #5: Alternative"
      local earlier = "Restoration Druid · PRE:,   Wowhead #1: BiS,   WoWTBC #1: BiS,   WoWTBC Realistic #1: BiS"
      local modes = Module.options.args.tooltipMode
      local compact = Hover(GameTooltip, 13360, dagger)
      assert(has(compact, current .. ",   PRE: #1: BiS") and has(compact, "Hold Shift") and not has(compact, earlier), compact)
      local colored = table.concat(GameTooltip.lines)
      assert(has(colored, "|cffffd064Restoration Druid|r · |cffcc8fffT1|r") and has(colored, "|cffffffffWowhead|r |cffffb84d#4: Good|r")
        and has(colored, "|cffeb4247#5: Alternative|r") and has(colored, "|cff8ee4acPRE|r: |cff8fe3b0#1: BiS|r"), colored)
      GameTooltip:Show()
      shift = true
      events.MODIFIER_STATE_CHANGED(Module, "MODIFIER_STATE_CHANGED", "LSHIFT")
      local expanded = PlainLines(GameTooltip)
      assert(expanded:find("^ , FictiveFixesForever, ") and not expanded:find("FictiveFixesForever", 5, true))
      assert(has(expanded, current .. ", " .. earlier) and not has(expanded, "Hold Shift") and has(expanded, "Do not sell"), expanded)
      shift = nil
      events.MODIFIER_STATE_CHANGED(Module, "MODIFIER_STATE_CHANGED", "LSHIFT")
      assert(PlainLines(GameTooltip) == compact, "Return to the compact view without moving the mouse")
      modes.set(nil, "all")
      assert(Hover(GameTooltip, 13360, dagger) == expanded and modes.get() == "all")
      modes.set(nil, "current")
      local latest = Hover(GameTooltip, 13360, dagger)
      assert(has(latest, current) and not has(latest, "#1: BiS") and has(latest, "Hold Shift"))
      assert(has(Hover(ItemRefTooltip, 13961, "Halycon's Muzzle"), "Balance Druid · PRE:"), "Keep PRE-only items visible")
      shift = true
      assert(Hover(GameTooltip, 13360, dagger) == expanded)
      shift = nil
      modes.set(nil, "summary")
      assert(Hover(GameTooltip, 13360, dagger) == compact)
      GameTooltip:Hide()
      local link = MakeLink(13360, dagger)
      local matches = Module:AlertMatches(link)
      assert(matches[1].tier == "T1" and matches[1].rank == "Good" and matches[1].priority == 2)
      local opts = Module.options.args.alerts
      opts.set({"minimum"}, 4)
      assert(not Module:AlertMatches(link), "Pre-raid BiS must not bypass the T1 alert threshold")
      opts.set({"minimum"}, 1)
    end
    shift = true
    local eyeTooltip = Hover(GameTooltip, 13968, "Eye of the Beast")
    shift = nil
    assert(has(eyeTooltip, "Balance Druid · T1:,   Wowhead #4: Pre-BiS, Balance Druid · PRE:,   WoWTBC #–/1: BiS,   WoWTBC Realistic #–/1: BiS")
      and has(table.concat(GameTooltip.lines), "#–|r/|cff8fe3b01|r")
      and not has(eyeTooltip, "WoWTBC T1"),
      "Split tooltip ranks into an indented line for each guide: " .. eyeTooltip)
    setBagItem(0, 123, "Unlisted item")
    -- Simulate a live bag update before Baganator refreshes the icon's cached metadata.
    bagItems[0] = {itemID = 226773, itemLink = MakeLink(226773, "Feralheart Cowl")}
    events.BAG_UPDATE_DELAYED(Module, "BAG_UPDATE_DELAYED")
    expectClicksOnSlots("guard")
    setBagItem(0, 123, "Unlisted item")
    expectClicksOnSlots("bag")
    setBagItem(0, 226773, "Feralheart Cowl")
    merchant(false)
    expectClicksOnSlots("bag")
    expectDefaultLabels("T1")
    local catalogs = addonTable.BiS.Catalog
    local originalLogChoice = questTitleData[9001].choices[2]
    do
      local cloth = MakeLink(4338, "Mageweave Cloth")
      local previous = Module:GetRecentLoot()[1]
      events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(124, "Earlier drop")))
      events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(cloth))
      Module:TrackGuide("druid-restoration", catalogs.GetCatalog("druid-restoration"))
      events.QUEST_LOOT_RECEIVED(Module, "QUEST_LOOT_RECEIVED", 9001, cloth)
      events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(123, "Other")))
      RunQuestTimers()
      local records = Module:GetRecentLoot()
      assert(records[1].id == 123 and records[2].source == "Quest reward" and records[2].id == 4338
        and records[3].id == 124 and records[4] == previous,
        "Switching guides must preserve the batch and pair chat with quest loot")
    end
    local paladinCatalog = catalogs.GetCatalog("paladin-holy")
    local paladinID, paladinName
    for _, slot in ipairs(paladinCatalog.slots) do
      for _, entry in ipairs(slot.all) do
        if catalogs.MatchClassItem("DRUID", entry.item[1], entry.item[2]) == false then
          paladinID, paladinName = entry.item[1], entry.item[2]
          break
        end
      end
      if paladinID then break end
    end
    assert(paladinID, "Find a Paladin item that is not recommended by a Druid guide")
    setBagItem(0, paladinID, paladinName)
    expectDefaultLabels(false)
    assert(not has(Hover(GameTooltip, paladinID, paladinName), "Do not sell"), "Do not label another class's items")
    setBagItem(0, 13961, "Halycon's Muzzle")
    expectDefaultLabels("PRE")
    local muzzleTooltip = Hover(GameTooltip, 13961, "Halycon's Muzzle")
    assert(has(muzzleTooltip, "Balance Druid · PRE:,   WoWTBC #6: Alternative,   WoWTBC Realistic #5: Alternative"),
      "Show another Druid spec's separated guide ranks on its item tooltip: " .. muzzleTooltip)
    assert(bagLabel(BaganatorSlot) == "PRE" and hasClassIcon(bagTag(BaganatorSlot), "DRUID", DRUID_ICON_COORDS),
      "Show only PRE and the Druid icon on item badges")
    questRewards[1][4], questRewards[1][5] = 13961, "Halycon's Muzzle"
    QuestInfo_Display()
    local rewardTag = bagTag(choice)
    assert(bagLabel(choice) == "PRE" and hasClassIcon(rewardTag, "DRUID", DRUID_ICON_COORDS),
      "Show only PRE and the Druid icon on quest reward items")
    questTitleData[9001].choices[2] = {13961, "Halycon's Muzzle"}
    Module:OnQuestTitleDataChanged()
    RunQuestTimers()
    QuestLogQuests_Update(9001)
    nativeTitle.poiQuestID = 9001
    QuestObjectiveTracker:EndLayout()
    local questieTracker = QuestieLoader:ImportModule("QuestieTracker")
    questieTracker:Update(9001, "quest")
    assert(bagLabel(questTitle) == "PRE" and bagLabel(nativeTitle) == "PRE"
      and not hasClassIcon(bagTag(questTitle), "DRUID", DRUID_ICON_COORDS)
      and not hasClassIcon(bagTag(nativeTitle), "DRUID", DRUID_ICON_COORDS)
      and questieTitleText:GetText():find("[PRE]", 1, true)
      and not questieTitleText:GetText():find("[PRE BAL]", 1, true),
      "Show tier-only labels on current-class quest titles")
    questTitleData[9001].choices[2] = originalLogChoice
    questRewards[1][4], questRewards[1][5] = 21318, "Earth Warder's Gloves"
    Module:TrackGuide("druid-balance", catalogs.GetCatalog("druid-balance"))
    Module:OnQuestTitleDataChanged()
    RunQuestTimers()
    QuestLogQuests_Update(9001)
    nativeTitle.poiQuestID = 9002
    QuestObjectiveTracker:EndLayout()
    questieTracker:Update(9001, "quest")
    QuestInfo_Display()
    setBagItem(0, 226773, "Feralheart Cowl")
    Addon:CreateMinimapButton()
    local settingsOpens = 0
    Addon.OpenSettings = function() settingsOpens = settingsOpens + 1 end
    local button = FictiveFixesForeverMinimapButton
    button.scripts.OnClick(button, "LeftButton")
    assert(settingsOpens == 1 and not Module.window)
    assert(button.clicks[2] == "RightButtonUp")
    button.scripts.OnClick(button, "RightButton")
    local window = Module.window
    local function pick(slot)
      for _, tab in ipairs(Module.slotButtons) do
        if tab.label.Text == slot then tab:Fire("OnClick"); return tab end
      end
      error("Missing slot: " .. slot)
    end
    local function row(index) return Module.cards[index] end
    local function findAction(parent, label)
      for _, child in ipairs(parent.children) do
        if child:IsShown() then
          if child.scripts.OnClick then
            for _, region in ipairs(child.regions) do
              if region.Text == label then return child end
            end
          end
          local button = findAction(child, label)
          if button then return button end
        end
      end
    end
    local function pressAction(parent, label)
      local button = findAction(parent, label)
      if not button then return false end
      button:Fire("OnClick")
      return true
    end
    local function checkHeader(hasWowhead)
      local picker = assert(findAction(window, "Class / Spec"))
      local wowtbc = assert(findAction(window, "WoWTBC.gg link"))
      local wowhead = findAction(window, "Wowhead link")
      local function sameRow(left, right)
        local x, y, w, h = left:GetRect()
        local rx, ry, _, rh = right:GetRect()
        local gap = rx - x - w
        assert(gap >= 0 and gap <= 12 and math.abs(y + h / 2 - ry - rh / 2) < 0.001,
          "Header buttons must be adjacent on one row")
      end
      sameRow(wowtbc, picker)
      sameRow(picker, assert(findAction(window, "×")))
      assert((wowhead ~= nil) == hasWowhead)
      if wowhead then sameRow(wowhead, wowtbc) end
      local x, _, w = Module.title:GetRect()
      assert(x + w < (wowhead or wowtbc):GetLeft(), "The title must end before the first available header button")
      return picker
    end
    local function checkExport(key)
      local pack = addonTable.BiSGuides[key]
      local ids = {}
      if pack.wowhead then
        for _, slot in ipairs(pack.wowhead.slots) do
          for _, rank in ipairs(slot.rows) do
            for _, item in ipairs(rank[3]) do ids[item[1]] = true end
          end
        end
        for _, set in ipairs(pack.wowhead.sets or {}) do
          for _, pick in ipairs(set.picks) do ids[pick[3][1]] = true end
        end
      end
      if pack.wowtbc then
        for _, list in pairs(pack.wowtbc.lists) do
          for _, slot in ipairs(list) do
            for i = 2, #slot do ids[slot[i]] = true end
          end
        end
      end
      assert(pressAction(window, "Export IDs"))
      local popup = Module.exportPopup
      local box = popup.box
      assert(popup:IsVisible() and has(popup.title.Text, pack.spec .. " " .. pack.className), "Label the export with the browsed spec")
      assert(box.focused and box.selection == box.Text, "The whole list must be selected for Ctrl+C")
      local parsed, previous = {}, 0
      for token in box.Text:gmatch("%d+") do
        local id = tonumber(token)
        assert(id > previous and ids[id], "IDs must be sorted, unique, and listed by the guide: " .. token)
        ids[id], previous = nil, id
        parsed[#parsed + 1] = token
      end
      assert(#parsed > 0 and next(ids) == nil and table.concat(parsed, ",") == box.Text,
        "Export must include every guide item as one comma-separated line")
      return popup, box
    end
    local head = pick("Head")
    assert(Module.heading.Text == "Head" and head.marker:IsShown())
    local navLeft, _, navWidth = head.parent:GetRect()
    local bodyLeft = Module.list:GetRect()
    assert(navLeft + navWidth < bodyLeft, "The slot list must sit to the left of the scroll pane")
    inventory.HeadSlot = MakeLink(999, "Undercity Reservist's Cap")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(has(Module.equipped.Text, "Undercity Reservist's Cap"))
    for index = 1, 4 do
      assert(row(index):IsVisible(), "An unranked equipped item must not hide the guide cards")
      assert(not row(index).equippedLabel:IsShown())
    end
    local cardLeft, cardBottom = row(1):GetRect()
    local iconLeft = row(1).icon:GetRect()
    local _, nextBottom, _, nextHeight = row(2):GetRect()
    assert(iconLeft > cardLeft and cardBottom > nextBottom + nextHeight, "Neighboring items must not overlap")
    assert(row(1).icon:GetWidth() > 26 and row(1).icon:GetWidth() < 40)
    local rankLeft, itemLeft, sourceLeft = row(1).rank:GetRect(), row(1).name:GetRect(), row(1).source:GetRect()
    local _, _, itemWidth = row(1).name:GetRect()
    local _, _, sourceWidth = row(1).source:GetRect()
    local _, _, cardWidth = row(1):GetRect()
    assert(iconLeft < itemLeft and itemLeft + itemWidth < rankLeft and sourceLeft == itemLeft)
    assert(sourceWidth > 0 and sourceLeft + sourceWidth < rankLeft)
    local function expectAlignedItem(card)
      assert(card.icon:GetLeft() + card.icon:GetWidth() < card.name:GetLeft())
      assert(card.name:GetLeft() == card.source:GetLeft() and card.name:GetBottom() > card.source:GetTop(),
        "Source must sit under the item name, clear of the icon")
    end
    expectAlignedItem(row(1))
    assert(has(row(1).rank.Text, "BiS") and row(1).name.Text == "Starsong Circlet")
    local feralheart = assert(Module.rows[226773])
    local masterHat = assert(Module.rows[10250])
    local mask = assert(Module.rows[13404])
    local spellweaver = assert(Module.rows[22267])
    local function expectGuideBadges(panel, ...)
      if panel ~= Module.details then
        panel:Fire("OnClick", "LeftButton")
        panel = Module.details
      end
      local strip, texts, right, bottom = panel.guideBadges, {}, nil, nil
      local sx, sy, sw, sh = strip:GetRect()
      for index = 1, #addonTable.BiS.Catalog.GUIDE_BADGES do
        local badge = strip.badges[index]
        if badge and badge:IsShown() then
          local x, y, w, h = badge:GetRect()
          assert(x >= sx and x + w <= sx + sw and y >= sy and y + h <= sy + sh, "A guide badge was clipped")
          assert(not bottom or y < bottom or x > right, "Guide badges overlap")
          texts[#texts + 1] = badge.label.Text
          right, bottom = x + w, y
        end
      end
      local expected = {...}
      if select("#", ...) == 0 then
        expected = {}
        for index = 1, #addonTable.BiS.Catalog.GUIDE_BADGES do
          local label = panel.entry.badgeLabels[index]
          if label then expected[#expected + 1] = label end
        end
      end
      assert(table.concat(texts, " | ") == table.concat(expected, " | "), "Wrong badges: " .. table.concat(texts, ", "))
    end
    expectGuideBadges(row(1))
    assert(has(row(2).rank.Text, "Good") and row(2).name.Text == "Crown of the Hollow Queen")
    expectGuideBadges(row(2))
    expectGuideBadges(row(3))
    local wowheadBadge, tbcBadge, realisticBadge, t1Badge = table.unpack(Module.details.guideBadges.children)
    local function badgeColor(badge) return table.concat(badge.label.TextColor, ",") end
    assert(badgeColor(wowheadBadge) ~= badgeColor(tbcBadge), "Each guide needs its own color")
    assert(badgeColor(t1Badge) == badgeColor(tbcBadge), "All WoWTBC.gg lists should use the WoWTBC.gg color")
    local function expectCompactCard(card)
      expectAlignedItem(card)
      assert(card.source:GetRight() < card.rank:GetLeft() and card.rank:GetRight() < card:GetRight(),
        "Leave room for a primary rank beside the source")
      assert(card.name:GetRight() < card.faction:GetLeft() and card.faction:GetRight() < card.rank:GetLeft())
      assert(card.rank:GetBottom() > card.equippedLabel:GetBottom() + card.equippedLabel.fontSize)
    end
    expectCompactCard(row(3))
    assert(spellweaver.name.Text == "Spellweaver's Turban" and has(spellweaver.rank.Text, "Good"))
    assert(has(spellweaver.source.Text, "Dungeon drop  ·  Upper Blackrock Spire") and has(spellweaver.source.Text, "General Drakkisath"))
    assert(has(masterHat.source.Text, "World drop") and has(masterHat.source.Text, "Auction House"))
    assert(mask.name.Text == "Mask of the Unforgiven" and has(mask.rank.Text, "Alt"))
    local uncachedColor = colorOf(feralheart)
    assert(colorOf(spellweaver) == "0,0.44,0.87", "A cached Rare item should open with its blue name")
    feralheart:Fire("OnClick", "LeftButton")
    local details = Module.details
    assert(details.name.Text == "Feralheart Cowl" and colorOf(details) == uncachedColor)
    feralheart:Fire("OnEnter")
    assert(has(GameTooltip.lines[1], "not cached") and feralheart.icon.Texture == 133153)
    local function assertLeftTooltip(card)
      assert(GameTooltip.shown and GameTooltip:IsOwned(card) and GameTooltip.anchor == "ANCHOR_NONE")
      local relative, edge, x = table.unpack(assert(GameTooltip.points.TOPRIGHT))
      assert(next(GameTooltip.points, "TOPRIGHT") == nil and relative == window and edge == "TOPLEFT" and x < 0,
        "The card tooltip must sit outside the left edge of the main BiS window")
    end
    assertLeftTooltip(feralheart)
    cached[226773] = true
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 226773, true)
    assert(GameTooltip.link == MakeLink(226773, "Feralheart Cowl"))
    assertLeftTooltip(feralheart)
    assert(colorOf(feralheart) == "0.64,0.21,0.93", "An Epic name should turn purple as soon as the item loads")
    assert(colorOf(details) == "0.64,0.21,0.93", "An open detail title should turn purple without another click")
    feralheart:Fire("OnClick", "LeftButton")
    assert(Module.url.Text == "https://www.wowhead.com/forever/item=226773")
    local detailsLeft, _, detailsWidth = details:GetRect()
    local mainLeft, _, mainWidth = window:GetRect()
    assert(details:IsVisible() and detailsLeft > mainLeft + mainWidth and detailsLeft + detailsWidth <= UIParent:GetWidth(),
      "The pop-out should fit to the right of the main window")
    assert(details.name.Text == "Feralheart Cowl" and colorOf(details) == colorOf(feralheart))
    assert(has(details.body.Text, "|cffffcb78Saving the Best for Last|r")
      and has(details.body.Text, "|cff8ee4acWildheart Cowl|r") and has(details.body.Text, "|cff8ee4acWildheart Vest|r")
      and has(details.body.Text, "|cff90c7ffDarkmaster Gandling|r"))
    expectGuideBadges(details)
    assert(not has(details.body.Text, "Wowhead:") and has(details.body.Text, "WoWTBC.gg source: Saving the Best for Last"))
    assert(has(feralheart.source.Text, "Wildheart Cowl and Vest") and not has(feralheart.source.Text, "Bracers"))
    shift = true
    spellweaver:Fire("OnClick", "LeftButton")
    feralheart:Fire("OnClick", "LeftButton")
    assert(chat[1] == MakeLink(22267, "Spellweaver's Turban") and chat[2] == MakeLink(226773, "Feralheart Cowl"))
    assert(Module.url.Text == "https://www.wowhead.com/forever/item=226773" and has(details.name.Text, "Feralheart Cowl"),
      "Shift-clicking a different card must not replace the open details or URL")
    shift = nil
    assert(pressAction(details, "×") and not details:IsShown() and window:IsShown())
    spellweaver:Fire("OnClick", "LeftButton")
    assert(details:IsShown() and has(details.name.Text, "Spellweaver's Turban")
      and has(details.body.Text, "General Drakkisath") and not has(details.body.Text, "Wildheart"))
    expectGuideBadges(details)
    assert(details.guideBadges.badges[1]:GetHeight() < details.guideBadges:GetHeight(), "The narrow details panel should wrap all guide badges")
    local stripBottom = select(2, details.guideBadges:GetRect())
    local sourceBottom = select(2, details.source:GetRect())
    assert(sourceBottom + details.source:GetHeight() < stripBottom, "Wrapped details badges must not overlap the acquisition heading")
    assert(colorOf(details) == "0,0.44,0.87", "Switching to a Rare item must replace the Epic title color")
    masterHat:Fire("OnClick", "LeftButton")
    pick("Shoulders")
    cached[10250] = true
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 10250, true)
    assert(details.name.Text == "Master's Hat of Magic" and colorOf(details) == "0.12,1,0",
      "The open detail title must update even after switching slots")
    pick("Head")
    window:ClearAllPoints()
    window:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -12, -20)
    Module.surface.children[1]:Fire("OnDragStop")
    local leftAfterDrag, _, widthAfterDrag = details:GetRect()
    assert(leftAfterDrag >= 0 and leftAfterDrag + widthAfterDrag < window:GetRect(),
      "Dragging BiS to the right edge should move the pop-out to the left")
    assert(pressAction(window, "Wowhead link"))
    assert(has(Module.url.Text, "/guide/classes/druid/balance/bis-gear"))
    assert(pressAction(window, "WoWTBC.gg link"))
    assert(Module.url.Text == "https://wowtbc.gg/warcraftforever/bis-list/balance-druid/")
    inventory.HeadSlot = MakeLink(10250, "Master's Hat of the Owl")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(not masterHat.equippedLabel:IsShown())
    assert(masterHat.border.rgba[1] == addonTable.BiS.Widgets.COLOR.card[1], "A wrong roll must not get an ownership border")
    assert(colorOf(details) == colorOf(masterHat))
    assert(colorOf(masterHat) == "0.12,1,0", "A random-roll item should use its base item's quality color")
    masterHat:Fire("OnEnter")
    assert(has(GameTooltip.lines[1], "Base item preview"))
    assertLeftTooltip(masterHat)
    masterHat:Fire("OnLeave")
    assert(not GameTooltip.shown)
    inventory.HeadSlot = MakeLink(10250, "Master's Hat of Magic")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(masterHat.equippedLabel:IsShown())
    masterHat:Fire("OnEnter")
    local otherOwner = UIParent
    GameTooltip:SetOwner(otherOwner, "ANCHOR_CURSOR")
    GameTooltip:Show()
    masterHat:Fire("OnLeave")
    assert(GameTooltip.shown and GameTooltip:IsOwned(otherOwner) and GameTooltip.anchor == "ANCHOR_CURSOR")
    assert(Hover(GameTooltip, 10250, "Master's Hat of the Owl") == "")
    local warning = "Do not sell: keep this for a BiS guide for your class."
    local magicTooltip = Hover(GameTooltip, 10250, "Master's Hat of Magic")
    assert(has(magicTooltip, "Balance Druid · T1:") and has(magicTooltip, "Wowhead #6: BoE/Craftable") and has(magicTooltip, warning),
      "Show current-class ranks and the keep warning; got: " .. magicTooltip)
    assert(GameTooltip:IsOwned(otherOwner) and GameTooltip.anchor == "ANCHOR_CURSOR",
      "Tooltip badges must not move ordinary item tooltips; owned=" .. tostring(GameTooltip:IsOwned(otherOwner))
        .. ", anchor=" .. tostring(GameTooltip.anchor))
    local cowlWarning = warning
    local cowlTooltip = Hover(ItemRefTooltip, 226773, "Feralheart Cowl")
    assert(cowlTooltip:find("^ , FictiveFixesForever, "), "Linked items need the same spaced heading")
    assert(has(cowlTooltip, "Balance Druid · T1:,   Wowhead #5: Pre-BiS,   WoWTBC #5: Alternative")
      and has(cowlTooltip, "Restoration Druid · PRE:") and has(cowlTooltip, cowlWarning))
    assert(Hover(GameTooltip, 226773, "Feralheart Cowl", true) == "")
    assert(Hover(GameTooltip, 123, "Unlisted item") == "")
    local function tooltipBounds(frame)
      local x, y, w, h = frame:GetRect()
      local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
      return x * scale, y * scale, (x + w) * scale, (y + h) * scale
    end
    local function compare(dual)
      TooltipComparisonManager.tooltip = GameTooltip
      TooltipComparisonManager:AnchorShoppingTooltips(true, dual)
    end
    local function assertComparisonsFit(dual)
      local left, bottom, right, top = tooltipBounds(GameTooltip)
      assert(left >= 0 and bottom >= 0 and right < tooltipBounds(window) and top <= UIParent:GetHeight())
      for i = 1, dual and 2 or 1 do
        local x, y, r, t = tooltipBounds(GameTooltip.shoppingTooltips[i])
        assert(x >= 0 and y >= 0 and r < tooltipBounds(window) and t <= UIParent:GetHeight(), "Comparison is off-screen or overlaps BiS")
        assert(r < left or t < bottom, "The comparison must not cover the previous tooltip")
        left, bottom = x, y
      end
    end
    UIParent:SetSize(1600, 900)
    window:SetScale(0.9)
    row(2):Fire("OnEnter")
    compare(false)
    assertComparisonsFit(false)
    assert(GameTooltip:GetScale() == 1 and ShoppingTooltip1:GetScale() == 1)
    compare(true)
    assertComparisonsFit(true)
    assert(ShoppingTooltip2.points.TOPRIGHT[1] == ShoppingTooltip1 and ShoppingTooltip2.points.TOPRIGHT[2] == "TOPLEFT")

    UIParent:SetSize(1200, 900)
    window:SetScale(1)
    compare(false)
    assertComparisonsFit(false)
    assert(GameTooltip:GetScale() == 1 and ShoppingTooltip1.points.TOPRIGHT[2] == "BOTTOMRIGHT",
      "A short pair should stack at normal size when the left margin cannot fit both horizontally")
    GameTooltip:SetHeight(720)
    ShoppingTooltip1:SetHeight(360)
    ShoppingTooltip2:SetHeight(280)
    compare(true)
    assertComparisonsFit(true)
    assert(GameTooltip:GetScale() < 1 and ShoppingTooltip1:GetScale() < 1,
      "Tall tooltips must shrink together instead of overlapping BiS")
    ShoppingTooltip1:Hide()
    ShoppingTooltip2:Hide()
    assert(GameTooltip:GetScale() == 1 and ShoppingTooltip1:GetScale() == 1 and ShoppingTooltip2:GetScale() == 1)
    assertLeftTooltip(row(2))

    compare(true)
    GameTooltip:SetOwner(otherOwner, "ANCHOR_CURSOR")
    compare(false)
    assert(GameTooltip:GetScale() == 1 and ShoppingTooltip1:GetScale() == 1 and ShoppingTooltip2:GetScale() == 1
      and ShoppingTooltip1.points.TOPLEFT[1] == GameTooltip, "Ordinary tooltips must use Blizzard's scale and anchors")
    row(2):Fire("OnLeave")
    GameTooltip:Hide()

    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -20)
    row(2):Fire("OnEnter")
    compare(false)
    assert(GameTooltip:GetScale() == 1 and ShoppingTooltip1.points.TOPLEFT[1] == GameTooltip,
      "If the window is against the screen edge, avoid making comparison text unreadably small")
    row(2):Fire("OnLeave")
    assert(not ShoppingTooltip1:IsShown() and not ShoppingTooltip2:IsShown())
    window:ClearAllPoints()
    window:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -12, -20)
    GameTooltip:SetHeight(140)
    ShoppingTooltip1:SetHeight(100)
    ShoppingTooltip2:SetHeight(100)
    pick("Neck")
    assert(row(1).name.Text == "King's Covenant" and has(row(1).rank.Text, "BiS"))
    assert(row(3).name.Text == "Orb of the Darkmoon" and has(row(3).rank.Text, "Pre-BiS"))
    expectGuideBadges(row(3))
    assert(row(4).name.Text == "Nacreous Shell Necklace" and has(row(4).rank.Text, "Good"),
      "Wowhead's rank must win when WoWTBC.gg disagrees")
    expectGuideBadges(row(4))
    local shoulders = pick("Shoulders")
    assert(Module.heading.Text == "Shoulders" and shoulders.marker:IsShown() and not head.marker:IsShown())
    assert(colorOf(row(1)) == uncachedColor, "An uncached item should not inherit the reused card's previous color")
    pick("Wrists")
    local wristguard = assert(Module.rows[18497])
    expectGuideBadges(wristguard)
    assert(has(wristguard.rank.Text, "BiS"))
    wristguard:Fire("OnClick", "LeftButton")
    expectGuideBadges(details)
    assert(details.source.Text == "Dire Maul" and has(details.body.Text, "Trash drop"))
    pick("Head")
    do
      assert(pressAction(window, "Wowhead"))
      local popup, box = checkExport("druid-balance")
      local csv = box.Text
      box.Text = "7,8,9"
      box:Fire("OnTextChanged", true)
      assert(box.Text == csv and box.selection == csv, "Typing must not corrupt the export")
      box:Fire("OnEscapePressed")
      assert(not popup:IsShown() and not box.focused and window:IsShown(), "Escape closes only the export and clears focus")
      assert(pressAction(window, "All guides"))
    end
    do
      assert(pressAction(window, "Wowhead"))
      local search = Module.searchBox
      search:SetFocus()
      search:TypeText("  eArTh wArDeR's  ")
      assert(Module.heading.Text == "Search results" and row(1).item[1] == 21318 and not row(2):IsShown(),
        "Case-insensitive search must find cross-slot picks even outside the active source filter")
      assert(row(1).faction.Text == "Hands" and not Module.equipped:IsShown() and not pressAction(window, "Wowhead"))
      assert(row(1).guideLabel:IsVisible() and row(1).guideLabel.Text == "Balance Druid")
      row(1):Fire("OnClick", "LeftButton")
      assert(details:IsShown() and details.name.Text == "Earth Warder's Gloves" and has(Module.url.Text, "item=21318"),
        "A search result must open the acquisition route and its item URL")
      do
        local button = Module.slotButtons[1]
        local check, hover = button.check, button.checkHover
        local colors = {}
        for rank, id in ipairs({278457, 278615, 22267, 278280, 226773, 10250}) do
          inventory.HeadSlot = MakeLink(id, Module.browseCatalog.items[id].item[2])
          events.PLAYER_EQUIPMENT_CHANGED(Module)
          assert(check:IsShown(), "Each equipped pick on the selected guide gets a check")
          if rank <= 4 then
            local tint = table.concat(check.tint, ",")
            assert(not colors[tint], "Each rank needs its own color")
            colors[tint] = true
            if rank == 1 then assert(check.tint[2] > check.tint[1] and check.tint[2] > check.tint[3]) end
          else
            assert(check.tint[1] > 3 * check.tint[2] and check.tint[1] > 3 * check.tint[3], "Lower picks use red")
          end
        end
        assert(hover:IsShown() and hover.mouseMotion and not hover.mouseClick, "Hover must not block slot clicks")
        hover:Fire("OnEnter")
        assert(GameTooltip:IsShown() and GameTooltip:IsOwned(hover) and GameTooltip.title == "Equipped gear rank")
        assert(table.concat(GameTooltip.lines, " | ") ==
          "Green: Best in slot | Purple: Rank #2 | Blue: Rank #3 | Amber: Rank #4 | Red: Other listed pick")
        hover:Fire("OnLeave")
        assert(not GameTooltip:IsShown(), "Hide the legend when the mouse leaves")
        hover:Fire("OnEnter")
        inventory.HeadSlot = MakeLink(10250, "Master's Hat of the Owl")
        events.PLAYER_EQUIPMENT_CHANGED(Module)
        assert(not check:IsShown() and not hover:IsShown() and not GameTooltip:IsShown(),
          "Hide the check and its tooltip when the equipped roll is not listed")
        inventory.HeadSlot = MakeLink(280072, "Unbound Spirit headpiece")
        events.PLAYER_EQUIPMENT_CHANGED(Module)
        assert(not check:IsShown(), "A Realistic-only pick does not get a check in Wowhead")
        inventory.HeadSlot = nil
        events.PLAYER_EQUIPMENT_CHANGED(Module)
        assert(not check:IsShown())
      end
      search:TypeText("ironFEATHER")
      assert(Module.rows[15066] and Module.rows[15067] and Module.rows[252486], "Show all matching slots")
      search:TypeText("of")
      local first = row(1).entry
      assert(has(Module.note.Text, "all installed classes and specs") and pressAction(window, "Next"))
      assert(row(1).entry ~= first and has(Module.searchPaging.label.Text, "Page 2 /"), "Show the next page of a broad search")
      assert(pressAction(window, "Previous") and row(1).entry == first, "Return to the first page without dropping matches")
      search:TypeText("Lady Starsong")
      assert(Module.rows[278457] and Module.rows[278454] and has(Module.rows[278454].source.Text, "Lady Starsong"),
        "Show both the circlet and dagger by boss, including the source that matched")
      search:TypeText("cHiLlHoWl")
      assert(Module.rows[278615] and has(Module.rows[278615].source.Text, "Barrow Deeps"))
      search:TypeText("UBRS")
      assert(Module.rows[22267] and has(Module.rows[22267].source.Text, "Upper Blackrock Spire"))
      search:TypeText("%")
      assert(Module.empty:IsShown() and not row(1):IsShown(), "Treat Lua pattern characters literally and clear old results")
      search:Fire("OnEscapePressed")
      assert(not search.focused and window:IsShown() and Module.heading.Text == "Head"
        and Module.viewButtons.wowhead.marker:IsShown(), "Escape restores the selected slot and guide filter")
      assert(not row(1).guideLabel:IsShown() and not Module.searchPaging:IsShown(), "Reused cards must return to the slot layout")
      assert(pressAction(window, "×") and not window:IsShown())
      chats.fffbis(" 280072 ")
      assert(window:IsShown() and row(1).item[1] == 280072 and not row(2):IsShown(),
        "A numeric query opens the window and finds a realistic-only item by exact ID")
      assert(pressAction(window, "Clear") and Module.heading.Text == "Head")
      chats.fffbis(MakeLink(10250, "Master's Hat of the Owl"))
      assert(Module.empty:IsShown(), "A linked drop with the wrong random roll is not a match")
      local drop = MakeLink(10250, "Master's Hat of Magic"):gsub("item:10250", "item:10250:0:0")
      chats.fffbis(drop)
      assert(row(1).item[1] == 10250 and not row(2):IsShown(), "Search the actual item link, including its random roll")
      search:TypeText((drop:gsub("|", "||")))
      assert(row(1).item[1] == 10250 and not row(2):IsShown(), "Escaped edit box delimiters preserve the item's roll")
      search:TypeText((MakeLink(10250, "Master's Hat of the Owl"):gsub("|", "||")))
      assert(Module.empty:IsShown() and not row(1):IsShown(), "An escaped link must not match the wrong roll")
      pick("Head")
      assert(search:GetText() == "" and Module.heading.Text == "Head" and Module.viewButtons.wowhead.marker:IsShown())
      assert(pressAction(window, "All guides"))
    end
    local realisticOnly = assert(Module.rows[280072])
    expectGuideBadges(realisticOnly)
    realisticOnly:Fire("OnClick", "LeftButton")
    expectGuideBadges(details)
    local left, bottom, _, height = details.guideBadges:GetRect()
    local bx, by, _, bh = details.guideBadges.badges[3]:GetRect()
    assert(bx == left and by == bottom and height == bh, "A lone badge should not leave gaps")
    assert(has(details.body.Text, "Unbound Spirit") and Module.url.Text == "https://www.wowhead.com/forever/item=280072")
    pick("Rings")
    local allianceRing = assert(Module.rows[12543])
    local hordeRing = assert(Module.rows[12545])
    local runeBand = assert(Module.rows[22339])
    local channeler = assert(Module.rows[272406])
    local donJulio = assert(Module.rows[19325])
    inventory.Finger0Slot = MakeLink(12543, "Songstone of Ironforge")
    inventory.Finger1Slot = MakeLink(22339, "Rune Band of Wizardry")
    events.PLAYER_EQUIPMENT_CHANGED(Module)
    assert(allianceRing.faction.Text == "Alliance" and allianceRing.equippedLabel:IsShown())
    expectAlignedItem(allianceRing)
    expectCompactCard(allianceRing)
    assert(hordeRing.faction.Text == "Horde" and not hordeRing.equippedLabel:IsShown())
    assert(has(allianceRing.source.Text, "Dungeon quest  ·  Blackrock Depths")
      and has(allianceRing.source.Text, "The Princess's Surprise: Moira")
      and has(allianceRing.source.Text, "Royal Historian Archesonus, Ironforge")
      and has(allianceRing.source.Text, "King Magni Bronzebeard, Ironforge"))
    assert(has(hordeRing.source.Text, "Dungeon quest  ·  Blackrock Depths")
      and has(hordeRing.source.Text, "The Princess Saved?: Moira")
      and has(hordeRing.source.Text, "Thunderheart, Kargath (Badlands)") and has(hordeRing.source.Text, "Thrall, Orgrimmar"))
    assert(has(runeBand.source.Text, "Lord Valthalak") and runeBand.equippedLabel:IsShown())
    allianceRing:Fire("OnClick", "LeftButton")
    assert(has(details.name.Text, "Alliance") and has(details.body.Text, "The Fate of the Kingdom")
      and has(details.body.Text, "|cff90c7ffkeep Princess Moira alive|r"))
    assert(details.scroll:IsShown(), "A long acquisition route should scroll rather than clip")
    details.view:Fire("OnMouseWheel", -1)
    assert(details.scroll:GetValue() > 0)
    hordeRing:Fire("OnClick", "LeftButton")
    assert(has(details.name.Text, "Horde") and has(details.body.Text, "The Royal Rescue")
      and not has(details.body.Text, "The Fate of the Kingdom") and details.scroll:GetValue() == 0)
    channeler:Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "|cff90c7ff75 Undermine Reals|r") and not details.scroll:IsShown())
    assert(has(channeler.source.Text, "Booty Bay") and has(channeler.source.Text, "75 Undermine Reals"), "Channeler source: " .. channeler.source.Text)
    expectGuideBadges(channeler)
    assert(has(donJulio.source.Text, "PvP vendor") and has(donJulio.source.Text, "Exalted with Stormpike Guard"))
    pick("Trinkets")
    assert(row(1).faction.Text == "" and row(2).faction.Text == "", "Reused neutral cards must not keep faction labels")
    assert(has(Module.rows[272438].source.Text, "125 Undermine Reals") and has(Module.rows[13968].source.Text, "General Drakkisath's Demise"))
    inventory.MainHandSlot = MakeLink(20069, "Ironbark Staff")
    pick("1H Weapons")
    assert(Module.rows[272683] and not Module.rows[272603], "A staff must not appear in the one-handed list")
    assert(has(Module.equipped.Text, "None in this slot"))
    pick("2H Weapons")
    local equippedStaff = assert(Module.rows[20069])
    local lastVisibleCard
    for _, card in ipairs(Module.cards) do if card:IsShown() then lastVisibleCard = card end end
    assert(not Module.rows[272683], "A dagger must not appear in the two-handed list")
    assert(equippedStaff.equippedLabel:IsShown())
    assert(Module.scroll:IsShown() and row(1):IsVisible() and not lastVisibleCard:IsVisible())
    local _, firstBottom = row(1):GetRect()
    Module.list:Fire("OnMouseWheel", -1)
    local _, scrolledBottom = row(1):GetRect()
    assert(scrolledBottom > firstBottom)
    for _ = 1, 20 do Module.list:Fire("OnMouseWheel", -1) end
    assert(lastVisibleCard:IsVisible() and not row(1):IsVisible(), "Scrolling must reveal the final card without moving the viewport")
    local idol = pick("Idols")
    local _, navBottom = idol.parent:GetRect()
    local _, idolBottom = idol:GetRect()
    assert(idolBottom >= navBottom and idol.marker:IsShown() and row(1).name.Text == "Swarming Idol")
    assert(row(1):IsVisible() and not row(12):IsVisible() and not Module.scroll:IsShown())
    assert(row(1).icon.Texture ~= 133153, "Reused cards must not retain an unrelated icon")
    local seen = {}
    for _, tab in ipairs(Module.slotButtons) do
      tab:Fire("OnClick")
      for _, card in ipairs(Module.cards) do
        if card:IsShown() then
          local id = card.item[1]
          assert(not seen[id], "Expected one card per item, including duplicate ring and trinket placements: " .. id)
          seen[id] = true
          assert(card.source.Text ~= "")
          expectCompactCard(card)
          card:Fire("OnClick", "LeftButton")
          assert(has(details.name.Text, card.name.Text) and details.body.Text ~= "" and has(details.body.Text, "|c"))
        end
      end
    end
    for id in pairs(addonTable.BiSGuides["druid-balance"].wowtbc.items) do
      assert(seen[id], "A WoWTBC.gg pick was missing from the list: " .. id)
    end
    do
      local function press(label) assert(pressAction(window, label), "Missing guide control: " .. label) end
      local function expectOrder(ids)
        for i, id in ipairs(ids) do
          assert(row(i):IsShown() and row(i).item[1] == id, ("Expected item %d at row %d"):format(id, i))
        end
        assert(not row(#ids + 1) or not row(#ids + 1):IsShown(), "The selected view leaked picks from another list")
      end
      pick("Hands")
      local earthWarder = assert(Module.rows[21318])
      expectGuideBadges(earthWarder)
      earthWarder:Fire("OnClick", "LeftButton")
      expectGuideBadges(details)
      press("WoWTBC Pre-Raid")
      assert(Module.heading.Text == "Hands" and row(6).item[1] == 21318 and not Module.rows[278941])
      press("WoWTBC Realistic")
      assert(row(5).item[1] == 21318 and has(row(1).rank.Text, "BiS") and not Module.rows[226777])
      press("WoWTBC T1")
      assert(row(1).item[1] == 278941 and has(row(1).rank.Text, "BiS"))
      press("Wowhead")
      local handIDs = {}
      for _, slot in ipairs(addonTable.BiSGuides["druid-balance"].wowhead.slots) do
        if slot.label == "Hands" then
          for _, guideRow in ipairs(slot.rows) do
            for _, item in ipairs(guideRow[3]) do handIDs[#handIDs + 1] = item[1] end
          end
        end
      end
      expectOrder(handIDs)
      press("All guides")
      assert(row(1).item[1] == 278941 and Module.rows[226777] and Module.rows[21318])

      press("Wowhead")
      for _, slot in ipairs(addonTable.BiSGuides["druid-balance"].wowhead.slots) do
        pick(slot.label)
        local ids = {}
        for _, guideRow in ipairs(slot.rows) do
          for _, item in ipairs(guideRow[3]) do ids[#ids + 1] = item[1] end
        end
        expectOrder(ids)
      end
      do
        local check = pick("Waist").check
        inventory.WaistSlot = MakeLink(18405, "Belt of the Archmage")
        events.PLAYER_EQUIPMENT_CHANGED(Module)
        assert(check:IsShown() and check.tint[2] > check.tint[1], "A Wowhead BiS / Pre-BiS pick counts as BiS")
        inventory.WaistSlot = nil
        events.PLAYER_EQUIPMENT_CHANGED(Module)
      end
      pick("Rings")
      expectGuideBadges(row(1))
      expectGuideBadges(row(2))
      assert(not pressAction(window, "Ring 2"), "Wowhead has one Rings view")
      press("Slot rankings")
      guideMenu.radios["Active BiS"].click()
      expectOrder({278395, 278981})
      assert(has(row(1).rank.Text, "Ring 1") and has(row(2).rank.Text, "Ring 2"))
      press("Active BiS")
      guideMenu.radios["Pre-Raid BiS"].click()
      expectOrder({12543, 12545, 22339})
      assert(row(1).faction.Text == "Alliance" and row(2).faction.Text == "Horde"
        and has(row(3).rank.Text, "Ring 2"))
      pick("Offhands")
      assert(not row(1):IsShown(), "The published two-handed set has no offhand")
      press("Pre-Raid BiS")
      guideMenu.radios["Situational Items"].click()
      expectOrder({270276, 270225, 278419})
      assert(row(1).faction.Text == "Alliance" and row(2).faction.Text == "Horde"
        and has(row(3).source.Text, "Elemental enemies"))
      pick("Feet")
      expectOrder({278976, 278254})
      assert(has(row(1).source.Text, "Humanoid enemies") and has(row(2).source.Text, "Undead enemies"))

      local labels = {head = "Head", neck = "Neck", shoulder = "Shoulders", back = "Back", chest = "Chest",
        wrist = "Wrists", hands = "Hands", waist = "Waist", legs = "Legs", feet = "Feet",
        ["finger 1"] = "Rings", ["finger 2"] = "Rings", ["trinket 1"] = "Trinkets", ["trinket 2"] = "Trinkets",
        ["off hand"] = "Offhands", ranged = "Idols"}
      local source = addonTable.BiSGuides["druid-balance"].wowtbc
      for mode, name in ipairs({"WoWTBC Pre-Raid", "WoWTBC Realistic", "WoWTBC T1"}) do
        press(name)
        for _, group in ipairs(source.lists[mode]) do
          local slot = group[1]
          if slot == "weapon" then
            local oneHanded, twoHanded = {}, {}
            for i = 2, #group do
              local id = group[i]
              local ids = source.items[id].twoHanded and twoHanded or oneHanded
              ids[#ids + 1] = id
            end
            pick("1H Weapons")
            expectOrder(oneHanded)
            pick("2H Weapons")
            expectOrder(twoHanded)
            local firstTwoHandedIsBiS = source.items[group[2]].twoHanded
            assert(has(row(1).rank.Text, firstTwoHandedIsBiS and "BiS" or "Alt"),
              "Splitting weapons must preserve their combined guide order")
          else
            pick(labels[slot])
            local lane = slot:match(" (%d)$")
            if lane then press((labels[slot] == "Rings" and "Ring " or "Trinket ") .. lane) end
            expectOrder({table.unpack(group, 2)})
            assert(has(row(1).rank.Text, group.alternativesOnly and "Alt" or "BiS"))
            if mode == 3 and slot == "off hand" then
              assert(row(1).item[1] == 17067 and has(row(1).rank.Text, "Alt") and not has(row(1).rank.Text, "BiS"))
              assert(has(Module.note.Text, "one-handed weapon") and row(10).item[1] == 278405)
            end
          end
        end
      end

      press("All guides")
      for _ = 1, 4 do press("+") end
      for _, slot in ipairs({"Hands", "Rings", "Trinkets"}) do
        pick(slot)
        for _, card in ipairs(Module.cards) do
          if card:IsShown() then expectCompactCard(card) end
        end
      end
      press("120%")
    end
    pick("2H Weapons")
    assert(row(1):IsVisible() and not row(12):IsVisible())
    pick("Rings")
    assert(Module.rows[12543]):Fire("OnClick", "LeftButton")
    local routeName, routeURL = details.name.Text, Module.url.Text
    pick("2H Weapons")
    Module.list:Fire("OnMouseWheel", -1)
    details.view:Fire("OnMouseWheel", -1)
    local listOffset, routeOffset = Module.scroll:GetValue(), details.scroll:GetValue()
    assert(listOffset > 0 and routeOffset > 0)
    local function visibleRows()
      local count = 0
      for _, card in ipairs(Module.cards) do if card:IsVisible() then count = count + 1 end end
      return count
    end
    local normalRows = visibleRows()
    local function bounds(frame) return table.concat({frame:GetScale(), frame:GetRect()}, ",") end
    local windowBounds, detailBounds = bounds(window), bounds(details)
    local function checkScale(scale)
      assert(bounds(window) == windowBounds and bounds(details) == detailBounds, "Scaling content must not resize or move either window")
      assert(math.abs(row(1).icon:GetEffectiveScale() / window:GetEffectiveScale() - scale) < 0.001
        and math.abs(Module.url:GetEffectiveScale() / window:GetEffectiveScale() - scale) < 0.001
        and math.abs(details.body:GetEffectiveScale() / details:GetEffectiveScale() - scale) < 0.001,
        "Cards, footer, and instructions must scale together")
      assert(Module.heading.Text == "2H Weapons" and details.name.Text == routeName and Module.url.Text == routeURL,
        "Scaling must retain the selected slot, open item, and URL")
    end
    for _ = 1, 5 do assert(pressAction(window, "+")) end
    checkScale(1.2)
    do
      local box = Module.searchBox
      local scale = box:GetEffectiveScale() / window:GetEffectiveScale()
      local x, y, w = box.parent:GetRect()
      local left, _, width = window:GetRect()
      assert(y > Module.url:GetTop() and x * scale > left and (x + w) * scale < left + width,
        "Search must fit above the URL at 120% content scale")
      local firstScaleButton = assert(findAction(window, "−"))
      assert(x + w < firstScaleButton:GetLeft(), "Keep the search clear of footer scale controls")
    end
    expectAlignedItem(row(1))
    assert(Module.scroll:GetValue() == listOffset and details.scroll:GetValue() == routeOffset,
      "Scaling up must preserve scroll offsets when both remain in range")
    local lastTab = Module.slotButtons[#Module.slotButtons]
    assert(lastTab:IsVisible() and select(2, lastTab:GetRect()) >= select(2, lastTab.parent:GetRect()),
      "The final gear slot must fit in the sidebar at maximum scale")
    expectCompactCard(row(1))
    do
      local picker = checkHeader(true)
      picker:Fire("OnClick")
      local menu = Module.guideMenu
      local x, y, w, h = menu:GetRect()
      local px, py, pw = picker:GetRect()
      local scale = menu:GetEffectiveScale() / window:GetEffectiveScale()
      assert(menu:IsVisible() and math.abs(x + w - px - pw) < 0.001 and math.abs(y + h - py + 4) < 0.001,
        "Open the menu below and right-aligned with the picker")
      assert(x * scale >= window:GetLeft() and y * scale >= window:GetBottom(), "Keep the menu inside the window at 120%")
      local bottomSpec = assert(findAction(menu, "Enhancement"))
      assert(bottomSpec:IsVisible() and bottomSpec:GetBottom() >= y, "The last installed spec must fit at 120%")
      local headings = {}
      for _, label in ipairs(bottomSpec.parent.regions) do headings[#headings + 1] = label.Text end
      assert(table.concat(headings, ", ") == "Druid, Paladin, Shaman", "Group installed specs under their class names")
      menu.mouseOver = true
      menu:DispatchEvent("GLOBAL_MOUSE_DOWN")
      assert(menu:IsShown(), "Clicking in the menu must leave options clickable")
      menu.mouseOver = false
      menu:DispatchEvent("GLOBAL_MOUSE_DOWN")
      assert(not menu:IsShown(), "Clicking outside the menu must dismiss it")
      picker:Fire("OnClick")
      picker.mouseOver = true
      menu:DispatchEvent("GLOBAL_MOUSE_DOWN")
      picker:Fire("OnClick")
      assert(not menu:IsShown(), "Clicking the launcher again must dismiss the menu")
      picker.mouseOver = false
    end
    for _ = 1, 9 do assert(pressAction(window, "−")) end
    checkScale(0.8)
    expectAlignedItem(row(1))
    assert(visibleRows() > normalRows, "Scaling down should show more rows without resizing the window")
    assert(pressAction(window, "80%"), "The scale percentage should be a reset button")
    checkScale(1)
    chats.fffbis("ironfeather")
    Module.searchBox:SetFocus()
    local closingExport, closingBox = checkExport("druid-balance")
    row(1):Fire("OnEnter")
    assert(pressAction(window, "Class / Spec"))
    assert(pressAction(window, "×") and not window:IsShown() and not GameTooltip.shown)
    assert(not Module.guideMenu:IsShown(), "Closing the window must dismiss the picker")
    assert(not closingExport:IsShown() and not closingBox.focused, "Closing BiS also dismisses the export")
    assert(not details:IsShown(), "Closing the main window must dismiss the pop-out")
    UIParent:SetSize(800, 580)
    chats.fffbis()
    assert(Module.searchBox:GetText() == "" and not Module.searchBox.focused and Module.heading.Text == "2H Weapons",
      "Closing clears the search and reopening returns to the selected slot")
    assert(window:GetWidth() * window.Scale <= UIParent:GetWidth() and window:GetHeight() * window.Scale <= UIParent:GetHeight())
    assert(not details:IsShown(), "Reopening the main window must not show the previous item")
    expectCompactCard(row(1))
    window:ClearAllPoints()
    window:SetPoint("CENTER")
    row(1):Fire("OnClick", "LeftButton")
    local smallLeft, smallBottom, smallWidth, smallHeight = details:GetRect()
    assert(details:IsVisible() and smallLeft * window.Scale >= 0 and (smallLeft + smallWidth) * window.Scale <= UIParent:GetWidth()
      and smallBottom * window.Scale >= 0 and (smallBottom + smallHeight) * window.Scale <= UIParent:GetHeight(),
      "The narrow-screen overlay must stay fully inside the display")
    local function closeMain()
      assert(pressAction(window, "×") and not window:IsShown())
    end
    assert(pressAction(details, "Pin"))
    closeMain()
    assert(details:IsVisible() and details:GetRect() == smallLeft, "Pinning must work without dragging first")
    chats.fffbis()
    assert(pressAction(details, "Unpin") and details:IsVisible(), "Unpinning with BiS open must leave details visible")
    local function dragDetails()
      local detailHeader = details.surface.children[1]
      detailHeader:Fire("OnDragStart")
      assert(details.moving, "Dragging the detail header should move the detail window")
      details:ClearAllPoints()
      details:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -36)
      detailHeader:Fire("OnDragStop")
      assert(not details.moving)
    end
    assert(not pressAction(details, "Dock"), "A docked panel needs no Dock action")
    dragDetails()
    local movedLeft, movedBottom = details:GetRect()
    local function assertDetailsStayedPut()
      local left, bottom = details:GetRect()
      assert(left == movedLeft and bottom == movedBottom, "A dragged detail window must keep its position")
    end
    closeMain()
    assert(not details:IsVisible(), "Dragging alone must not pin the detail window")
    chats.fffbis()
    assert(Module.rows[20220]):Fire("OnClick", "LeftButton")
    assert(has(details.name.Text, "Horde"))
    assertDetailsStayedPut()
    window:ClearAllPoints()
    window:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -12, -12)
    Module.surface.children[1]:Fire("OnDragStop")
    assertDetailsStayedPut()
    assert(pressAction(details, "Dock") and details:GetRect() ~= movedLeft)
    assert(not pressAction(details, "Dock"))
    dragDetails()
    assertDetailsStayedPut()

    assert(pressAction(details, "Pin"))
    assert(Module.rows[20069]):Fire("OnClick", "LeftButton")
    assert(has(details.name.Text, "Alliance"))
    closeMain()
    assert(details:IsVisible(), "A pinned route must stay visible after closing BiS")
    assertDetailsStayedPut()
    cached[20069] = true
    events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 20069, true)
    assert(colorOf(details) == "0.64,0.21,0.93", "A pinned title must update even with BiS closed")
    chats.fffbis()
    assert(details:IsVisible() and has(details.name.Text, "Alliance"))
    closeMain()
    assert(pressAction(details, "Unpin") and not details:IsVisible())
    chats.fffbis()
    row(1):Fire("OnClick", "LeftButton")
    assert(pressAction(details, "Pin"))
    assert(pressAction(details, "×") and not details:IsVisible() and window:IsVisible())
    row(1):Fire("OnClick", "LeftButton")
    assert(pressAction(details, "Pin"), "Closing the details must clear its pin")
    closeMain()
    assert(details:IsVisible())
    assert(pressAction(details, "Dock") and window:IsVisible() and details:IsVisible(),
      "Docking from a pinned panel must reopen BiS")
    local dockedLeft = details:GetRect()
    assert(dockedLeft ~= movedLeft and not pressAction(details, "Dock"))
    window:ClearAllPoints()
    window:SetPoint("CENTER")
    Module.surface.children[1]:Fire("OnDragStop")
    assert(details:GetRect() ~= dockedLeft, "The docked panel should follow the main window again")
    for _ = 1, 3 do assert(pressAction(window, "−")) end
    closeMain()
    assert(details:IsVisible(), "Docking must not clear the pin")
    Module:OnDisable()
    expectDefaultLabels(false)
    assert(not bagLabel(combinedSlot))
    QuestInfo_ShowRewards()
    assert(not bagLabel(choice), "Disabling the module must clear an open quest and keep later renders untagged")
    defaultBag:UpdateItems()
    expectDefaultLabels(false)
    assert(not window:IsShown() and not details:IsShown() and not chats.fffbis)
    button.scripts.OnClick(button, "RightButton")
    assert(not window:IsShown() and Hover(GameTooltip, 226773, "Feralheart Cowl") == "")
    do
      local slot, original = AddMockBaganatorSlot(bagItems[0])
      assert(slot.SetItemDetails == original, "Disabled BiS must not hook new Baganator buttons")
      Module:OnEnable()
      assert(bagLabel(slot) == "T1")
      slot:SetItemDetails({})
      assert(not bagLabel(slot), "Re-enabling must track buttons added while disabled")
    end
    expectDefaultLabels("T1")
    assert(bagLabel(combinedSlot) == "T1")
    assert(bagLabel(choice) == "PRE" and bagTag(choice) == rewardTag, "Re-enabling must refresh an open quest without adding an overlay")
    chats.fffbis()
    assert(window:IsShown() and Module.rows[20069], "Opening the list should show current Balance guide gear")
    assert(has(Hover(GameTooltip, 226773, "Feralheart Cowl"), cowlWarning))
    Module:OnDisable()
    playerClass = "MAGE"
    Module:OnEnable()
    expectDefaultLabels(false)
    assert(not bagLabel(combinedSlot))
    QuestInfo_Display()
    assert(not bagLabel(choice), "Real guide labels should stay off an open quest on a non-druid")
    chats.fffbis()
    assert(window:IsShown() and Hover(GameTooltip, 226773, "Feralheart Cowl") == "")
    Module.window:Hide()
    setBagItem(0, 4338, "Mageweave Cloth")
    expectDefaultLabels(false)
    assert(Hover(GameTooltip, 4338, "Mageweave Cloth") == "")
    merchant(true)
    expectClicksOnSlots("bag")
    chats.fffbis("test")
    assert(not Module.window:IsShown(), "The test command should not open the guide")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    local preview = Hover(GameTooltip, 4338, "Mageweave Cloth")
    assert(has(preview, "TEST ONLY") and has(preview, "Do not sell") and not has(preview, "Wowhead:") and not has(preview, "WoWTBC.gg:"))
    assert(Hover(GameTooltip, 226773, "Feralheart Cowl") == "", "Preview must not enable real warnings on a mage")
    setBagItem(0, 7537, "Gothic Shield of the Bear")
    expectDefaultLabels(false)
    assert(Hover(GameTooltip, 7537, "Gothic Shield of the Bear") == "")
    setBagItem(0, 7537, "Gothic Shield of Strength")
    expectDefaultLabels("T1")
    assert(has(Hover(GameTooltip, 7537, "Gothic Shield of Strength"), "TEST ONLY"))
    setBagItem(0, 7077, "Heart of Fire")
    expectDefaultLabels("T1")
    assert(has(Hover(GameTooltip, 7077, "Heart of Fire"), "TEST ONLY"))
    chats.fffbis("test")
    expectDefaultLabels(false)
    expectClicksOnSlots("bag")
    assert(Hover(GameTooltip, 7077, "Heart of Fire") == "")
    chats.fffbis("test")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    Module:OnDisable()
    expectDefaultLabels(false)
    expectClicksOnSlots("bag")
    Module:OnEnable()
    expectDefaultLabels(false)
    assert(Hover(GameTooltip, 7077, "Heart of Fire") == "", "Preview should not stay active after disabling the module")
    merchant(false)

    Module:OnDisable()
    playerClass = "DRUID"
    Addon.db.char.bisGuide = "paladin-retribution"
    Module:OnEnable()
    chats.fffbis()
    pick("Head")
    assert(Module.tracking.Text == "Tracking: Balance Druid" and row(1).item[1] == 278457, "Ignore a saved guide for another class")
    local function chooseGuide(spec)
      assert(pressAction(window, "Class / Spec"), "No class/spec menu")
      local menu = Module.guideMenu
      assert(menu:IsVisible() and pressAction(menu, spec), "Missing spec: " .. spec)
      assert(not menu:IsShown(), "Picking a spec must dismiss the menu")
      assert(pressAction(window, "Class / Spec"))
      assert(findAction(menu, spec).marker:IsShown(), "The picker must highlight the current guide")
      assert(pressAction(window, "Class / Spec") and not menu:IsShown())
    end
    setBagItem(0, 226773, "Feralheart Cowl")
    merchant(true)
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    row(1):Fire("OnClick", "LeftButton")
    assert(pressAction(details, "Pin"))
    local notices = #screenNotices
    events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(226773, "Feralheart Cowl")))
    chooseGuide("Feral DPS")
    assert(row(1).item[1] == 226792 and Module.heading.Text == "Head" and Module.tracking.Text == "Tracking: Feral DPS Druid")
    assert(not details:IsShown(), "Switching specs must close a pinned route from the previous guide")
    assert(pressAction(window, "Wowhead link") and has(Module.url.Text, "/feral/bis-gear-dps"))
    assert(pressAction(window, "WoWTBC.gg link") and has(Module.url.Text, "/feral-dps-druid/"))
    assert(pressAction(window, "Wowhead"))
    assert(row(3).item[1] == 12587 and has(row(3).rank.Text, "Alt BiS"), "Wowhead rankings must not be replaced by the set table")
    assert(pressAction(window, "Slot rankings"))
    guideMenu.radios["Recommended Pre-BiS"].click()
    assert(row(1).item[1] == 12587 and not row(2):IsShown())
    pick("Rings")
    assert(row(1).item[1] == 272408 and has(row(1).rank.Text, "Ring 1"))
    assert(row(2).item[1] == 19325 and has(row(2).rank.Text, "Ring 2") and not row(3):IsShown())
    assert(pressAction(window, "Recommended Pre-BiS"))
    guideMenu.radios["T0.5 BiS"].click()
    pick("Feet")
    assert(row(1).item[1] == 226794 and has(row(1).source.Text, "Wildheart Boots"))
    assert(pressAction(window, "T0.5 BiS"))
    guideMenu.radios["True BiS"].click()
    assert(row(1).item[1] == 15435 and row(1).name.Text == "Supreme Shoes of the Tiger")
    row(1):Fire("OnClick", "LeftButton")
    assert(Module.url.Text == "https://www.wowhead.com/forever/item=15435?bonus=12727")
    assert(has(details.body.Text, "Zone Drop (Winterspring)"), "Show the source from the selected set")
    assert(Hover(GameTooltip, 15435, "Supreme Shoes of the Bear") == "")
    assert(has(Hover(GameTooltip, 15435, "Supreme Shoes of the Tiger"), "keep this for a BiS guide for your class"))
    assert(pressAction(window, "True BiS"))
    guideMenu.radios["Hybrid BiS"].click()
    pick("Back")
    assert(row(1).item[1] == 13397 and has(Hover(GameTooltip, 13397, "Stoneskin Gargoyle Cape"), "Wowhead Set pick"))
    assert(has(table.concat(GameTooltip.lines), "|cffadbdcfSet pick|r"), "An unranked set pick should be grey")
    assert(pressAction(window, "WoWTBC Pre-Raid") and not pressAction(window, "Hybrid BiS"))
    pick("Head")
    assert(row(1).item[1] == 226792)
    assert(pressAction(window, "WoWTBC Realistic"))
    assert(row(1).item[1] == 12587, "WoWTBC modes keep their own primary picks")
    assert(pressAction(window, "WoWTBC T1") and row(1).item[1] == 278488)
    assert(pressAction(window, "T1") and row(1).item[1] == 278488 and not row(2):IsShown())
    pick("Hands")
    assert(row(1).item[1] == 271948 and pressAction(window, "True BiS"))
    assert(not guideMenu.radios["Slot rankings"], "The raid guide only publishes builds")
    guideMenu.radios["Alternative BiS"].click()
    assert(row(1).item[1] == 280997 and pressAction(window, "Pre-raid"))
    pick("Head")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    assert(has(Hover(GameTooltip, 226773, "Feralheart Cowl"), "Balance Druid · T1:"))
    RunQuestTimers()
    assert(#screenNotices == notices, "Do not show queued loot notices from a previous tracked spec")
    assert(Module:GetRecentLoot()[1].id == 226773, "Keep the previous spec's loot in history")
    setBagItem(0, 12587, "Eye of Rend")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    assert(has(Hover(GameTooltip, 12587, "Eye of Rend"), "keep this for a BiS guide for your class"))

    chooseGuide("Restoration")
    assert(Module.tracking.Text == "Tracking: Restoration Druid" and row(1).item[1] == 252561)
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    setBagItem(0, 252561, "Living Crown")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    assert(pressAction(window, "Wowhead link") and has(Module.url.Text, "/restoration/bis-gear"))
    assert(pressAction(window, "WoWTBC.gg link") and has(Module.url.Text, "/restoration-druid/"))
    assert(pressAction(window, "Wowhead"))
    pick("Trinkets")
    assert(row(1).item[1] == 272439 and has(row(1).rank.Text, "|cffffd064BiS\\nHP"))
    assert(row(3).item[1] == 11832 and has(row(3).rank.Text, "|cffffd064BiS\\nMP5"))
    assert(has(Module.note.Text, "healing power") and has(Module.note.Text, "mana per 5 sec"))
    expectCompactCard(row(1))
    row(1):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "Pix Xizzix") and has(details.body.Text, "125 Undermine Reals"))
    pick("Back")
    assert(row(2).item[1] == 13386 and row(2).name.Text == "Archivist Cape of Healing")
    assert(Hover(GameTooltip, 13386, "Archivist Cape of the Owl") == "")
    assert(has(Hover(GameTooltip, 13386, "Archivist Cape of Healing"), "keep this for a BiS guide for your class"))
    assert(pressAction(window, "Slot rankings"))
    guideMenu.radios["Low Effort"].click()
    pick("Head")
    assert(row(1).item[1] == 260212 and not row(2):IsShown())
    pick("Trinkets")
    assert(row(2).item[1] == 11832, "The refreshed Low Effort set uses Burst of Knowledge")
    assert(pressAction(window, "Low Effort"))
    guideMenu.radios["Best Options"].click()
    assert(row(2).item[1] == 19288 and has(row(2).source.Text, "Professor Thaddeus Paleo"),
      "The refreshed Best Options set uses the now-unlocked Darkmoon trinket")
    pick("Offhands")
    assert(row(1).item[1] == 19312 and has(row(1).source.Text, "Exalted"))
    assert(pressAction(window, "WoWTBC Pre-Raid"))
    pick("Offhands")
    assert(row(1).item[1] == 15805 and has(row(1).source.Text, "Quest"))
    pick("Head")
    assert(row(1).item[1] == 252561)
    assert(pressAction(window, "WoWTBC Realistic") and row(1).item[1] == 16693)
    assert(pressAction(window, "WoWTBC T1") and row(1).item[1] == 278318)

    setBagItem(0, 280977, "Grovekeeper Cover")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    assert(pressAction(window, "T1") and has(Module.title.Text, "T1 BiS"))
    assert(row(1).item[1] == 280977 and row(2).item[1] == 252561, "Keep the current slot and the published Phase 1 order")
    assert(not pressAction(window, "WoWTBC.gg link") and not pressAction(window, "WoWTBC Realistic"))
    assert(Addon.db.char.bisGuide == "druid-restoration" and has(Hover(GameTooltip, 280977, "Grovekeeper Cover"), "Restoration Druid · T1"))
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    row(1):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "Corrupted Helm of the Warden") and has(details.body.Text, "Onyxia"))
    assert(pressAction(window, "Export IDs"))
    local phaseIDs = "," .. Module.exportPopup.box.Text .. ","
    assert(has(phaseIDs, ",280977,") and not has(phaseIDs, ",279031,"), "Export Phase 1 gear, not its token")
    assert(pressAction(Module.exportPopup, "Close"))
    assert(pressAction(window, "Slot rankings"))
    guideMenu.radios["Phase 1 BiS"].click()
    assert(row(1).item[1] == 280977 and not row(2):IsShown())
    pick("Rings")
    assert(row(1).item[1] == 278498 and row(2).item[1] == 275983 and not row(3):IsShown())
    pick("2H Weapons")
    assert(row(1).item[1] == 266153 and not row(2):IsShown())
    pick("Offhands")
    assert(Module.empty:IsShown(), "The Phase 1 set uses Taldramir without an off-hand")
    assert(pressAction(window, "Pre-raid") and not Module.empty:IsShown())
    pick("Head")
    assert(row(1).item[1] == 252561 and pressAction(window, "WoWTBC Realistic"))
    setBagItem(0, 252561, "Living Crown")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    chats.fffbis("280977")
    assert(row(1).item[1] == 280977 and has(row(1).guideLabel.Text, "Restoration Druid") and not row(2):IsShown(),
      "A shared T1 and Phase 1 pick must appear only once in search")
    row(1):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "Corrupted Helm of the Warden"), "Keep the token route on the T1 search result")
    pick("Head")
    do
      chooseGuide("Feral Tank")
      assert(Module.tracking.Text == "Tracking: Feral Tank Druid")
      assert(pressAction(window, "Wowhead link") and has(Module.url.Text, "/feral/bis-gear-tank"))
      assert(pressAction(window, "WoWTBC.gg link") and has(Module.url.Text, "/feral-tank-druid/"))
      do
        pick("2H Weapons")
        assert(row(1):IsShown() and row(1).item[1] == 9449)
        local search = Module.searchBox
        local unlisted = "|cnIQ2:|Hitem:8271:0:0:0:0:0:0:0|h[Ebonhold Leggings]|h|r"
        search.deferTextChanged = true
        chats.fffbis(unlisted)
        assert(Module.heading.Text == "Search results" and Module.empty:IsShown() and not row(1):IsShown(),
          "An unlisted shift-clicked drop must replace the previous slot's cards before the edit box callback")
        search:Fire("OnTextChanged", false)
        assert(Module.empty:IsShown() and not row(1):IsShown())
        chats.fffbis(MakeLink(9449, "Manual Crowd Pummeler"))
        assert(row(1):IsShown() and row(1).item[1] == 9449 and row(1).guideLabel.Text == "Feral Tank Druid"
          and row(2):IsShown() and row(2).item[1] == 9449 and row(2).guideLabel.Text == "Retribution Paladin"
          and not row(3):IsShown(), "A linked drop must show separate cards for every class and spec that recommends it")
        expectGuideBadges(row(2), "Wowhead #16: Optional")
        local card = row(2)
        assert(card.guideLabel:IsVisible() and card.guideLabel:GetStringWidth() <= card.guideLabel:GetWidth()
          and card.guideLabel:GetTop() < card.source:GetBottom() and card.guideLabel:GetBottom() > card:GetBottom(),
          "The class/spec label must fit on its own line below the source")
        row(2):Fire("OnClick", "LeftButton")
        assert(has(details.body.Text, "Retribution Paladin") and has(details.body.Text, "9-60 Battery Pack")
          and Module.tracking.Text == "Tracking: Feral Tank Druid", "Show the result's own route without changing tracking")
        assert(pressAction(window, "Clear") and Module.heading.Text == "2H Weapons")
        search.deferTextChanged = nil
        search:Fire("OnTextChanged", false)
      end
      assert(pressAction(window, "Wowhead"))
      pick("2H Weapons")
      local function expectRankFits(card)
        local rank, icon = card.rank, card.icon
        local width, lines = rank:GetWidth(), 0
        for line in (rank.Text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "\\n"):gmatch("([^\\n]*)\\n") do
          local used = 0
          lines = lines + 1
          for word in line:gmatch("%S+") do
            local wordWidth = #word * rank.fontSize * 0.6
            assert(wordWidth <= width, "The grade column cannot fit " .. word)
            if used > 0 then used = used + rank.fontSize * 0.6 end
            if used + wordWidth > width then lines, used = lines + 1, 0 end
            used = used + wordWidth
          end
        end
        assert(lines * rank.fontSize <= rank:GetHeight(), "The grade column clips wrapped lines")
        assert(rank:GetLeft() > icon:GetRight() and rank:GetBottom() >= card.equippedLabel:GetBottom() + card.equippedLabel.fontSize,
          "Full grading text must leave space for the icon and Equipped label")
      end
      assert(row(1).item[1] == 9449 and has(row(1).rank.Text, "BiS\\nAgain"))
      assert(row(2).item[1] == 18531 and has(row(2).rank.Text, "BiS\\nDefensive"))
      assert(has(row(4).rank.Text, "BiS\\nOffensive"))
      expectRankFits(row(2))
      expectRankFits(row(4))
      pick("Back")
      assert(has(row(1).rank.Text, "|cffffd064BiS\\nHit, Defensive"))
      expectCompactCard(row(1))
      do
        local check = pick("Back").check
        inventory.BackSlot = MakeLink(272415, "Stalwart Cloak")
        events.PLAYER_EQUIPMENT_CHANGED(Module)
        assert(check:IsShown() and check.tint[1] > 3 * check.tint[3], "A qualified first pick gets red, not green")
        inventory.BackSlot = nil
        events.PLAYER_EQUIPMENT_CHANGED(Module)
      end
      pick("Trinkets")
      local passive = assert(Module.rows[10418])
      assert(has(passive.rank.Text, "Defensive, Passive"))
      expectRankFits(passive)
      pick("Hands")
      inventory.HandsSlot = MakeLink(13258, "Slaghide Gauntlets of the Bear")
      Module:RefreshEquipped()
      assert(row(1).equippedLabel:IsShown(), "The ranked gauntlet accepts listed alternatives")
      setBagItem(0, 13258, "Slaghide Gauntlets of Stamina")
      expectDefaultLabels("T1")
      expectClicksOnSlots("guard")
      assert(has(Hover(GameTooltip, 13258, "Slaghide Gauntlets of the Monkey"), "keep this for a BiS guide for your class"))
      setBagItem(0, 13258, "Slaghide Gauntlets of the Owl")
      expectDefaultLabels(false)
      expectClicksOnSlots("bag")
      assert(Hover(GameTooltip, 13258, "Slaghide Gauntlets of the Owl") == "")
      local before = #screenNotices
      events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(13258, "Slaghide Gauntlets of the Owl")))
      events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(13258, "Slaghide Gauntlets of the Beast")))
      events.QUEST_LOOT_RECEIVED(Module, "QUEST_LOOT_RECEIVED", 9001, MakeLink(13258, "Slaghide Gauntlets of the Bear"), 1)
      RunQuestTimers()
      assert(#screenNotices == before + 2 and has(screenNotices[before + 1], "of the Beast")
        and has(screenNotices[before + 2], "T1 quest reward: Slaghide Gauntlets of the Bear"),
        "Keep distinct rolls of the same guide item separate when loot and quest events arrive together")
      notices = notices + 2
      assert(pressAction(window, "Slot rankings"))
      guideMenu.radios["Pre-Raid BIS"].click()
      assert(row(1).name.Text == "Slaghide Gauntlets of the Champion" and not row(1).equippedLabel:IsShown())
      inventory.HandsSlot = MakeLink(13258, "Slaghide Gauntlets of the Champion")
      Module:RefreshEquipped()
      assert(row(1).equippedLabel:IsShown(), "The embedded build must match the exact Champion roll")
      inventory.HandsSlot = nil
      row(1):Fire("OnClick", "LeftButton")
      assert(Module.url.Text == "https://www.wowhead.com/forever/item=13258?bonus=13026" and has(details.body.Text, "Roughshod Pike"))
      pick("Rings")
      assert(row(1).item[1] == 260216 and has(row(1).rank.Text, "Ring 1"))
      assert(row(2).item[1] == 15855 and has(row(2).rank.Text, "Ring 2"))
      row(1):Fire("OnClick", "LeftButton")
      assert(has(details.body.Text, "Blackmaw Counter-Offensive") and has(details.body.Text, "Varrox Bleakhoof"))
      assert(pressAction(window, "Pre-Raid BIS"))
      guideMenu.radios["Situational Trinkets"].click()
      assert(Module.heading.Text == "Trinkets" and row(1).item[1] == 10455 and has(row(1).source.Text, "Heavy AoE, Trolls"))
      assert(row(3).item[1] == 22321 and row(4).item[1] == 19289)
      row(4):Fire("OnClick", "LeftButton")
      assert(has(details.body.Text, "Aquatic") and has(details.body.Text, "Elementals Deck"))
      assert(pressAction(window, "All guides"))
      local wyrmthalak = 0
      for _, card in ipairs(Module.cards) do
        if card:IsShown() and card.item[1] == 22321 then wyrmthalak = wyrmthalak + 1 end
      end
      assert(wyrmthalak == 1, "A trinket in both Wowhead lists must not duplicate the All guides card")
      assert(pressAction(window, "Wowhead"))
      pick("Head")
      assert(row(1).item[1] == 226801, "Entering another slot leaves the trinket-only list")
      assert(pressAction(window, "WoWTBC Pre-Raid"))
      pick("Shoulders")
      assert(row(1).item[1] == 226798)
      assert(pressAction(window, "WoWTBC Realistic") and row(1).item[1] == 272469)
      assert(pressAction(window, "WoWTBC T1") and row(1).item[1] == 278987)
      assert(pressAction(window, "T1") and row(1).item[1] == 280987, "Wowhead favors Grovekeeper over Doomwarden")
      pick("Neck")
      assert(pressAction(window, "Slot rankings"))
      guideMenu.radios["Defensive BIS 5pc"].click()
      assert(row(1).item[1] == 278323 and not row(2):IsShown() and pressAction(window, "Defensive BIS 5pc"))
      guideMenu.radios["Hybrid Offensive BIS 5pc"].click()
      assert(row(1).item[1] == 279498 and not row(2):IsShown() and pressAction(window, "Pre-raid"))
    end
    chooseGuide("Feral DPS")
    setBagItem(0, 12587, "Eye of Rend")

    chooseGuide("Retribution")
    assert(has(Module.title.Text, "Retribution Paladin") and Module.tracking.Text == "Tracking: Feral DPS Druid")
    assert(pressAction(window, "Wowhead link") and has(Module.url.Text, "/paladin/retribution/bis-gear"))
    assert(pressAction(window, "WoWTBC.gg link") and has(Module.url.Text, "/retribution-paladin/"))
    assert(pressAction(window, "Wowhead"))
    pick("Chest")
    assert(row(1).item[1] == 252484 and row(2).item[1] == 226973 and has(row(2).rank.Text, "BiS\\nSet"))
    assert(pressAction(window, "Slot rankings"))
    guideMenu.radios["Pre-Raid: 6pc - UW"].click()
    assert(row(1).item[1] == 226973)
    row(1):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "Lightforge Helm") and has(details.body.Text, "Lightforge Breastplate"))
    assert(pressAction(window, "Pre-Raid: 6pc - UW"))
    guideMenu.radios["Pre-Raid: 4pc - UW"].click()
    assert(row(1).item[1] == 252484)
    pick("Rings")
    assert(row(1).item[1] == 19325 and has(row(1).rank.Text, "Ring 1"))
    assert(row(2).item[1] == 272406 and has(row(2).rank.Text, "Ring 2"))
    assert(pressAction(window, "WoWTBC Pre-Raid"))
    pick("Relics")
    assert(row(1).item[1] == 23203 and row(2).item[1] == 272435)
    assert(pressAction(window, "WoWTBC Realistic"))
    assert(row(1).item[1] == 272435 and not row(2):IsShown())
    row(1):Fire("OnClick", "LeftButton")
    assert(has(Module.url.Text, "/item=272435") and has(details.body.Text, "50 Undermine Reals"))
    assert(Hover(GameTooltip, 23203, "Libram of Fervor") == "", "Browsing Ret on a druid must not track Ret-only items")
    assert(pressAction(window, "WoWTBC T1"))
    pick("Head")
    assert(row(1).item[1] == 278488)
    pick("Chest")
    assert(pressAction(window, "T1") and row(1).item[1] == 280928 and has(Module.title.Text, "Unsealed Wrath"))
    assert(pressAction(window, "Shockadin") and row(1).item[1] == 278935 and has(Module.title.Text, "Shockadin"))
    pick("Trinkets")
    assert(row(1).item[1] == 19289 and pressAction(window, "Unsealed Wrath") and row(1).item[1] == 11815)
    assert(pressAction(window, "Pre-raid") and not pressAction(window, "Shockadin"))
    chooseGuide("Protection")
    assert(Module.tracking.Text == "Tracking: Feral DPS Druid")
    assert(pressAction(window, "Wowhead link") and has(Module.url.Text, "/paladin/protection/bis-gear"))
    assert(pressAction(window, "WoWTBC.gg link") and has(Module.url.Text, "/protection-paladin/"))
    assert(pressAction(window, "Wowhead"))
    pick("Waist")
    assert(row(1).item[1] == 250573 and has(row(1).rank.Text, "|cffffd064BiS\\nDefensive"))
    pick("Trinkets")
    assert(row(1).item[1] == 14557 and has(row(1).rank.Text, "|cffffd064BiS\\nDefensive"))
    pick("Offhands")
    local previousBuild = "Slot rankings"
    for _, build in ipairs({{"Pre-Raid BIS", 19321}, {"Budget Pre-Raid", 12602}}) do
      assert(pressAction(window, previousBuild))
      guideMenu.radios[build[1]].click()
      assert(row(1).item[1] == build[2] and not row(2):IsShown())
      previousBuild = build[1]
    end
    pick("Rings")
    assert(row(2).item[1] == 10795 and row(2).name.Text == "Drakeclaw Band of the Defender")
    row(2):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "Weaver") and has(details.body.Text, "Check the suffix:"))
    assert(pressAction(window, "WoWTBC Pre-Raid"))
    pick("Offhands")
    assert(row(1).item[1] == 19321 and row(2).item[1] == 18168)
    assert(pressAction(window, "WoWTBC Realistic"))
    assert(row(1).item[1] == 22336 and row(2).item[1] == 13243)
    pick("Relics")
    assert(row(1).item[1] == 272435 and row(2).item[1] == 272434 and not row(3):IsShown())
    row(1):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "50 Undermine Reals"))
    assert(Hover(GameTooltip, 19321, "The Immovable Object") == "", "Browsing Protection on a druid must not track it")
    assert(pressAction(window, "WoWTBC T1"))
    pick("Offhands")
    assert(row(1).item[1] == 278216 and pressAction(window, "T1") and row(1).item[1] == 278216)
    pick("Head")
    assert(row(1).item[1] == 280937)
    pick("Trinkets")
    assert(row(1).item[1] == 272437 and has(row(1).rank.Text, "Pre-Expertise Soft Cap"))
    pick("Rings")
    previousBuild = "Slot rankings"
    for _, build in ipairs({{"Defensive/Balanced", 275984}, {"Standard Offensive", 278981},
        {"SoC Offensive", 280212}, {"Shockprot Offensive", 275982}}) do
      assert(pressAction(window, previousBuild))
      guideMenu.radios[build[1]].click()
      assert(row(1).item[1] == build[2] and row(2):IsShown() and not row(3):IsShown())
      previousBuild = build[1]
    end
    assert(pressAction(window, "Pre-raid"))
    chooseGuide("Holy")
    assert(Module.tracking.Text == "Tracking: Feral DPS Druid" and Hover(GameTooltip, 276754, "Sunderbark Vigil") == "")
    assert(pressAction(window, "Wowhead link") and has(Module.url.Text, "/paladin/holy/bis-gear"))
    assert(pressAction(window, "WoWTBC.gg link") and has(Module.url.Text, "/holy-paladin/"))
    pick("Chest")
    assert(row(1).item[1] == 280027)
    for index = 2, #Module.cards do
      assert(not row(index):IsShown() or row(index).item[1] ~= 280027, "All guides must merge repeated Crownroar picks")
    end
    row(1):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "Wowhead #1: BiS — Drop") and has(details.body.Text, "Wowhead #5: Great — Snowtalon"))
    assert(pressAction(window, "Wowhead"))
    expectGuideBadges(row(1), "Wowhead #1: BiS", "WoWTBC Pre-Raid #7: Alt", "WoWTBC Realistic #3: Alt")
    expectGuideBadges(row(5), "Wowhead #5: Great", "WoWTBC Pre-Raid #7: Alt", "WoWTBC Realistic #3: Alt")
    do
      local chest = MakeLink(280027, "Crownroar Chestplate")
      row(1):Fire("OnEnter")
      cached[280027] = true
      events.GET_ITEM_INFO_RECEIVED(Module, "GET_ITEM_INFO_RECEIVED", 280027, true)
      assert(GameTooltip.link == chest and colorOf(row(1)) == "0,0.44,0.87" and colorOf(row(5)) == colorOf(row(1)))
      inventory.ChestSlot = chest
      Module:RefreshEquipped()
      assert(row(1).equippedLabel:IsShown() and row(5).equippedLabel:IsShown(), "Both Wowhead rows must mark equipped")
      inventory.ChestSlot = nil
    end
    pick("Shoulders")
    assert(row(1).item[1] == 272855 and row(1).faction.Text == "Alliance")
    assert(pressAction(window, "Slot rankings"))
    guideMenu.radios["Overall BiS"].click()
    assert(row(1).item[1] == 274247 and row(1).faction.Text == "Horde")
    pick("Offhands")
    assert(Module.empty:IsShown() and not row(1):IsShown(), "The two-handed Wowhead build has no off-hand pick")
    pick("Weapons")
    assert(row(1).item[1] == 18717 and not row(2):IsShown())
    assert(pressAction(window, "Overall BiS"))
    guideMenu.radios["Slot rankings"].click()
    assert(row(1).item[1] == 18717 and row(2).item[1] == 276404 and row(3).item[1] == 22333)
    assert(pressAction(window, "WoWTBC Pre-Raid"))
    assert(row(1).item[1] == 22315 and row(4).item[1] == 276404 and row(5).item[1] == 18717)
    assert(pressAction(window, "WoWTBC Realistic"))
    assert(row(1).item[1] == 22315 and row(2).item[1] == 276404 and row(3).item[1] == 18717)
    pick("Offhands")
    assert(row(1).item[1] == 13205 and row(7).item[1] == 22319)
    assert(pressAction(window, "WoWTBC Pre-Raid") and row(4).item[1] == 278468 and row(4).faction.Text == "Alliance")
    assert(pressAction(window, "WoWTBC Realistic"))
    pick("Relics")
    assert(row(1).item[1] == 272436 and row(2).item[1] == 228175)
    row(2):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "240 Merchant's Favor") and has(details.body.Text, "live stock is unconfirmed"))
    assert(pressAction(window, "WoWTBC Pre-Raid"))
    pick("Head")
    assert(row(1).item[1] == 226981 and row(4).item[1] == 21517)
    row(4):Fire("OnClick", "LeftButton")
    assert(has(details.source.Text, "Raid-gated") and has(details.body.Text, "Onyxia and Ragnaros"))
    assert(pressAction(window, "WoWTBC T1") and row(1).item[1] == 278247)
    assert(pressAction(window, "T1") and row(1).item[1] == 278247)
    assert(pressAction(window, "Slot rankings"))
    guideMenu.radios["Phase 1 BiS"].click()
    pick("Legs")
    assert(row(1).item[1] == 278414 and has(Module.note.Text, "Kilt of Eternal Devotion"))
    pick("Weapons")
    assert(row(1).item[1] == 278985 and not row(2):IsShown())
    pick("Offhands")
    assert(row(1).item[1] == 279262 and not row(2):IsShown() and pressAction(window, "Pre-raid"))
    local holyExport, holyBox = checkExport("paladin-holy")
    chats.fffbis("fixture sword")
    assert(Module.heading.Text == "Search results" and row(1).item[1] == 13964 and row(2).item[1] == 13964
      and row(1).faction.Text == "1H Weapons" and row(2).faction.Text == "Offhands"
      and row(1).guideLabel.Text == "Enhancement Shaman" and row(2).guideLabel.Text == "Enhancement Shaman"
      and not row(3):IsShown(), "Search a one-source guide from another class and keep its slot placements separate")
    chooseGuide("Enhancement")
    assert(not holyExport:IsShown() and not holyBox.focused, "Switching specs must dismiss the previous export")
    assert(Module.heading.Text == "Search results" and row(1).guideLabel.Text == "Enhancement Shaman"
      and row(2).guideLabel.Text == "Enhancement Shaman", "Changing the browsed guide does not change search scope")
    assert(pressAction(window, "Clear"))
    local export, exportBox = checkExport("shaman-enhancement")
    assert(exportBox.Text == "13964,226773" and pressAction(export, "Close") and not export:IsShown())
    assert(Module.url.Text == "https://example.test/enhancement" and pressAction(window, "WoWTBC.gg link"))
    checkHeader(false)
    assert(not pressAction(window, "Wowhead") and not pressAction(window, "WoWTBC Pre-Raid") and pressAction(window, "WoWTBC Realistic"))
    pick("1H Weapons")
    assert(row(1).item[1] == 13964)
    pick("Offhands")
    assert(row(1).item[1] == 13964, "The same item can be ranked separately for the main and off hand")
    assert(has(Hover(GameTooltip, 226773, "Feralheart Cowl"), "Balance Druid · T1:"), "Browsing another class must not change current-class labels")
    expectClicksOnSlots("guard")
    events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(12587, "Eye of Rend")))
    RunQuestTimers()
    assert(#screenNotices == notices + 1 and has(screenNotices[#screenNotices], "Eye of Rend"))
    merchant(false)
    Module:OnDisable()
    playerClass = "PALADIN"
    Module:OnEnable()
    chats.fffbis()
    assert(Module.tracking.Text == "Tracking: Retribution Paladin")
    setBagItem(0, 11735, "Ragefury Eyepatch")
    expectDefaultLabels("PRE")
    setBagItem(0, 278924, "Mooncrusher Handguards")
    expectDefaultLabels("T1")
    assert(has(Hover(GameTooltip, 278924, "Mooncrusher Handguards"), "Retribution Paladin · T1:,   Shockadin · Wowhead"),
      "A raid alternative in only the second build should keep its tier and source")
    assert(Module:AlertMatches(MakeLink(278924, "Mooncrusher Handguards"))[1].entry.guideName == "Retribution Paladin · Shockadin")
    setBagItem(0, 23203, "Libram of Fervor")
    expectDefaultLabels("T1")
    assert(hasClassIcon(bagTag(defaultSlot), "PALADIN", PALADIN_ICON_COORDS), "Use the active class icon for Paladin items")
    merchant(true)
    expectClicksOnSlots("guard")
    assert(has(Hover(GameTooltip, 23203, "Libram of Fervor"), "keep this for a BiS guide for your class"))
    events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM_SELF:format(MakeLink(23203, "Libram of Fervor")))
    RunQuestTimers()
    assert(#screenNotices == notices + 2 and has(screenNotices[#screenNotices], "Libram of Fervor"))
    chooseGuide("Protection")
    assert(Module.tracking.Text == "Tracking: Protection Paladin")
    setBagItem(0, 10795, "Drakeclaw Band of the Eagle")
    expectDefaultLabels(false)
    expectClicksOnSlots("bag")
    assert(Hover(GameTooltip, 10795, "Drakeclaw Band of the Eagle") == "")
    setBagItem(0, 10795, "Drakeclaw Band of the Defender")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    assert(has(Hover(GameTooltip, 10795, "Drakeclaw Band of the Defender"), "keep this for a BiS guide for your class"))
    assert(has(Hover(GameTooltip, 12640, "Lionheart Helm"), "Retribution Paladin"), "Keep Ret gear marked while playing Protection")
    assert(pressAction(window, "WoWTBC Pre-Raid"))
    pick("Head")
    row(1):Fire("OnClick", "LeftButton")
    assert(has(details.body.Text, "Divine Will Helm and Chestpiece Set") and has(details.body.Text, "Mokvar"))
    Module:OnDisable()
    Module:OnEnable()
    chats.fffbis()
    assert(Module.tracking.Text == "Tracking: Protection Paladin" and Addon.db.char.bisGuide == "paladin-protection")
    chooseGuide("Holy")
    setBagItem(0, 276754, "Sunderbark Vigil")
    expectDefaultLabels("T1")
    expectClicksOnSlots("guard")
    assert(has(Hover(GameTooltip, 276754, "Sunderbark Vigil"), "keep this for a BiS guide for your class"))
    assert(has(Hover(GameTooltip, 12640, "Lionheart Helm"), "Retribution Paladin"), "Keep Ret gear marked while playing Holy")
    Module:OnDisable()
    Module:OnEnable()
    chats.fffbis()
    assert(Module.tracking.Text == "Tracking: Holy Paladin" and Addon.db.char.bisGuide == "paladin-holy")
    merchant(false)
    do
      Module:OnDisable()
      playerClass = "DRUID"
      UIParent:SetSize(1300, 900)
      Module:OnEnable()
      chats.fffbis()
      window:ClearAllPoints()
      window:SetPoint("CENTER")
      chooseGuide("Feral Tank")
      for _ = 1, 7 do assert(pressAction(window, "+")) end
      pick("2H Weapons")
      row(1):Fire("OnClick", "LeftButton")
      local handle
      for _, child in ipairs(window.children) do
        if child.scripts.OnMouseDown then handle = child; break end
      end
      assert(handle and handle:IsVisible(), "The BiS window must expose a resize grip")
      local selectedURL, selectedRoute = Module.url.Text, details.name.Text
      local width, height = window:GetSize()
      local cardWidth, paneHeight = row(1):GetWidth(), Module.list:GetHeight()
      Module.list:Fire("OnMouseWheel", -1)
      local offset = Module.scroll:GetValue()
      assert(offset > 0)
      handle:Fire("OnMouseDown", "LeftButton")
      window:DragSize(width + 100, height + 120)
      assert(row(1):GetWidth() > cardWidth and Module.list:GetHeight() > paneHeight and Module.scroll:GetValue() == offset,
        "Drag must reflow cards and keep the scroll position live")
      handle:Fire("OnMouseUp", "LeftButton")
      assert(not window.sizing and Module.url.Text == selectedURL and details.name.Text == selectedRoute and details:IsVisible(),
        "Resizing must retain the current slot and open route")
      RememberedBiSWidth, RememberedBiSHeight = window:GetSize()
      assert(math.abs(row(1).icon:GetEffectiveScale() / window:GetScale() - 1.2) < 0.001, "Resizing must not change content scale")
      handle:Fire("OnMouseDown", "LeftButton")
      window:DragSize(1, 1)
      handle:Fire("OnMouseUp", "LeftButton")
      checkHeader(true)
      expectCompactCard(row(2))
      local last = Module.slotButtons[#Module.browseCatalog.slots]
      assert(last:IsVisible() and last:GetBottom() >= last.parent:GetBottom(), "The last slot must fit at minimum size and maximum content scale")
      local function checkPages()
        local selected = Module.selected
        for _, label in ipairs({"Quick find", "Recent loot", "Instances", "Wishlist", "Progress", "Quick find"}) do
          assert(pressAction(window, label))
          local page = label == "Quick find" and Module.quickSearch or Module.journal
          assert(page:IsVisible() and not Module.itemBody:IsVisible() and not Module.nav:IsVisible())
          assert(not (Module.quickSearch:IsVisible() and Module.journal and Module.journal:IsVisible()))
          local scale = page:GetEffectiveScale() / window:GetEffectiveScale()
          assert(page:GetLeft() * scale >= window:GetLeft() and page:GetRight() * scale <= window:GetRight())
          assert(page:GetTop() * scale < Module.searchBox:GetBottom() * Module.contentScale / 100
            and page:GetBottom() * scale > window:GetBottom(), label .. " must fit below the toolbar")
        end
        Module.quickSearch.box:Fire("OnEscapePressed")
        assert(Module.itemBody:IsVisible() and Module.nav:IsVisible() and Module.selected == selected)
      end
      checkPages()
      handle:Fire("OnMouseDown", "LeftButton")
      window:DragSize(RememberedBiSWidth, RememberedBiSHeight)
      assert(pressAction(window, "×") and not window.sizing, "Closing the window must finish an active resize")
      chats.fffbis()
      for _ = 1, 7 do assert(pressAction(window, "−")) end
    end
    do
      chooseGuide("Balance")
      local catalog = Module.trackedCatalog
      local entry = catalog.items[278457]
      local circlet = MakeLink(278457, "Starsong Circlet")
      local options = Module.options.args.alerts
      options.set({"duration"}, 0)
      options.set({"sound"}, 0)
      local before = soundCount
      Module:PreviewAlert()
      local preview = Module.alertCards[1]
      assert(not preview.timer and preview:IsShown() and soundCount == before)
      preview:Fire("OnClick", "RightButton")
      assert(not preview:IsShown())
      wipe(Module:GetRecentLoot())
      lootSlots = {circlet, MakeLink(4338, "Mageweave Cloth")}
      events.LOOT_READY(Module)
      events.LOOT_OPENED(Module)
      GroupLootFrame1.rollID, rollLink = 7, circlet
      events.START_LOOT_ROLL(Module, "START_LOOT_ROLL", 7, 60000)
      RunQuestTimers()
      assert(#Module.alertCards == 1 and #Module:GetRecentLoot() == 2, "Don't announce a roll and loot slot twice")
      local alert = Module.alertCards[1]
      assert(alert.priority == 4 and has(alert.ranks[1].Text, "Balance") and has(alert.ranks[1].Text, "T1|r |cff8fe3b0#1|r"))
      assert(table.concat(alert.ranks[1].TextColor, ",") == "0.56,0.89,0.69")
      local roll = Module.rollBadges[GroupLootFrame1]
      assert(roll:IsShown() and has(roll.label.Text, "Balance"))
      assert(table.concat(roll.label.TextColor, ",") == "0.56,0.89,0.69", "Roll and loot ranks should match")
      Module:ToggleExcluded(entry)
      assert(not roll:IsShown(), "Excluding a drop must hide its active roll badge")
      Module:ToggleExcluded(entry)
      assert(roll:IsShown(), "Restoring a drop must restore its active roll badge")
      Module:ToggleExcluded(entry)
      Module:ToggleWanted(entry)
      assert(roll:IsShown(), "Wishlisting an excluded drop must restore its active roll badge")
      Module:ToggleWanted(entry)
      events.CANCEL_LOOT_ROLL(Module, "CANCEL_LOOT_ROLL", 7)
      assert(not roll:IsShown())
      events.LOOT_CLOSED(Module)
      alert:Fire("OnClick", "LeftButton")
      assert(Module.details.itemID == 278457 and Module.details:IsVisible())
      Module:OpenJournal("viewed")
      assert(Module.journal.rows[1].entry == entry)
      assert(not Module.details:IsShown(), "Unpinned details must not cover the journal")
      Module.journal.buttons[1]:Fire("OnClick", "LeftButton")
      assert(Module.details:IsVisible() and Module.itemBody:IsVisible() and not Module.journal:IsShown())
      options.set({"duration"}, 10)
      alert:Fire("OnUpdate", 5)
      assert(alert.seconds.Text == "5s" and alert.bar:GetWidth() > 0)
      alert.timer.callback()
      assert(not alert:IsShown())
      inventory.HeadSlot = MakeLink(22267, "Spellweaver's Turban")
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      assert(pressAction(Module.details, "Compare with equipped") and has(Module.details.body.Text, "higher"))
      inventory.HeadSlot = circlet
      events.PLAYER_EQUIPMENT_CHANGED(Module)
      local done, total, slots = Module:Progress(catalog)
      assert(slots.Head and done > 0 and total >= done and Module:IsOwned(entry) == "Equipped")
      do
        local function expectBorder(card, label, r, g, b)
          local color = card.border.rgba
          assert(card.equippedLabel.Text == label and color[1] == r and color[2] == g and color[3] == b,
            "Wrong ownership border for " .. card.name.Text .. " (" .. label .. ")")
        end
        pick("Head")
        local card = assert(Module.rows[278457])
        expectBorder(card, "Equipped", 1, 0.68, 0.36)
        assert(card.selected:GetLeft() > card.border:GetLeft() and card.selected:GetRight() < card.border:GetRight(),
          "The selected highlight must leave the ownership border visible")
        local savedBag = bagItems[0]
        NUM_BAG_SLOTS = NUM_TOTAL_EQUIPPED_BAG_SLOTS
        C_Container.GetContainerNumSlots = function(bagID) return bagItems[bagID] and 1 or 0 end
        bagItems[0] = {itemID = 278457, itemLink = circlet}
        events.BAG_UPDATE_DELAYED(Module)
        expectBorder(card, "Equipped", 1, 0.68, 0.36)
        inventory.HeadSlot = nil
        events.PLAYER_EQUIPMENT_CHANGED(Module)
        expectBorder(card, "Bags", 0.38, 0.70, 1)
        pick("Neck")
        expectBorder(row(1), "", table.unpack(addonTable.BiS.Widgets.COLOR.card))
        pick("Head")
        expectBorder(assert(Module.rows[278457]), "Bags", 0.38, 0.70, 1)
        bagItems[0] = savedBag
        Syndicator = {API = {IsReady = function() return true end, GetCurrentCharacter = function() return 1 end,
          GetCharacter = function() return {bankTabs = {{slots = {{itemID = 278457, itemLink = circlet}}}}} end},
          Constants = {CharacterBankTabsActive = true}}
        events.BAG_UPDATE_DELAYED(Module)
        expectBorder(assert(Module.rows[278457]), "Bank", 0.38, 0.70, 1)
        Syndicator = nil
        NUM_BAG_SLOTS, C_Container.GetContainerNumSlots = nil, nil
        events.BAG_UPDATE_DELAYED(Module)
        expectBorder(assert(Module.rows[278457]), "", table.unpack(addonTable.BiS.Widgets.COLOR.card))
      end
      assert(pressAction(Module.details, "Wishlist") and Module:IsWanted(entry))
      Module:OpenJournal("wishlist")
      local journal = Module.journal
      assert(journal.count == 1 and journal.rows[1].entry == entry)
      Module:ToggleExcluded(entry)
      assert(journal.count == 0 and not Module:AlertMatches(circlet))
      Module:OpenJournal("excluded")
      assert(journal.count == 1)
      journal.buttons[1].exclude:Fire("OnClick")
      assert(not Module:IsExcluded(entry) and Module:AlertMatches(circlet))
      Module:OpenJournal("progress")
      assert(journal.count == total)
      Module:OpenJournal("instances")
      assert(journal.location == "Hyjal Summit" and journal.count > 1 and journal.rows[1].heading)
      Module:OpenJournal("recent")
      journal.filters["My class"]:Fire("OnClick")
      assert(journal.count == 1 and journal.rows[1].entry == entry)
      journal.filters.Received:Fire("OnClick")
      assert(journal.count == 0)
      do
        local refresh, renders = Module.RefreshJournal, 0
        function Module:RefreshJournal()
          renders = renders + 1
          refresh(self)
        end
        Module:RecordLoot(circlet, "Received")
        Module:RecordLoot(MakeLink(4338, "Mageweave Cloth"), "Received")
        RunQuestTimers()
        Module.RefreshJournal = refresh
        assert(renders == 1 and journal.count == 2 and journal.rows[1].record.id == 4338,
          "Render all new records together in the open journal")
      end
      journal:Hide()
      options.set({"linked"}, true)
      events.CHAT_MSG_RAID(Module, "CHAT_MSG_RAID", circlet .. circlet)
      assert(#Module.alertCards == 1 and Module:GetRecentLoot()[1].status == "Linked")
      options.set({"linked"}, false)
      options.set({"awarded"}, true)
      events.CHAT_MSG_LOOT(Module, "CHAT_MSG_LOOT", LOOT_ITEM:format("Other", circlet))
      assert(#Module.alertCards == 2 and Module:GetRecentLoot()[1].status == "Awarded")
      options.set({"awarded"}, false)
      for i = 1, 105 do Module:RecordLoot(MakeLink(i, "Other"), "Received") end
      assert(#Module:GetRecentLoot() == 100 and Module:GetRecentLoot()[100].id == 6)
      chats.fffloot("Hyjal Summit")
      do
        local quick = Module.quickSearch
        local function result(id)
          for _, group in ipairs(quick.items) do if group.id == id then return group end end
        end
        assert(has(result(278457).source, "Hyjal Summit") and not result(22267))
        quick.box:TypeText("General Drakkisath")
        assert(result(22267) and result(22253) and not result(278457))
        quick.box:TypeText("Council of Thorns")
        assert(has(result(278457).source, "Council of Thorns"), "Search WoWTBC even when Wowhead lists a different source")
        quick.box:TypeText("The Princess’s Surprise")
        assert(result(12543) and not result(12545))
      end
      chats.fffloot("starsnog")
      local quick = Module.quickSearch
      assert(quick.box:HasFocus() and quick.items.fuzzy and quick.primary == entry)
      quick.box:TypeText(MakeLink(10250, "Master's Hat of the Owl"))
      assert(not quick.primary, "Never fuzzy-match a link with the wrong roll")
      quick.box:TypeText("99999999")
      assert(not quick.primary)
      quick.box:TypeText("ring")
      quick.box:Fire("OnArrowPressed", "DOWN")
      assert(quick.selected == 2)
      ChatFrameUtil.InsertLink(circlet)
      assert(quick.primary == entry)
      quick.box:Fire("OnEnterPressed")
      assert(not quick:IsShown() and Module.details.itemID == 278457)
      GameTooltip.link = circlet
      GameTooltip:Show()
      FictiveFixesForever_LootSearch(true)
      assert(quick.primary == entry and quick:IsShown())
      quick:Hide()
      GameTooltip:Hide()
      FictiveFixesForever_LootSearch(false)
      assert(quick.recent and quick:IsShown())
      Module:RecordLoot(circlet, "Received")
      assert(quick.rows[1].link == circlet and quick.selected == 2 and quick.rows[2].id == 105)
      quick.box:Fire("OnArrowPressed", "UP")
      assert(quick.primary == entry and quick.rows[1].selection:IsShown())
      Module:RecordLoot(MakeLink(4338, "Mageweave Cloth"), "Received")
      assert(quick.rows[1].id == 4338 and quick.rows[2].link == circlet and quick.selected == 2
        and quick.primary == entry and quick.rows[2].selection:IsShown(), "Keep the selected drop and its guides together")
      quick.box:Fire("OnEscapePressed")
      assert(not quick:IsShown())
      local width, height = window:GetSize()
      window:SetSize(920, 600)
      for _, label in ipairs({"Recent loot", "Instances", "Wishlist", "Progress"}) do
        assert(pressAction(window, label) and not Module.itemBody:IsVisible())
        assert(journal:IsVisible() and journal.view:GetBottom() > journal:GetBottom())
      end
      assert(pressAction(window, "Quick find") and not journal:IsShown())
      window:SetSize(width, height)
      window:Hide()
      assert(not quick:IsShown())
      chats.fffloot("starsong")
      assert(quick:IsVisible() and quick.parent == UIParent and not window:IsShown())
      chats.fffbis()
      assert(not quick:IsShown() and Module.itemBody:IsVisible())
    end
    do
      pick("Neck")
      assert(has(Module.rows[278495].source.Text, "Raid drop") and has(Module.rows[278495].source.Text, "Valdrus Blackthorne"))
      assert(Module.rows[278495].source.TextColor[1] > Module.rows[278495].source.TextColor[3])
      pick("Shoulders")
      assert(has(Module.rows[278441].source.Text, "Raid drop") and has(Module.rows[278441].source.Text, "Nythus the Dreambound"))
      pick("Wrists")
      assert(has(Module.rows[280208].source.Text, "The Wild King"))
      local bindings = assert(Module.rows[278948]).source
      assert(has(bindings.Text, "Barrow Deeps") and has(bindings.Text, "Umbrinoth"),
        "Show the updated boss and raid for Destructive Bindings")
      pick("Hands")
      local gloves = Module.rows[281003].source
      assert(gloves.TextColor[1] > gloves.TextColor[3] and has(gloves.Text, "Ravus and Darlissa")
        and has(gloves.Text, "Blood Pact"), "Include the token boss and conversion quest")
      pick("Rings")
      assert(Module.rows[275982].source.TextColor[2] > Module.rows[275982].source.TextColor[1]
        and has(Module.rows[275982].source.Text, "The Watchers Exalted"), "Mark faction rewards as reputation")
      assert(Module.rows[19325].source.TextColor[1] > Module.rows[19325].source.TextColor[3]
        and has(Module.rows[19325].source.Text, "PvP vendor"), "Mark PvP rewards with their own color")
      assert(Module.rows[12543].source.TextColor[2] > Module.rows[12543].source.TextColor[3]
        and has(Module.rows[12543].source.Text, "Dungeon quest"), "Dungeon quests use gold")
      pick("Head")
      assert(Module.rows[22267].source.TextColor[3] > Module.rows[22267].source.TextColor[1], "Dungeon drops use blue")
      assert(Module.rows[226773].source.TextColor[1] > Module.rows[226773].source.TextColor[3], "Quests use gold")
      assert(Module.rows[10250].source.TextColor[3] > Module.rows[10250].source.TextColor[1], "World drops use a neutral tint")
      pick("Waist")
      local sash = Module.rows[11662].source
      assert(has(sash.Text, "Ring of Law arena") and sash.TextColor[3] > sash.TextColor[1],
        "The Blackrock Depths arena gives dungeon loot, not PvP rewards")
      pick("Hands")
      assert(Module.rows[273885].source.TextColor[2] > Module.rows[273885].source.TextColor[3], "Crafted items use teal")
      pick("Head")
    end
    Module:OnDisable()
    Addon.db.char.bisGuide = "druid-feral-dps"
    playerClass = "MAGE"
  `, "Best in Slot behaviors");
  const reload = () => {
    execute("Module:OnDisable()", "close previous module before simulated reload");
    loadBiS();
    execute(`
      Module:OnEnable()
      chats.fffbis()
      assert(Module.cards[1].icon:GetEffectiveScale() / Module.window:GetEffectiveScale() == 0.85,
        "Reload must restore the saved scale before displaying the cards")
      assert(Hover(GameTooltip, 7077, "Heart of Fire") == "", "Reload must start with preview mode off")
      assert(not Module.details, "Reload must not reopen an old route automatically")
      Module.cards[1]:Fire("OnClick", "LeftButton")
      local details = Module.details
      assert(math.abs(details.body:GetEffectiveScale() / details:GetEffectiveScale() - 0.85) < 0.001,
        "A route opened after reload must inherit the saved content scale")
    `, "open fresh BiS window with saved settings");
  };
  reload();
  execute(`
    local width, height = Module.window:GetSize()
    assert(width == RememberedBiSWidth and height == RememberedBiSHeight, "Reload must restore resized dimensions")
  `, "restore the resized main BiS window");
  execute(`
    UIParent:SetSize(1200, 500)
    SavedRouteX, SavedRouteY = 940, 130
    function RouteScreenRect()
      local details = Module.details
      local x, y, w, h = details:GetRect()
      local scale = details:GetScale()
      return x * scale, UIParent:GetHeight() - (y + h) * scale, w * scale, h * scale
    end
  `, "set up scaled UI for placement test");
  reload();
  execute(`
    local details = Module.details
    local header = details.surface.children[1]
    header:Fire("OnDragStart")
    details:ClearAllPoints()
    details:SetPoint("TOPLEFT", UIParent, "TOPLEFT", SavedRouteX / details:GetScale(), -SavedRouteY / details:GetScale())
    header:Fire("OnDragStop")
    details:Hide()
  `, "drag and close the detail window");
  reload();
  execute(`
    local x, y = RouteScreenRect()
    assert(math.abs(x - SavedRouteX) < 0.001 and math.abs(y - SavedRouteY) < 0.001,
      "Reload must restore the dragged location at non-default scale")
    UIParent:SetSize(740, 410)
  `, "restore saved route position after reload");
  reload();
  execute(`
    local x, y, w, h = RouteScreenRect()
    local window = Module.window
    local scale = window:GetScale()
    assert(window:GetWidth() * scale <= UIParent:GetWidth() and window:GetHeight() * scale <= UIParent:GetHeight(),
      "A saved large window must still fit after reducing the screen size")
    assert(math.abs(x + w - UIParent:GetWidth()) < 0.001 and math.abs(y + h - UIParent:GetHeight()) < 0.001,
      "A saved route must stay reachable after reducing the screen size")
    for _, button in ipairs(Module.details.surface.children[1].children) do
      if button:IsShown() and button.regions[#button.regions].Text == "Dock" then
        button:Fire("OnClick")
        return
      end
    end
    error("A restored detached panel needs a Dock action")
  `, "clamp the restored position and dock");
  reload();
  execute(`
    local x, _, w = RouteScreenRect()
    assert(x + w < UIParent:GetWidth(), "Dock must clear the saved edge position")
    local window = Module.window
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
    assert(RouteScreenRect() ~= x, "Docking must persist after reload")
  `, "reopen the docked route after reload");
  execute('Module:OnDisable(); playerClass = "DRUID"', "reload on the character with the saved guide");
  loadBiS();
  execute(`
    Module:OnEnable()
    chats.fffbis()
    assert(Module.heading.Text == "Head" and Module.cards[1].item[1] == 226792,
      "Reload must restore the tracked guide, not the last foreign guide browsed")
    assert(Hover(GameTooltip, 12587, "Eye of Rend"):find("keep this for a BiS guide for your class", 1, true))
    Module:OnDisable()

    local legacyPosition = {x = 71, y = 52}
    Addon.db.char = {balanceDruidBiSContentScale = 85, balanceDruidBiSDetailsPosition = legacyPosition}
    Addon.db.profile = {modules = setmetatable({BalanceDruidBiS = false}, {__index = function() return true end})}
    function Addon.db.RegisterCallback() end
    function Addon:RegisterEvent() end
    function Addon:SetDefaultModuleLibraries() end
    function Addon:SetDefaultModuleState() end
    function Addon:IterateModules() return next, {BiS = Module}, nil end
    function Addon:IsEnabled() return false end
    function Addon:InitializeOptions() end
    function Addon:CreateMinimapButton() end
    function Module:SetEnabledState(enabled) self.enabled = enabled end
    function LibStub(name)
      if name == "AceAddon-3.0" then return {NewAddon = function() return Addon end} end
      if name == "AceDB-3.0" then return {New = function() return Addon.db end} end
    end
  `, "prepare legacy saved settings");
  load("Core/Initialize.lua");
  load("Modules/Economy/Pricing.lua");
  load("Modules/Economy/MerchantPrices.lua");
  execute(`
    Addon:OnInitialize()
    local char, modules = Addon.db.char, Addon.db.profile.modules
    assert(char.bisContentScale == 85 and char.bisDetailsPosition.x == 71)
    assert(not char.balanceDruidBiSContentScale and not char.balanceDruidBiSDetailsPosition)
    assert(Module.enabled == false and rawget(modules, "BalanceDruidBiS") == nil, "An explicitly disabled legacy profile must stay disabled")
    modules.BiS, modules.BalanceDruidBiS = true, false
    Addon:ApplyModuleStates()
    assert(Module.enabled == true and rawget(modules, "BalanceDruidBiS") == nil, "An existing new profile setting wins")
  `, "migrate saved window settings and legacy profiles");
  console.log("Best in Slot: Druid and Paladin guide regressions, class/spec selection, tracking, and saved settings passed in Fengari.");
} finally {
  lua.lua_close(state);
}
