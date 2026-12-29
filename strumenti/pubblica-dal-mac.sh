#!/bin/bash
# Pubblica Nonna Ninetta sul sito dal Mac.
#   bash pubblica.sh             pubblica la versione che sta nella cartella «gioco» qui accanto
#   bash pubblica.sh --prova     dice che cosa farebbe, senza toccare niente
#   bash pubblica.sh --indietro  rimette online la versione che c'era prima dell'ultima pubblicazione
#   bash pubblica.sh --dimentica toglie la password dal Portachiavi
# La password si scrive senza vederla, passa a curl da standard input e non finisce in nessun file.
# Tocca solo la cartella del gioco. Scritto per la bash 3.2 e gli strumenti che ogni Mac ha già.
set -uo pipefail
export LC_ALL=C
umask 077

QUI="$(cd "$(dirname "$0")" && pwd)"
GIOCO="$QUI/gioco"
SERVER="${FTP_SERVER:-ftp.tornil.it}"
SITO="${SITO:-https://www.tornil.it}"
CARTELLA="${FTP_CARTELLA:-/www.tornil.it/}"; CARTELLA="/${CARTELLA#/}"; CARTELLA="${CARTELLA%/}/_privato/apps/nonna-ninetta/"
DATI="${NINETTA_DATI:-$HOME/Library/Application Support/Nonna Ninetta}"
SERVIZIO="nonna-ninetta-ftp-$SERVER"
REGISTRO=".ftp-deploy-sync-state.json"
HOST="${SERVER%%:*}"; PORTA="${SERVER##*:}"; [ "$PORTA" != "$SERVER" ] || PORTA=21
MODO="${1:-}"
T="$(mktemp -d "${TMPDIR:-/tmp}/ninetta.XXXXXX")"; trap 'rm -rf "$T"' EXIT
trap 'echo; echo "Interrotto. Rilancia lo stesso comando per riprendere da dove era arrivato."; exit 130' INT

dico() { printf '%s\n' "$*"; }
fine() { printf '\n✗ %s\n' "$*" >&2; exit 1; }
in_mb() { awk -v b="$1" 'BEGIN { printf "%.1f", b / 1000000 }' | tr . ,; }

case "$MODO" in ''|--prova|--indietro|--dimentica) ;; *) fine "Non conosco «$MODO». Si usa: bash pubblica.sh [--prova | --indietro | --dimentica]";; esac
mkdir -p "$DATI/copie"

# ---------- chi entra ----------
UTENTE=""; PASSWORD=""; DA_DOVE=""
in_esadecimale() { od -An -v -tx1 | tr -d ' \n'; }
portachiavi() { command -v security >/dev/null 2>&1; }
[ -f "$DATI/utente" ] && UTENTE="$(cat "$DATI/utente")"

if [ "$MODO" = --dimentica ]; then
  portachiavi && security delete-generic-password -a "$UTENTE" -s "$SERVIZIO" >/dev/null 2>&1
  rm -f "$DATI/utente"; dico "Password tolta dal Portachiavi."; exit 0
fi

credenziali() {
  local salvate="$HOME/.config/tornil/ftp-$HOST"
  if [ -n "$UTENTE" ] && portachiavi && PASSWORD="$(security find-generic-password -a "$UTENTE" -s "$SERVIZIO" -w 2>/dev/null)" && [ -n "$PASSWORD" ]; then
    DA_DOVE=portachiavi; dico "Uso la password ricordata nel Portachiavi."; return
  fi
  if [ -z "${1:-}" ] && [ -f "$salvate" ]; then
    { IFS= read -r UTENTE; IFS= read -r PASSWORD; } < "$salvate"
    if [ -n "$UTENTE" ] && [ -n "$PASSWORD" ]; then DA_DOVE="file"; dico "Uso i dati FTP del sito già salvati su questo Mac."; return; fi
  fi
  chiedi
}
chiedi() {
  local nuovo
  DA_DOVE=scritta
  if [ -n "$UTENTE" ]; then read -r -p "Utente FTP [$UTENTE]: " nuovo; [ -z "$nuovo" ] || UTENTE="$nuovo"
  else read -r -p "Utente FTP di Aruba (es. 1234567@…): " UTENTE; fi
  read -r -s -p "Password FTP (mentre scrivi non si vede): " PASSWORD; echo
  [ -n "$UTENTE" ] && [ -n "$PASSWORD" ] || fine "Servono utente e password."
}

