// Plot Twist background script. Kept intentionally minimal: the popup
// does the capture flow; this exists so the extension has a background
// context for future context-menu ("Save link target") support.
browser.runtime.onInstalled.addListener(function () {
  // No-op for v1.
});
