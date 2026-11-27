const revealElements = document.querySelectorAll(
  ".section-head, .about-visual, .about-text, .service, .member, .cta, .stat-card, .location-panel"
);
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

if (revealElements.length && !reducedMotion && "IntersectionObserver" in window) {
  const observer = new IntersectionObserver((entries, currentObserver) => {
    entries.forEach((entry) => {
      if (entry.isIntersecting) {
        entry.target.classList.add("is-visible");
        currentObserver.unobserve(entry.target);
      }
    });
  }, { threshold: 0.1, rootMargin: "0px 0px -5% 0px" });

  document.documentElement.classList.add("scroll-reveal-enabled");
  revealElements.forEach((element) => {
    element.classList.add("scroll-reveal");
    observer.observe(element);
  });
}
