// Plot Twist popup: show the exact target that will be stored, capture
// a visible-tab screenshot when Safari allows it, and hand everything to
// the native handler, which writes into the shared App Group library.
(function () {
  "use strict";

  var titleEl = document.getElementById("title");
  var urlEl = document.getElementById("url");
  var saveBtn = document.getElementById("save");
  var statusEl = document.getElementById("status");
  var info = null;

  function setStatus(text, kind) {
    statusEl.textContent = text || "";
    statusEl.className = "status" + (kind ? " " + kind : "");
  }

  async function activeTab() {
    var tabs = await browser.tabs.query({ active: true, currentWindow: true });
    return tabs && tabs[0];
  }

  async function loadPageInfo() {
    try {
      var tab = await activeTab();
      if (!tab || !tab.url || !/^https?:/.test(tab.url)) {
        titleEl.textContent = "This page can't be saved.";
        urlEl.textContent = "";
        return;
      }
      // Ask the content script for DOM-resolved info; fall back to the
      // tab's own URL/title if the content script isn't reachable.
      try {
        info = await browser.tabs.sendMessage(tab.id, { action: "pageInfo" });
      } catch (e) {
        info = null;
      }
      if (!info || !info.url) {
        info = { url: tab.url, title: tab.title || "", previewImageURL: null };
      }
      titleEl.textContent = info.title || info.url;
      urlEl.textContent = info.url;
      saveBtn.disabled = false;
    } catch (e) {
      titleEl.textContent = "Couldn't read this page.";
      setStatus(String(e), "error");
    }
  }

  async function captureScreenshot() {
    // Best-effort: captureVisibleTab support varies by Safari version.
    // A failed capture still saves the link + og:image preview.
    try {
      var dataUrl = await browser.tabs.captureVisibleTab(null, { format: "png" });
      if (dataUrl && dataUrl.indexOf("base64,") !== -1) {
        return dataUrl.split("base64,")[1];
      }
    } catch (e) { /* fall through */ }
    return null;
  }

  saveBtn.addEventListener("click", async function () {
    if (!info) return;
    saveBtn.disabled = true;
    setStatus("Saving…");
    try {
      var imageDataBase64 = await captureScreenshot();
      var reply = await browser.runtime.sendNativeMessage("com.plottwist.app", {
        action: "save",
        url: info.url,
        title: info.title || "",
        previewImageURL: info.previewImageURL || null,
        imageDataBase64: imageDataBase64
      });
      if (reply && reply.ok) {
        if (reply.remainingFreeSaves === -1) {
          setStatus("Saved to Plot Twist.", "ok");
        } else if (reply.remainingFreeSaves === 0) {
          setStatus("Saved — that was your last free save.", "ok");
        } else {
          setStatus("Saved. " + reply.remainingFreeSaves + " free saves left.", "ok");
        }
      } else {
        setStatus((reply && reply.message) || "Save failed.", "error");
        saveBtn.disabled = false;
      }
    } catch (e) {
      setStatus("Save failed: " + e, "error");
      saveBtn.disabled = false;
    }
  });

  loadPageInfo();
})();
