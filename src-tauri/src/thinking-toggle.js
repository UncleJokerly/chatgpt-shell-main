(() => {
  if (window !== window.top || location.origin !== "https://chatgpt.com") {
    return;
  }

  const matchMedia = window.matchMedia.bind(window);
  const thinkingLayoutQuery = "(width < 640px), (pointer: coarse)";

  // Keep ChatGPT's native Think toggle at desktop widths below 640px, too.
  // Preserve its coarse-pointer layout and let the site decide which accounts see the toggle.
  window.matchMedia = (query) =>
    matchMedia(query === thinkingLayoutQuery ? "(pointer: coarse)" : query);
})();
