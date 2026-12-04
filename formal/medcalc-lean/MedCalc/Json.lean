module

import Std.Data.HashSet

namespace MedCalc.Json

@[expose] public section

/-- Exact decimal representation: `(-1)^neg * mantissa * 10^exp`. -/
structure JsonNum where
  neg : Bool := false
  mantissa : Nat
  exp : Int := 0
  deriving DecidableEq, Inhabited

def JsonNum.ofNat (n : Nat) : JsonNum :=
  { neg := false, mantissa := n, exp := 0 }

def JsonNum.ofInt (i : Int) : JsonNum :=
  if i < 0 then
    { neg := true, mantissa := i.natAbs, exp := 0 }
  else
    { neg := false, mantissa := i.natAbs, exp := 0 }

/-- Construct an exact decimal number from `scaled / 10^digits`, stripping trailing fractional zeros. -/
def JsonNum.ofScaled (scaled : Int) (digits : Nat) : JsonNum :=
  let rec strip (m : Nat) (d : Nat) : Nat × Nat :=
    match d with
    | 0 => (m, 0)
    | d' + 1 =>
      if m % 10 == 0 then strip (m / 10) d'
      else (m, d' + 1)
  if scaled == 0 then
    { neg := false, mantissa := 0, exp := 0 }
  else
    let (m, d) := strip scaled.natAbs digits
    { neg := scaled < 0, mantissa := m, exp := -(Int.ofNat d) }

def JsonNum.toFloat (n : JsonNum) : Float :=
  let mag :=
    if n.exp < 0 then
      Float.ofScientific n.mantissa true n.exp.natAbs
    else
      Float.ofScientific n.mantissa false n.exp.toNat
  if n.neg then -mag else mag

def JsonNum.toInt? (n : JsonNum) : Option Int :=
  if n.mantissa == 0 then
    some 0
  else if n.exp >= 0 then
    let v : Nat := n.mantissa * (10 ^ n.exp.toNat)
    some (if n.neg then -(Int.ofNat v) else Int.ofNat v)
  else
    let d : Nat := 10 ^ n.exp.natAbs
    if n.mantissa % d == 0 then
      let v : Nat := n.mantissa / d
      some (if n.neg then -(Int.ofNat v) else Int.ofNat v)
    else
      none

/-- Format an exact `JsonNum` as a clean decimal JSON string (no trailing `.000000`). -/
def JsonNum.toString (n : JsonNum) : String :=
  if n.mantissa == 0 then
    "0"
  else
    let sign := if n.neg then "-" else ""
    if n.exp == 0 then
      sign ++ Nat.repr n.mantissa
    else if n.exp > 0 then
      let e := n.exp.toNat
      if e <= 15 then
        sign ++ Nat.repr (n.mantissa * (10 ^ e))
      else
        sign ++ Nat.repr n.mantissa ++ "e" ++ Nat.repr e
    else
      let d := n.exp.natAbs
      let raw := Nat.repr n.mantissa
      if d > 20 then
        sign ++ raw ++ "e-" ++ Nat.repr d
      else
        let padded :=
          if raw.length <= d then
            String.ofList (List.replicate (d + 1 - raw.length) '0') ++ raw
          else
            raw
        let splitAt := padded.length - d
        let chars := padded.toList
        let intPart := String.ofList (chars.take splitAt)
        let fracChars := (chars.drop splitAt).reverse.dropWhile (· == '0') |>.reverse
        if fracChars.isEmpty then
          sign ++ intPart
        else
          sign ++ intPart ++ "." ++ String.ofList fracChars

inductive Value where
  | null
  | bool (b : Bool)
  | num (n : JsonNum)
  | str (s : String)
  | arr (items : Array Value)
  | obj (fields : Array (String × Value))
  deriving Inhabited

def Value.ofNat (n : Nat) : Value := .num (JsonNum.ofNat n)
def Value.ofInt (i : Int) : Value := .num (JsonNum.ofInt i)
def Value.ofScaled (scaled : Int) (digits : Nat) : Value := .num (JsonNum.ofScaled scaled digits)

/-- Escape a UTF-8 Lean string as a valid RFC 8259 JSON string literal. -/
def escapeString (s : String) : String :=
  let hexDigit (n : Nat) : Char :=
    if n < 10 then Char.ofNat (48 + n) else Char.ofNat (87 + n)
  let escaped := s.foldl (fun acc c =>
    match c with
    | '"' => (acc.push '\\').push '"'
    | '\\' => (acc.push '\\').push '\\'
    | '\n' => (acc.push '\\').push 'n'
    | '\r' => (acc.push '\\').push 'r'
    | '\t' => (acc.push '\\').push 't'
    | c =>
      let code := c.toNat
      if code < 0x20 then
        ((acc.push '\\').push 'u' |>.push '0' |>.push '0')
          |>.push (hexDigit ((code / 16) % 16)) |>.push (hexDigit (code % 16))
      else acc.push c) "\""
  escaped.push '"'

partial def Value.stringify : Value → String
  | .null => "null"
  | .bool true => "true"
  | .bool false => "false"
  | .num n => n.toString
  | .str s => escapeString s
  | .arr items =>
    let inner := String.intercalate "," (items.toList.map Value.stringify)
    "[" ++ inner ++ "]"
  | .obj fields =>
    let pairs := fields.toList.map fun (k, v) => escapeString k ++ ":" ++ v.stringify
    "{" ++ String.intercalate "," pairs ++ "}"

end

public section


private structure ParserState where
  bytes : ByteArray
  pos : Nat

private def skipWs (st : ParserState) : ParserState :=
  let rec go (p : Nat) (fuel : Nat) : Nat :=
    match fuel with
    | 0 => p
    | fuel' + 1 =>
      if h : p < st.bytes.size then
        let b := st.bytes[p]
        if b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D then
          go (p + 1) fuel'
        else
          p
      else
        p
  { st with pos := go st.pos (st.bytes.size - st.pos) }

private def peekByte? (st : ParserState) : Option UInt8 :=
  if h : st.pos < st.bytes.size then some st.bytes[st.pos] else none

private def expectLiteral (st : ParserState) (lit : String) : Except String ParserState :=
  let litBytes := lit.toUTF8
  let rec go (i : Nat) : Except String ParserState :=
    if h : i < litBytes.size then
      if h2 : st.pos + i < st.bytes.size then
        if st.bytes[st.pos + i] == litBytes[i] then
          go (i + 1)
        else
          .error s!"expected '{lit}'"
      else
        .error s!"unexpected EOF while expecting '{lit}'"
    else
      .ok { st with pos := st.pos + litBytes.size }
  go 0

private def parseHex4 (bytes : ByteArray) (pos : Nat) : Except String Nat :=
  let hexVal (b : UInt8) : Option Nat :=
    if b >= 0x30 && b <= 0x39 then some (b.toNat - 0x30)
    else if b >= 0x41 && b <= 0x46 then some (b.toNat - 0x41 + 10)
    else if b >= 0x61 && b <= 0x66 then some (b.toNat - 0x61 + 10)
    else none
  if pos + 4 <= bytes.size then
    match hexVal bytes[pos]!, hexVal bytes[pos + 1]!, hexVal bytes[pos + 2]!, hexVal bytes[pos + 3]! with
    | some a, some b, some c, some d => .ok (a * 4096 + b * 256 + c * 16 + d)
    | _, _, _, _ => .error "invalid unicode escape"
  else
    .error "truncated unicode escape"

private def pushCharUtf8 (out : ByteArray) (c : Char) : ByteArray :=
  out ++ (String.singleton c).toUTF8

private partial def parseStringRaw (st : ParserState) : Except String (String × ParserState) := do
  match peekByte? st with
  | some 0x22 =>
    let rec go (p : Nat) (out : ByteArray) : Except String (String × ParserState) :=
      if h : p < st.bytes.size then
        let b := st.bytes[p]
        if b == 0x22 then
          match String.fromUTF8? out with
          | some s => .ok (s, { st with pos := p + 1 })
          | none => .error "invalid UTF-8 in JSON string"
        else if b == 0x5C then
          if h2 : p + 1 < st.bytes.size then
            let esc := st.bytes[p + 1]
            match esc with
            | 0x22 => go (p + 2) (out.push 0x22)
            | 0x5C => go (p + 2) (out.push 0x5C)
            | 0x2F => go (p + 2) (out.push 0x2F)
            | 0x62 => go (p + 2) (out.push 0x08)
            | 0x66 => go (p + 2) (out.push 0x0C)
            | 0x6E => go (p + 2) (out.push 0x0A)
            | 0x72 => go (p + 2) (out.push 0x0D)
            | 0x74 => go (p + 2) (out.push 0x09)
            | 0x75 => do
              let code ← parseHex4 st.bytes (p + 2)
              if code >= 0xD800 && code <= 0xDBFF then
                if p + 8 <= st.bytes.size && st.bytes[p + 6]! == 0x5C && st.bytes[p + 7]! == 0x75 then
                  let low ← parseHex4 st.bytes (p + 8)
                  if low >= 0xDC00 && low <= 0xDFFF then
                    let cp := 0x10000 + ((code - 0xD800) * 1024) + (low - 0xDC00)
                    go (p + 12) (pushCharUtf8 out (Char.ofNat cp))
                  else
                    .error "invalid low surrogate"
                else
                  .error "missing low surrogate"
              else if code >= 0xDC00 && code <= 0xDFFF then
                .error "unexpected lone low surrogate"
              else
                go (p + 6) (pushCharUtf8 out (Char.ofNat code))
            | _ => .error "invalid escape character"
          else
            .error "unterminated escape in JSON string"
        else if b < 0x20 then
          .error "unescaped control character in JSON string"
        else
          go (p + 1) (out.push b)
      else
        .error "unterminated JSON string"
    go (st.pos + 1) ByteArray.empty
  | _ => .error "expected '\"'"

private def isDigitByte (b : UInt8) : Bool :=
  b >= 0x30 && b <= 0x39

private partial def parseNumber (st : ParserState) : Except String (JsonNum × ParserState) := do
  let mut p := st.pos
  let mut neg := false
  if p < st.bytes.size && st.bytes[p]! == 0x2D then
    neg := true
    p := p + 1
  if p >= st.bytes.size || !isDigitByte st.bytes[p]! then
    throw "invalid number"
  let mut mantissa : Nat := 0
  let mut intDigits : Nat := 0
  if st.bytes[p]! == 0x30 then
    p := p + 1
    intDigits := 1
    if p < st.bytes.size && isDigitByte st.bytes[p]! then
      throw "leading zeros not allowed in JSON number"
  else
    while p < st.bytes.size && isDigitByte st.bytes[p]! do
      mantissa := mantissa * 10 + (st.bytes[p]!.toNat - 0x30)
      p := p + 1
      intDigits := intDigits + 1
  let mut fracDigits : Nat := 0
  if p < st.bytes.size && st.bytes[p]! == 0x2E then
    p := p + 1
    if p >= st.bytes.size || !isDigitByte st.bytes[p]! then
      throw "expected digit after decimal point"
    while p < st.bytes.size && isDigitByte st.bytes[p]! do
      mantissa := mantissa * 10 + (st.bytes[p]!.toNat - 0x30)
      fracDigits := fracDigits + 1
      p := p + 1
  let mut expVal : Int := -(Int.ofNat fracDigits)
  if p < st.bytes.size && (st.bytes[p]! == 0x65 || st.bytes[p]! == 0x45) then
    p := p + 1
    let mut expNeg := false
    if p < st.bytes.size && (st.bytes[p]! == 0x2D || st.bytes[p]! == 0x2B) then
      expNeg := st.bytes[p]! == 0x2D
      p := p + 1
    if p >= st.bytes.size || !isDigitByte st.bytes[p]! then
      throw "expected digit in exponent"
    let mut eNat : Nat := 0
    while p < st.bytes.size && isDigitByte st.bytes[p]! do
      eNat := eNat * 10 + (st.bytes[p]!.toNat - 0x30)
      if eNat > 1000 then throw "exponent out of range"
      p := p + 1
    expVal := expVal + (if expNeg then -(Int.ofNat eNat) else Int.ofNat eNat)
  if intDigits == 0 then throw "invalid number"
  let finalNeg := if mantissa == 0 then false else neg
  return ({ neg := finalNeg, mantissa, exp := expVal }, { st with pos := p })

private partial def parseValueAux (st : ParserState) (depth : Nat) : Except String (Value × ParserState) := do
  if depth > 64 then throw "JSON nesting depth exceeded"
  let st := skipWs st
  match peekByte? st with
  | none => throw "unexpected end of JSON"
  | some 0x6E => do
    let st' ← expectLiteral st "null"
    return (.null, st')
  | some 0x74 => do
    let st' ← expectLiteral st "true"
    return (.bool true, st')
  | some 0x66 => do
    let st' ← expectLiteral st "false"
    return (.bool false, st')
  | some 0x22 => do
    let (s, st') ← parseStringRaw st
    return (.str s, st')
  | some 0x5B => do
    let mut cur := skipWs { st with pos := st.pos + 1 }
    if peekByte? cur == some 0x5D then
      return (.arr #[], { cur with pos := cur.pos + 1 })
    let mut items : Array Value := #[]
    while true do
      let (v, nextSt) ← parseValueAux cur (depth + 1)
      items := items.push v
      let after := skipWs nextSt
      match peekByte? after with
      | some 0x2C => cur := skipWs { after with pos := after.pos + 1 }
      | some 0x5D => return (.arr items, { after with pos := after.pos + 1 })
      | _ => throw "expected ',' or ']' in JSON array"
    return (.arr items, cur)
  | some 0x7B => do
    let mut cur := skipWs { st with pos := st.pos + 1 }
    if peekByte? cur == some 0x7D then
      return (.obj #[], { cur with pos := cur.pos + 1 })
    let mut fields : Array (String × Value) := #[]
    let mut keys : Std.HashSet String := {}
    while true do
      let (k, afterKey) ← parseStringRaw cur
      if keys.contains k then throw "duplicate JSON object key"
      keys := keys.insert k
      let beforeColon := skipWs afterKey
      if peekByte? beforeColon != some 0x3A then
        throw "expected ':' after JSON object key"
      let (v, afterVal) ← parseValueAux { beforeColon with pos := beforeColon.pos + 1 } (depth + 1)
      fields := fields.push (k, v)
      let after := skipWs afterVal
      match peekByte? after with
      | some 0x2C => cur := skipWs { after with pos := after.pos + 1 }
      | some 0x7D => return (.obj fields, { after with pos := after.pos + 1 })
      | _ => throw "expected ',' or '}' in JSON object"
    return (.obj fields, cur)
  | some b =>
    if b == 0x2D || isDigitByte b then do
      let (n, st') ← parseNumber st
      return (.num n, st')
    else
      throw s!"unexpected byte {b} in JSON"

def parse (input : String) : Except String Value := do
  let st : ParserState := { bytes := input.toUTF8, pos := 0 }
  let (v, rest) ← parseValueAux st 0
  let tail := skipWs rest
  if tail.pos != tail.bytes.size then
    throw "trailing characters after JSON value"
  return v

end

@[expose] public section


def Value.getField? : Value → String → Option Value
  | .obj fields, key =>
    match fields.find? (fun (k, _) => k == key) with
    | some (_, v) => some v
    | none => none
  | _, _ => none

def Value.getBool? (v : Value) (key : String) : Option Bool :=
  match v.getField? key with
  | some (.bool b) => some b
  | _ => none

def Value.getNum? (v : Value) (key : String) : Option JsonNum :=
  match v.getField? key with
  | some (.num n) => some n
  | _ => none

def Value.getInt? (v : Value) (key : String) : Option Int :=
  match v.getField? key with
  | some (.num n) => n.toInt?
  | _ => none

/-- An omitted field is unknown; a supplied field must pass its parser. -/
def Value.readOptional (v : Value) (key : String) (read : Value → String → Option α) :
    Option (Option α) :=
  if (v.getField? key).isNone then some none else (read v key).map some

def Value.getNat? (v : Value) (key : String) : Option Nat := do
  let n ← v.getInt? key
  if n < 0 then none else some n.toNat

def Value.getStr? (v : Value) (key : String) : Option String :=
  match v.getField? key with
  | some (.str s) => some s
  | _ => none

end

end MedCalc.Json
