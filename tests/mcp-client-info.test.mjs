import test from "node:test";
import assert from "node:assert/strict";

import { sanitizeClientInfo } from "../dist/http/routes/mcp.js";

test("sanitizeClientInfo keeps trimmed string fields", () => {
  const info = sanitizeClientInfo({ params: { clientInfo: { name: "  Zed ", version: "0.215.0", title: "Zed Editor" } } });
  assert.deepEqual(info, { name: "Zed", title: "Zed Editor", version: "0.215.0" });
});

test("sanitizeClientInfo drops non-strings, control chars and caps length", () => {
  const info = sanitizeClientInfo({ params: { clientInfo: { name: "a\u0000b\n" + "x".repeat(100), version: 3, title: {} } } });
  assert.equal(info.name.length, 64);
  assert.ok(info.name.startsWith("abx"));
  assert.equal(info.version, null);
  assert.equal(info.title, null);
});

test("sanitizeClientInfo handles missing clientInfo", () => {
  assert.deepEqual(sanitizeClientInfo(null), { name: null, title: null, version: null });
  assert.deepEqual(sanitizeClientInfo({ params: {} }), { name: null, title: null, version: null });
});
