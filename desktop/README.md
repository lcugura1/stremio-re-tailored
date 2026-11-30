# Stremio Re-Tailored: desktop postava

Ova mapa spaja prilagođeno sučelje (fork `stremio-web`) sa službenom desktop
aplikacijom **Stremio 5** za Windows i macOS i pakira ga za prijatelje. Ovdje je
opisano kako je sve složeno i zašto.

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

1. **Stremio 5** (Windows: `stremio-shell-ng.exe`, WebView2; macOS: `Stremio.app`,
   WKWebView) prima `--webui-url=<adresa>` i učitava sučelje s te adrese.
   `stremio-web` s prozorom razgovara preko `chrome.webview`. Mac aplikacija tu
   vezu sama ubaci u stranicu, preko wryjevog `window.ipc`. Stara Qt veza (Stremio 4) je u kodu isključena, pa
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
3. **`start-stremio.ps1`** (Mac: `start-stremio.sh`) pokreće `serve.js` Stremiovim
   Nodeom (`stremio-runtime.exe`, na Macu `Stremio.app/Contents/MacOS/node`)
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

## Paket za prijatelje (macOS)

- `desktop/package.sh X.Y.Z` → `dist/stremio-re-tailored-mac-X.Y.Z.zip`, bez source
  mapa. Upozori ako build nije od trenutnog commita.
- U zipu su: `build/`, `desktop/{serve.js,start-stremio.sh,install.sh}`,
  `Instaliraj.command` i `PROCITAJ.txt` (iz `package/mac/`, samo ASCII, kao i za
  Windows). `zip` čuva izvršna prava, a Archive Utility ih vraća.
- `install.sh` (`Instaliraj.command` ga pokrene s `--reveal`):
  - provjeri da je instaliran Stremio 5 (`com.westbridge.stremio5-mac`, s
    `Contents/MacOS/node`), u `/Applications`, `~/Applications` ili preko Spotlighta;
  - ugasi postojeći poslužitelj na 11480, ali samo ako je to `node … serve.js`;
  - zamijeni samo mapu ili aplikaciju koja je prethodna instalacija
    (`desktop/serve.js`, odnosno naš bundle ID);
  - kopira u `~/Library/Application Support/StremioReTailored` i makne karantenu;
  - napravi `~/Applications/Stremio Re-Tailored.app`: bash skripta koja pokrene
    `start-stremio.sh`, sa Stremiovom ikonom i `LSUIElement` (bez ikone u Docku).
    Nastaje na samom Macu, pa je Gatekeeper ne provjerava. `~/Applications` umjesto
    Desktopa jer Terminal za Desktop traži dopuštenje.

  Opcije `--install-dir`, `--app-dir` i `--port` služe za testiranje u privremenoj mapi.
- `start-stremio.sh` je isti kao `start-stremio.ps1`, uz jednu razliku: Stremio dok
  radi ignorira nove argumente. Ako je već otvoren s našim `--webui-url`, samo ga
  prikaže. Ako je otvoren sa službenim sučeljem, pita smije li ga zatvoriti
  (`quit app id "com.westbridge.stremio5-mac"`), pa ga otvori s našim. Greške
  prikazuje dijalogom, jer radi bez Terminala.
- Gatekeeper blokira nepotpisani `Instaliraj.command` iz zipa. Na macOS-u 15+ desni
  klik → *Open* više ne zaobilazi provjeru: ide se u System Settings → Privacy &
  Security → *Open Anyway*. Upute to opisuju, uz rezervu `bash <povuci datoteku>` u
  Terminalu.
- Release: isto kao za Windows, s oznakom `re-tailored-mac-vX.Y.Z` i `--latest=false`,
  da „Latest” ostane na Windows paketu. Nove promjene u Mac dijelu prvo objavi kao
  **pre-release** (`--prerelease`) dok ih netko ne isproba na svom Macu.

### Što je utvrđeno na Macu (Stremio 5.1.28, Apple Silicon, macOS 26)

- `/Applications/Stremio.app`, izvršna datoteka `Contents/MacOS/Stremio` (Rust, wry,
  WKWebView). Opcije: `--webui-url`, `--server-url`, `--start-hidden`, `--hide-splash`.
- Nosi svoj Node **16.20.2** (`Contents/MacOS/node`) i `server.js`; `serve.js` radi
  s njim. Streaming server je i ovdje na `127.0.0.1:11470`.
- **Mac aplikacija sama pokreće streaming server s `NO_CORS=1`** (Windows to ne radi).
  To je Stremiova odluka, nije naša; mi i dalje idemo kroz `/server/` i ništa ne
  mijenjamo na serveru. Zato `PROCITAJ.txt` za Mac ne tvrdi da je server „zaštićen”.
- Aplikacija na adresi sučelja dohvaća `/<SERVER_IPC_KEY>/downloader/getAll`, bez
  `/server/`. `serve.js` to već prosljeđuje serveru jer nije datoteka sučelja.
- Podaci WebKita (prijava, postavke) su u
  `~/Library/WebKit/com.westbridge.stremio5-mac`, po adresi sučelja.
- WKWebView u običnoj aplikaciji ne podržava service workere, pa gasilica tu ništa ne
  radi, a ni ne smeta.
- Izgled u WebKitu provjeren `webkit-snapshot.swift` (početna, Discover, pop-up
  detalja, player): sve se iscrtava kao u Chromiumu.

- Reprodukcija u Mac aplikaciji (mpv kroz `/server/`) isprobana je na pravom filmu
  i radi.

**Još nije isprobano:** panel s epizodama u playeru, Intel Mac i starije verzije
macOS-a, te Gatekeeper na Macu koji zip stvarno preuzme iz preglednika.

## Korisni trikovi za testiranje

- Player bez addona: otvori sučelje u pregledniku i u konzoli sastavi poveznicu
  na MP4. Sadržaj je zlib-komprimirani JSON streama u base64:
  ```js
  const json = JSON.stringify({ url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4', name: 'Test', description: '' });
  const buf = new Uint8Array(await new Response(new Blob([json]).stream().pipeThrough(new CompressionStream('deflate'))).arrayBuffer());
  location.hash = '#/player/' + encodeURIComponent(btoa(String.fromCharCode(...buf)));
  ```
- Kao gost se ne vide sve postavke (npr. *Settings → Content* je vidljiv tek nakon prijave).
- Izgled u WebKitu bez dopuštenja za snimanje zaslona:
  `swift desktop/webkit-snapshot.swift <mapa> 'http://127.0.0.1:11480/#/' pocetna`.
  Prozor je izvan ekrana, pa ga WebKit smatra skrivenim i ne pokreće CSS animacije;
  skripta ih zato dovrši prije snimke. Inače redovi na početnoj ostaju prozirni.
