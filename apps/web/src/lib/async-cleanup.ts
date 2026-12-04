export async function withAsyncCleanup<T>(
  operation: () => Promise<T>,
  cleanup: () => void | Promise<void>,
): Promise<T> {
  try {
    return await operation();
  } finally {
    await cleanup();
  }
}
