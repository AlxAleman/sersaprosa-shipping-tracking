import { ref, type Ref } from 'vue';

export type AsyncStatus = 'idle' | 'loading' | 'success' | 'error';

export function useAsyncState<T, Args extends unknown[]>(
  fn: (...args: Args) => Promise<T>,
) {
  const status: Ref<AsyncStatus> = ref('idle');
  const data: Ref<T | null> = ref(null) as Ref<T | null>;
  const errorMessage: Ref<string | null> = ref(null);

  async function execute(...args: Args): Promise<void> {
    status.value = 'loading';
    errorMessage.value = null;
    try {
      data.value = await fn(...args);
      status.value = 'success';
    } catch (err) {
      errorMessage.value = extractMessage(err);
      status.value = 'error';
    }
  }

  return { status, data, errorMessage, execute };
}

function extractMessage(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'response' in err) {
    const response = (err as { response?: { data?: { message?: string | string[] } } }).response;
    const message = response?.data?.message;
    if (Array.isArray(message)) return message.join(', ');
    if (typeof message === 'string') return message;
  }
  if (err instanceof Error) return err.message;
  return 'Ocurrió un error inesperado';
}
