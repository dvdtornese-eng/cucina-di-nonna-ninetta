# Crediti e licenze della musica

I quattro brani di OpenGameArt sono in **pubblico dominio** con la dedica **CC0 1.0**
(https://creativecommons.org/publicdomain/zero/1.0/). Le due tarantelle d'epoca sono
registrazioni storiche in pubblico dominio (vedi sotto). Li citiamo tutti lo stesso, nel gioco
(Impostazioni → Crediti) e qui, per correttezza e perché uno degli autori lo chiede.

| File | Brano | Autore | Fonte | Licenza | Nota dell'autore sulla pagina |
|---|---|---|---|---|---|
| `seaside-village.mp3` | Seaside Village | Karate Studios | https://opengameart.org/content/seaside-village | CC0 | «A beautiful village basked in the glow of the sun reflecting off the ocean.» |
| `bossa-town.mp3` | Bossa Town | Karate Studios | https://opengameart.org/content/bossa-town | CC0 | «A nice Beach kinda town theme. Enjoy please credit» (chiede di essere citato: lo facciamo) |
| `quiet-village.mp3` | Quiet Village 1 (dalla raccolta «Quiet Village») | Holizna | https://opengameart.org/content/quiet-village-collection | CC0 | «This music is Public Domain CC0, so use it how you want!» |
| `a-place-i-call-home.mp3` | A Place I Call Home (versione loop) | Tsorthan Grove | https://opengameart.org/content/a-place-i-call-home | CC0 | «CC0 / Public Domain. No Rights Reserved. Free to use, no attribution required.» |
| `tarantella-calabrese-1923.mp3` | Tarantella Calabresa, disco Victor 73775, 1923 | Alessandro Verrecchia e Frank Di Meo | https://www.loc.gov/item/jukebox-65773/ | Pubblico dominio (registrazione del 1923, protezione USA di 100 anni finita nel 2023; in Italia 70 anni, finita nel 1993) | Library of Congress, National Jukebox; credito richiesto: Library of Congress, National Jukebox |
| `tarantella-zampogna-1917.mp3` | Tarantella (zampogna e ciaramella), disco Victor 69708, 1917 | Michele Lentine e Antonio Papariello | https://www.loc.gov/item/jukebox-25402/ | Pubblico dominio (registrazione del 1917) | Library of Congress, National Jukebox: «all recordings published prior to 1923 will enter the public domain and will be free to use and reuse»; credito richiesto: Library of Congress, National Jukebox |

## Brani composti per questo gioco

| File | Brano | Autore | Fonte | Licenza |
|---|---|---|---|---|
| `alba-in-masseria.mp3` | Alba in masseria | questo progetto | composizione originale | opera del progetto |
| `pizzica-della-nonna.mp3` | Pizzica della nonna | questo progetto | composizione originale | opera del progetto |
| `serenata-sotto-la-pergola.mp3` | Serenata sotto la pergola | questo progetto | composizione originale | opera del progetto |
| `barchetta-al-tramonto.mp3` | Barchetta al tramonto | questo progetto | composizione originale | opera del progetto |
| `pastorale-di-natale.mp3` | Pastorale di Natale | questo progetto | composizione originale | opera del progetto |

Strumenti: chitarra, basso e mandolino suonano con la **chitarra classica** campionata dal progetto FreePats
(https://github.com/freepats/spanish-classical-guitar, CC0 1.0); **flauto e archi** con le registrazioni di
VSCO 2 Community Edition (https://github.com/sgossner/VSCO-2-CE, CC0 1.0), nei pacchetti
`@kition/resource-instruments-guitar`, `-flute` e `-strings`. Fisarmonica, clarinetto, oboe, zampogna, arpa e percussioni
vengono dal soundfont FluidR3 GM di Frank Wen, licenza MIT («I hereby release Fluid under the MIT license»).

## Come sono stati preparati

- Scaricati dai file originali delle pagine (FLAC o OGG) e convertiti in MP3 96 kbps stereo, 44,1 kHz, con ffmpeg.
- Volume allineato a circa −18 LUFS, con un limitatore a −1 dB: i brani suonano forti uguali e restano sotto la voce
  e gli effetti. Nessun altro cambiamento: niente tagli, niente remix.
- Le due tarantelle vengono dai file originali (WAV) del National Jukebox della Library of Congress: tagliato il
  silenzio iniziale e finale, dissolvenza breve, volume portato a circa −18 LUFS (un limitatore a −5 dB sul disco
  del 1923), mono perché i due canali della sorgente sono identici; MP3 96 kbps, 44,1 kHz. Nessun altro intervento.
- Peso totale circa 15 MB con i cinque del progetto. Il gioco li scarica solo quando la musica è accesa, uno alla volta.
