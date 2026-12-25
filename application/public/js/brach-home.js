const gallery = document.querySelector("[data-brach-gallery]");
if (gallery) {
  const image = gallery.querySelector("figure img");
  const caption = gallery.querySelector("figcaption b");
  const counter = gallery.querySelector("[data-brach-counter]");
  const items = [...gallery.querySelectorAll("[data-brach-images] [data-src]")]
    .map(item => ({
      src: item.dataset.src,
      alt: item.dataset.alt,
      caption: item.dataset.caption
    }));
  let index = 0;

  const render = () => {
    const item = items[index];
    image.style.opacity = "0";
    window.setTimeout(() => {
      image.src = item.src;
      image.alt = item.alt;
      caption.textContent = item.caption;
      counter.textContent = `${String(index + 1).padStart(2, "0")} / ${String(items.length).padStart(2, "0")}`;
      image.style.opacity = "1";
    }, 180);
  };

  gallery.querySelector("[data-brach-prev]").addEventListener("click", () => {
    index = (index - 1 + items.length) % items.length;
    render();
  });
  gallery.querySelector("[data-brach-next]").addEventListener("click", () => {
    index = (index + 1) % items.length;
    render();
  });
}

const revealItems = document.querySelectorAll("[data-brach-reveal]");
if ("IntersectionObserver" in window && !window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
  const observer = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      entry.target.classList.add("is-visible");
      observer.unobserve(entry.target);
    });
  }, { threshold: .12 });
  revealItems.forEach(item => observer.observe(item));
} else {
  revealItems.forEach(item => item.classList.add("is-visible"));
}
