// Runs before the page is painted: with JavaScript the app is on its way, so the static
// text shrinks to a loading screen (see the `.js` rules in index.html). Without JavaScript,
// and for crawlers that do not run it, the whole text stays readable.
document.documentElement.classList.add('js');
