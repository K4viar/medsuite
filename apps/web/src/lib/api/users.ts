import { createUserOperations } from "@medsuite/client-runtime/operations";
import { api } from "./client";

export const {
  listUsers,
  createUser,
  updateUserRole,
  listUserSessions,
  revokeUserSession,
  resetUserPassword,
} = createUserOperations(api);
