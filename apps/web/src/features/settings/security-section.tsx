import type { UserSession } from "@medsuite/contracts/auth";
import { MyPasswordPanel, MyPinPanel, MyProfilePanel } from "./profile-security";
import { VaultSecurityPanel } from "./vault-security-panel";

export function SecuritySection({
  user,
  canManageVault,
}: {
  user: UserSession;
  canManageVault: boolean;
}) {
  return (
    <div className="grid gap-6">
      <div className="grid gap-6 xl:grid-cols-2">
        <MyProfilePanel user={user} />
        <MyPinPanel user={user} />
      </div>
      <MyPasswordPanel />
      {canManageVault ? <VaultSecurityPanel /> : null}
    </div>
  );
}
