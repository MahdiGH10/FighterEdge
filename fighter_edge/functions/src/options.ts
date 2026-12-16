import { setGlobalOptions } from "firebase-functions/v2";

/**
 * Upper bound on instances per function, so a bug, a retry storm or abuse
 * can't scale the backend (and the bill) without limit. Each 2nd-gen
 * instance serves up to 80 requests at once, so 10 instances is far above
 * what this app needs at launch. Raise it only with real traffic numbers.
 */
export const MAX_INSTANCES = 10;

// Read when each function is defined, so this module must be imported
// before any module that defines one (first import in index.ts and in every
// module that calls onCall/onRequest/onSchedule).
setGlobalOptions({ maxInstances: MAX_INSTANCES });
