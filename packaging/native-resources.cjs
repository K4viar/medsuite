const { execFileSync } = require("node:child_process");
const { join } = require("node:path");

function checkMacBinaries({ electronPlatformName, appOutDir, packager }) {
  if (electronPlatformName !== "darwin") return;
  const app = packager.appInfo.productFilename;
  const contents = join(appOutDir, app + ".app", "Contents");
  const architectures = execFileSync("lipo", ["-archs", join(contents, "MacOS", app)], {
    encoding: "utf8",
  })
    .trim()
    .split(/\s+/u);
  for (const binary of ["pep-local", "medcalc_native"]) {
    execFileSync("lipo", [
      join(contents, "Resources", "server", binary),
      "-verify_arch",
      ...architectures,
    ]);
  }
}

module.exports = {
  electronVersion: require("../apps/desktop/package.json").devDependencies.electron,
  afterPack: checkMacBinaries,
};
