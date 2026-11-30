// @effect-diagnostics nodeBuiltinImport:off - the startup profile is set before Effect loads.
import * as NodeOS from "node:os";
import * as NodePath from "node:path";

const patchedData = NodePath.join(NodeOS.homedir(), ".local", "share", "t3code-patches");
process.env.T3CODE_HOME ??= NodePath.join(patchedData, "t3");
process.env.T3CODE_PROFILE_DIRECTORY ??= NodePath.join(patchedData, "electron");
process.env.T3CODE_DISABLE_AUTO_UPDATE = "true";

require("./compileCache.cjs");
require("./main.cjs");
