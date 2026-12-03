import { roleHasPermission } from "@medsuite/contracts/permissions";
import { useQuery } from "@tanstack/react-query";
import { getSession, queryKeys } from "../../lib/api";
import { ApiKeysPanel } from "./api-keys-panel";
import { CalendarPanel } from "./calendar-integration-panel";
import { McpPanel } from "./mcp-panel";

export function IntegrationsSection() {
  const session = useQuery({ queryKey: queryKeys.session, queryFn: getSession });
  const role = session.data?.user?.role ?? "viewer";
  const canManage = roleHasPermission(role, "settings:manage");
  const canBind = roleHasPermission(role, "clinical:write");
  return (
    <div className="grid gap-4">
      {canManage && (
        <>
          <ApiKeysPanel />
          <McpPanel />
        </>
      )}
      <CalendarPanel canBind={canBind} />
    </div>
  );
}
