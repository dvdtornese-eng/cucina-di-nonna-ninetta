/* Ferma la pubblicazione se in un file, o nel messaggio e negli autori degli ultimi commit, c'è qualcosa che non deve stare
   in un repository pubblico: indirizzi email, chiavi, percorsi locali, segnaposto. PAROLE_VIETATE (facoltativa, separate
   da virgole) aggiunge altre parole da cercare: non compaiono mai nell'esito, che dice solo il file e la riga.
   Uso: node strumenti/controlla-testi.mjs [quanti commit guardare, 20 se non detto] */
import {execFileSync} from 'node:child_process';
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';

const git = (...a) => execFileSync('git', a, {encoding: 'utf8', maxBuffer: 1 << 28});
const io = 'strumenti/controlla-testi.mjs';
const parole = (process.env.PAROLE_VIETATE || '').split(',').map(p => p.trim()).filter(p => p.length > 2);
const REGOLE = [
  ['email', /[\w.+-]+@(?!users\.noreply\.github\.com|noreply\.|example\.)[a-z0-9-]+(\.[a-z0-9-]+)*\.(com|it|net|org|eu|io|me)\b(?!\/)/i, /noreply@|git@github\.com/],
  ['chiave', /\b(gsk_|sk-[a-z]|ghp_|gho_|github_pat_|AIza|xox[bp]-)[\w-]{16,}|-----BEGIN [A-Z ]*PRIVATE KEY/],
  ['percorso locale', /\/(home|Users|mnt)\/(?!runner\b)[a-z][\w.-]*\//],
  ['segnaposto', /\[DA (VERIFICARE|FARE)|\b(TODO|FIXME)\b/, /preg_replace/],
];
if (parole.length) REGOLE.push(['parola vietata', new RegExp(parole.map(p => p.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|'), 'i')]);

const trovati = [];
const guarda = (dove, testo) => testo.split('\n').forEach((riga, n) => {
  for (const [nome, regola, salvo] of REGOLE) if (regola.test(riga) && !(salvo && salvo.test(riga))) trovati.push(`${dove}:${n + 1}: ${nome}`);
});

for (const f of git('ls-files', '-z').split('\0').filter(Boolean)) {
  if (parole.length) guarda('un nome di file', f);
  // le licenze e le modifiche al motore riportano testi di altri, con i loro indirizzi e i loro segni
  if (f === io || f.startsWith('godot/addons/') || /LICENZA|\.patch$/.test(f) || !fs.existsSync(f)) continue;
  const b = fs.readFileSync(f);
  if (!b.subarray(0, 8000).includes(0)) guarda(f, b.toString('utf8'));
}
const quanti = Number(process.argv[2] || 20);
for (const c of git('log', `-${quanti}`, '--format=%h%x00%an%n%ae%n%cn%n%ce%n%B%x01').split('\x01').map(x => x.trim()).filter(Boolean)) {
  const [sigla, testo] = c.split('\0');
  guarda('commit ' + sigla, testo);
}
if (trovati.length) {
  console.error(trovati.slice(0, 50).join('\n'));
  console.error(`✗ ${trovati.length} righe da togliere prima di pubblicare`);
  process.exit(1);
}
console.log('✓ nessun dato personale, chiave o segnaposto');
