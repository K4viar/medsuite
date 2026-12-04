export function keepScreenAwake(
  onState: (state: "active" | "unavailable") => void,
  page: Pick<Document, "visibilityState" | "addEventListener" | "removeEventListener"> = document,
) {
  const wakeLock = navigator.wakeLock;
  if (!wakeLock) {
    onState("unavailable");
    return () => undefined;
  }

  let stopped = false;
  let pending = false;
  let lock: WakeLockSentinel | undefined;

  const request = async () => {
    if (stopped || pending || (lock && !lock.released) || page.visibilityState !== "visible")
      return;
    pending = true;
    try {
      const next = await wakeLock.request("screen");
      if (stopped || page.visibilityState !== "visible") {
        await next.release();
        return;
      }
      lock = next;
      next.addEventListener(
        "release",
        () => {
          if (lock !== next || stopped) return;
          lock = undefined;
          onState("unavailable");
        },
        { once: true },
      );
      onState(next.released ? "unavailable" : "active");
    } catch {
      if (!stopped) onState("unavailable");
    } finally {
      pending = false;
    }
  };

  page.addEventListener("visibilitychange", request);
  void request();
  return () => {
    stopped = true;
    page.removeEventListener("visibilitychange", request);
    if (lock && !lock.released) void lock.release().catch(() => undefined);
  };
}
