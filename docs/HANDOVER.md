# Handover: history, decisions and open items

This file is for the app's new owner and their Claude. **`CLAUDE.md` holds the rules** (how the app works, what must never break, how to work on it); Claude reads it on its own at the start of every session. This file holds what `CLAUDE.md` doesn't: why things are the way they are, what has been tried, and what is still open. It was written at the handover in December 2026, from the previous owner's sessions with Claude.

A good first message to Claude after the handover:

> Read CLAUDE.md and docs/HANDOVER.md. I'm the new owner. Summarize how the app and the update workflow work, then check that the "Update line card" workflow's last runs are green.

## 1. What exists today

- **The app**: an offline-first web app (PWA) for iPad and Mac. Block diagrams (RF, Digital, Power), parts tables, datasheets inside the app, Send datasheet by email, Shortlist, NPI carousel, search, sort and filter. Live on Cloudflare Pages from `main`; `dev` is the test copy at its own address.
- **The data**: the Google Sheet ("linecard-parts"), one tab per product type. The "Update line card" GitHub workflow reads it every 2 hours, downloads changed datasheets, uploads them to the datasheet site (`rf-datasheets.pages.dev`) and commits the new `public/linecard.json` to `main`.
- **Manufacturers loaded so far**, each with a catalog tool under `tools/` (details in `CLAUDE.md`, "Data source of truth"): Marki Microwave, pSemi, Teledyne Micropac, Teledyne HiRel, Teledyne e2v, JFW Industries, UMS, eliteRF, Nuvotronics, MicroPower Direct. Microprocessors, Memory and Image Sensors are typed into the Sheet by hand.
- **Monthly scan**: the "Scan manufacturers" workflow runs the catalog tools on the 3rd of each month and lists products that aren't on the line card yet under Settings > "New on manufacturers' sites". Nothing is added on its own; parts are added in the Sheet.

## 2. Decisions and the reasons behind them

| Decision | Why |
|---|---|
| Datasheets on a separate Cloudflare Pages project, not in git or R2 | Free, no payment card, no domain needed. Limits: 20,000 files and 25 MiB per file. Move to R2 if the line card outgrows that. |
| Datasheet files named by their SHA-256 fingerprint | A file never changes under the same name, so cached copies never go stale and updates are found by comparing fingerprints. |
| Two caches: a small app cache and a separate datasheet cache | The app installs reliably (a few MB); 1.5 GB of PDFs is downloaded by the app's download manager, which can resume and retry. |
| The app asks before downloading datasheet updates | The rep is often on weak or metered connections and in secure buildings. Nothing downloads without a tap. |
| The Google Sheet is the source of truth | The rep can edit it like any spreadsheet; no editing inside the app. The CSVs and `linecard.json` are generated, never edited by hand. |
| Catalog tools are run by hand, then the Sheet takes over | A manufacturer's website is read once to load its line; later changes are made in the Sheet. The monthly scan only reports. |
| Sites with a bot check are never fetched | Teledyne e2v and Networks International Corporation (nickc.com) answer scripts with a Cloudflare bot check. Getting around it goes against the site owner's wishes, so their data comes from pages saved in a normal browser (`data/saved-pages/`) or is typed in, and their datasheets are hosted on Google Drive links in the Sheet. |
| Polite request rates for every website | One request at a time per website, 2 to 10 s apart, following each site's robots.txt. |
| Mouser only fills blank datasheet links | The Sheet always wins; a Mouser result is used only when manufacturer and part number match exactly. |
| `main` is production, `dev` is testing | Pushing to `main` changes the rep's live app, so work is tried on `dev` first and released with `tools/release-to-main.sh`. |
| No UI framework | Fewer moving parts to maintain; plain JS modules, CSS and SVG. PDF.js is the only runtime library. |
| The intro "nuke" demo was removed (Dec 2026) | It was a dev-only experiment; the plain logo intro plays everywhere. |

## 3. Accounts and the handover

The project lives in four places. At handover each one moves to the new owner:

| Piece | Handover method | Status to check |
|---|---|---|
| GitHub repo | GitHub "Transfer ownership" (accepted by email within a day) | All branches and workflows move with it |
| Cloudflare: the app project and `rf-datasheets` | The new owner was added as Super Administrator of the existing Cloudflare account, so both web addresses stay the same and the installed iPad app keeps working. The previous owner then leaves the account. | The app project's GitHub connection points at the new owner's repo (Settings > Builds). Production branch `main`, preview branch `dev`. |
| Google Sheet | Google "Transfer ownership" | The link stays the same, so the `GOOGLE_SHEET_URL` secret keeps working |
| Datasheets hosted on Google Drive (e2v) | Transfer ownership of those files too | If the old owner deletes them, their links break |

