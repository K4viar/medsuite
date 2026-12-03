export async function copyToClipboard(text: string): Promise<boolean> {
  try {
    if (navigator.clipboard && window.isSecureContext) {
      await navigator.clipboard.writeText(text);
      return true;
    }
    const textarea = document.createElement("textarea");
    textarea.value = text;
    textarea.style.position = "fixed";
    textarea.style.left = "-9999px";
    textarea.style.top = "-9999px";
    const previousFocus =
      document.activeElement instanceof HTMLElement ? document.activeElement : null;
    try {
      document.body.appendChild(textarea);
      textarea.focus();
      textarea.select();
      return document.execCommand("copy");
    } finally {
      textarea.remove();
      if (previousFocus?.isConnected) previousFocus.focus({ preventScroll: true });
    }
  } catch {
    return false;
  }
}
