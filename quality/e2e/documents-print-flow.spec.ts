import { Schema } from "effect";
import { examRequestOutputSchema } from "@medsuite/contracts/exam-request";
import { medicalCertificateOutputSchema } from "@medsuite/contracts/certificate";
import { expect, test } from "@playwright/test";
import { patientDocumentFileFormats } from "@medsuite/contracts/patient-document";
import {
  apiBaseUrl,
  createPatientAndOpen,
  expectNoSeriousAccessibilityViolations,
  signInAsAdmin,
} from "./helpers";
import type { Page } from "@playwright/test";

test("documents, exam requests, certificates, and print previews remain usable", async ({
  page,
}) => {
  await signInAsAdmin(page);
  await createPatientAndOpen(page, {
    name: "Paciente Documentos E2E",
    cpf: "987.654.321-00",
  });

  await page.getByRole("tab", { name: "Exames" }).click();
  await expect(page.getByRole("heading", { name: "Exames", exact: true })).toBeVisible();
  await page.getByRole("button", { name: "Check-up" }).click();
  await page.getByLabel("Indicação clínica").fill("Rastreamento metabólico anual");
  await page
    .getByLabel("Motivo da emissão fora de atendimento")
    .fill("Solicitação administrativa registrada fora de consulta.");
  await page.getByRole("button", { name: "Revisar solicitação" }).click();
  await page
    .getByRole("dialog", { name: "Revisar e emitir solicitação" })
    .getByRole("button", { name: "Confirmar emissão" })
    .click();
  await expect(page.getByRole("heading", { name: "Solicitações anteriores" })).toBeVisible();
  await expect(page.getByText("Hemograma")).toBeVisible();

  const examPrintPromise = page.context().waitForEvent("page");
  await page.getByRole("link", { name: "Abrir prévia de impressão" }).first().click();
  const examPrint = await examPrintPromise;
  await expectPrintPreview(examPrint, "Solicitação de exames", "exam");
  const examPath = apiBaseUrl + new URL(examPrint.url()).pathname.replace("/print/", "/api/");
  await examPrint.close();
  const { examRequest } = Schema.decodeUnknownSync(examRequestOutputSchema)(
    await (await page.request.get(examPath)).json(),
  );
  await checkConcurrentEdit(
    page,
    examPath,
    { expectedUpdatedAt: examRequest.updatedAt, requestedExams: ["Outro exame sintético"] },
    "Indicação clínica",
    "Revisar solicitação",
  );

  const picker = page.getByLabel("Arquivo");
  const formats = (await picker.getAttribute("accept"))?.split(",").map((type) => type.trim());
  expect(new Set(formats?.filter((type) => type.includes("/")))).toEqual(
    new Set(Object.keys(patientDocumentFileFormats)),
  );
  await picker.setInputFiles({
    name: "resultado-e2e.txt",
    mimeType: "text/plain",
    buffer: Buffer.from("resultado normal"),
  });
  await page.getByLabel("Resultado/laudo").fill("Resultado sem alterações relevantes.");
  await page.getByRole("button", { name: "Arquivar documento" }).click();
  await expect(page.getByRole("heading", { name: "Documentos arquivados" })).toBeVisible();
  await expect(page.getByRole("heading", { name: "resultado-e2e" })).toBeVisible();
  await expectNoSeriousAccessibilityViolations(page);

  await page.getByRole("tab", { name: "Atestados" }).click();
  await expect(page.getByRole("heading", { name: "Atestados", exact: true })).toBeVisible();
  await page.getByLabel("Texto").fill("Declaro comparecimento em consulta nesta data.");
  await page
    .getByLabel("Motivo da emissão fora de atendimento")
    .fill("Segunda via solicitada pelo paciente fora do atendimento.");
  await page.getByRole("button", { name: "Revisar atestado" }).click();
  await page
    .getByRole("dialog", { name: "Revisar e emitir atestado" })
    .getByRole("button", { name: "Confirmar emissão" })
    .click();
  await expect(page.getByRole("heading", { name: "Atestados anteriores" })).toBeVisible();
  await expect(
    page.locator("p").filter({ hasText: "Declaro comparecimento" }).last(),
  ).toBeVisible();

  const certificatePrintPromise = page.context().waitForEvent("page");
  await page.getByRole("link", { name: "Abrir prévia de impressão" }).first().click();
  const certificatePrint = await certificatePrintPromise;
  await expectPrintPreview(certificatePrint, "Atestado", "certificate");
  const certificatePath =
    apiBaseUrl + new URL(certificatePrint.url()).pathname.replace("/print/", "/api/");
  await certificatePrint.close();
  await expectNoSeriousAccessibilityViolations(page);
  await page.setViewportSize({ width: 390, height: 844 });
  await page.addInitScript(() => localStorage.setItem("theme", "dark"));
  await page.reload();
  const { medicalCertificate } = Schema.decodeUnknownSync(medicalCertificateOutputSchema)(
    await (await page.request.get(certificatePath)).json(),
  );
  await checkConcurrentEdit(
    page,
    certificatePath,
    { expectedUpdatedAt: medicalCertificate.updatedAt, body: "Atestado de outro profissional" },
    "Texto",
    "Revisar atestado",
  );
});
async function checkConcurrentEdit(
  page: Page,
  path: string,
  peerUpdate: object,
  field: string,
  reviewLabel: string,
) {
  await page.getByRole("button", { name: "Editar com revisão" }).click();
  const input = page.getByRole("textbox", { name: field, exact: true });
  await input.fill("Minha alteração em andamento");
  const peer = await page.request.patch(path, {
    headers: { Origin: new URL(page.url()).origin },
    data: peerUpdate,
  });
  expect(peer.status()).toBe(200);
  const review = page.getByRole("button", { name: reviewLabel });
  await review.focus();
  await review.press("Enter");
  const dialog = page.getByRole("dialog");
  await expect(dialog.getByRole("heading", { level: 2 })).toBeFocused();
  await dialog.getByRole("button", { name: "Confirmar alteração" }).click();
  await expect(dialog.getByRole("alert")).toContainText("alterado em outra sessão");
  expect(await dialog.evaluate((element) => element.scrollWidth <= element.clientWidth)).toBe(true);
  await dialog.getByRole("button", { name: "Voltar e corrigir" }).click();
  await expect(input).toHaveValue("Minha alteração em andamento");
  await page.getByRole("button", { name: "Cancelar edição" }).click();
}

async function expectPrintPreview(page: Page, title: string, name: string) {
  try {
    await expect(page.getByRole("heading", { name: title })).toBeVisible();
  } catch (error) {
    await test.info().attach(name + "-print-state", {
      body: await page.locator("body").innerText(),
      contentType: "text/plain",
    });
    await test
      .info()
      .attach(name + "-print-image", { body: await page.screenshot(), contentType: "image/png" });
    throw error;
  }
}
