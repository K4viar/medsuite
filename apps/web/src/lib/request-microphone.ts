export async function requestMicrophone(audio: MediaTrackConstraints, signal: AbortSignal) {
  const permission = await navigator.permissions?.query({ name: "microphone" }).catch(() => null);
  signal.throwIfAborted();
  if (permission?.state === "denied")
    throw new Error(
      "Microfone bloqueado. Permita o acesso nas configurações do aplicativo ou do navegador.",
    );

  const deadline = AbortSignal.any([signal, AbortSignal.timeout(30_000)]);
  const stopped = Promise.withResolvers<never>();
  const abort = () =>
    stopped.reject(
      signal.aborted
        ? signal.reason
        : new Error(
            "A permissão do microfone não chegou. Confira o aviso de acesso e tente novamente.",
          ),
    );
  deadline.addEventListener("abort", abort, { once: true });
  try {
    return await Promise.race([
      navigator.mediaDevices.getUserMedia({ audio, video: false }).then((stream) => {
        if (deadline.aborted) for (const track of stream.getTracks()) track.stop();
        return stream;
      }),
      stopped.promise,
    ]);
  } finally {
    deadline.removeEventListener("abort", abort);
  }
}
