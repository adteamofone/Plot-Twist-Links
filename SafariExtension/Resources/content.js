// Plot Twist content script.
//
// The whole product in one idea: read the link target from the live DOM,
// where the browser has already resolved pretty links, shorteners and
// redirect chains. location.href IS the exact destination — no guessing
// from a screenshot later.
(function () {
  "use strict";

  function metaContent(selector) {
    var el = document.querySelector(selector);
    return el ? el.getAttribute("content") : null;
  }

  function pageInfo() {
    // Canonical URL if the page declares one (often cleaner than the
    // address bar, which may carry tracking parameters) — but only if
    // it's on the same host, so we never store a different destination
    // than the page the user is looking at.
    var target = window.location.href;
    var canonical = document.querySelector('link[rel="canonical"]');
    if (canonical && canonical.href) {
      try {
        if (new URL(canonical.href).host === window.location.host) {
          target = canonical.href;
        }
      } catch (e) { /* keep location.href */ }
    }

    var preview = metaContent('meta[property="og:image"]')
      || metaContent('meta[name="twitter:image"]');

    return {
      url: target,
      title: document.title || "",
      previewImageURL: preview || null
    };
  }

  browser.runtime.onMessage.addListener(function (message) {
    if (message && message.action === "pageInfo") {
      return Promise.resolve(pageInfo());
    }
    return undefined;
  });
})();
