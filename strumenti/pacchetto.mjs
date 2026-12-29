// node strumenti/pacchetto.mjs CARTELLA
// Prepara la cartella da portare sul Mac: il gioco già compilato (godot/esporta), il suo elenco di impronte e il comando
// che lo pubblica (pubblica-dal-mac.sh). I registri hanno la forma di FTP-Deploy-Action, così anche pubblica.yml può riprendere da lì.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const radice = resolve(fileURLToPath(new URL('..', import.meta.url)));
const destinazione = process.argv[2] && resolve(process.argv[2]);
const fine = (messaggio) => { console.error(`✗ ${messaggio}`); process.exit(1); };
if (!destinazione) fine('Serve la cartella in cui scrivere il pacchetto.');
if (existsSync(destinazione) && readdirSync(destinazione).length) fine(`${destinazione} non è vuota.`);
const esportata = join(radice, 'godot/esporta');
if (!existsSync(join(esportata, 'index.html'))) fine('Manca la versione web: prima godot/strumenti/pubblica.sh');
const git = (...a) => execFileSync('git', ['-C', radice, ...a], { encoding: 'utf8' }).trim();
if (git('status', '--porcelain')) fine('Ci sono modifiche non salvate: si impacchetta solo un commit.');
const versione = git('rev-parse', 'HEAD');

const gioco = join(destinazione, 'gioco');
mkdirSync(gioco, { recursive: true });
const pulito = (via) => !/(^|\/)(\.git[^/]*|\.gdignore|\.DS_Store|node_modules|\.ftp-deploy-sync-state\.json)$/.test(via);
cpSync(join(radice, 'apps/nonna-ninetta'), gioco, { recursive: true, filter: pulito });
rmSync(join(gioco, 'godot'), { recursive: true, force: true });
cpSync(esportata, join(gioco, 'godot'), { recursive: true, filter: pulito });
for (const via of ['versione.txt', 'godot/versione.txt']) writeFileSync(join(gioco, via), `${versione}\n`);

const tutti = readdirSync(gioco, { recursive: true, withFileTypes: true }).filter((v) => v.isFile())
  .map((v) => join(v.parentPath, v.name).slice(gioco.length + 1)).sort();
const voci = tutti.map((name) => {
  const corpo = readFileSync(join(gioco, name));
  return { type: 'file', name, size: corpo.length, hash: createHash('sha256').update(corpo).digest('hex') };
});
const strano = tutti.find((n) => /[^A-Za-z0-9._/@+ -]/.test(n));
if (strano) fine(`Nome di file da cambiare: ${strano}`);
writeFileSync(join(destinazione, 'gioco.tsv'), voci.map((v) => `${v.hash}\t${v.size}\t${v.name}\n`).join(''));

function registro(file) {
  const cartelle = new Set(file.flatMap((v) => v.name.split('/').slice(0, -1).map((_, i, p) => p.slice(0, i + 1).join('/'))));
  const data = [...[...cartelle].map((name) => ({ type: 'folder', name })), ...file].sort((a, b) => (a.name < b.name ? -1 : 1));
  return JSON.stringify({
    description: 'DO NOT DELETE THIS FILE. This file is used to keep track of which files have been synced in the most recent deployment. If you delete this file a resync will need to be done (which can take a while) - read more: https://github.com/SamKirkland/FTP-Deploy-Action',
    version: '1.0.0', generatedTime: Date.now(), data,
  }, null, 4);
}
writeFileSync(join(destinazione, 'registro-radice.json'), registro(voci.filter((v) => !v.name.startsWith('godot/'))));
writeFileSync(join(destinazione, 'registro-godot.json'), registro(voci.filter((v) => v.name.startsWith('godot/')).map((v) => ({ ...v, name: v.name.slice(6) }))));
cpSync(join(radice, 'strumenti/pubblica-dal-mac.sh'), join(destinazione, 'pubblica.sh'));
console.log(`${voci.length} file, ${(voci.reduce((s, v) => s + v.size, 0) / 1e6).toFixed(1)} MB, versione ${versione.slice(0, 8)} in ${destinazione}`);
