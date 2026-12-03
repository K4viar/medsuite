export function authErrorMessage(error: unknown, fallback: string): string {
  const raw = error instanceof Error ? error.message : "";
  const message = raw.toLowerCase();
  if (message.includes("pin") || message.includes("tentativa") || message.includes("credenciais")) {
    return raw;
  }
  if (message.includes("locked") || message.includes("too many") || message.includes("bloqueado")) {
    return "Acesso temporariamente bloqueado após várias tentativas. Aguarde e tente novamente.";
  }
  if (message.includes("already") || message.includes("configur")) {
    return "A configuração inicial já foi concluída. Selecione um perfil existente.";
  }
  if (message.includes("expired")) {
    return "O token expirou. Gere um novo token no computador principal.";
  }
  if (message.includes("network") || message.includes("fetch")) {
    return "Sem conexão com o servidor local. Verifique o endereço e tente novamente.";
  }
  return raw || fallback;
}
