function ring(context: AudioContext) {
  const start = context.currentTime;
  [660, 880].forEach((frequency, index) => {
    const tone = context.createOscillator();
    const gain = context.createGain();
    const at = start + index * 0.1;
    tone.type = "sine";
    tone.frequency.value = frequency;
    gain.gain.setValueAtTime(0.001, at);
    gain.gain.exponentialRampToValueAtTime(0.055, at + 0.025);
    gain.gain.exponentialRampToValueAtTime(0.001, at + 0.27);
    tone.connect(gain).connect(context.destination);
    tone.start(at);
    tone.stop(at + 0.28);
  });
}

export async function testAlertChime() {
  if (typeof AudioContext === "undefined")
    throw new Error("O navegador não oferece suporte a áudio.");
  const context = new AudioContext();
  try {
    await context.resume();
    ring(context);
    window.setTimeout(() => {
      void context.close().catch(() => {});
    }, 450);
  } catch (error) {
    void context.close().catch(() => {});
    throw error;
  }
}
