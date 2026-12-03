import { useState } from "react";

/** Presentation only: clinical validation remains in the caller's schema or form parser. */
export function useFormFieldErrors(fieldErrors: Readonly<Record<string, string | undefined>>) {
  const [touched, setTouched] = useState<Record<string, boolean>>({});

  return {
    fieldProps: (name: string) => ({
      error: touched[name] ? fieldErrors[name] : undefined,
      onBlur: () => setTouched((previous) => ({ ...previous, [name]: true })),
    }),
    showAllFieldErrors: () =>
      setTouched(Object.fromEntries(Object.keys(fieldErrors).map((name) => [name, true]))),
    resetTouchedFields: (names?: readonly string[]) =>
      setTouched((previous) =>
        names ? { ...previous, ...Object.fromEntries(names.map((name) => [name, false])) } : {},
      ),
  };
}
