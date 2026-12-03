import { useQuery } from "@tanstack/react-query";
import { listAppointments } from "../../lib/api";
import * as schedule from "../../lib/api/schedule";

export const agendaPageSize = 30;

export async function listCalendarAppointments(input: Parameters<typeof listAppointments>[0]) {
  const first = await listAppointments({ ...input, offset: 0, limit: 100 });
  const rest = await Promise.all(
    Array.from({ length: Math.ceil(first.total / 100) - 1 }, (_, index) =>
      listAppointments({ ...input, offset: (index + 1) * 100, limit: 100 }),
    ),
  );
  return [...first.appointments, ...rest.flatMap(({ appointments }) => appointments)];
}

export function useScheduleCatalog() {
  const services = useQuery({
    queryKey: schedule.scheduleKeys.resource("services"),
    queryFn: schedule.listClinicServices,
  });
  const locations = useQuery({
    queryKey: schedule.scheduleKeys.resource("locations"),
    queryFn: schedule.listClinicLocations,
  });
  return { services, locations };
}
