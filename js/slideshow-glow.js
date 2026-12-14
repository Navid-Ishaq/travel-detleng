(() => {
    function highlightSlideshow() {
        document.querySelectorAll("button").forEach(button => {
            if (button.textContent.trim() === "Slideshow") {
                button.classList.add("travel-slideshow-gold");
            }
        });
    }

    highlightSlideshow();

    new MutationObserver(highlightSlideshow).observe(
        document.body,
        { childList: true, subtree: true }
    );
})();
