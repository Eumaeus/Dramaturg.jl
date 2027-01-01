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
- `webapps/Oedipus2020/html/` → `_site/ot/`
- `webapps/pos-generator/` → `_site/pos-generator/`

Preview:

```bash
python3 -m http.server 8080 --directory _site
```

Then open `http://127.0.0.1:8080/`.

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

## Observed public layout

These URLs were checked on the public server while writing this note:

| Public URL | Role |
| --- | --- |
| `https://folio3.furman.edu/dramaturg/` | Current Dramaturg editions homepage |
| `https://folio3.furman.edu/lsj/` | LSJ lexicon used by reader pages (`lsj_url` in the configs) |
| `https://folio3.furman.edu/ot/pages/` | Older Oedipus URL recorded in `webapps/Oedipus2020/README.md`; currently 404 |
| `https://folio3.furman.edu/` | Folio homepage, with separate links for Dramaturg, LSJ, and other tools |

The previous local upload was only:

```bash
rsync ... editions/html/ cblackwell@folio3.furman.edu:~/dramaturg/
```

## Expected layout for this pipeline

The new homepage uses relative links, so the assembled tree should be published as one site:

```text
~/dramaturg/                  staging copy of _site/
  index.html
  css/  js/
  Homer/  Aristophanes/  ...  generated editions
  Textbooks/HQ_Sentences/
  lsj/                        lexicon app
  ot/pages/                   legacy Oedipus 2020
  pos-generator/
```

If the server copy script still publishes `~/dramaturg/` to `/dramaturg/`, the homepage links become:

- texts: `/dramaturg/Homer/Iliad/` and the other edition paths
- legacy Oedipus: `/dramaturg/ot/pages/`
- lexicon: `/dramaturg/lsj/`
- POS generator: `/dramaturg/pos-generator/`

Reader pages still point at `https://folio3.furman.edu/lsj/`. Leave that sibling path in place unless you also change every config and regenerate the editions.

## Questions before a real upload

1. Does the server copy script still publish `~/dramaturg/` to `/dramaturg/`?
2. Should the homepage lexicon live at `/dramaturg/lsj/`, or should `/lsj/` remain the only public lexicon URL?
3. Should the legacy Oedipus edition be restored at `/ot/pages/`, published at `/dramaturg/ot/pages/`, or both?
4. Should `webapps/lsj-lexicon/` replace the files currently served at `/lsj/`?
5. May a later upload use `rsync --delete`? The current scripts do not.
