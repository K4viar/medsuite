import { readJson } from "../rpc/http";
import {
  assertAssistantAccess,
  createAssistantStreamDecoder,
  invalidAssistantResponse,
  type AssistantStreamOptions,
} from "./protocol";

export async function readAssistantMessageStream(
  response: Response,
  options: AssistantStreamOptions,
) {
  assertAssistantAccess(options);
  if (!response.ok) await readJson(response);
  if (
    !response.body ||
    response.headers.get("content-type")?.split(";")[0]?.trim().toLowerCase() !==
      "text/event-stream"
  )
    throw invalidAssistantResponse();
  const decoder = createAssistantStreamDecoder(options);
  const text = new TextDecoder("utf-8", { fatal: true });
  const reader = response.body.getReader();
  const cancel = () => {
    void reader.cancel().catch(() => undefined);
  };
  options.signal?.addEventListener("abort", cancel);
  try {
    while (true) {
      assertAssistantAccess(options);
      // eslint-disable-next-line no-await-in-loop -- SSE chunks must be read in order so partial event frames and access checks remain synchronized.
      const { done, value } = await reader.read();
      assertAssistantAccess(options);
      const result = decoder.push(text.decode(value, { stream: !done }));
      if (result) return result;
      if (done) return decoder.finish();
    }
  } finally {
    options.signal?.removeEventListener("abort", cancel);
    await reader.cancel().catch(() => undefined);
    reader.releaseLock();
  }
}
