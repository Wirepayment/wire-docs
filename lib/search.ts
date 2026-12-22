import type { AdvancedOptions } from "fumadocs-core/search/server";

// Orama has no Mongolian: with the bare locale every /api/search call on the
// Mongolian docs threw LANGUAGE_NOT_SUPPORTED (500). Its Russian splitter is no
// substitute, it cuts words at ө and ү. So split on anything that is not a
// letter, a digit or "_" (kept so payment_intent stays one word, as in English).
const mongolianTokenizer: NonNullable<AdvancedOptions["tokenizer"]> = {
  language: "mongolian",
  normalizationCache: new Map(),
  tokenize: (raw) =>
    typeof raw === "string"
      ? [
          ...new Set(
            raw
              .normalize("NFC")
              .toLowerCase()
              .split(/[^\p{L}\p{N}_]+/u)
              .filter(Boolean),
          ),
        ]
      : [raw],
};

export const searchLocales = { mn: { tokenizer: mongolianTokenizer } };
