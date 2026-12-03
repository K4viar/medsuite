import { transformSync } from "@babel/core";
import compiler from "babel-plugin-react-compiler";
import { readFileSync } from "node:fs";
import { relative } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("../", import.meta.url));
const sources = ["apps/web/src", "apps/android/src", "packages/medcalc-ui/src", "packages/ui/src"];
let files = 0;
let functions = 0;
let memoSlots = 0;
let errors = 0;

for (const source of sources) {
  const directory = new URL(source + "/", new URL("../", import.meta.url));
  for (const filename of new Bun.Glob("**/*.{ts,tsx,js,jsx}").scanSync({
    cwd: fileURLToPath(directory),
    absolute: true,
  })) {
    if (/\.(test|spec)\./u.test(filename)) continue;
    const code = readFileSync(filename, "utf8");
    files++;
    try {
      transformSync(code, {
        filename,
        configFile: false,
        babelrc: false,
        parserOpts: { plugins: ["typescript", "jsx"] },
        plugins: [
          [
            compiler,
            {
              target: "19",
              panicThreshold: "none",
              logger: {
                logEvent(file, event) {
                  if (event.kind === "CompileSuccess") {
                    functions++;
                    memoSlots += event.memoSlots;
                  } else if (
                    ["CompileError", "CompileSkip", "PipelineError"].includes(event.kind)
                  ) {
                    errors++;
                    const detail = event.detail?.options ?? event.detail;
                    const message = detail?.reason ?? event.reason ?? event.data ?? event.kind;
                    process.stderr.write(
                      `${relative(root, file ?? filename)}:${event.fnLoc?.start.line ?? 1}: ${message}\n`,
                    );
                  }
                },
              },
            },
          ],
        ],
      });
    } catch (error) {
      errors++;
      process.stderr.write(
        `${relative(root, filename)}: ${error instanceof Error ? error.message : String(error)}\n`,
      );
    }
  }
}

if (!functions || errors) process.exitCode = 1;
process.stdout.write(
  `React Compiler: ${files} files, ${functions} compiled functions, ${memoSlots} memo slots, ${errors} errors or skipped functions.\n`,
);
