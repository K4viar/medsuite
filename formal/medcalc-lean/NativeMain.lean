import MedCalc.EvidenceCatalog
import MedCalc.Program

open MedCalc.Json
open MedCalc.Program

private def handleServeLine (line : String) : String :=
  match parse line with
  | .error err =>
    (Value.obj #[
      ("id", .null),
      ("ok", .bool false),
      ("code", .str "INVALID_RPC_JSON"),
      ("reason", .str ("JSON RPC inválido: " ++ err))
    ]).stringify
  | .ok req =>
    let reqId := (req.getField? "id").getD .null
    match req.getStr? "op" with
    | some "evaluate" =>
      match req.getStr? "calculatorId", req.getStr? "inputJson", req.getField? "input" with
      | some calcId, some inputJson, _ =>
        "{\"id\":" ++ reqId.stringify ++ ",\"result\":" ++ evaluateJson calcId inputJson ++ "}"
      | some calcId, none, some inputVal =>
        let resultStr := (MedCalc.Catalog.evaluateCalculatorValue calcId inputVal).stringify
        "{\"id\":" ++ reqId.stringify ++ ",\"result\":" ++ resultStr ++ "}"
      | _, _, _ =>
        (Value.obj #[
          ("id", reqId),
          ("ok", .bool false),
          ("code", .str "INVALID_RPC_REQUEST"),
          ("reason", .str "Campos obrigatórios: calculatorId e inputJson.")
        ]).stringify
    | some "catalog" =>
      "{\"id\":" ++ reqId.stringify ++ ",\"result\":" ++ MedCalc.EvidenceCatalog.catalogJsonValue.stringify ++ "}"
    | some "spec" =>
      match req.getStr? "calculatorId" with
      | some calcId =>
        "{\"id\":" ++ reqId.stringify ++ ",\"result\":" ++ (MedCalc.EvidenceCatalog.calculatorSpecJsonValue calcId).stringify ++ "}"
      | none =>
        (Value.obj #[
          ("id", reqId),
          ("ok", .bool false),
          ("code", .str "INVALID_RPC_REQUEST"),
          ("reason", .str "Campo obrigatório: calculatorId.")
        ]).stringify
    | some "info" =>
      "{\"id\":" ++ reqId.stringify ++ ",\"result\":" ++ engineInfoJson ++ "}"
    | _ =>
      (Value.obj #[
        ("id", reqId),
        ("ok", .bool false),
        ("code", .str "UNKNOWN_RPC_OP"),
        ("reason", .str "Operação RPC desconhecida. Use: evaluate, catalog, spec ou info.")
      ]).stringify

private partial def serveLoop (stdin : IO.FS.Stream) (stdout : IO.FS.Stream) : IO Unit := do
  let line ← stdin.getLine
  if line.isEmpty then
    return ()
  let trimmed := line.trimAscii.toString
  if trimmed.isEmpty then
    serveLoop stdin stdout
  else
    stdout.putStrLn (handleServeLine trimmed)
    stdout.flush
    serveLoop stdin stdout

def main (args : List String) : IO Unit := do
  match args with
  | ["--serve"] =>
    let stdin ← IO.getStdin
    let stdout ← IO.getStdout
    serveLoop stdin stdout
  | ["eval", calculatorId, inputJson] =>
    IO.println (evaluateJson calculatorId inputJson)
  | ["catalog"] =>
    IO.println MedCalc.EvidenceCatalog.catalogJsonValue.stringify
  | ["info"] =>
    IO.println engineInfoJson
  | _ =>
    throw <| IO.userError "usage: medcalc_native [--serve | eval <calculatorId> <inputJson> | catalog | info]"
