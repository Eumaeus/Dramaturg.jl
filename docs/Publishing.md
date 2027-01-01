# Publishing Dramaturg

The editions homepage is `editions/templates/homepage/index.html`. `scripts/generate_html_index.jl` copies that file to `editions/html/index.html` whenever a text index is generated.

## Local assemble

From the repository root:

```bash
./sync.sh
```

That builds `_site/` from:

- `editions/html/` — generated reader editions, CSS, JS, and the homepage
- `webapps/lsj-lexicon/` → `_site/lsj/`
- `webapps/pos-generator/` → `_site/pos-generator/`

It also builds a local preview root in `_preview/`:

- `_preview/dramaturg/` — copy of `_site/`
- `_preview/ot/` — `webapps/Oedipus2020/html/`

Preview:

```bash
python3 -m http.server 8080 --directory _preview
```

Then open `http://127.0.0.1:8080/dramaturg/`. The homepage legacy link goes to `/ot/pages/`.

`./sync.sh` does not upload. Generated HTML under `editions/html/` is gitignored except for a small Frogs sample, so assemble whatever texts you want to publish before running the script.

## Upload

```bash
./sync.sh --upload
```

This rsyncs `_site/` to the same staging directory the old script used:

```text
cblackwell@folio3.furman.edu:~/dramaturg/
```

Override the destination with `DRAMATURG_REMOTE_HOST` and `DRAMATURG_REMOTE_DIR` if needed. The upload does not use `--delete`, matching the previous `sync.sh`. It also does not copy files into Apache. A script on the server, which is not in this repository, still has to publish the staging directory.

The 2020 Oedipus site is not included in `_site/` and is not uploaded by `./sync.sh --upload`.

## Observed public layout

These URLs were checked on the public server while writing this note:

| Public URL | Role |
| --- | --- |
| `https://folio3.furman.edu/dramaturg/` | Current Dramaturg editions homepage |
| `https://folio3.furman.edu/lsj/` | LSJ lexicon used by reader pages (`lsj_url` in the configs) |
| `https://folio3.furman.edu/ot/pages/` | Chosen public URL for the 2020 Oedipus edition; currently 404 |
| `https://folio3.furman.edu/` | Folio homepage, with separate links for Dramaturg, LSJ, and other tools |

The previous local upload was only:

```bash
rsync ... editions/html/ cblackwell@folio3.furman.edu:~/dramaturg/
```

## Expected layout for this pipeline

The Dramaturg homepage and texts stay together. The 2020 Oedipus site is published separately.

```text
~/dramaturg/                  staging copy of _site/
  index.html
  css/  js/
  Homer/  Aristophanes/  ...  generated editions
  Textbooks/HQ_Sentences/
  lsj/                        lexicon app
  pos-generator/
```

The 2020 Oedipus files live in `webapps/Oedipus2020/html/`. That directory is the site root for the legacy edition: CSS and JS sit beside `pages/`, and the public entry is `/ot/pages/`. Publish those files so they appear at `/ot/`, not under `/dramaturg/`. The server-side staging path for `/ot/` is not in this repository.

If the server copy script still publishes `~/dramaturg/` to `/dramaturg/`, the homepage links become:

- texts: `/dramaturg/Homer/Iliad/` and the other edition paths
- legacy Oedipus: `/ot/pages/`
- lexicon: `/dramaturg/lsj/`
- POS generator: `/dramaturg/pos-generator/`

Reader pages still point at `https://folio3.furman.edu/lsj/`. Leave that sibling path in place unless you also change every config and regenerate the editions.

## Questions before a real upload

1. Does the server copy script still publish `~/dramaturg/` to `/dramaturg/`?
2. Should the homepage lexicon live at `/dramaturg/lsj/`, or should `/lsj/` remain the only public lexicon URL?
3. Should `webapps/lsj-lexicon/` replace the files currently served at `/lsj/`?
4. May a later upload use `rsync --delete`? The current scripts do not.
