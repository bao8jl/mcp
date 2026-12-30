const SCANNED_CHARS = 1024;

/** Failure notes stand at the top; further down the same words are part of a real script. */
export function isUnusableDecompiledSource(source: string): boolean {
  const start = source.search(/\S/);
  if (start < 0) return true;
  const head = source.slice(start, start + SCANNED_CHARS).toLowerCase();
  return (
    head.includes("failed to decompile") ||
    head.includes("decompiler server not active") ||
    head.includes("decompiler is not active")
  );
}
