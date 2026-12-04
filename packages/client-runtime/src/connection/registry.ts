import type { ConnectionProfile } from "./model";

export interface ConnectionRegistry {
  list(this: void): readonly ConnectionProfile[];
  get(this: void, id: string): ConnectionProfile | null;
  getActive(this: void): ConnectionProfile | null;
  upsert(this: void, profile: ConnectionProfile): void;
  activate(this: void, id: string): ConnectionProfile | null;
  remove(this: void, id: string): void;
  subscribe(this: void, listener: () => void): () => void;
}

/** Keeps endpoint selection in memory; callers decide whether a non-clinical preference is persisted. */
export function createConnectionRegistry(
  initialProfiles: readonly ConnectionProfile[] = [],
  initialActiveId?: string,
): ConnectionRegistry {
  const profiles = new Map(initialProfiles.map((profile) => [profile.id, profile]));
  let activeId = initialActiveId && profiles.has(initialActiveId) ? initialActiveId : null;

  const listeners = new Set<() => void>();
  const notify = () => {
    for (const listener of listeners) listener();
  };
  return {
    subscribe: (listener) => {
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
    list: () => [...profiles.values()],
    get: (id) => profiles.get(id) ?? null,
    getActive: () => (activeId ? (profiles.get(activeId) ?? null) : null),
    upsert(profile) {
      profiles.set(profile.id, profile);
      activeId ??= profile.id;
      notify();
    },
    activate(id) {
      const profile = profiles.get(id) ?? null;
      activeId = profile ? id : activeId;
      notify();
      return profile;
    },
    remove(id) {
      profiles.delete(id);
      if (activeId === id) {
        activeId = null;
        notify();
      }
    },
  };
}
