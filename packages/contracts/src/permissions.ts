import * as Schema from "effect/Schema";

export const roleSchema = Schema.Literals(["admin", "clinician", "viewer"]);
export type Role = Schema.Schema.Type<typeof roleSchema>;

export type Permission =
  | "records:read"
  | "patients:write"
  | "clinical:write"
  | "audit:read"
  | "settings:read"
  | "settings:manage"
  | "users:manage";

const rolePermissions: Record<Role, readonly Permission[]> = {
  admin: [
    "records:read",
    "patients:write",
    "clinical:write",
    "audit:read",
    "settings:read",
    "settings:manage",
    "users:manage",
  ],
  clinician: ["records:read", "patients:write", "clinical:write", "settings:read"],
  viewer: ["records:read", "settings:read"],
};

export function roleHasPermission(role: Role, permission: Permission): boolean {
  return rolePermissions[role].includes(permission);
}
