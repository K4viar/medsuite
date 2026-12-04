import { Buffer } from "node:buffer";

export function stressReport(index: number) {
  const text = `BT /F1 14 Tf 50 750 Td (Apendice sintetico - prontuario ${index + 1}) Tj 0 -28 Td (Serie de acompanhamento em anexo.) Tj ET`;
  const objects = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    `<< /Length ${text.length} >>\nstream\n${text}\nendstream`,
  ];
  let pdf = "%PDF-1.4\n";
  const offsets = ["0000000000 65535 f "];
  for (const [offset, object] of objects.entries()) {
    offsets.push(`${String(pdf.length).padStart(10, "0")} 00000 n `);
    pdf += `${offset + 1} 0 obj\n${object}\nendobj\n`;
  }
  const xref = pdf.length;
  pdf += `xref\n0 ${offsets.length}\n${offsets.join("\n")}\ntrailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF\n`;
  return Buffer.from(pdf, "ascii");
}

export function stressSeries(index: number) {
  const samples = index % 50 === 0 ? 24_000 : 2000 + (index % 7) * 500;
  const rows = Array.from({ length: samples }, (_, n) => {
    const amplitude = Math.round(700 * Math.sin((n + index) / 32) + 120 * Math.sin(n / 5));
    return `${n * 8},${amplitude}`;
  });
  return Buffer.from("tempo_ms,amplitude_sintetica\n" + rows.join("\n") + "\n");
}
