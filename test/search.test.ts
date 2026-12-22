import { describe, it, expect } from "vitest";
import { createI18nSearchAPI } from "fumadocs-core/search/server";

import { i18n } from "@/lib/i18n";
import { searchLocales } from "@/lib/search";

function index(locale: string, slug: string, title: string, content: string) {
  const url = `${locale === "mn" ? "" : `/${locale}`}/docs/${slug}`;
  return {
    locale,
    id: url,
    url,
    title,
    structuredData: {
      headings: [],
      contents: [{ heading: undefined, content }],
    },
  };
}

const api = createI18nSearchAPI("advanced", {
  i18n,
  localeMap: searchLocales,
  indexes: [
    index("mn", "links", "Төлбөрийн линк", "Үүсгэсэн линкээ илгээнэ."),
    index("mn", "webhooks", "Webhooks", "payment_intent.succeeded ирнэ."),
    index("mn", "errors", "Алдаа", "Лавлах жагсаалт."),
    index("en", "webhooks", "Webhooks", "Receive payment events."),
  ],
});

async function get(query: string, locale?: string) {
  const params = new URLSearchParams({ query, ...(locale && { locale }) });
  const res = await api.GET(
    new Request(`https://docs.wire.mn/api/search?${params}`),
  );
  expect(res.status).toBe(200);
  const hits = (await res.json()) as { url: string }[];
  return [...new Set(hits.map((hit) => hit.url))];
}

describe("docs search", () => {
  it.each(i18n.languages)("%s: finds a page", async (locale) => {
    expect((await get("webhook", locale)).length).toBeGreaterThan(0);
  });

  it("without a locale searches the Mongolian docs", async () => {
    expect(await get("webhook")).toEqual(["/docs/webhooks"]);
  });

  it.each(["төлбөр", "ТӨЛБӨР", "үүсгэсэн"])(
    "keeps ө and ү inside a word: %s",
    async (query) => {
      expect(await get(query)).toEqual(["/docs/links"]);
    },
  );

  it("matches an API name with an underscore", async () => {
    expect(await get("payment_intent")).toEqual(["/docs/webhooks"]);
  });
});