GitHub secrets used by the workflows (repo Settings > Secrets and variables > Actions):

- `CLOUDFLARE_API_TOKEN`: an **account-owned** token (Cloudflare: Manage Account > Account API Tokens) with one permission, Account > Cloudflare Pages > Edit. Account-owned tokens keep working when people join or leave the account.
- `CLOUDFLARE_ACCOUNT_ID`: the 32-character ID in the dashboard's address bar.
- `GOOGLE_SHEET_URL`: the Sheet's link.
- `MOUSER_API_KEY` (optional): the new owner's own Mouser Search API key.

Cloudflare Pages build settings for the app project: framework preset None, build command `npm run build`, output directory `dist`, no environment variables. Never set `VITE_DATASHEET_BASE` there; it is only for the automated tests.

## 4. Setting up Claude for this repo

- Connect GitHub to the new Claude account and start sessions on this repo. `CLAUDE.md` comes with the code.
- `CLAUDE.md`'s "How to work with me" is written by the previous owner in the first person. Rewrite it to say how you want to work.
- Cloud sessions can only reach websites on the environment's allowed hosts. The catalog tools and the monthly scan need these, so add them to the Claude environment for this repo:
  `markimicrowave.com`, `www.markimicrowave.com`, `shop.markimicrowave.com`, `www.psemi.com`, `psemi.com`, `www.micropac.com`, `micropac.com`, `www.teledyne-ade.com`, `teledyne-ade.com`, `www.tdehirel.com`, `tdehirel.com`, `www.jfwindustries.com`, `jfwindustries.com`, `www.ums-rf.com`, `ums-rf.com`, `www.eliterf.com`, `eliterf.com`, `eliterfllc.com`, `www.eliterfllc.com`, `nuvotronics.com`, `www.nuvotronics.com`, `micropowerdirect.com`, `www.micropowerdirect.com`, `rf-datasheets.pages.dev`, `developers.cloudflare.com`, `cdn.playwright.dev`.
  The GitHub workflows run on GitHub's machines and need none of this.
- A setup script for the environment that installs everything the tests need:

  ```bash
  if [ -d REProduct ]; then
    cd REProduct
    npm ci
    pip install -r tools/requirements.txt
    npx playwright install webkit
    npx playwright install-deps webkit
  fi
  ```

## 5. Open items and ideas not built

- **Apple device check** (`CLAUDE.md`): it must pass on a real iPad before the rep relies on the app. It is not recorded here as done.
- **Networks International Corporation**: requested but not added. Their site has a bot check (see section 2). Two ways: save their product pages in Safari (File > Save As > Web Archive) or Chrome (Save as > Webpage, Single File) and have Claude write a reader for them like `tools/e2v/e2v_catalog.py`; or type the parts into the Filters and Diplexers and Multiplexers tabs. Either way, their datasheets need Google Drive links to be available offline.
- **OneDrive copy of the datasheets** (idea): keep Cloudflare for the app, and add a workflow step that also copies each PDF into a shared OneDrive or SharePoint folder with readable names (`Manufacturer/Product type/Part.pdf`), for people to browse outside the app. It needs a Microsoft app registration and its key as a GitHub secret. Making OneDrive the app's download source was rejected: browser security rules (CORS), a Microsoft sign-in inside the app, and random file links would all work against offline use.
- **Productizing for other reps** (idea): make the app work for any rep firm and any part of electronics (for example IP&E). The main steps worked out: move firm-specific things (diagrams, brand, email text, datasheet address, bot-check hosts) into config; a `firms/<firm>/` folder per firm in one repo, each with its own Cloudflare project and secrets; per-industry starter templates; a series level in the data model; split `linecard.json` per product type for large line cards. Watch GitHub Actions minutes, about 500 Cloudflare builds a month, and 20,000 files per Pages site. Nothing has been built.

## 6. Where to look when something breaks

- **The app didn't update after a push**: each push to GitHub should get a "Cloudflare Pages" check within a minute. No check means Cloudflare missed it: check the project's GitHub connection in Cloudflare and the Cloudflare app in GitHub's installed apps. The installed app shows new versions only after tapping Reload on its update bar.
- **Parts didn't change after editing the Sheet**: open the app's Settings > Parts sheet. Import problems are listed there by tab and row, and nothing is published until they're fixed.
- **A datasheet is missing**: the "Update line card" run's summary lists failed downloads; the previous copy is always kept. Sites that block scripts need a Google Drive link in the Sheet.
- **The workflow failed**: GitHub > Actions > the failed run's log. A Cloudflare error usually means the API token or account ID secret is wrong or expired.
