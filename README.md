# Cucina di Nonna Ninetta

Gioco 3D di cucina salentina per telefono, tablet e computer. Si gioca nel browser. Nonna Ninetta vive nella sua
masseria e guida, gesto dopo gesto, in 93 ricette classiche, scelte secondo la stagione e le feste.

È fatto con [Godot 4.8](https://godotengine.org) ed esportato per il web (WebGL 2, senza thread). Il ricettario è in PHP e
SQLite e gira dentro il sito che ospita il gioco.

## Cartelle

| Cartella | Che cosa c'è |
|---|---|
| `godot/` | Il progetto Godot: mondo, casa, nonna, animali, cucina, interfaccia, audio |
| `godot/web/` | La pagina che apre il gioco, lo scarico dei file e la versione da leggere senza 3D |
| `godot/prove/` | Le prove automatiche ([GUT](https://github.com/bitwes/Gut)) e i loro dati |
| `godot/strumenti/` | Controlli, esportazione e prove nel browser |
| `apps/nonna-ninetta/` | Ciò che va sul sito accanto al gioco: ricettario in PHP, musica, immagini dei piatti |

## Provarlo e costruirlo

Servono Godot 4.8 con i modelli di esportazione per il web (`godot/strumenti/ci-godot.sh CARTELLA` li scarica) e Node.js 22.

```bash
cd godot
strumenti/controlla.sh     # script, scene e shader si aprono senza errori
strumenti/unita.sh         # prove automatiche
strumenti/pubblica.sh      # esporta per il web in godot/esporta/
node strumenti/prova-web.mjs --breve --vista telefono   # lo apre in un browser e ci gioca (serve Playwright)
```

## Pubblicazione

`.github/workflows/pubblica.yml`, lanciato a mano da `main`, controlla il gioco, lo compila e lo carica via FTP.
Servono tre Secrets del repository: `FTP_SERVER`, `FTP_USERNAME`, `FTP_PASSWORD`.
Se mancano, i controlli girano lo stesso e non si pubblica niente.

Senza GitHub Actions si pubblica da un Mac. `node strumenti/pacchetto.mjs CARTELLA` raccoglie la versione già compilata; dentro la
cartella, `bash pubblica.sh` chiede la password FTP, salva la versione che è online, carica i file cambiati e controlla il risultato.
`bash pubblica.sh --prova` dice soltanto che cosa farebbe, `bash pubblica.sh --indietro` rimette la versione di prima.

`.github/workflows/godot-motore.yml`, lanciato a mano, compila un motore Godot più leggero con le sole parti che il gioco usa.

## Crediti e licenze

- Modelli 3D: [`godot/modelli/CREDITI.md`](godot/modelli/CREDITI.md)
- Voce ed effetti sonori: [`godot/audio/CREDITI.md`](godot/audio/CREDITI.md)
- Musica: [`apps/nonna-ninetta/musica/CREDITS.md`](apps/nonna-ninetta/musica/CREDITS.md)
- Immagini dei piatti: [`apps/nonna-ninetta/foto-piatti/CREDITS.md`](apps/nonna-ninetta/foto-piatti/CREDITS.md)
- Caratteri Gloock, Figtree e Kalam: SIL Open Font License 1.1, testo accanto ai file
- [GUT](https://github.com/bitwes/Gut) e [fflate](https://github.com/101arrowz/fflate): licenza MIT, testo accanto ai file

La voce della nonna e le immagini dei piatti sono generate con l'intelligenza artificiale.
