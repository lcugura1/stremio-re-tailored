# Stremio Re-Tailored: desktop postava

Ova mapa spaja prilagođeno sučelje (fork `stremio-web`) sa službenom desktop
aplikacijom **Stremio 5** i pakira ga za prijatelje. Ovdje je opisano kako je sve
složeno i zašto, te plan za **macOS verziju**, koja još ne postoji.

## Repozitorij

| | |
|---|---|
| `origin` | https://github.com/lcugura1/stremio-re-tailored (fork) |
| `upstream` | https://github.com/Stremio/stremio-web |
| Grana s izmjenama | `re-tailored` |
| `development` | čista kopija upstreama |

Povlačenje novih Stremio verzija: `git fetch upstream && git merge upstream/development`.

## Razvoj

- Node 22 i **pnpm 11.8** preko `npx --yes pnpm@11.8.0 …`. Corepack je na Windowsu
  pucao (EXDEV), a globalni pnpm je stariji.
- `npx --yes pnpm@11.8.0 install`
- Razvojni server koristi lokalnu, git-ignoriranu datoteku `webpack.local.js`
  (dodana u `.git/info/exclude`). Na novom računalu je treba ponovno napraviti:

  ```js
  // Local-only dev config: plain HTTP, live reload, only on this machine
  // (upstream listens on 0.0.0.0, which exposes it to the local network).
  const base = require('./webpack.config.js');

  module.exports = (env, argv) => {
      const config = base(env, argv);
      config.devServer = { ...config.devServer, host: '127.0.0.1', server: 'http', liveReload: true };
      return config;
  };
  ```

  Pokretanje: `npx --yes pnpm@11.8.0 exec webpack serve --mode development --config webpack.local.js`
  → http://localhost:8080. Upstream server je HTTPS sa samopotpisanim certifikatom.
- Provjere: `npx --yes pnpm@11.8.0 exec eslint <datoteke>` i
  `npx --yes pnpm@11.8.0 exec tsc --noEmit -p tsconfig.json`. Upstream već ima
  **42 TypeScript greške**, pa je cilj da broj ne raste.
- Produkcijski build: `npx --yes pnpm@11.8.0 run build` → `build/`. Skripte i
  stilovi su u mapi nazvanoj po **trenutnom commitu** i poslužuju se kao
  nepromjenjivi (`immutable`). Zato **prvo commitaj, pa onda radi build**, inače
  preglednik može zadržati staru kopiju pod istim imenom.

## Kako desktop aplikacija dobiva ovo sučelje

1. **Stremio 5** (Windows: `stremio-shell-ng.exe`, WebView2) prima `--webui-url=<adresa>`
   i učitava sučelje s te adrese. `stremio-web` s prozorom razgovara preko
   `chrome.webview`. Stara Qt veza (Stremio 4) je u kodu isključena, pa
   **Stremio 4 nije podržan**.
2. **`serve.js`** (port **11480**, samo `127.0.0.1`, samo ugrađeni Node moduli) radi ovo:
   - poslužuje `build/`;
   - prosljeđuje `/server/*` streaming serveru na `127.0.0.1:11470`, a sve što nije
     datoteka sučelja (preusmjeravanja i HLS putanje koje server vraća) također ide serveru;
   - **zašto:** streaming server šalje CORS samo za Stremiove domene
     (`*.strem.io`, `*.stremio.com`, `stremio.github.io`…). Uvjet je u
     `server.js` Stremio instalacije. Kroz prosljeđivanje sučelje i server dijele
     adresu, pa CORS nije potreban. **`NO_CORS=1` namjerno ne koristimo**: otvorio
     bi server svim web stranicama;
   - sažima `//` na početku putanje. Sučelje spaja `…/server/` + `/<infoHash>/<idx>`,
     a server na `//…` vraća 404, pa reprodukcija bez toga ne radi;
   - `Location` zaglavlja koja počinju s `/` dobivaju prefiks `/server`;
   - **sigurnost:** prihvaća samo `Host: 127.0.0.1:11480` ili `localhost:11480`
     (zaštita od DNS rebindinga), ne poslužuje ništa izvan `build/` i ne šalje CORS
     zaglavlja. Svi proslijeđeni odgovori dobivaju `Content-Security-Policy: sandbox`
     i `nosniff`. Razlog je da server ima rute koje dohvaćaju tuđi sadržaj, a ovdje
     dijeli adresu sa spremljenom prijavom;
   - umjesto Stremiovog service workera vraća **gasilicu** koja obriše cache, odjavi se
     i osvježi stranice koje je stari worker kontrolirao. Bez toga desktop
     aplikacija prikazuje stari build;
   - zapisnik zahtjeva (metoda, putanja, status) piše samo ako je postavljen
     `STREMIO_UI_LOG=<datoteka>`.
3. **`start-stremio.ps1`** pokreće `serve.js` Stremiovim Nodeom (`stremio-runtime.exe`)
   ako već ne radi, pa otvara Stremio s
   `--webui-url=http://127.0.0.1:11480/#/?streamingServerUrl=http%3A%2F%2F127.0.0.1%3A11480%2Fserver%2F`.
   Sučelje loopback `streamingServerUrl` iz adrese primijeni samo
   (`src/App/SearchParamsHandler.js`).