# ---------- con chi parliamo ----------
CHIAVE=""
riconosci_server() {
  local esito nomi buoni autorita="${FTP_AUTORITA:-}"
  [ -n "$autorita" ] || for esito in /etc/ssl/cert.pem /etc/ssl/certs/ca-certificates.crt; do [ -f "$esito" ] && { autorita="$esito"; break; }; done
  openssl s_client -connect "$HOST:$PORTA" -starttls ftp -servername "$HOST" -CAfile "$autorita" </dev/null >"$T/tls" 2>/dev/null
  openssl x509 -in "$T/tls" -out "$T/cert" 2>/dev/null || fine "Il server $SERVER non risponde con un canale cifrato. Controlla la connessione e riprova."
  CHIAVE="$(openssl x509 -in "$T/cert" -noout -pubkey | openssl pkey -pubin -outform der 2>/dev/null | openssl dgst -sha256 -binary | openssl base64)"
  [ -n "$CHIAVE" ] || fine "Non riesco a leggere la chiave del server."
  nomi="$(openssl x509 -in "$T/cert" -noout -text | tr ',' '\n' | sed -n 's/^ *DNS:\([^ ]*\).*/\1/p')"
  # il certificato del servizio FTP è intestato ad aruba.it, non al dominio del sito
  buoni="^((.*[.])?aruba[.]it|$(printf '%s' "$HOST" | sed 's/[.]/[.]/g'))\$"
  if grep -q 'Verify return code: 0 ' "$T/tls" && grep -Eqi "$buoni" <<< "$nomi"; then return; fi
  [ -f "$DATI/chiave-$HOST" ] && [ "$(cat "$DATI/chiave-$HOST")" = "$CHIAVE" ] && return
  dico "Attenzione: non riesco a verificare che $HOST sia davvero il server di Aruba (certificato: $(printf '%s' "$nomi" | tr '\n' ' '))."
  read -r -p "Continuo lo stesso e me ne ricordo? [s/N] " esito
  case "$esito" in s|S|si|Si|sì) printf '%s' "$CHIAVE" > "$DATI/chiave-$HOST";; *) fine "Fermato: non ho mandato la password a nessuno.";; esac
}

# ---------- parlare col server: le istruzioni, password compresa, arrivano a curl da standard input ----------
tra() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }
ftp() { # legge da standard input le righe di curl (url, upload-file, output, quote…)
  { printf 'user = "%s"\n' "$(tra "$UTENTE:$PASSWORD")"; cat; } |
    curl -K - -sS --ssl-reqd --insecure --pinnedpubkey "sha256//$CHIAVE" --connect-timeout 30 --speed-time 60 --speed-limit 200 "$@" 2>"$T/errore"
}
indirizzo() { printf 'ftp://%s%s%s' "$SERVER" "$CARTELLA" "$1"; }

entra() {
  local giri=0 uscita
  while :; do
    printf 'url = "%s"\noutput = "%s"\n' "$(indirizzo index.html)" "$T/index" | ftp --max-time 90; uscita=$?
    [ $uscita -eq 0 ] && break
    if [ $uscita -eq 67 ]; then
      giri=$((giri + 1)); [ $giri -lt 3 ] || fine "Utente o password non accettati. Li trovi nel pannello di Aruba, alla voce FTP."
      dico "Utente o password non accettati, riprova."
      [ "$DA_DOVE" = portachiavi ] && security delete-generic-password -a "$UTENTE" -s "$SERVIZIO" >/dev/null 2>&1
      chiedi; continue
    fi
    if [ $uscita -eq 78 ] || [ $uscita -eq 9 ]; then fine "Sul server non trovo la cartella del gioco ($CARTELLA). Non ho toccato niente."; fi
    fine "Non riesco a leggere dal server: $(head -1 "$T/errore")"
  done
  # la cartella giusta ha già dentro il gioco: se la pagina non è la sua non si tocca niente
  grep -qi 'ninetta' "$T/index" || fine "In $CARTELLA c'è qualcosa che non è Nonna Ninetta. Non ho toccato niente."
  printf '%s' "$UTENTE" > "$DATI/utente"
  if [ "$DA_DOVE" = scritta ] && portachiavi; then
    local r; read -r -p "La ricordo nel Portachiavi di questo Mac, così la prossima volta non la chiedo? [S/n] " r
    case "$r" in n|N|no|No) ;; *)
      printf 'add-generic-password -U -a "%s" -s "%s" -X %s\n' "$(tra "$UTENTE")" "$SERVIZIO" "$(printf '%s' "$PASSWORD" | in_esadecimale)" | security -i >/dev/null 2>&1 \
        && dico "Fatto, sta solo nel Portachiavi." || dico "Il Portachiavi non l'ha accettata: la prossima volta la richiedo.";;
    esac
  fi
}

