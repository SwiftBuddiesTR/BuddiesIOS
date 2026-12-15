// Reads the learning content from GitHub (content/manifest.json + each module's module.json and
// Markdown lessons), normalizes it, and replaces `buddies.modules`/`buddies.lessons` in one transaction.
//
// Called by .github/workflows/content-sync.yml with the `x-sync-secret` header.
// Buddies shares its Supabase project with another app, so this function's name and its
// secrets carry a `buddies`/`BUDDIES_` prefix.

import { createClient } from "jsr:@supabase/supabase-js@2";
import { timingSafeEqual } from "jsr:@std/crypto@1/timing-safe-equal";

const REPO = Deno.env.get("BUDDIES_CONTENT_REPO") ?? "SwiftBuddiesTR/BuddiesIOS";
const REF = Deno.env.get("BUDDIES_CONTENT_REF") ?? "dev";
const ROOT = Deno.env.get("BUDDIES_CONTENT_PATH") ?? "content";
const SYNC_SECRET = Deno.env.get("BUDDIES_SYNC_SECRET") ?? "";

const RAW_BASE = `https://raw.githubusercontent.com/${REPO}/${REF}/${ROOT}`;
const BLOB_BASE = `https://github.com/${REPO}/blob/${REF}/${ROOT}`;

const SLUG = /^[a-z0-9]+(-[a-z0-9]+)*$/;
const LEVELS = ["beginner", "intermediate", "advanced"] as const;
const WORDS_PER_MINUTE = 200;

type Manifest = { version: number; modules: string[] };

type ModuleFile = {
  title: string;
  summary?: string;
  level?: (typeof LEVELS)[number];
  tags?: string[];
  authors?: { name: string; github?: string }[];
  cover?: string;
  lessons: { slug: string; file: string; title?: string; minutes?: number }[];
};

class ContentError extends Error {}

async function fetchText(path: string): Promise<string> {
  const res = await fetch(`${RAW_BASE}/${path}`, { headers: { "cache-control": "no-cache" } });
  if (!res.ok) throw new ContentError(`${path}: HTTP ${res.status}`);
  return await res.text();
}

async function fetchJSON<T>(path: string): Promise<T> {
  const text = await fetchText(path);
  try {
    return JSON.parse(text) as T;
  } catch (e) {
    throw new ContentError(`${path}: invalid JSON (${(e as Error).message})`);
  }
}

