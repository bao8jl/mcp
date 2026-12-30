import { z } from "zod";

export const threadContextSchema = z
  .number()
  .describe(
    "The thread identity to execute the code in (default: 8, normal game scripts run on 2)"
  )
  .optional()
  .default(8);

export const maxOutputCharsSchema = z
  .number()
  .describe(
    "Maximum characters to return to the model (default: 6000, max: 32000). Raise only when a single result genuinely needs more; large outputs degrade model performance."
  )
  .optional()
  .default(6000);

export const waitSecondsSchema = z
  .number()
  .min(0)
  .max(60)
  .describe("How long to wait for the code to finish or fail before returning (default: 2, max: 60).")
  .optional()
  .default(2);