# ---------- gli elenchi: impronta, misura, nome ----------
elenco_registro() { # $1 = registro json, $2 = cartella davanti ai nomi
  tr -d '\r\n' < "$1" | sed 's/}/}\
/g' | grep '"type" *: *"file"' | sed -n 's/.*"name" *: *"\([^"]*\)".*/&|\1/p' | awk -F'|' -v d="$2" '{
    nome = $NF; h = $0; s = $0
    sub(/.*"hash" *: *"/, "", h); sub(/".*/, "", h); sub(/.*"size" *: */, "", s); sub(/[^0-9].*/, "", s)
    print h "\t" s "\t" d nome }'
}
leggi_registri() {
  printf 'url = "%s"\noutput = "%s"\nurl = "%s"\noutput = "%s"\n' "$(indirizzo "$REGISTRO")" "$1/radice.json" "$(indirizzo "godot/$REGISTRO")" "$1/godot.json" |
    ftp --max-time 180 --fail-early || fine "Non trovo sul server il registro dei file ($REGISTRO): non so che cosa c'è online e non tocco niente."
  { elenco_registro "$1/radice.json" "" | awk -F'\t' '$3 !~ /^godot\//'; elenco_registro "$1/godot.json" "godot/"; } | sort -t"$(printf '\t')" -k3,3 > "$1/online.tsv"
  [ -s "$1/online.tsv" ] || fine "Il registro dei file sul server è vuoto o illeggibile: non tocco niente."
  # nomi strani (cartelle sopra, virgolette): meglio fermarsi
  cut -f3 "$1/online.tsv" > "$T/nomi"
  if grep -Eq '(^|/)\.\.(/|$)|^/|[^A-Za-z0-9._/@+ -]' "$T/nomi"; then fine "Nel registro sul server ci sono nomi di file che non riconosco: non tocco niente."; fi
}

# manda i file di un elenco di nomi ($1) che stanno in $2; segna i mandati in $3
manda() {
  local tutti fatti=0 n=0
  tutti=$(wc -l < "$1" | tr -d ' '); [ "$tutti" -gt 0 ] || return 0
  split -l 5 "$1" "$T/gruppo-"
  for g in "$T"/gruppo-*; do
    n=0
    while :; do
      while IFS= read -r f; do printf 'upload-file = "%s"\nurl = "%s"\n' "$(tra "$2/$f")" "$(indirizzo "$(printf '%s' "$f" | sed 's/ /%20/g')")"; done < "$g" |
        ftp --ftp-create-dirs --fail-early --max-time 3600 && break
      n=$((n + 1)); [ $n -lt 3 ] || { rm -f "$T"/gruppo-*; dico; dico "La connessione si è interrotta: $(head -1 "$T/errore")"; return 1; }
      sleep 5
    done
    cat "$g" >> "$3"; fatti=$((fatti + $(wc -l < "$g")))
    printf '\r  caricati %d di %d file' "$fatti" "$tutti"
  done
  echo; rm -f "$T"/gruppo-*
}
togli() { # cancella i nomi di $1; quelli che non ci sono più non fermano
  [ -s "$1" ] || return 0
  local via="${CARTELLA#/}"
  split -l 40 "$1" "$T/togli-"
  for g in "$T"/togli-*; do
    { while IFS= read -r f; do printf 'quote = "*DELE %s"\n' "$via$f"; done < "$g"; printf 'url = "%s"\noutput = "/dev/null"\n' "$(indirizzo versione.txt)"; } | ftp --max-time 300 || return 1
  done
  rm -f "$T"/togli-*
}
misure_giuste() { # $1 = elenco impronta-misura-nome: sul server ogni file ha la misura attesa?
  [ -s "$1" ] || return 0
  cut -f3 "$1" | while IFS= read -r f; do printf 'url = "%s"\n' "$(indirizzo "$(printf '%s' "$f" | sed 's/ /%20/g')")"; done | ftp -I --max-time 900 > "$T/teste" || return 1
  tr -d '\r' < "$T/teste" | sed -n 's/^[Cc]ontent-[Ll]ength: *\([0-9]*\).*/\1/p' > "$T/lette"
  cut -f2 "$1" | cmp -s - "$T/lette"
}
versione_online() { printf 'url = "%s"\noutput = "%s"\n' "$(indirizzo "$1")" "$T/v" | ftp --max-time 60 && tr -d '\r\n ' < "$T/v"; }
risponde() { curl -sS -o /dev/null -w '%{http_code}' --max-time 40 "$SITO$1" 2>/dev/null; }
# 0 = tutto bene, 1 = il gioco non risponde come deve, 2 = da qui il sito non si legge
sito_a_posto() {
  local via c guasto=0
  for via in /apps/nonna-ninetta/ /apps/nonna-ninetta/godot/; do
    c="$(risponde "$via")"
    [ "$c" = 302 ] && continue
    [ "$c" = 000 ] || [ -z "$c" ] && return 2
    dico "  $via risponde $c invece di 302"; guasto=1
  done
  return $guasto
}

