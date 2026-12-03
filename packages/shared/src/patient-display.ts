export function formatDate(value: string): string {
  const [date] = value.split("T");
  const parts = date?.split("-");
  return parts?.length === 3 ? `${parts[2]}/${parts[1]}/${parts[0]}` : value;
}

export function formatDateTime(value: string): string {
  return new Intl.DateTimeFormat("pt-BR", {
    dateStyle: "short",
    timeStyle: "short",
  }).format(new Date(value));
}

export function formatCpf(value: string): string {
  const digits = value.replace(/\D/gu, "").slice(0, 11);
  return digits
    .replace(/^(\d{3})(\d)/u, "$1.$2")
    .replace(/^(\d{3})\.(\d{3})(\d)/u, "$1.$2.$3")
    .replace(/^(\d{3})\.(\d{3})\.(\d{3})(\d)/u, "$1.$2.$3-$4");
}

export function formatAge(dateOfBirth: string): number {
  const birth = new Date(`${dateOfBirth}T00:00:00`);
  const today = new Date();
  let age = today.getFullYear() - birth.getFullYear();
  const hadBirthday =
    today.getMonth() > birth.getMonth() ||
    (today.getMonth() === birth.getMonth() && today.getDate() >= birth.getDate());
  if (!hadBirthday) {
    age -= 1;
  }
  return age;
}

export function nextReturnStartAt(): Date {
  const date = new Date();
  date.setDate(date.getDate() + 30);
  date.setHours(9, 0, 0, 0);
  return date;
}
