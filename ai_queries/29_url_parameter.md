You are helping me with a project to generate thoroughly annotated online texts in Ancient Greek for readers. The project repository is up-to-date at: <https://github.com/Eumaeus/Dramaturg.jl/tree/main>.

Using scripts in `scripts/` we are generating static HTML editions of texts in `editions/`.

I would like to make it possible for users to link to a given page of a text by CTS-URN, even if the text's pages have been rebuilt using different parameters. So…

## Specifics

- `.../index.html` should accept a URL-request-parameter of a URN to a 