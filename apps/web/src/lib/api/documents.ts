import { createDocumentOperations } from "@medsuite/client-runtime/operations";
import { api } from "./client";

export const {
  listExamRequests,
  createExamRequest,
  getExamRequest,
  updateExamRequest,
  listPatientDocuments,
  createPatientDocument,
  listCertificates,
  createCertificate,
  getCertificate,
  updateCertificate,
} = createDocumentOperations(api);