rimetti() { # $1 = cartella della copia
  local c="$1"
  dico "Rimetto la versione di prima ($(cat "$c/versione" 2>/dev/null | cut -c1-8))…"
  (cd "$c/file" && find . -type f | sed 's#^\./##') | awk '{ print ($0 ~ /\.html$/ ? 2 : $0 ~ /\.(php|js)$/ ? 1 : 0) "\t" $0 }' | sort | cut -f2 > "$T/rimetti"
  manda "$T/rimetti" "$c/file" "$T/rimessi" || return 1
  togli "$c/aggiunti" || return 1
  printf 'upload-file = "%s"\nurl = "%s"\nupload-file = "%s"\nurl = "%s"\n' "$(tra "$c/radice.json")" "$(indirizzo "$REGISTRO")" "$(tra "$c/godot.json")" "$(indirizzo "godot/$REGISTRO")" | ftp --fail-early --max-time 300 || return 1
  rm -f "$DATI/in-corso"; touch "$c/rimessa"
}

# ---------- si comincia ----------
dico "Nonna Ninetta → $SITO"
if [ "$MODO" != --indietro ]; then
  [ -f "$GIOCO.tsv" ] && [ -d "$GIOCO" ] || fine "Accanto a questo comando manca la cartella «gioco» con la versione da pubblicare."
  awk -F'\t' '{ print $1 "  " $3 }' "$GIOCO.tsv" > "$T/impronte"
  if command -v shasum >/dev/null 2>&1; then (cd "$GIOCO" && shasum -a 256 -c "$T/impronte" >/dev/null 2>&1); else (cd "$GIOCO" && sha256sum -c "$T/impronte" >/dev/null 2>&1); fi \
    || fine "La copia del gioco su questo Mac è rovinata o incompleta: riscaricala."
fi
riconosci_server
credenziali
entra

