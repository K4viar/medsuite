export function canAnimateViewTransition() {
  if (typeof document === "undefined" || typeof window === "undefined") return false;
  if (document.documentElement.classList.contains("performance-mode")) return false;
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return false;
  return true;
}
