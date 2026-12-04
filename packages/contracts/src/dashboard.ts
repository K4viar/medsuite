import { Struct, Schema } from "effect";
import { appointmentSchema } from "./clinical/appointment";
import { patientSchema } from "./clinical/patient";

const dashboardStatsSchema = Schema.Struct({
  totalPatients: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
  totalConsultations: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
  totalPrescriptions: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
  totalExamRequests: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
  totalMedicalCertificates: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
  todayAppointments: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThanOrEqualTo(0)),
}).mapFields(Struct.map(Schema.mutableKey));

export const dashboardOutputSchema = Schema.Struct({
  stats: dashboardStatsSchema,
  todayAppointments: Schema.Array(appointmentSchema).pipe(Schema.mutable),
  recentPatients: Schema.Array(patientSchema).pipe(Schema.mutable),
}).mapFields(Struct.map(Schema.mutableKey));
