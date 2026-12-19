You are helping me with a project to generate thoroughly annotated online texts in Ancient Greek for readers. The project repository is up-to-date at: <https://github.com/Eumaeus/Dramaturg.jl/tree/main>.

Using scripts in `scripts/` we are generating static HTML editions of texts in `editions/`.

I would like to make it possible for users to link to a given page of a text by CTS-URN, even if the text's pages have been rebuilt using different parameters. So…

To make this work, we should refer to my latest CITE Architecture API, which is still a work-in-progress, but the important parts for this are complete: <https://github.com/Eumaeus/cite-architecture.js>

## Specifics

- `.../index.html` should accept a URL-request-parameter of a URN to a text.
- Somewhere in the `/editions/` heirarchy, there will have to be an index file, generated at build-time. 
	- Since currently, texts are rebuilt one-at-a-time, I'm not sure how this index file will work.
- This will require adding code to `editions/html/js/interactive.js`. There is well-tested code at <https://github.com/Eumaeus/cite-architecture.js>.
- The CTS-URN can be at the work-level.
- Because the HTML pages are "chunked", if the CTS-URN passed in is a range-urn, it should deliver whatever chunk contains the first element of the range.

