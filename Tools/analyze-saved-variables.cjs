const fs = require('node:fs');
const path = require('node:path');

const FILE = 'FictiveFixesForever.lua';
const scopedFields = new Set([
  'herbSessions', 'herbRoutes', 'herbStorage', 'herbSession', 'herbPanel', 'harvestResources',
  'bisRecentLoot', 'bisPreferences', 'bisAlerts', 'modules', 'snapshot', 'cart',
]);
const namespaces = new Set(['GearDeals', 'AlchemyProfits']);
const rootFields = new Set(['char', 'profiles', 'profileKeys', 'global', 'realm', 'class', 'faction', 'factionrealm', 'locale']);

function analyze(buffer) {
  // Latin-1 keeps offsets in bytes, including for strings with UTF-8 characters.
  const source = buffer.toString('latin1');
  let pos = source.startsWith('\xef\xbb\xbf') ? 3 : 0;
  const rows = new Map();
  let gearDealsSnapshots = 0, gearDealsListings = 0, attributedBytes = 0;
  const space = /[ \t\r\n\f\v]*/y;
  const atom = /[A-Za-z_][A-Za-z0-9_]*|-?(?:0[xX][\da-fA-F]+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)/y;
  const longOpen = /\[(=*)\[/y;
  const doubleText = /[^"\\\r\n]*/y;
  const singleText = /[^'\\\r\n]*/y;

  function fail(message) { throw new Error(`${message} at byte ${pos}`); }
  function match(pattern) {
    pattern.lastIndex = pos;
    const result = pattern.exec(source);
    if (result) pos = pattern.lastIndex;
    return result;
  }
  function longString() {
    const open = match(longOpen);
    if (!open) return false;
    const close = `]${open[1]}]`;
    const end = source.indexOf(close, pos);
    if (end < 0) fail('Unclosed long string or comment');
    pos = end + close.length;
    return true;
  }
  function skipSpace() {
    match(space);
    while (source.startsWith('--', pos)) {
      pos += 2;
      if (!longString()) {
        while (pos < source.length && source[pos] !== '\n' && source[pos] !== '\r') pos++;
      }
      match(space);
    }
  }
  function take(char) {
    if (source[pos] !== char) return false;
    pos++;
    return true;
  }
  function expect(char) { if (!take(char)) fail(`Expected ${char}`); }
  function scalar(captureKey) {
    const start = pos;
    const quote = source[pos];
    if (quote === '"' || quote === "'") {
      const text = quote === '"' ? doubleText : singleText;
      pos++;
      while (true) {
        match(text);
        if (take(quote)) break;
        if (!take('\\') || pos === source.length) fail('Invalid quoted string');
        if (source.startsWith('\r\n', pos)) pos++;
        pos++;
      }
      return captureKey ? source.slice(start + 1, pos - 1) : undefined;
    }
    if (source[pos] === '[' && longString()) return;
    const token = match(atom)?.[0];
    if (!token || (/^[A-Za-z_]/.test(token) && !['false', 'true', 'nil'].includes(token))) fail('Expected a literal value');
  }
  function add(label, bytes) {
    rows.set(label, (rows.get(label) || 0) + bytes);
    attributedBytes += bytes;
  }

  // Follow only schema keys. Character, realm, profile and item keys never enter the report.
  function table(scope, prefix, depth) {
    if (depth > 128) fail('Table nesting limit exceeded');
    expect('{');
    skipSpace();
    let count = 0;
    while (!take('}')) {
      const start = pos;
      let key;
      const capture = scope === 'root' || scope === 'namespaces' || scope === 'namespace'
        || scope === 'fields' || scope === 'snapshot';
      longOpen.lastIndex = pos;
      if (source[pos] === '[' && !longOpen.test(source)) {
        pos++;
        skipSpace();
        key = scalar(capture);
        skipSpace();
        expect(']');
        skipSpace();
        expect('=');
        skipSpace();
      } else if (/[A-Za-z_]/.test(source[pos] || '')) {
        const identifier = match(atom)[0];
        skipSpace();
        if (take('=')) {
          if (capture) key = identifier;
          skipSpace();
        } else pos = start;
      }

      const isTable = source[pos] === '{';
      let child, label, childPrefix = prefix;
      if (scope === 'root' || scope === 'namespace') {
        if (scope === 'root' && key === 'namespaces' && isTable) child = 'namespaces';
        else {
          const field = rootFields.has(key) ? key : 'other';
          childPrefix = prefix + field;
          if ((field === 'char' || field === 'profiles') && isTable) child = 'owners';
          else label = childPrefix;
        }
      } else if (scope === 'namespaces') {
        childPrefix = `namespaces.${namespaces.has(key) ? key : 'other'}`;
        if (isTable) { child = 'namespace'; childPrefix += '.'; }
        else label = childPrefix;
      } else if (scope === 'owners') {
        if (isTable) child = 'fields';
        else label = prefix + '.other';
      } else if (scope === 'fields') {
        label = `${prefix}.${scopedFields.has(key) ? key : 'other'}`;
        if (label === 'namespaces.GearDeals.char.snapshot' && isTable) {
          gearDealsSnapshots++;
          child = 'snapshot';
        }
      } else if (scope === 'snapshot' && key === 'listings' && isTable) child = 'listings';

      if (isTable) table(child, childPrefix, depth + 1);
      else scalar(false);
      if (label) add(label, pos - start);
      count++;
      skipSpace();
      if (take(',') || take(';')) skipSpace();
      else if (source[pos] !== '}') fail('Expected a table field separator');
    }
    if (scope === 'listings') gearDealsListings += count;
  }

  skipSpace();
  if (match(atom)?.[0] !== 'FictiveFixesForeverDB') fail('Expected FictiveFixesForeverDB');
  skipSpace();
  expect('=');
  skipSpace();
  table('root', '', 0);
  skipSpace();
  if (take(';')) skipSpace();
  if (pos !== source.length) fail('Unexpected content after the saved table');
  return {
    fileBytes: buffer.length, gearDealsSnapshots, gearDealsListings,
    rows: [...rows].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])),
    overheadBytes: buffer.length - attributedBytes,
  };
}

function findSavedFile() {
  const accounts = path.resolve(__dirname, '../../../../WTF/Account');
  const files = fs.readdirSync(accounts, {withFileTypes: true})
    .filter(entry => entry.isDirectory())
    .map(entry => path.join(accounts, entry.name, 'SavedVariables', FILE))
    .filter(file => fs.existsSync(file));
  if (files.length !== 1) throw new Error(`Found ${files.length} saved files. Pass the path to the file to analyze.`);
  return files[0];
}

function main(args) {
  if (args.length > 1 || args[0] === '--help' || args[0] === '-h') {
    console.log('Usage: node Tools/analyze-saved-variables.cjs [path-to-FictiveFixesForever.lua]');
    return args.length > 1 ? 2 : 0;
  }
  let input;
  try { input = fs.readFileSync(args[0] || findSavedFile()); }
  catch (error) {
    console.error(error.code ? `Could not read saved data (${error.code}).` : error.message);
    return 1;
  }
  try {
    const {fileBytes, rows, overheadBytes, gearDealsSnapshots, gearDealsListings} = analyze(input);
    console.log(`${FILE}: ${fileBytes} bytes\n`);
    for (const [label, bytes] of [...rows, ['File layout and unassigned bytes', overheadBytes]]) {
      console.log(`${String(bytes).padStart(10)} B  ${(100 * bytes / fileBytes).toFixed(2).padStart(6)}%  ${label}`);
    }
    console.log(`\nGear Deals: ${gearDealsListings} listings across ${gearDealsSnapshots} saved snapshots.`);
    return 0;
  } catch (error) {
    console.error(error.message);
    return 1;
  }
}

if (require.main === module) process.exitCode = main(process.argv.slice(2));
module.exports = {analyze};