if [ "$MODO" = --indietro ]; then
  COPIA=""; for c in "$DATI"/copie/*/; do [ -f "$c/completa" ] && [ ! -f "$c/rimessa" ] && COPIA="${c%/}"; done
  [ -n "$COPIA" ] || fine "Non c'è nessuna versione di prima da rimettere."
  rimetti "$COPIA" || fine "Non ho finito di rimettere la versione di prima: rilancia lo stesso comando."
  sito_a_posto; [ $? -ne 1 ] || fine "I file di prima sono al loro posto, ma il sito non risponde come dovrebbe."
  dico; dico "✓ Online c'è di nuovo la versione di prima."; exit 0
fi

COPIA=""
if [ -f "$DATI/in-corso" ]; then # una pubblicazione di prima non era finita: la sua copia è quella buona
  COPIA="$(cat "$DATI/in-corso")"; [ -f "$COPIA/completa" ] || COPIA=""
fi
ONLINE="$T/online"; mkdir -p "$ONLINE"
if [ -n "$COPIA" ]; then cp "$COPIA/radice.json" "$COPIA/godot.json" "$COPIA/online.tsv" "$ONLINE/"; else leggi_registri "$ONLINE"; fi

# nuovi o cambiati, e quelli da togliere
awk -F'\t' 'NR == FNR { h[$3] = $1; next } h[$3] != $1' "$ONLINE/online.tsv" "$GIOCO.tsv" > "$T/cambiati.tsv"
awk -F'\t' 'NR == FNR { c[$3] = 1; next } !($3 in c) { print $3 }' "$GIOCO.tsv" "$ONLINE/online.tsv" > "$T/da-togliere"
QUANTI=$(wc -l < "$T/cambiati.tsv" | tr -d ' '); VIA=$(wc -l < "$T/da-togliere" | tr -d ' ')
PESO=$(awk -F'\t' '{ s += $2 } END { print s + 0 }' "$T/cambiati.tsv")
NUOVA="$(tr -d '\r\n ' < "$GIOCO/versione.txt")"
dico "Da caricare: $QUANTI file, $(in_mb "$PESO") MB. Da togliere perché non servono più: $VIA."
if [ "$QUANTI" -eq 0 ] && [ "$VIA" -eq 0 ]; then dico "✓ Questa versione è già online."; rm -f "$DATI/in-corso"; exit 0; fi
if [ "$MODO" = --prova ]; then
  cut -f3 "$T/cambiati.tsv" | head -15 | sed 's/^/  + /'; head -15 "$T/da-togliere" | sed 's/^/  - /'
  dico "Era una prova: non ho toccato niente."; exit 0
fi

RISPOSTA=""; read -r -p "Pubblico? Invio per sì, n per lasciare tutto com'è: " RISPOSTA
case "$RISPOSTA" in n|N|no|No|NO) dico "Va bene, non ho toccato niente."; exit 0;; esac
sito_a_posto > /dev/null; SITO_PRIMA=$?
if [ -z "$COPIA" ]; then
  COPIA="$DATI/copie/$(date +%Y-%m-%d-%H%M%S)"; mkdir -p "$COPIA/file"
  cp "$ONLINE"/* "$COPIA/"
  awk -F'\t' 'NR == FNR { c[$3] = 1; next } $3 in c { print $3 }' "$ONLINE/online.tsv" "$T/cambiati.tsv" | cat - "$T/da-togliere" | sort -u > "$COPIA/da-salvare"
  awk -F'\t' 'NR == FNR { c[$3] = 1; next } !($3 in c) { print $3 }' "$ONLINE/online.tsv" "$T/cambiati.tsv" > "$COPIA/aggiunti"
  dico "Prima salvo su questo Mac la versione online di adesso ($(wc -l < "$COPIA/da-salvare" | tr -d ' ') file)…"
  while IFS= read -r f; do printf 'url = "%s"\noutput = "%s"\n' "$(indirizzo "$(printf '%s' "$f" | sed 's/ /%20/g')")" "$(tra "$COPIA/file/$f")"; done < "$COPIA/da-salvare" > "$T/scarica"
  if ! ftp --create-dirs --fail-early --max-time 3600 < "$T/scarica"; then rm -rf "$COPIA"; fine "Non sono riuscito a salvare la versione di adesso ($(head -1 "$T/errore")). Online non è cambiato niente."; fi
  while IFS= read -r f; do [ -f "$COPIA/file/$f" ] || { rm -rf "$COPIA"; fine "Nella copia di sicurezza manca $f. Online non è cambiato niente."; }; done < "$COPIA/da-salvare"
  tr -d '\r\n ' < "$COPIA/file/versione.txt" > "$COPIA/versione" 2>/dev/null
  : > "$COPIA/mandati"; touch "$COPIA/completa"; printf '%s' "$COPIA" > "$DATI/in-corso"
else
  dico "Riprendo la pubblicazione che si era fermata."
  # se nel frattempo la versione da pubblicare è cambiata, si rimanda tutto e si aggiornano i file aggiunti
  [ "$(cat "$COPIA/nuova" 2>/dev/null)" = "$NUOVA" ] || : > "$COPIA/mandati"
  awk -F'\t' 'NR == FNR { c[$3] = 1; next } !($3 in c) { print $3 }' "$ONLINE/online.tsv" "$T/cambiati.tsv" | cat - "$COPIA/aggiunti" | sort -u > "$T/aggiunti" && cp "$T/aggiunti" "$COPIA/aggiunti"
  awk -F'\t' 'NR == FNR { c[$3] = 1; next } $3 in c { print $3 }' "$ONLINE/online.tsv" "$T/cambiati.tsv" | cat - "$T/da-togliere" | sort -u |
    while IFS= read -r f; do [ -f "$COPIA/file/$f" ] || printf '%s\n' "$f"; done > "$T/mancano"
  if [ -s "$T/mancano" ]; then
    while IFS= read -r f; do printf 'url = "%s"\noutput = "%s"\n' "$(indirizzo "$(printf '%s' "$f" | sed 's/ /%20/g')")" "$(tra "$COPIA/file/$f")"; done < "$T/mancano" | ftp --create-dirs --fail-early --max-time 3600 || fine "Non riesco a completare la copia di sicurezza: riprova."
  fi
fi
printf '%s' "$NUOVA" > "$COPIA/nuova"

dico "Carico la versione nuova…"
# prima i file grossi, poi il codice, per ultime le pagine: chi sta giocando non trova una pagina nuova con pezzi vecchi
cut -f3 "$T/cambiati.tsv" | awk '{ print ($0 ~ /versione\.txt$/ ? 3 : $0 ~ /\.html$/ ? 2 : $0 ~ /\.(php|js)$/ ? 1 : 0) "\t" $0 }' | sort | cut -f2 |
  awk 'NR == FNR { m[$0] = 1; next } !($0 in m)' "$COPIA/mandati" - > "$T/da-mandare"
[ -s "$COPIA/mandati" ] || cut -f3 "$T/cambiati.tsv" | awk '{ print ($0 ~ /versione\.txt$/ ? 3 : $0 ~ /\.html$/ ? 2 : $0 ~ /\.(php|js)$/ ? 1 : 0) "\t" $0 }' | sort | cut -f2 > "$T/da-mandare"
manda "$T/da-mandare" "$GIOCO" "$COPIA/mandati" || fine "Rilancia lo stesso comando: riparte da dove era arrivato. (Per lasciare online la versione di prima: bash pubblica.sh --indietro)"

dico "Controllo i file sul server…"
misure_giuste "$T/cambiati.tsv" || { : > "$COPIA/mandati"; fine "Alcuni file sul server non hanno la misura giusta. Rilancia lo stesso comando: li ricarico."; }
togli "$T/da-togliere" || fine "Non sono riuscito a togliere i file vecchi: rilancia lo stesso comando."
printf 'upload-file = "%s"\nurl = "%s"\nupload-file = "%s"\nurl = "%s"\n' "$(tra "$QUI/registro-radice.json")" "$(indirizzo "$REGISTRO")" "$(tra "$QUI/registro-godot.json")" "$(indirizzo "godot/$REGISTRO")" | ftp --fail-early --max-time 300 || fine "Manca solo il registro dei file: rilancia lo stesso comando."
[ "$(versione_online versione.txt)" = "$NUOVA" ] && [ "$(versione_online godot/versione.txt)" = "$NUOVA" ] || fine "Sul server non leggo la versione nuova: rilancia lo stesso comando."

sito_a_posto; case $? in
  1) [ "$SITO_PRIMA" -ne 1 ] || fine "I file sono al loro posto, ma il sito non risponde come dovrebbe. Era già così prima di pubblicare."
     dico "Il gioco non risponde come deve."; rimetti "$COPIA" || fine "Non sono riuscito a rimettere la versione di prima: lancia  bash pubblica.sh --indietro"
     fine "Ho rimesso online la versione di prima.";;
  2) dico "Da qui non riesco ad aprire $SITO: i file però sono al loro posto.";;
esac
rm -f "$DATI/in-corso"
# si tengono le ultime tre copie
ls -1d "$DATI"/copie/*/ 2>/dev/null | sort -r | tail -n +4 | while IFS= read -r c; do rm -rf "$c"; done
dico; dico "✓ Pubblicata la versione ${NUOVA:0:8}."
dico "Per tornare a quella di prima: bash \"$QUI/pubblica.sh\" --indietro"
