import { test } from "node:test";
import assert from "node:assert/strict";

import * as functions from "./index";
import { MAX_INSTANCES } from "./options";

type Deployed = { __endpoint?: { maxInstances?: number } };

test("every deployed function has an instance cap", () => {
  const names = Object.keys(functions).sort();
  assert.deepEqual(names, [
    "deleteAccount",
    "reconcileEntitlements",
    "revenueCatWebhook",
    "syncEntitlement",
  ]);
  for (const name of names) {
    const fn = (functions as Record<string, Deployed>)[name];
    const cap = fn.__endpoint?.maxInstances;
    assert.ok(
      typeof cap === "number" && cap >= 1 && cap <= MAX_INSTANCES,
      `${name} has maxInstances ${String(cap)}`,
    );
  }
});

test("the six-hourly reconcile job never runs in parallel", () => {
  const fn = functions.reconcileEntitlements as unknown as Deployed;
  assert.equal(fn.__endpoint?.maxInstances, 1);
});
