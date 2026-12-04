import { useEffect, useRef, useState } from "react";

type DictationState = "idle" | "checking" | "listening" | "unsupported" | "error";

export function useLocalDictation(enabled = true) {
  const [state, setState] = useState<DictationState>("idle");
  const current = useRef<SpeechRecognition | null>(null);

  useEffect(() => {
    if (!enabled) return undefined;
    return () => {
      const instance = current.current;
      current.current = null;
      if (instance) {
        instance.stop();
        setState("idle");
      }
    };
  }, [enabled]);

  async function toggle(onResult: (text: string) => void) {
    if (current.current) {
      current.current.stop();
      return;
    }
    if (!enabled) return;
    const Recognition = window.SpeechRecognition ?? window.webkitSpeechRecognition;
    if (!Recognition?.available) {
      setState("unsupported");
      return;
    }
    let instance: SpeechRecognition;
    try {
      instance = new Recognition();
    } catch {
      setState("error");
      return;
    }
    if (!("processLocally" in instance)) {
      setState("unsupported");
      return;
    }
    current.current = instance;
    setState("checking");
    try {
      const lang = "pt-BR";
      const availability = await Recognition.available({ langs: [lang], processLocally: true });
      if (current.current !== instance) return;
      if (availability !== "available") {
        current.current = null;
        setState("unsupported");
        return;
      }
      instance.processLocally = true;
      if (instance.processLocally !== true) {
        current.current = null;
        setState("unsupported");
        return;
      }
      instance.lang = lang;
      instance.continuous = true;
      instance.interimResults = false;
      instance.addEventListener("result", (event) => {
        if (current.current !== instance) return;
        const text = Array.from(event.results)
          .slice(event.resultIndex)
          .map((result) => result[0]?.transcript.trim() ?? "")
          .filter(Boolean)
          .join(" ");
        if (text) onResult(text);
      });
      instance.addEventListener("error", () => {
        if (current.current !== instance) return;
        current.current = null;
        setState("error");
      });
      instance.addEventListener("end", () => {
        if (current.current !== instance) return;
        current.current = null;
        setState("idle");
      });
      instance.start();
      setState("listening");
    } catch {
      if (current.current === instance) {
        current.current = null;
        setState("error");
      }
    }
  }
  return { state, toggle };
}

declare global {
  interface Window {
    SpeechRecognition?: SpeechRecognitionConstructor;
    webkitSpeechRecognition?: SpeechRecognitionConstructor;
  }

  interface SpeechRecognitionConstructor {
    new (): SpeechRecognition;
    available?: (options: { langs: string[]; processLocally: boolean }) => Promise<string>;
  }

  interface SpeechRecognition extends EventTarget {
    addEventListener(
      type: "result",
      listener: (event: SpeechRecognitionEvent) => void,
      options?: boolean | AddEventListenerOptions,
    ): void;
    addEventListener(
      type: string,
      listener: EventListenerOrEventListenerObject | null,
      options?: boolean | AddEventListenerOptions,
    ): void;
    continuous: boolean;
    interimResults: boolean;
    lang: string;
    start(): void;
    stop(): void;
  }
}
