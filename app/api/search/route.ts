import { source } from "@/lib/source";
import { searchLocales } from "@/lib/search";
import { createFromSource } from "fumadocs-core/search/server";

export const { GET } = createFromSource(source, { localeMap: searchLocales });
