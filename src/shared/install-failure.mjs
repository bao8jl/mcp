// Turns raw installer output into a short, actionable failure summary.
// The full log is still shown separately, so the summary must stay compact.

const MAX_SUMMARY_LENGTH = 600;

const NOISE_PATTERNS = [
  /^npm warn\b/i,
  /^npm notice\b/i,
  /^\s*(Updating|Downloading|Downloaded|Compiling|Checking|Fresh|Blocking|Locking|Adding)\b/,
  /^\s*Building \[/,
  /^\$ /,
  /^\[(OK|i|-|dry)\]/,
];

const KNOWN_FAILURES = [
  {
    id: "msvc-linker-missing",
    test: (text) =>
      /linker [`'"]?link\.exe[`'"]? not found/i.test(text)
      || /msvc targets depend on the msvc linker/i.test(text)
      || /Visual Studio.*(not|couldn't be) (found|installed)/i.test(text),
    message: "The Rust adapter could not be linked because the Microsoft C++ Build Tools are missing.",
    hint: "Install \"Visual Studio Build Tools\" with the \"Desktop development with C++\" workload "
      + "(or run: winget install Microsoft.VisualStudio.2022.BuildTools --override \"--wait --passive "
      + "--add Microsoft.VisualStudio.Workload.VCTools --includeRecommended\"), then run the installer again.",
  },
  {
    id: "c-linker-missing",
    test: (text) =>
      /linker [`'"]?(cc|gcc|clang)[`'"]? not found/i.test(text)
      || /error: could not find native static library/i.test(text),
    message: "The Rust adapter could not be linked because a C compiler/linker is missing.",
    hint: process.platform === "darwin"
      ? "Run `xcode-select --install`, then run the installer again."
      : "Install your distribution's build tools (for example `sudo apt install build-essential` "
        + "or `sudo dnf install gcc`), then run the installer again.",
  },
  {
    id: "cargo-missing",
    test: (text) => /Rust and Cargo were not found|Rust toolchain required/i.test(text),
    message: "Rust/Cargo is required to build the native adapter but was not found.",
    hint: "Enable \"Install Rust/Cargo if missing\" in the installer, or install Rust from https://rustup.rs and retry.",
  },
  {
    id: "rust-too-old",
    test: (text) => /requires rustc [\d.]+ or newer|feature `edition\d+` is required/i.test(text),
    message: "The installed Rust toolchain is too old to build the native adapter.",
    hint: "Run `rustup update stable`, then run the installer again.",
  },
  {
    id: "network",
    test: (text) =>
      /failed to (download|get|fetch|query)|spurious network error|Couldn't resolve host|ENOTFOUND|ETIMEDOUT|ECONNRESET|ECONNREFUSED|EAI_AGAIN/i.test(text),
    message: "A download failed while installing dependencies.",
    hint: "Check your internet connection, proxy, or firewall, then run the installer again.",
  },
  {
    id: "file-locked",
    test: (text) => /EBUSY|EPERM|Access is denied|being used by another process/i.test(text),
    message: "A file could not be replaced because it is in use.",
    hint: "Close running AI harnesses or Roblox MCP processes that use this folder, then run the installer again.",
  },
  {
    id: "typescript-missing",
    test: (text) => /TypeScript is missing/i.test(text),
    message: "TypeScript build dependencies are missing.",
    hint: "Run `npm install --include=dev --ignore-scripts` in the Roblox MCP folder, then retry.",
  },
];

export function stripAnsi(value) {
  return String(value || "").replace(/\x1b\[[0-?]*[ -/]*[@-~]/g, "");
}

function isNoise(line) {
  return NOISE_PATTERNS.some((pattern) => pattern.test(line));
}

function truncate(text, max = MAX_SUMMARY_LENGTH) {
  return text.length > max ? `${text.slice(0, max - 1).trimEnd()}…` : text;
}

// Picks the most relevant error lines: explicit `error:` lines first, then the
// last meaningful lines of output.
export function extractErrorLines(output, limit = 6) {
  const lines = stripAnsi(output)
    .split(/\r?\n/)
    .map((line) => line.trimEnd())
    .filter((line) => line.trim() && !isNoise(line.trim()));
  const errorLines = lines.filter((line) =>
    /^\s*(error(\[\w+\])?:|Error:|npm (ERR!|error)\b|fatal:|thread '.*' panicked)/i.test(line)
  );
  const picked = errorLines.length > 0 ? errorLines : lines;
  return [...new Set(picked)].slice(-limit);
}

export function summarizeInstallFailure(output, fallback = "Installation failed.") {
  const text = stripAnsi(output);
  const known = KNOWN_FAILURES.find((failure) => failure.test(text));
  const errorLines = extractErrorLines(text);
  if (known) {
    return {
      code: known.id,
      message: known.message,
      hint: known.hint,
      errorLines,
    };
  }
  return {
    code: "unknown",
    message: truncate(errorLines.join("\n") || fallback),
    hint: "See the command output below for the full log.",
    errorLines,
  };
}