4. Postavke i prijava spremaju se **po adresi sučelja** („Saved in this browser”),
   pa **port 11480 mora ostati isti**, inače se treba ponovno prijaviti.

TV i mobilne aplikacije su izvorne (Kotlin, Swift) i ne koriste ovo sučelje.

## Paket za prijatelje (Windows)

- `package.ps1 -Version X.Y.Z` → `dist/stremio-re-tailored-X.Y.Z.zip`, bez source mapa.
  Putanje u zipu su s `/`, jer `Compress-Archive` piše `\`.
- U zipu su: `build/`, `desktop/{serve.js,start-stremio.ps1,install.ps1}`,
  `Instaliraj.cmd` i `PROCITAJ.txt` (iz `package/`, samo ASCII, jer
  PowerShell 5.1 čita datoteke bez BOM-a kao ANSI).
- `install.ps1`:
  - provjeri da je instaliran Stremio 5;
  - ugasi postojeći poslužitelj na 11480, ali samo ako je to `stremio-runtime` ili `node`;
  - zamijeni samo mapu koja je prethodna instalacija (`desktop\serve.js`);
  - kopira u `%LOCALAPPDATA%\StremioReTailored`, napravi `Unblock-File` i prečac
    „Stremio Re-Tailored”.

  Parametri `-InstallDir`, `-ShortcutDir` i `-Port` služe za testiranje u
  privremenoj mapi.
- Release:
  ```
  gh release create re-tailored-vX.Y.Z dist/stremio-re-tailored-X.Y.Z.zip \
      -R lcugura1/stremio-re-tailored --target re-tailored \
      --title "Stremio Re-Tailored X.Y.Z" --notes-file <bilješke.md>
  ```
  Bilješke su na hrvatskom. **Torrentio se ne spominje u javnim materijalima.**

## Plan: macOS verzija (još nije napravljena ni testirana)

Sučelje i `serve.js` rade i na Macu. Treba napraviti pokretač, instalaciju i
paket, i sve isprobati na pravom Macu.

1. **Pronađi Stremio 5 za macOS.** Vjerojatno `/Applications/Stremio.app`.
   - Provjeri ime izvršne datoteke u `Contents/MacOS/`.
   - Provjeri prima li `--webui-url`, npr.
     `open -a Stremio --args --webui-url=http://127.0.0.1:11480/`. U Stremiovom
     GitHub issueu (stremio-web #1512) taj parametar se predlaže upravo za Mac
     aplikaciju 5.1.x.
   - Mac aplikacija možda sučelje učitava preko `http://localhost:11470/proxy/d=…`.
     To ne mijenja našu postavu.
2. **Node za `serve.js`.** Na Windowsu koristimo Stremiov `stremio-runtime.exe`.
   Na Macu provjeri nosi li aplikacija svoj Node:
   `find /Applications/Stremio.app -iname '*node*' -o -iname '*runtime*'`.
   Ako ne nosi, prijatelji trebaju instalirati Node (`brew install node`), ili treba
   naći drugo rješenje.
3. **Pokretač** `desktop/start-stremio.command` (bash/zsh), ista logika kao
   `start-stremio.ps1`:
   - ako nitko ne sluša na 11480 (`lsof -iTCP:11480 -sTCP:LISTEN`), pokreni
     `serve.js` u pozadini (`nohup … &`) i pričekaj da odgovori;
   - otvori Stremio s istim `--webui-url` (uključujući `streamingServerUrl`);
   - streaming server je na Macu također `127.0.0.1:11470` (provjeri).
4. **Instalacija** `desktop/install.command` (+ upute):
   - kopiraj u `~/Library/Application Support/StremioReTailored`;
   - makni karantenu: `xattr -dr com.apple.quarantine <mapa>`;
   - napravi nešto za pokretanje: `.command` na Desktopu ili mali `.app` preko
     Automatora / `osacompile` s ikonom.
   - Gatekeeper će blokirati nepotpisanu skriptu s interneta, pa prvo pokretanje
     ide preko desni klik → *Open*. To treba napisati u upute.
5. **Izgled u WebKitu.** Sučelje koristi `color-mix`, `:has`, `backdrop-filter`,
   `scale`/`translate` kao zasebna svojstva i `CompressionStream`. Provjeri glavne
   ekrane: početnu, pop-up detalja, player i panel s epizodama.
6. **Paket** `stremio-re-tailored-mac-X.Y.Z.zip`, zaseban od Windows paketa, s
   uputama na hrvatskom. Objavi ga prvo kao **pre-release**, dok ga netko ne isproba.
7. **Bez `NO_CORS`** ni bilo kakvog slabljenja zaštite streaming servera. Sve ide
   kroz isti `serve.js`.

## Korisni trikovi za testiranje

- Player bez addona: otvori sučelje u pregledniku i u konzoli sastavi poveznicu
  na MP4. Sadržaj je zlib-komprimirani JSON streama u base64:
  ```js
  const json = JSON.stringify({ url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4', name: 'Test', description: '' });
  const buf = new Uint8Array(await new Response(new Blob([json]).stream().pipeThrough(new CompressionStream('deflate'))).arrayBuffer());
  location.hash = '#/player/' + encodeURIComponent(btoa(String.fromCharCode(...buf)));
  ```
- Kao gost se ne vide sve postavke (npr. *Settings → Content* je vidljiv tek nakon prijave).
