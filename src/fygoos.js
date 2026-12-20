// qBittorrent's Web UI takes window.parent for its own main window (its dialogs
// are frames of it). In a FygoOS window, the parent is FygoOS and the Web UI
// fails to start: make the main Web UI window its own parent. Its dialogs keep
// theirs. Loaded after the theme script, which reads the FygoOS theme first.
(function () {
  if (window.parent === window) return;
  var base = new URL("..", document.currentScript.src).pathname;
  var parentPath = null;
  try { parentPath = window.parent.location.pathname; } catch (e) {}
  if (parentPath !== null && parentPath.indexOf(base) === 0) return;
  try {
    Object.defineProperty(window, "parent", { value: window, configurable: true });
  } catch (e) {
    window.parent = window;
  }
})();
