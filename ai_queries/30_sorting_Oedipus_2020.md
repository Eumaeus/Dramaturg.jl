You are helping me with a project to generate thoroughly annotated online texts in Ancient Greek for readers. The project repository is up-to-date at: <https://github.com/Eumaeus/Dramaturg.jl/tree/main>.

I have added a legacy site to the repository: `webapps/Oedipus2020`. 

I would like your help, first, in updating the files in `webapps/Oedipus2020/html/pages`. 

These HTML files currently capture "short definitions" from the LSJ lexicon that were derived from a poorly conceived computational process. 

I have tried to improve these "short definitions" by capturing them in a stand-alone file, which I can edit to provide better information.

That file is in the repository at: `source-data/dictionaries/lsj_short_defs.tsv`

In the files at `webapps/Oedipus2020/html/pages`, the short-definitions are encoded in a `<span class="ot_lsj_def">…</span>`. The key is above in the HTML hierarchy, at the link, *e.g.* `<a href="http://folio2.furman.edu/lsj/?urn=urn:cite2:hmt:lsj:n61676" target="_blank">`.

Here's a full example. All word-tokens will be documented the same way.

~~~html
<p class="ot_lsj_link">
	<a href="http://folio2.furman.edu/lsj/?urn=urn:cite2:hmt:lsj:n61676" target="_blank"><span class="ot_lsj_lemma">λαιός</span><span class="ot_lsj_link_notice">link to full entry</span></a>
	<span class="ot_lsj_def">blue thrush, Petrocichla cyanus</span>
</p>
~~~

I would like to update the files with the current short-definitions in `source-data/dictionaries/lsj_short_defs.tsv`.

Ideally, I would like a script that I could run to re-update those definitions, should I make any edits to `source-data/dictionaries/lsj_short_defs.tsv`.

I would like that script to be saved in the `utilities` directory. Ideally, it would be a BASH script or a Julia script.

