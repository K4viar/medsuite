export function Skeleton({ className = "h-4 w-full" }: { className?: string }) {
  return (
    <div
      aria-hidden="true"
      className={`rounded-md bg-clinical-surface-subtle motion-safe:animate-pulse ${className}`}
    />
  );
}
