import { createVault } from "../../src/index";
import { command, passphrase, reducer } from "../helpers";

const path = process.argv[2];
if (!path) throw new Error("Owned fixture path required");
const vault = await createVault(path, passphrase);
const result = vault.append(command(), reducer);
console.log(JSON.stringify({ result, facts: vault.verify().facts }));
process.stdin.resume();