// Relative links and images in lessons point at files next to them in the repo; make them absolute.
function absolutizeLinks(markdown: string, moduleSlug: string): string {
  return markdown.replace(
    /(!?\[[^\]]*\]\()(?!https?:|mailto:|#)([^)\s]+)/g,
    (_, prefix: string, target: string) => {
      const isImage = prefix.startsWith("!");
      const base = isImage ? RAW_BASE : BLOB_BASE;
      return `${prefix}${base}/modules/${moduleSlug}/${target.replace(/^\.\//, "")}`;
    },
  );
}

// Uses the lesson's leading "# Heading" as its title when module.json doesn't set one,
// and drops that heading from the body since the app shows the title separately.
function splitTitle(markdown: string): { heading?: string; body: string } {
  const match = markdown.match(/^\s*#\s+(.+?)\s*\n/);
  if (!match) return { body: markdown.trim() };
  return { heading: match[1], body: markdown.slice(match[0].length).trim() };
}

function readingMinutes(markdown: string): number {
  const words = markdown.replace(/```[\s\S]*?```/g, " ").split(/\s+/).filter(Boolean).length;
  return Math.max(1, Math.ceil(words / WORDS_PER_MINUTE));
}

async function buildModule(slug: string, position: number, problems: string[]) {
  const dir = `modules/${slug}`;
  const mod = await fetchJSON<ModuleFile>(`${dir}/module.json`);

  if (!mod.title?.trim()) problems.push(`${dir}/module.json: "title" is required`);
  if (mod.level && !LEVELS.includes(mod.level)) {
    problems.push(`${dir}/module.json: "level" must be one of ${LEVELS.join(", ")}`);
  }
  if (!Array.isArray(mod.lessons) || mod.lessons.length === 0) {
    problems.push(`${dir}/module.json: "lessons" must list at least one lesson`);
    return null;
  }

  const seen = new Set<string>();
  const lessons = await Promise.all(
    mod.lessons.map(async (entry, index) => {
      if (!SLUG.test(entry.slug ?? "")) problems.push(`${dir}: lesson slug "${entry.slug}" must be kebab-case`);
      if (seen.has(entry.slug)) problems.push(`${dir}: duplicate lesson slug "${entry.slug}"`);
      seen.add(entry.slug);

      const raw = await fetchText(`${dir}/${entry.file}`);
      const { heading, body } = splitTitle(raw);
      const title = entry.title?.trim() || heading;
      if (!title) problems.push(`${dir}/${entry.file}: needs a "title" in module.json or a leading "# Heading"`);
      if (!body) problems.push(`${dir}/${entry.file}: lesson is empty`);

      return {
        slug: entry.slug,
        position: index + 1,
        title: title ?? entry.slug,
        body_md: absolutizeLinks(body, slug),
        estimated_minutes: entry.minutes ?? readingMinutes(body),
        source_url: `${BLOB_BASE}/${dir}/${entry.file}`,
      };
    }),
  );

  return {
    slug,
    title: mod.title?.trim(),
    summary: mod.summary?.trim() ?? "",
    level: mod.level ?? "beginner",
    tags: (mod.tags ?? []).map((t) => t.trim().toLowerCase()).filter(Boolean),
    authors: mod.authors ?? [],
    cover_url: mod.cover ? `${RAW_BASE}/${dir}/${mod.cover}` : null,
    position,
    lesson_count: lessons.length,
    estimated_minutes: lessons.reduce((sum, l) => sum + l.estimated_minutes, 0),
    source_url: `https://github.com/${REPO}/tree/${REF}/${ROOT}/${dir}`,
    lessons,
  };
}

function authorized(req: Request): boolean {
  const given = new TextEncoder().encode(req.headers.get("x-sync-secret") ?? "");
  const expected = new TextEncoder().encode(SYNC_SECRET);
  return SYNC_SECRET.length > 0 && given.length === expected.length && timingSafeEqual(given, expected);
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body, null, 2), {
    status,
    headers: { "content-type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Use POST" }, 405);
  if (!authorized(req)) return json({ error: "Unauthorized" }, 401);

  try {
    const manifest = await fetchJSON<Manifest>("manifest.json");
    if (!Array.isArray(manifest.modules) || manifest.modules.length === 0) {
      throw new ContentError('manifest.json: "modules" must list at least one module slug');
    }

    const problems: string[] = [];
    const invalidSlugs = manifest.modules.filter((s) => !SLUG.test(s));
    if (invalidSlugs.length) problems.push(`manifest.json: slugs must be kebab-case: ${invalidSlugs.join(", ")}`);
    if (new Set(manifest.modules).size !== manifest.modules.length) problems.push("manifest.json: duplicate module slugs");

    const modules = (
      await Promise.all(manifest.modules.map((slug, i) => buildModule(slug, i + 1, problems)))
    ).filter((m) => m !== null);

    // Never apply a partially valid tree: a broken PR shouldn't wipe live lessons.
    if (problems.length) return json({ error: "Content is invalid", problems }, 422);

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
      { auth: { persistSession: false }, db: { schema: "buddies" } },
    );
    const { data, error } = await supabase.rpc("sync_content", { payload: { modules } });
    if (error) throw error;

    return json({ ok: true, repo: REPO, ref: REF, synced: data });
  } catch (e) {
    const status = e instanceof ContentError ? 422 : 500;
    console.error(e);
    return json({ error: (e as Error).message }, status);
  }
});
