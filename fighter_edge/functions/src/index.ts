// Must stay the first import: see options.ts.
import "./options";

import { timingSafeEqual } from "node:crypto";

import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { defineSecret } from "firebase-functions/params";
import { HttpsError, onCall, onRequest } from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";
import * as logger from "firebase-functions/logger";

import { RevenueCatEvent } from "./billing";
import { ENFORCE_APP_CHECK } from "./config";
import {
  processRevenueCatEvent,
  reconcileExpiredEntitlements,
  syncEntitlement as syncEntitlementFor,
  usableApiKey,
} from "./entitlements";
import { REVENUECAT_API_KEY } from "./secrets";

initializeApp();

export { deleteAccount } from "./accountDeletion";

// V2 removed the AI coach and the rewarded ads. Their code was deleted from
// this tree; tag archive/ai-v1 keeps the last version that had them.

const REVENUECAT_WEBHOOK_AUTH = defineSecret("REVENUECAT_WEBHOOK_AUTH");

/** Constant-time comparison of the webhook Authorization header. */
function authorizationMatches(received: string, expected: string): boolean {
  const a = Buffer.from(received);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

/**
 * RevenueCat server-to-server subscription lifecycle endpoint.
 *
 * RevenueCat authenticates this endpoint with the configured Authorization
 * header. Events are idempotent and ordered per user by event timestamp, so
 * a delayed cancellation cannot overwrite a newer renewal. TRANSFER re-reads
 * both accounts from RevenueCat (see entitlements.ts).
 */
export const revenueCatWebhook = onRequest(
  { secrets: [REVENUECAT_WEBHOOK_AUTH, REVENUECAT_API_KEY], cors: false },
  async (request, response) => {
    if (request.method !== "POST") {
      response.status(405).send("Method not allowed");
      return;
    }

    const expected = REVENUECAT_WEBHOOK_AUTH.value();
    const received = request.get("authorization") ?? "";
    if (!expected || !authorizationMatches(received, expected)) {
      response.status(401).send("Unauthorized");
      return;
    }

    const raw = request.body as { event?: RevenueCatEvent } | undefined;
    if (!raw?.event) {
      response.status(400).send("Missing event");
      return;
    }

    try {
      const result = await processRevenueCatEvent(getFirestore(), raw.event, {
        apiKey: usableApiKey(REVENUECAT_API_KEY.value()),
        nowMs: Date.now(),
      });
      logger.info("revenuecat_webhook_result", {
        eventType: typeof raw.event.type === "string" ? raw.event.type : "unknown",
        status: result.status,
      });
      response.status(200).json({ status: result.status });
    } catch (error) {
      // Non-2xx makes RevenueCat retry; the ledger keeps a retry idempotent.
      logger.error("revenuecat_webhook_failed", { error: String(error) });
      response.status(500).send("Retry later");
    }
  },
);

/**
 * Pulls the caller's entitlement from RevenueCat right now. The app calls
 * this after a purchase or restore, so Pro activates in seconds and a
 * restore onto a different account works (audit M-3, M-5).
 */
export const syncEntitlement = onCall(
  { secrets: [REVENUECAT_API_KEY], cors: true, enforceAppCheck: ENFORCE_APP_CHECK },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in required.");
    }
    return syncEntitlementFor(getFirestore(), request.auth.uid, {
      apiKey: usableApiKey(REVENUECAT_API_KEY.value()),
      nowMs: Date.now(),
    });
  },
);

/**
 * Every six hours, settles Pro profiles whose expiry has passed: a renewal
 * whose webhook never arrived is recovered, and a lapsed plan is set back to
 * free (audit M-4).
 */
export const reconcileEntitlements = onSchedule(
  {
    schedule: "every 6 hours",
    secrets: [REVENUECAT_API_KEY],
    timeoutSeconds: 300,
    // One run at a time: two overlapping runs would settle the same profiles.
    maxInstances: 1,
  },
  async () => {
    const counts = await reconcileExpiredEntitlements(getFirestore(), {
      apiKey: usableApiKey(REVENUECAT_API_KEY.value()),
      nowMs: Date.now(),
    });
    logger.info("entitlements_reconciled", counts);
  },
);
