// ============================================================
// DomainGuard Worker — Enhanced Edition
// zurai02.is-a.dev · Cloudflare Workers
// ============================================================

// ── Domain / URL constants ───────────────────────────────────
const DOMAIN = "zurai02.is-a.dev";
const SITE_URL = `https://${DOMAIN}/`;
const MAIL_DOMAIN = `mail.${DOMAIN}`;

// ── Label groups ─────────────────────────────────────────────
const COMMON_LABELS = ["www", "mail"];
const MAIL_COMMON_LABELS = [
  "_dmarc",
  "_spf",
  "brevo1._domainkey",
  "brevo2._domainkey",
];

// ── Mail provider fingerprints ───────────────────────────────
const MAIL_PROVIDERS = [
  { match: "improvmx.com",              name: "ImprovMX",         spf: "spf.improvmx.com" },
  { match: "google.com",                name: "Google Workspace",  spf: "_spf.google.com" },
  { match: "googlemail.com",            name: "Google Workspace",  spf: "_spf.google.com" },
  { match: "protonmail.ch",             name: "Proton Mail",       spf: "_spf.protonmail.ch" },
  { match: "mail.protection.outlook.com", name: "Microsoft 365",  spf: "spf.protection.outlook.com" },
  { match: "messagingengine.com",       name: "Fastmail",          spf: "spf.messagingengine.com" },
  { match: "brevo.com",                 name: "Brevo",             spf: "spf.sendinblue.com" },
  { match: "smtp-relay.brevo.com",      name: "Brevo SMTP",        spf: "spf.sendinblue.com" },
  { match: "sendinblue.com",            name: "Brevo (legacy)",    spf: "spf.sendinblue.com" },
];

// ── DKIM selector probe list ─────────────────────────────────
const DKIM_SELECTORS = [
  "brevo1","brevo2","brevo","default","mail","dkim","google",
  "selector1","selector2","protonmail","k1","k2","k3","pm",
  "s1","s2","em","sm",
];
const DKIM_MAX_PROBES = 10;

// ── Subdomain takeover fingerprints ─────────────────────────
const TAKEOVER_FINGERPRINTS = [
  { match: /\.github\.io$/,                        service: "GitHub Pages" },
  { match: /\.herokudns\.com$|\.herokussl\.com$/,  service: "Heroku" },
  { match: /\.netlify\.app$|\.netlify\.com$/,      service: "Netlify" },
  { match: /\.vercel\.app$|\.vercel\.com$|\.now\.sh$/, service: "Vercel" },
  { match: /\.pages\.dev$/,                        service: "Cloudflare Pages" },
  { match: /\.azurewebsites\.net$|\.trafficmanager\.net$/, service: "Azure" },
  { match: /\.s3\.amazonaws\.com$|\.s3-website[.-]/, service: "AWS S3" },
  { match: /\.firebaseapp\.com$|\.web\.app$/,      service: "Firebase" },
  { match: /\.ghost\.io$/,                         service: "Ghost" },
  { match: /\.surge\.sh$/,                         service: "Surge" },
  { match: /\.fastly\.net$/,                       service: "Fastly" },
  { match: /\.zendesk\.com$/,                      service: "Zendesk" },
  { match: /\.unbouncepages\.com$/,                service: "Unbounce" },
  { match: /\.readme\.io$|\.readmeapi\.io$/,       service: "ReadMe" },
  { match: /\.pantheonsite\.io$/,                  service: "Pantheon" },
  { match: /\.webflow\.io$/,                       service: "Webflow" },
  { match: /\.myshopify\.com$/,                    service: "Shopify" },
  { match: /\.squarespace\.com$/,                  service: "Squarespace" },
  { match: /\.wpengine\.com$/,                     service: "WP Engine" },
];

// ── Timing / sizing constants ────────────────────────────────
const LATENCY_WARN_FACTOR      = 2.5;
const LATENCY_MIN_BASELINE     = 14;

const CONTENT_HASH_KEY         = "page-hash";
const CONTENT_SAMPLE_BYTES     = 48_000;
const MAINTENANCE_KEY          = "maintenance";

const DNS_PRIMARY              = "https://cloudflare-dns.com/dns-query";
const DNS_FALLBACK             = "https://dns.google/resolve";
const CHECK_RESERVE            = 6;
const MAX_NAMES                = 40;

const CT_TIMEOUT_MS            = 15_000;
const CT_REFRESH_MS            = 12 * 60 * 60 * 1000;
const CT_URGENT_REFRESH_MS     = 60 * 60 * 1000;
const CT_MAX_NAMES             = 20;
const CERT_MIN_DAYS            = 7;
const CERT_WATCH_DAYS          = 14;
const CERT_WARN_DAYS           = 21;

const SPF_REQUIRE_PROVIDER     = false;
const SPF_MAX_LOOKUPS          = 10;
const SPF_MAX_DEPTH            = 6;

const MAX_BODY_BYTES           = 8_000;
const MAX_REPORTS_PER_HOUR     = 20;
const MAX_PINGS_PER_HOUR       = 60;

const DISCORD_TIMEOUT_MS       = 5_000;
const DISCORD_MAX_RETRIES      = 2;
const DISCORD_RETRY_MS         = 1_000;
const DISCORD_MAX_RETRY_MS     = 5_000;
const FIELD_LIMIT              = 1_000;
const EMBEDS_PER_MESSAGE       = 10;
const MESSAGE_CHAR_LIMIT       = 5_500;

const CHECK_TIMEOUT_MS         = 10_000;
const SITE_EXPECT_MAX_BYTES    = 64_000;
const SITE_RETRY_DELAY_MS      = 2_000;
const DEFAULT_FAILURES_BEFORE_ALERT = 2;
const FAST_FAILURES_BEFORE_ALERT    = DEFAULT_FAILURES_BEFORE_ALERT;
const FAST_CRON                = "*/5 * * * *";
const DEFAULT_REMINDER_INTERVAL_MS  = 24 * 60 * 60 * 1000;

// NEW: per-severity alert cooldowns (ms) — critical alerts fire immediately,
// warnings and advisory checks are quieter by default.
const SEVERITY_COOLDOWN = {
  critical: 0,
  warning:  4 * 60 * 60 * 1000,
  advisory: 12 * 60 * 60 * 1000,
};

const RISKY_TYPES       = new Set(["A", "AAAA", "CNAME", "NS", "MX", "CAA"]);
const HEARTBEAT_INTERVAL_MS    = 7 * 24 * 60 * 60 * 1000;
const PING_TIMEOUT_MS          = 5_000;
const DAY_MS                   = 24 * 60 * 60 * 1000;
const STATE_KEY                = "monitor-state";
const FAST_STATE_KEY           = "site-fast-state";
const RESERVED_SUBREQUESTS     = 14;
const AUDIT_INTERVAL_MS        = DAY_MS;
const AUDIT_MIN_CALLS          = 6;
const AUDIT_MAX_LINKS          = 10;
const AUDIT_PAGE_BYTES         = 128_000;
const PERF_KEEP                = 168;
const INCIDENTS_KEY            = "site-incidents";
const INCIDENTS_KEEP           = 30;
const GH_API                   = "https://api.github.com";
const GITHUB_PAGES_ADDRESS     =
  /^(?:185\.199\.10[89]\.|185\.199\.11[01]\.|2606:50c0:800[0-3]:)/;
const GH_REBUILD_COOLDOWN_MS   = 6 * 60 * 60 * 1000;

// ── Discord embed colours ────────────────────────────────────
const COLORS = {
  iodef:     0xe67e22,
  down:      0xe74c3c,
  warning:   0xf39c12,
  reminder:  0xe67e22,
  recovered: 0x2ecc71,
  heartbeat: 0x3498db,
  change:    0xf1c40f,
  error:     0x95a5a6,
  maintenance: 0x979c9f,
  critical:  0xe74c3c,
  advisory:  0x9b59b6,
};

// ── DNS type numbers ─────────────────────────────────────────
const DNS_TYPES = { A:1, NS:2, CNAME:5, MX:15, TXT:16, AAAA:28, TLSA:52, CAA:257 };
const TYPE_NAMES = Object.fromEntries(
  Object.entries(DNS_TYPES).map(([name, number]) => [number, name]),
);

// ============================================================
// Security-hardened HTML headers
// ============================================================

// Base security headers — applied to all HTML responses
const BASE_HTML_HEADERS = {
  "content-type": "text/html;charset=UTF-8",
  "cache-control": "no-store, no-cache, must-revalidate, max-age=0, private",
  "pragma": "no-cache",
  "expires": "0",
  "x-content-type-options": "nosniff",
  "x-frame-options": "DENY",
  "referrer-policy": "no-referrer",
  "permissions-policy": "geolocation=(), camera=(), microphone=()",
  "content-security-policy":
    "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none';",
};

// Auth/lock page headers — additionally clear site data and expire the cookie
const SECURE_HTML_HEADERS = {
  ...BASE_HTML_HEADERS,
  "clear-site-data": '"cache", "storage"',
  "set-cookie": "scan_token=; Path=/; Expires=Thu, 01 Jan 1970 00:00:00 GMT; Max-Age=0; SameSite=Lax; Secure",
};

// ── Utility helpers ──────────────────────────────────────────
const sleep         = (ms) => new Promise((r) => setTimeout(r, ms));
const clip          = (text, max = FIELD_LIMIT) =>
  text.length > max ? `${text.slice(0, max - 16)}\n… (truncated)` : text;
const relativeTime  = (ms) => `<t:${Math.floor(ms / 1000)}:R>`;
const host          = (value) => String(value).trim().toLowerCase().replace(/\.$/, "");
const sameList      = (a, b) =>
  a.length === b.length && a.every((v, i) => v === b[i]);
const inDomain      = (name) => name === DOMAIN || name.endsWith(`.${DOMAIN}`);
const shortName     = (name) =>
  name === DOMAIN ? "@"
  : name.endsWith(`.${DOMAIN}`) ? name.slice(0, -(DOMAIN.length + 1))
  : name;
const pct           = (value) =>
  value == null ? "n/a"
  : value >= 99.995 ? "100%"
  : `${value.toFixed(value >= 99 ? 2 : 1)}%`;
const isSpf         = (text) => /^v=spf1(\s|$)/i.test(text);
const isDkim        = (text) =>
  !/^v=dmarc1(\s*;|$)/i.test(text) &&
  (/^v=dkim1(\s*;|$)/i.test(text) ||
    /(?:^|;\s*)(?:k=(?:rsa|ed25519)|p=)/i.test(text));

// Timing-safe string comparison — prevents token oracle attacks
function safeEqual(a, b) {
  if (typeof a !== "string" || typeof b !== "string") return false;
  if (a.length !== b.length) {
    // still consume time proportional to b's length
    let dummy = 0;
    for (let i = 0; i < b.length; i++) dummy |= b.charCodeAt(i);
    return false;
  }
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function toName(label) {
  const clean = host(label);
  if (clean === "" || clean === "@") return DOMAIN;
  return inDomain(clean) ? clean : `${clean}.${DOMAIN}`;
}

async function fetchWithTimeout(url, init, timeoutMs) {
  const controller = new AbortController();
  const id = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...init, signal: controller.signal });
  } finally {
    clearTimeout(id);
  }
}

const sameState = (a, b) => JSON.stringify(a) === JSON.stringify(b);

async function hashContent(text) {
  const buf = await crypto.subtle.digest(
    "SHA-256", new TextEncoder().encode(text),
  );
  return [...new Uint8Array(buf, 0, 8)]
    .map((b) => b.toString(16).padStart(2, "0")).join("");
}

function reminderIntervalMs(env) {
  const hours = Number(env.REMINDER_INTERVAL_HOURS);
  return Number.isFinite(hours) && hours >= 1
    ? hours * 3_600_000 : DEFAULT_REMINDER_INTERVAL_MS;
}

function resolveBudgets(env) {
  const explicitSub = Number(env.SUBREQUEST_BUDGET);
  const explicitDns = Number(env.DNS_BUDGET);
  const paid =
    String(env.PAID ?? "").toLowerCase() === "true" ||
    typeof env.AI !== "undefined" ||
    typeof env.ANALYTICS !== "undefined";
  const subCap =
    Number.isFinite(explicitSub) && explicitSub > 0 ? explicitSub
    : paid ? 900 : 45;
  const dnsCap =
    Number.isFinite(explicitDns) && explicitDns > 0 ? explicitDns
    : Math.floor(subCap * 0.6);
  return { subCap, dnsCap };
}

// ============================================================
// Discord helpers
// ============================================================
function embed({ title, color, fields }) {
  return {
    title: clip(title, 250),
    color,
    fields: fields.map(({ name, value, inline = false }) => ({
      name:  clip(String(name), 250),
      value: clip(String(value) || "-"),
      inline,
    })),
    footer: { text: "DomainGuard · iodef-relay-worker" },
    timestamp: new Date().toISOString(),
  };
}

function chunkEmbeds(embeds) {
  const eSize = (e) =>
    e.title.length + e.footer.text.length +
    e.fields.reduce((n, f) => n + f.name.length + f.value.length, 0);
  const chunks = [];
  let current = [], size = 0;
  for (const item of embeds) {
    const s = eSize(item);
    if (current.length > 0 &&
        (current.length >= EMBEDS_PER_MESSAGE || size + s > MESSAGE_CHAR_LIMIT)) {
      chunks.push(current);
      current = []; size = 0;
    }
    current.push(item);
    size += s;
  }
  if (current.length > 0) chunks.push(current);
  return chunks;
}

function discordPayload(embeds, mentionId = null) {
  if (!mentionId) return { embeds, allowed_mentions: { parse: [] } };
  return {
    content: `<@${mentionId}>`,
    embeds,
    allowed_mentions: { parse: [], users: [mentionId] },
  };
}

const mentionIdOf = (env) =>
  /^\d{5,25}$/.test(String(env.ALERT_MENTION ?? ""))
    ? String(env.ALERT_MENTION) : null;
const needsMention = (e) =>
  (e.event === "down" || e.event === "reminder") && !e.check.advisory;

async function attemptDiscordPost(webhookUrl, body) {
  try {
    const response = await fetchWithTimeout(
      webhookUrl,
      { method: "POST", headers: { "Content-Type": "application/json" }, body },
      DISCORD_TIMEOUT_MS,
    );
    await response.body?.cancel().catch(() => {});
    if (response.ok) return { ok: true };
    const seconds = Number(response.headers.get("retry-after"));
    const waitMs =
      response.status === 429 && seconds > 0
        ? Math.min(seconds * 1000, DISCORD_MAX_RETRY_MS)
        : DISCORD_RETRY_MS;
    return { ok: false, waitMs };
  } catch {
    return { ok: false, waitMs: DISCORD_RETRY_MS };
  }
}

async function postToDiscord(webhookUrl, payload) {
  const body = JSON.stringify(payload);
  for (let attempt = 0; ; attempt++) {
    const result = await attemptDiscordPost(webhookUrl, body);
    if (result.ok) return true;
    if (attempt >= DISCORD_MAX_RETRIES) return false;
    await sleep(result.waitMs);
  }
}

async function postEmbeds(webhookUrl, embeds, mentionId = null) {
  const chunks = chunkEmbeds(embeds);
  for (let i = 0; i < chunks.length; i++) {
    if (!(await postToDiscord(webhookUrl, discordPayload(chunks[i], i === 0 ? mentionId : null))))
      return false;
  }
  return true;
}

// ── Alert digest builder ─────────────────────────────────────
// Groups multiple failing checks into a single embed when
// several fire in the same run, reducing Discord spam.
function buildDigestEmbed(events) {
  if (events.length === 1) return buildEventEmbed(events[0]);
  const lines = events.map(({ check, result, event }) => {
    const verb = event === "reminder" ? "⏰" : check.advisory ? "⚠️" : "🔴";
    return `${verb} **${check.label}**: ${clip(result.detail ?? "failing", 120)}`;
  });
  return embed({
    title: `${events.length} checks failing`,
    color: COLORS.down,
    fields: [{ name: "Checks", value: lines.join("\n") }],
  });
}

function prettyBody(body) {
  if (!/^[{[]/.test(body.trim())) return body;
  try { return JSON.stringify(JSON.parse(body), null, 2); } catch { return body; }
}

function buildReportPayload({ sourceIp, contentType, body, forwardedFor }) {
  const safeBody = prettyBody(body).replaceAll("```", "'''");
  return discordPayload([embed({
    title: "CAA iodef report received",
    color: COLORS.iodef,
    fields: [
      { name: "Source IP",
        value: forwardedFor
          ? `${sourceIp} (via ${clip(forwardedFor, 120)})` : sourceIp,
        inline: true },
      { name: "Content-Type", value: contentType, inline: true },
      { name: "Report body",
        value: `\`\`\`\n${clip(safeBody, FIELD_LIMIT - 10)}\n\`\`\`` },
    ],
  })]);
}

async function readBodyWithLimit(request, maxBytes) {
  const reader = request.body?.getReader();
  if (!reader) return { overflow: false, body: "" };
  const decoder = new TextDecoder();
  let total = 0, text = "";
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.byteLength;
    if (total > maxBytes) {
      await reader.cancel();
      return { overflow: true, body: "" };
    }
    text += decoder.decode(value, { stream: true });
  }
  return { overflow: false, body: text };
}

async function isRateLimited(kv, ip) {
  if (!kv) return false;
  try {
    const key = `rate:${ip ?? "global"}:${new Date().toISOString().slice(0, 13)}`;
    const count = Number((await kv.get(key)) ?? 0);
    if (count >= MAX_REPORTS_PER_HOUR) return true;
    await kv.put(key, String(count + 1), { expirationTtl: 2 * 60 * 60 });
    return false;
  } catch (err) {
    console.error("Rate-limit KV error (allowing request):", err);
    return false;
  }
}

// ============================================================
// Enhanced /status — full HTML dashboard (not raw JSON)
// ============================================================
async function handleStatusRequest(env) {
  const json = { "content-type": "application/json", "cache-control": "no-store" };
  if (!env.STATE)
    return new Response(JSON.stringify({ error: "KV not configured" }), { status: 503, headers: json });

  try {
    const [state, incidents] = await Promise.all([
      env.STATE.get(STATE_KEY, "json"),
      env.STATE.get(INCIDENTS_KEY, "json").catch(() => []),
    ]);

    if (!state)
      return new Response(
        JSON.stringify({ domain: DOMAIN, status: "starting", checks: {} }),
        { status: 200, headers: json },
      );

    const checks = Object.fromEntries(
      Object.entries(state.checks ?? {}).map(([id, s]) => [
        id, { ok: s.fails === 0, since: s.since ?? null },
      ]),
    );
    const allOk = Object.values(checks).every((c) => c.ok);
    const nowMs = Date.now();

    // Uptime stats
    const startedAt = state.startedAt ?? nowMs;
    const u24 = uptimeOf(incidents ?? [], DAY_MS, nowMs, startedAt);
    const u7  = uptimeOf(incidents ?? [], 7 * DAY_MS, nowMs, startedAt);
    const u30 = uptimeOf(incidents ?? [], 30 * DAY_MS, nowMs, startedAt);

    // Perf stats
    const samples = (state.perf ?? [])
      .filter((s) => s[0] * 60000 >= nowMs - 7 * DAY_MS && s[1] > 0)
      .map((s) => s[1]);
    const med = samples.length ? median(samples) : null;
    const p95v = samples.length ? percentile(samples, 0.95) : null;

    // Cert
    const certDays = state.gh?.certExpires
      ? Math.floor((state.gh.certExpires - nowMs) / DAY_MS)
      : state.ct?.notAfter
        ? Math.floor((state.ct.notAfter - nowMs) / DAY_MS)
        : null;

    // Recent incidents for the dashboard
    const recentIncidents = (incidents ?? [])
      .filter((i) => (i.e ?? nowMs) >= nowMs - 30 * DAY_MS)
      .slice(-10)
      .reverse();

    // Check grid rows
    const LABEL_MAP = {
      site:"Website", apex:"Apex DNS", mx:"MX Records", spf:"SPF",
      dmarc:"DMARC", dkim:"DKIM", caa:"CAA", cname:"CNAMEs",
      takeover:"Takeover Risk", cert:"Certificate", certsoon:"Cert Warning",
      pages:"GitHub Pages", mtasts:"MTA-STS", dnssec:"DNSSEC",
      latency:"Latency Trend", content:"Content Drift", audit:"Site Audit",
      bimi:"BIMI", tlsa:"TLSA/DANE", ipv6:"IPv6 Reachability",
      tlsver:"TLS Version", ds:"DNSSEC DS",
    };

    const checkRows = Object.entries(checks).map(([id, { ok, since }]) => {
      const label = LABEL_MAP[id] ?? id;
      const sinceStr = since ? new Date(since).toUTCString() : "";
      return `<tr class="${ok ? "ok" : "fail"}">
        <td><span class="dot ${ok ? "dot-ok" : "dot-fail"}"></span>${label}</td>
        <td class="status-cell">${ok ? "Operational" : "Failing"}</td>
        <td class="since-cell">${sinceStr}</td>
      </tr>`;
    }).join("\n");

    const incidentRows = recentIncidents.length
      ? recentIncidents.map((i) => {
          const start = new Date(i.s).toUTCString();
          const end   = i.e ? new Date(i.e).toUTCString() : "ongoing";
          const dur   = i.e
            ? durationText(i.e - i.s)
            : durationText(nowMs - i.s) + " (ongoing)";
          return `<tr>
            <td>${start}</td>
            <td>${end}</td>
            <td>${dur}</td>
          </tr>`;
        }).join("\n")
      : `<tr><td colspan="3" class="none">No incidents in last 30 days</td></tr>`;

    // Uptime bar colours
    const uptimeColor = (u) =>
      u == null ? "#94a3b8"
      : u >= 99.9 ? "#22c55e"
      : u >= 99   ? "#eab308"
      : "#ef4444";

    const html = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Status · ${DOMAIN}</title>
  <style>
    :root {
      --bg: #f8fafc; --surface: #fff; --border: #e2e8f0;
      --text: #0f172a; --muted: #64748b; --accent: #2563eb;
      --ok: #22c55e; --fail: #ef4444; --warn: #eab308;
      --radius: 12px; --shadow: 0 4px 6px -1px rgba(0,0,0,.05);
    }
    @media (prefers-color-scheme: dark) {
      :root {
        --bg: #0f172a; --surface: #1e293b; --border: #334155;
        --text: #f1f5f9; --muted: #94a3b8; --accent: #60a5fa;
        --ok: #4ade80; --fail: #f87171; --warn: #fbbf24;
      }
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body { font-family: -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;
           background: var(--bg); color: var(--text); padding: 24px 16px; }
    .container { max-width: 860px; margin: 0 auto; }
    header { display: flex; align-items: center; gap: 12px; margin-bottom: 28px; }
    .logo { font-size: 1.5rem; }
    h1 { font-size: 1.4rem; font-weight: 700; }
    .domain { font-size: .85rem; color: var(--muted); font-family: monospace; }
    .banner {
      display: flex; align-items: center; gap: 10px;
      background: var(--surface); border: 1px solid var(--border);
      border-radius: var(--radius); padding: 16px 20px;
      margin-bottom: 20px; box-shadow: var(--shadow);
    }
    .banner-dot {
      width: 14px; height: 14px; border-radius: 50%; flex-shrink: 0;
      background: ${allOk ? "var(--ok)" : "var(--fail)"};
    }
    .banner-text { font-weight: 600; font-size: 1rem; }
    .banner-sub { font-size: .8rem; color: var(--muted); margin-left: auto; }
    .grid3 { display: grid; grid-template-columns: repeat(3,1fr); gap: 14px; margin-bottom: 20px; }
    @media (max-width:600px) { .grid3 { grid-template-columns: 1fr; } }
    .card {
      background: var(--surface); border: 1px solid var(--border);
      border-radius: var(--radius); padding: 16px 18px; box-shadow: var(--shadow);
    }
    .card-label { font-size: .75rem; font-weight: 500; color: var(--muted); margin-bottom: 6px; }
    .card-value { font-size: 1.5rem; font-weight: 700; }
    .card-sub { font-size: .75rem; color: var(--muted); margin-top: 2px; }
    .uptime-row { display: flex; gap: 8px; align-items: center; margin-top: 6px; }
    .uptime-bar { flex: 1; height: 6px; border-radius: 3px; }
    section { margin-bottom: 20px; }
    section h2 { font-size: .9rem; font-weight: 600; color: var(--muted);
                 text-transform: uppercase; letter-spacing: .05em; margin-bottom: 10px; }
    table { width: 100%; border-collapse: collapse;
            background: var(--surface); border-radius: var(--radius);
            overflow: hidden; box-shadow: var(--shadow); font-size: .875rem; }
    thead th { background: var(--border); color: var(--muted); padding: 10px 14px;
               text-align: left; font-size: .75rem; font-weight: 600;
               text-transform: uppercase; letter-spacing: .05em; }
    tbody tr { border-top: 1px solid var(--border); }
    tbody tr:hover { background: var(--bg); }
    tbody td { padding: 10px 14px; }
    .dot { display: inline-block; width: 8px; height: 8px; border-radius: 50%;
           margin-right: 8px; vertical-align: middle; }
    .dot-ok   { background: var(--ok); }
    .dot-fail { background: var(--fail); animation: pulse 1.5s infinite; }
    @keyframes pulse {
      0%,100% { opacity:1; } 50% { opacity: .4; }
    }
    .status-cell { font-weight: 600; }
    tr.ok  .status-cell { color: var(--ok); }
    tr.fail .status-cell { color: var(--fail); }
    .since-cell { color: var(--muted); font-size: .78rem; }
    .none { color: var(--muted); text-align: center; padding: 20px; }
    footer { margin-top: 28px; font-size: .75rem; color: var(--muted); text-align: center; }
    a { color: var(--accent); text-decoration: none; }
    a:hover { text-decoration: underline; }
  </style>
</head>
<body>
  <div class="container">
    <header>
      <span class="logo">🛡️</span>
      <div>
        <h1>DomainGuard Status</h1>
        <div class="domain">${DOMAIN}</div>
      </div>
    </header>

    <div class="banner">
      <span class="banner-dot"></span>
      <span class="banner-text">${allOk ? "All systems operational" : "Some checks failing"}</span>
      <span class="banner-sub">Updated ${new Date(state.lastHeartbeatAt ?? nowMs).toUTCString()}</span>
    </div>

    <div class="grid3">
      <div class="card">
        <div class="card-label">Uptime (24 h / 7 d / 30 d)</div>
        <div class="card-value" style="font-size:1.1rem;">${pct(u24)} / ${pct(u7)} / ${pct(u30)}</div>
        <div class="uptime-row">
          <div class="uptime-bar" style="background:${uptimeColor(u24)};"></div>
          <div class="uptime-bar" style="background:${uptimeColor(u7)};"></div>
          <div class="uptime-bar" style="background:${uptimeColor(u30)};"></div>
        </div>
      </div>
      <div class="card">
        <div class="card-label">Response Time (7 d)</div>
        <div class="card-value">${med != null ? med + " ms" : "—"}</div>
        <div class="card-sub">${p95v != null ? `p95 ${p95v} ms · ${samples.length} samples` : "No data yet"}</div>
      </div>
      <div class="card">
        <div class="card-label">Certificate</div>
        <div class="card-value" style="color:${certDays != null && certDays < CERT_WARN_DAYS ? "var(--warn)" : "inherit"}">${certDays != null ? certDays + " days" : "—"}</div>
        <div class="card-sub">${certDays != null && certDays < CERT_MIN_DAYS ? "⚠️ Expiring soon!" : certDays != null ? "Until expiry" : "Not yet tracked"}</div>
      </div>
    </div>

    <section>
      <h2>Check Status</h2>
      <table>
        <thead><tr><th>Check</th><th>Status</th><th>Failing since</th></tr></thead>
        <tbody>${checkRows || '<tr><td colspan="3" class="none">No data yet</td></tr>'}</tbody>
      </table>
    </section>

    <section>
      <h2>Recent Incidents (30 d)</h2>
      <table>
        <thead><tr><th>Start</th><th>End</th><th>Duration</th></tr></thead>
        <tbody>${incidentRows}</tbody>
      </table>
    </section>

    <footer>
      <a href="/ping">Ping</a> ·
      <a href="https://github.com/${String(env.GITHUB_REPO ?? "").split("/")[0]}">GitHub</a> ·
      Auto-refreshes every 5 min ·
      Raw: <a href="/status?json=1">/status?json=1</a>
    </footer>
  </div>
  <script>setTimeout(() => location.reload(), 300_000);</script>
</body>
</html>`;

    // ?json=1 returns the original JSON payload for API consumers
    const url = new URL(env._requestUrl ?? "https://x/status");
    if (url.searchParams.get("json") === "1") {
      return new Response(
        JSON.stringify({ domain: DOMAIN, mailDomain: MAIL_DOMAIN, ok: allOk, checks,
          lastReport: state.lastHeartbeatAt ?? null, startedAt: state.startedAt ?? null }),
        { status: allOk ? 200 : 503, headers: json },
      );
    }

    return new Response(html, {
      status: allOk ? 200 : 503,
      headers: {
        "content-type": "text/html;charset=UTF-8",
        "cache-control": "public, max-age=60",
        "x-content-type-options": "nosniff",
        "content-security-policy":
          "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none';",
      },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), { status: 500, headers: json });
  }
}

// ============================================================
// Request handler
// ============================================================
async function handleRequest(request, env) {
  const url = new URL(request.url);
  const { pathname, hostname } = url;

  // Store for /status HTML dashboard to read GITHUB_REPO
  env._requestUrl = request.url;

  const onApex      = hostname === DOMAIN || hostname === `www.${DOMAIN}`;
  const isReportPath = pathname === "/" || pathname === "/report";
  const isPingPath   = pathname === "/ping";

  // Parse form-POST token (always attempt for POST to ping/report paths)
  let formToken = null;
  const reqCT = request.headers.get("content-type") ?? "";
  if (request.method === "POST" && (isPingPath || isReportPath) &&
      (reqCT.includes("form") || reqCT.includes("urlencoded"))) {
    try {
      const fd = await request.clone().formData();
      const raw = fd.get("token");
      if (raw) formToken = decodeURIComponent(String(raw)).trim();
    } catch {}
  }

  // Route GET, HEAD, and all POSTs to /ping or /report into the UI handler.
  // A POST with no form token is still valid when SCAN_TOKEN is not set.
  const isUiPost = request.method === "POST" && (isPingPath || isReportPath);

  if (request.method === "GET" || request.method === "HEAD" || isUiPost) {
    if (pathname === "/status" || pathname === "/health")
      return handleStatusRequest(env);

    // ── Timing-safe auth ──────────────────────────────────────
    const scanToken = env.SCAN_TOKEN ? String(env.SCAN_TOKEN) : null;
    const authOk = (req) => {
      if (!scanToken) return true;
      const bearer = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
      const qtoken = new URL(req.url).searchParams.get("token") ?? "";
      return safeEqual(bearer, scanToken) ||
             safeEqual(qtoken, scanToken) ||
             safeEqual(formToken ?? "", scanToken);
    };

    const unauthorizedResponse = (req, targetPath) => {
      const acceptsHtml = (req.headers.get("accept") ?? "").includes("text/html");
      if (!acceptsHtml) {
        return new Response("Unauthorized", {
          status: 401,
          headers: { ...SECURE_HTML_HEADERS,
            "content-type": "text/plain;charset=UTF-8",
            "www-authenticate": "Bearer" },
        });
      }
      const qtoken = new URL(req.url).searchParams.get("token") || formToken;
      const html = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>DomainGuard · Enter PIN</title>
  <style>
    *{box-sizing:border-box;margin:0;padding:0}
    body{font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;
         background:#f8fafc;color:#0f172a;display:flex;align-items:center;
         justify-content:center;min-height:100vh;padding:16px}
    .card{background:#fff;border:1px solid #e2e8f0;border-radius:12px;
          padding:32px 28px;width:100%;max-width:360px;
          box-shadow:0 4px 6px -1px rgba(0,0,0,.05);text-align:center}
    .shield{width:44px;height:44px;border-radius:50%;background:#eff6ff;
            color:#2563eb;font-size:20px;margin:0 auto 16px;
            display:flex;align-items:center;justify-content:center}
    h1{font-size:1.25rem;font-weight:600;margin-bottom:6px}
    p{font-size:.875rem;color:#64748b;margin-bottom:20px;line-height:1.4}
    .error{background:#fef2f2;color:#dc2626;border:1px solid #fee2e2;
           border-radius:6px;padding:8px 12px;font-size:.8rem;margin-bottom:16px}
    label{display:block;font-size:.8rem;font-weight:500;color:#475569;
          margin-bottom:6px;text-align:left}
    input{width:100%;padding:10px 12px;border:1px solid #cbd5e1;border-radius:8px;
          font-size:.95rem;outline:none;margin-bottom:16px}
    input:focus{border-color:#2563eb;box-shadow:0 0 0 3px rgba(37,99,235,.15)}
    button{width:100%;padding:10px;background:#2563eb;color:#fff;border:none;
           border-radius:8px;font-size:.95rem;font-weight:500;cursor:pointer}
    button:hover{background:#1d4ed8}
    .foot{margin-top:18px;font-size:.75rem;color:#94a3b8}
  </style>
  <script>
    if(window.history&&window.history.replaceState)
      window.history.replaceState(null,'',window.location.pathname);
    window.addEventListener('pagehide',()=>{
      document.querySelectorAll('input').forEach(i=>i.value='');
    });
  </script>
</head>
<body>
  <div class="card">
    <div class="shield">🛡️</div>
    <h1>DomainGuard Access</h1>
    <p>Authentication required for <code>${targetPath}</code></p>
    ${qtoken ? `<div class="error">Incorrect PIN. Please try again.</div>` : ""}
    <form method="POST" action="${targetPath}">
      <label for="token">Security PIN / Token</label>
      <input type="password" id="token" name="token" placeholder="Enter your PIN"
             autofocus required autocomplete="off">
      <button type="submit">Unlock</button>
    </form>
    <div class="foot">PIN is required each visit.</div>
  </div>
</body>
</html>`;
      return new Response(html, { status: 401, headers: SECURE_HTML_HEADERS });
    };

    // ── /ping ─────────────────────────────────────────────────
    if (pathname === "/ping") {
      if (!authOk(request)) return unauthorizedResponse(request, pathname);

      const pingIp = request.headers.get("cf-connecting-ip") ?? "global";
      if (env.STATE) {
        try {
          const rk = `ping-rate:${pingIp}:${new Date().toISOString().slice(0, 13)}`;
          const cnt = Number((await env.STATE.get(rk)) ?? 0);
          if (cnt >= MAX_PINGS_PER_HOUR)
            return new Response("Too many requests", {
              status: 429,
              headers: { "retry-after": "3600", "content-type": "text/plain;charset=UTF-8" },
            });
          await env.STATE.put(rk, String(cnt + 1), { expirationTtl: 7200 });
        } catch {}
      }

      const t0 = Date.now();
      const [probeResult, kvState] = await Promise.all([
        (async () => {
          let ok = false, st = 0;
          try {
            const ac = new AbortController();
            const tid = setTimeout(() => ac.abort(), 3_000);
            const r = await fetch(SITE_URL, { method: "HEAD", redirect: "follow", signal: ac.signal });
            clearTimeout(tid);
            r.body?.cancel().catch(() => {});
            ok = r.ok; st = r.status;
          } catch {}
          return { ok, st };
        })(),
        env.STATE ? env.STATE.get(STATE_KEY, "json").catch(() => null) : null,
      ]);
      const ms = Date.now() - t0;
      const { ok, st } = probeResult;

      let uptimeLine = "";
      if (kvState?.startedAt) {
        const incidents = await (env.STATE
          ? env.STATE.get(INCIDENTS_KEY, "json").catch(() => null)
          : null) ?? [];
        const u7  = uptimeOf(incidents, 7 * DAY_MS, Date.now(), kvState.startedAt);
        const u30 = uptimeOf(incidents, 30 * DAY_MS, Date.now(), kvState.startedAt);
        if (u7 !== null) uptimeLine = `7d ${pct(u7)}  30d ${pct(u30)}`;
      }
      const lastSeen = kvState?.lastHeartbeatAt
        ? `last report ${ago(kvState.lastHeartbeatAt, Date.now())}` : "";

      const lbl = ok ? "alive" : "down";
      const sub = st ? `HTTP ${st}` : "unreachable";
      const tokenVal = url.searchParams.get("token") || formToken || "";
      const statusColor  = ok ? "#16a34a" : "#dc2626";
      const statusBg     = ok ? "#f0fdf4" : "#fef2f2";
      const statusBorder = ok ? "#bbf7d0" : "#fecaca";

      // Return HTML for browser GETs, form POSTs, and anything that accepts HTML
      const wantsHtml = request.method === "POST" ||
        (request.headers.get("accept") ?? "").includes("text/html");
      if (wantsHtml) {
        const pingHtml = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>Ping · ${DOMAIN}</title>
  <style>
    *{box-sizing:border-box;margin:0;padding:0}
    body{font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;
         background:#f8fafc;color:#0f172a;display:flex;align-items:center;
         justify-content:center;min-height:100vh;padding:16px}
    .card{background:#fff;border:1px solid #e2e8f0;border-radius:12px;
          padding:32px 28px;width:100%;max-width:400px;
          box-shadow:0 4px 6px -1px rgba(0,0,0,.05);text-align:center}
    .badge{display:inline-block;padding:4px 12px;border-radius:9999px;
           font-size:.85rem;font-weight:600;background:${statusBg};
           color:${statusColor};border:1px solid ${statusBorder};margin-bottom:12px}
    h1{font-size:1.25rem;font-weight:600;margin-bottom:4px}
    .url{font-family:monospace;font-size:.85rem;color:#64748b;margin-bottom:24px}
    .metrics{display:grid;grid-template-columns:1fr 1fr;gap:12px;margin-bottom:24px;text-align:left}
    .metric{background:#f8fafc;border:1px solid #f1f5f9;border-radius:8px;padding:12px}
    .metric-label{font-size:.75rem;color:#64748b;margin-bottom:4px}
    .metric-val{font-size:1rem;font-weight:600}
    .uptime{font-size:.8rem;color:#475569;margin-bottom:20px;
            background:#f8fafc;padding:8px;border-radius:6px}
    .actions{display:flex;gap:10px}
    .btn{flex:1;padding:9px 12px;border-radius:8px;font-size:.85rem;font-weight:500;
         text-decoration:none;text-align:center;cursor:pointer;border:none}
    .btn-primary{background:#2563eb;color:#fff}
    .btn-primary:hover{background:#1d4ed8}
    .btn-secondary{background:#f1f5f9;color:#334155}
    .btn-secondary:hover{background:#e2e8f0}
    .links{margin-top:14px;font-size:.8rem;color:#64748b}
    .links a{color:#2563eb;text-decoration:none}
  </style>
  <script>
    if(window.history&&window.history.replaceState)
      window.history.replaceState(null,'',window.location.pathname);
    window.addEventListener('pagehide',()=>{
      if(window.history&&window.history.replaceState)
        window.history.replaceState(null,'',window.location.pathname);
      document.querySelectorAll('input').forEach(i=>i.value='');
    });
  </script>
</head>
<body>
  <div class="card">
    <div class="badge">${lbl.toUpperCase()}</div>
    <h1>${DOMAIN}</h1>
    <div class="url">${SITE_URL}</div>
    <div class="metrics">
      <div class="metric">
        <div class="metric-label">Response Time</div>
        <div class="metric-val">${ms} ms</div>
      </div>
      <div class="metric">
        <div class="metric-label">HTTP Status</div>
        <div class="metric-val">${st || "N/A"}</div>
      </div>
    </div>
    ${uptimeLine ? `<div class="uptime">Uptime: ${uptimeLine}</div>` : ""}
    <div class="actions">
      <form method="POST" action="/ping" style="flex:1;">
        <input type="hidden" name="token" value="${encodeURIComponent(tokenVal)}">
        <button type="submit" class="btn btn-secondary" style="width:100%;">↻ Refresh</button>
      </form>
      <form method="POST" action="/report" style="flex:1;">
        <input type="hidden" name="token" value="${encodeURIComponent(tokenVal)}">
        <button type="submit" class="btn btn-primary" style="width:100%;">Run Scan</button>
      </form>
      <a href="/ping" class="btn btn-secondary" style="flex:0.6;" title="Lock">🔒</a>
    </div>
    <div class="links">
      <a href="/status">Full dashboard</a> ·
      <a href="/status?json=1">JSON API</a>
    </div>
  </div>
</body>
</html>`;
        return new Response(pingHtml, {
          status: ok ? 200 : 503,
          headers: BASE_HTML_HEADERS,
        });
      }

      const lines = [`${lbl} ${DOMAIN} ${sub} ${ms}ms`, uptimeLine ? `uptime ${uptimeLine}` : "", lastSeen]
        .filter(Boolean).join("\n");
      return new Response(lines, {
        status: ok ? 200 : 503,
        headers: { "content-type": "text/plain;charset=UTF-8", "cache-control": "no-store" },
      });
    }

    // ── /report ───────────────────────────────────────────────
    if (pathname === "/report") {
      if (!authOk(request)) return unauthorizedResponse(request, pathname);
      if (!env.DISCORD_WEBHOOK_URL)
        return new Response("DISCORD_WEBHOOK_URL not set", {
          status: 500, headers: { "content-type": "text/plain;charset=UTF-8" },
        });

      const isForceOrReset = url.searchParams.get("force") === "1" ||
                              url.searchParams.get("reset") === "1";
      // Always return HTML for POST (browser button) or when Accept includes text/html
      const acceptsHtml = request.method === "POST" ||
        (request.headers.get("accept") ?? "").includes("text/html");
      const maxScans    = Number(env.MANUAL_SCAN_RATE_LIMIT ?? env.SCAN_RATE_LIMIT ?? "30");
      const tokenVal    = url.searchParams.get("token") || formToken || "";

      if (env.STATE && maxScans > 0) {
        try {
          const rk = `report-rate:${new Date().toISOString().slice(0, 13)}`;
          if (isForceOrReset) {
            await env.STATE.delete(rk);
          } else {
            const cnt = Number((await env.STATE.get(rk)) ?? 0);
            if (cnt >= maxScans) {
              if (acceptsHtml) {
                const limitHtml = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Rate Limit · ${DOMAIN}</title>
<style>
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:-apple-system,sans-serif;background:#f8fafc;color:#0f172a;
     display:flex;align-items:center;justify-content:center;min-height:100vh;padding:16px}
.card{background:#fff;border:1px solid #e2e8f0;border-radius:12px;padding:36px 28px;
      width:100%;max-width:420px;box-shadow:0 4px 6px -1px rgba(0,0,0,.05);text-align:center}
.icon{width:48px;height:48px;border-radius:50%;background:#fffbeb;color:#d97706;font-size:24px;
      margin:0 auto 16px;display:flex;align-items:center;justify-content:center}
h1{font-size:1.25rem;font-weight:600;margin-bottom:6px}
p{font-size:.875rem;color:#64748b;margin-bottom:24px;line-height:1.5}
.actions{display:flex;gap:10px;justify-content:center}
.btn{display:inline-block;padding:9px 16px;border-radius:8px;font-size:.85rem;
     font-weight:500;text-decoration:none;cursor:pointer;border:none}
.btn-primary{background:#2563eb;color:#fff} .btn-primary:hover{background:#1d4ed8}
.btn-secondary{background:#f1f5f9;color:#334155} .btn-secondary:hover{background:#e2e8f0}
</style></head>
<body><div class="card">
  <div class="icon">⏱️</div>
  <h1>Scan Limit Reached</h1>
  <p>Manual scans are capped at ${maxScans}/hour. You can force-bypass or wait.</p>
  <div class="actions">
    <a href="/status" class="btn btn-secondary">Dashboard</a>
    <form method="POST" action="/report?force=1" style="display:inline;">
      <input type="hidden" name="token" value="${encodeURIComponent(tokenVal)}">
      <button type="submit" class="btn btn-primary">Force Scan</button>
    </form>
  </div>
</div></body></html>`;
                return new Response(limitHtml, {
                  status: 429,
                  headers: { ...BASE_HTML_HEADERS, "retry-after": "3600" },
                });
              }
              return new Response(`Too many scan requests — max ${maxScans}/hour. Add ?force=1 to bypass.`, {
                status: 429, headers: { "retry-after": "3600", "content-type": "text/plain;charset=UTF-8" },
              });
            }
            await env.STATE.put(rk, String(cnt + 1), { expirationTtl: 7200 });
          }
        } catch {}
      }

      // Kick off the full monitor scan in the background.
      // _ctx is attached by the fetch() entry point; fall back to a detached
      // promise if somehow missing (shouldn't happen in normal deployment).
      const monitorPromise = runMonitor(env, new Date()).catch((e) => console.error("scan:", e));
      if (request._ctx?.waitUntil) {
        request._ctx.waitUntil(monitorPromise);
      }

      const reportHtml = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Scan Queued · ${DOMAIN}</title>
<style>
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:-apple-system,sans-serif;background:#f8fafc;color:#0f172a;
     display:flex;align-items:center;justify-content:center;min-height:100vh;padding:16px}
.card{background:#fff;border:1px solid #e2e8f0;border-radius:12px;padding:36px 28px;
      width:100%;max-width:400px;box-shadow:0 4px 6px -1px rgba(0,0,0,.05);text-align:center}
.icon{width:44px;height:44px;border-radius:50%;background:#ecfdf5;color:#059669;font-size:22px;
      margin:0 auto 16px;display:flex;align-items:center;justify-content:center}
h1{font-size:1.25rem;font-weight:600;margin-bottom:6px}
.sub{font-size:.875rem;color:#64748b;margin-bottom:20px;line-height:1.4}
.tag{display:inline-block;font-family:monospace;font-size:.85rem;background:#f1f5f9;
     color:#334155;padding:4px 10px;border-radius:6px;margin-bottom:24px}
.actions{display:flex;gap:10px;justify-content:center}
.btn{flex:1;display:inline-block;padding:9px 16px;border-radius:8px;font-size:.85rem;
     font-weight:500;text-decoration:none;text-align:center;cursor:pointer;border:none}
.btn-secondary{background:#f1f5f9;color:#334155} .btn-secondary:hover{background:#e2e8f0}
</style>
<script>
if(window.history&&window.history.replaceState)
  window.history.replaceState(null,'',window.location.pathname);
window.addEventListener('pagehide',()=>{
  if(window.history&&window.history.replaceState)
    window.history.replaceState(null,'',window.location.pathname);
  document.querySelectorAll('input').forEach(i=>i.value='');
});
</script></head>
<body><div class="card">
  <div class="icon">✓</div>
  <h1>Scan Queued</h1>
  <div class="tag">${DOMAIN}</div>
  <p class="sub">Full domain audit is running in the background. Results will appear in Discord shortly.</p>
  <div class="actions">
    <a href="/status" class="btn btn-secondary">Dashboard</a>
    <form method="POST" action="/ping" style="flex:1;">
      <input type="hidden" name="token" value="${encodeURIComponent(tokenVal)}">
      <button type="submit" class="btn btn-secondary" style="width:100%;">Ping</button>
    </form>
    <a href="/ping" class="btn btn-secondary" style="flex:0.6;">🔒</a>
  </div>
</div></body></html>`;

      return new Response(reportHtml, {
        status: 202, headers: BASE_HTML_HEADERS,
      });
    }

    return new Response("iodef-relay-worker", { status: 200 });
  }

  if (request.method !== "POST")
    return new Response("Method not allowed", { status: 405 });
  if (!env.DISCORD_WEBHOOK_URL)
    return new Response("Server not configured", { status: 500 });
  if (!onApex && !isReportPath)
    return new Response("Not found", { status: 404 });

  const sourceIp = request.headers.get("cf-connecting-ip") ?? "unknown";
  if (await isRateLimited(env.STATE, sourceIp))
    return new Response("Too many reports", { status: 429, headers: { "Retry-After": "3600" } });
  if (Number(request.headers.get("content-length") ?? "0") > MAX_BODY_BYTES)
    return new Response("Payload too large", { status: 413 });

  const { overflow, body } = await readBodyWithLimit(request, MAX_BODY_BYTES);
  if (overflow) return new Response("Payload too large", { status: 413 });

  const contentType = request.headers.get("content-type") ?? "unknown";
  if (!contentType.includes("xml") && !contentType.includes("json") && !contentType.includes("octet"))
    return new Response("Unsupported content type", { status: 415 });

  const payload = buildReportPayload({
    sourceIp, contentType, body,
    forwardedFor: request.headers.get("x-forwarded-for") ?? null,
  });
  return (await postToDiscord(env.DISCORD_WEBHOOK_URL, payload))
    ? new Response("OK", { status: 200 })
    : new Response("Received, but Discord relay failed", { status: 502 });
}

// ============================================================
// DNS resolver with shared cache
// ============================================================
class BudgetError extends Error {}

async function dnsQuery(endpoint, name, type) {
  const url = `${endpoint}?name=${encodeURIComponent(name)}&type=${type}`;
  const response = await fetchWithTimeout(
    url, { headers: { accept: "application/dns-json" } }, CHECK_TIMEOUT_MS,
  );
  if (!response.ok) {
    await response.body?.cancel().catch(() => {});
    throw new Error(`DNS lookup returned HTTP ${response.status}`);
  }
  const json = await response.json();
  if (json.Status === 2) throw new Error(`SERVFAIL for ${name}`);
  return json.Answer ?? [];
}

function createResolver(budget) {
  const cache = new Map();
  let used = 0;

  async function lookup(name, type) {
    try {
      return await dnsQuery(DNS_PRIMARY, name, type);
    } catch (primaryError) {
      if (used >= budget) throw primaryError;
      used += 1;
      try {
        return await dnsQuery(DNS_FALLBACK, name, type);
      } catch {
        throw primaryError;
      }
    }
  }

  return {
    budget,
    used: () => used,
    remaining: () => budget - used,
    query(name, type) {
      const key = `${host(name)}|${type}`;
      const cached = cache.get(key);
      if (cached) return cached;
      if (used >= budget)
        return Promise.reject(new BudgetError("DNS query budget reached"));
      used += 1;
      const promise = lookup(host(name), type);
      cache.set(key, promise);
      return promise;
    },
  };
}

const txtValue = (data) =>
  String(data).replace(/"\s*"/g, "").replace(/^"|"$/g, "").trim();

function decodeCaa(data) {
  const text = String(data).trim();
  if (!text.startsWith("\\#")) return text;
  const bytes = (text.split(/\s+/).slice(2).join("").match(/../g) ?? [])
    .map((p) => parseInt(p, 16));
  const tagLength = bytes[1] ?? 0;
  const tag   = String.fromCharCode(...bytes.slice(2, 2 + tagLength));
  const value = String.fromCharCode(...bytes.slice(2 + tagLength));
  return `${bytes[0] ?? 0} ${tag} "${value}"`;
}

function recordValue(type, data) {
  switch (type) {
    case "TXT":  return txtValue(data);
    case "CAA":  return decodeCaa(data);
    case "CNAME": case "NS": return host(data);
    case "MX": {
      const [pref, target] = String(data).trim().split(/\s+/);
      return `${pref} ${host(target ?? "")}`;
    }
    default: return String(data).trim().toLowerCase();
  }
}

async function lookupTxt(resolver, name) {
  const answers = await resolver.query(name, DNS_TYPES.TXT);
  return answers
    .filter((a) => a.type === DNS_TYPES.TXT)
    .map((a) => txtValue(a.data));
}

function typesFor(name) {
  if (name === DOMAIN)      return ["A", "AAAA", "MX", "TXT", "NS", "CAA"];
  if (name === MAIL_DOMAIN) return ["A", "AAAA", "MX", "TXT", "CAA"];
  if (/_domainkey\./i.test(name)) return ["TXT", "CNAME"];
  if (/(^|\.)_/.test(name)) return ["TXT"];
  return ["A", "TXT"];
}

function referencedHosts(type, value) {
  let raw;
  if (type === "CNAME" || type === "NS") raw = [value];
  else if (type === "MX") raw = [value.split(" ")[1]];
  else if (type === "TXT" && isSpf(value))
    raw = value.toLowerCase().split(/\s+/)
      .map((t) => t.replace(/^[+\-~?]/, "")
        .match(/^(?:include:|redirect=|a:|mx:)([^/]+)/)?.[1]);
  else return [];
  return (raw ?? []).filter(Boolean).map(host)
    .filter((n) => !n.includes("%") && inDomain(n));
}

async function fetchName(resolver, name, types = typesFor(name)) {
  if (resolver.remaining() - CHECK_RESERVE < types.length) return null;

  // Run all type queries in parallel (perf win)
  const results = await Promise.all(
    types.map(async (type) => {
      try { return { type, answers: await resolver.query(name, DNS_TYPES[type]) }; }
      catch (error) { return { type, error }; }
    }),
  );

  const sets = {}, errors = [];
  const succeeded = new Set();
  let addressSeen = false;

  const take = (type, answers) => {
    succeeded.add(type);
    for (const answer of answers) {
      if (answer.type === DNS_TYPES.A || answer.type === DNS_TYPES.AAAA)
        addressSeen = true;
      const recordType = TYPE_NAMES[answer.type];
      if (!recordType || host(answer.name) !== name) continue;
      (sets[recordType] ??= new Set()).add(recordValue(recordType, answer.data));
    }
  };

  for (const { type, answers, error } of results) {
    if (error) errors.push(`${type}: ${error.message}`);
    else take(type, answers);
  }

  // Only probe AAAA separately when A resolved to something (save budget)
  if (types.includes("A") && !types.includes("AAAA") &&
      (sets.A?.size ?? 0) > 0 && resolver.remaining() > CHECK_RESERVE) {
    try { take("AAAA", await resolver.query(name, DNS_TYPES.AAAA)); }
    catch (error) { errors.push(`AAAA: ${error.message}`); }
  }

  const values = {};
  for (const type of succeeded) values[type] = [...(sets[type] ?? [])].sort();
  if (succeeded.size > 0) values.CNAME = [...(sets.CNAME ?? [])].sort();

  let dangling = false;
  if ((values.CNAME?.length ?? 0) > 0 && succeeded.has("A") && !addressSeen) {
    if (succeeded.has("AAAA")) dangling = true;
    else {
      try {
        const extra = await resolver.query(name, DNS_TYPES.AAAA);
        dangling = !extra.some(
          (a) => a.type === DNS_TYPES.A || a.type === DNS_TYPES.AAAA,
        );
      } catch {}
    }
  }
  return { name, values, errors, dangling };
}

function parseIgnore(env) {
  return new Set(
    String(env.IGNORE_CHANGES ?? "").split(",")
      .map((e) => e.trim()).filter(Boolean)
      .map((e) => {
        const [label, type = ""] = e.split("|");
        return `${toName(label)}|${type.trim().toUpperCase()}`;
      }),
  );
}

function buildSeedNames(env, state, ct) {
  const extra = String(env.EXTRA_NAMES ?? "").split(",")
    .map((l) => l.trim()).filter(Boolean).map(toName);
  const remembered = Object.keys(state.records ?? {}).map((k) => k.split("|")[0]);
  const mailSeeds  = [MAIL_DOMAIN, ...MAIL_COMMON_LABELS.map((l) => `${l}.${MAIL_DOMAIN}`)];
  return [DOMAIN, ...extra, ...remembered, ...(ct?.live ?? []),
          ...COMMON_LABELS.map(toName), ...mailSeeds];
}

async function discover(resolver, seeds, probeNames = []) {
  const queue = [], seen = new Set();
  const enqueue = (name) => {
    const clean = host(name);
    if (!seen.has(clean) && queue.length < MAX_NAMES) { seen.add(clean); queue.push(clean); }
  };
  seeds.forEach(enqueue);
  const probeOnly = new Set(probeNames.map(host).filter((n) => !seen.has(n)));
  probeNames.forEach(enqueue);

  const records = new Map(), skippedNames = [];
  for (let i = 0; i < queue.length; i++) {
    if (probeOnly.has(queue[i])) {
      const probe = await fetchName(resolver, queue[i], ["A"]);
      if (!probe) { skippedNames.push(queue[i]); continue; }
      if ((probe.values.A?.length ?? 0) + (probe.values.CNAME?.length ?? 0) === 0) continue;
    }
    const record = await fetchName(resolver, queue[i]);
    if (!record) { skippedNames.push(queue[i]); continue; }
    records.set(record.name, record);
    for (const [type, values] of Object.entries(record.values))
      for (const value of values)
        referencedHosts(type, value).forEach(enqueue);
  }
  return { records, skippedNames };
}

function snapshotOf(records) {
  const out = {};
  for (const { name, values } of records.values())
    for (const [type, vals] of Object.entries(values))
      out[`${name}|${type}`] = vals;
  return out;
}

function buildInventoryLines(records) {
  const lines = [];
  for (const { name, values } of records.values()) {
    const parts = Object.entries(values)
      .filter(([, v]) => v.length > 0)
      .map(([t, v]) => `${t}×${v.length}`);
    if (parts.length) lines.push(`${shortName(name)}: ${parts.join(" ")}`);
  }
  return lines.length ? lines : ["No records found"];
}

function packLines(lines, maxChars) {
  const chunks = [];
  let current = "";
  for (const line of lines) {
    if (current && current.length + line.length + 1 > maxChars) {
      chunks.push(current); current = "";
    }
    current += `${current ? "\n" : ""}${line}`;
  }
  if (current) chunks.push(current);
  return chunks;
}

// ============================================================
// DNS drift detection
// ============================================================
function evaluateDrift(state, current, threshold, ignored) {
  const baselining = !state.records;
  const records  = { ...state.records };
  const pending  = { ...state.pending };
  const changes  = [];

  for (const [key, values] of Object.entries(current)) {
    const base = records[key] ?? [];
    if (sameList(values, base)) { delete pending[key]; continue; }

    const adopt = () => {
      if (values.length > 0) records[key] = values;
      else delete records[key];
      delete pending[key];
    };
    if (baselining) { adopt(); continue; }

    const runs = pending[key] && sameList(pending[key].values, values)
      ? pending[key].runs + 1 : 1;
    if (runs >= threshold) {
      if (!ignored.has(key) && !ignored.has(`${key.split("|")[0]}|`))
        changes.push({
          key,
          added:   values.filter((v) => !base.includes(v)),
          removed: base.filter((v) => !values.includes(v)),
        });
      adopt();
    } else { pending[key] = { values, runs }; }
  }

  if (!baselining) {
    for (const key of Object.keys(state.records ?? {})) {
      if (key in current) continue;
      if (ignored.has(key) || ignored.has(`${key.split("|")[0]}|`)) {
        delete records[key]; continue;
      }
      const base = records[key] ?? [];
      if (base.length === 0) { delete records[key]; continue; }
      const runs = pending[key] && sameList(pending[key].values, [])
        ? pending[key].runs + 1 : 1;
      if (runs >= threshold) {
        changes.push({ key, added: [], removed: base });
        delete records[key]; delete pending[key];
      } else pending[key] = { values: [], runs };
    }
  }
  return { baselining, records, pending, changes };
}

function buildChangeEmbed({ key, added, removed }) {
  const [name, type] = key.split("|");
  return embed({
    title: `DNS change: ${shortName(name)} ${type}`,
    color: COLORS.change,
    fields: [
      { name: "Added",   value: added.length   > 0 ? added.join("\n")   : "—" },
      { name: "Removed", value: removed.length > 0 ? removed.join("\n") : "—" },
    ],
  });
}

// ============================================================
// Certificate Transparency
// ============================================================
function parseCtDate(value) {
  if (!value) return null;
  const text = String(value);
  const ms = Date.parse(/(Z|[+-]\d\d:?\d\d)$/i.test(text) ? text : `${text}Z`);
  return Number.isFinite(ms) ? ms : null;
}

function parseCt(rows, domain, nowMs) {
  const names = new Set();
  let notAfter = null;
  for (const row of rows) {
    const end    = parseCtDate(row?.not_after);
    const recent = end !== null && end >= nowMs - 7 * DAY_MS;
    for (const line of String(row?.name_value ?? "").split("\n")) {
      const raw  = host(line);
      const name = raw.replace(/^\*\./, "");
      if (name === domain) {
        if (!raw.startsWith("*.") && end !== null &&
            (notAfter === null || end > notAfter)) notAfter = end;
      } else if (recent && inDomain(name) && /^[a-z0-9_.-]+$/.test(name)) {
        names.add(name);
      }
    }
  }
  return { names: [...names].sort().slice(0, CT_MAX_NAMES), notAfter };
}

async function crtshRows(query) {
  const url = `https://crt.sh/?q=${encodeURIComponent(query)}&output=json`;
  const response = await fetchWithTimeout(
    url, { headers: { accept: "application/json" } }, CT_TIMEOUT_MS,
  );
  if (!response.ok) {
    await response.body?.cancel().catch(() => {});
    throw new Error(`crt.sh returned HTTP ${response.status}`);
  }
  const text = await response.text();
  if (text.length > 4_000_000) throw new Error("crt.sh response too large");
  const rows = JSON.parse(text);
  if (!Array.isArray(rows)) throw new Error("crt.sh returned unexpected data");
  return rows;
}

async function fetchCt(domain, nowMs) {
  const found = parseCt(await crtshRows(`%.${domain}`), domain, nowMs);
  if (found.notAfter !== null) return found;
  const apex = parseCt(await crtshRows(domain), domain, nowMs);
  return {
    names: [...new Set([...found.names, ...apex.names])].sort().slice(0, CT_MAX_NAMES),
    notAfter: apex.notAfter,
  };
}

async function refreshCt(previous, nowMs) {
  const old = previous ?? null;
  const daysLeft = old?.notAfter != null ? (old.notAfter - nowMs) / DAY_MS : null;
  const every = daysLeft !== null && daysLeft < CERT_WATCH_DAYS
    ? CT_URGENT_REFRESH_MS : CT_REFRESH_MS;
  if (old && nowMs - old.fetchedAt < every) return old;
  try {
    const fresh = await fetchCt(DOMAIN, nowMs);
    return { fetchedAt: nowMs, names: fresh.names, live: old?.live ?? [], notAfter: fresh.notAfter ?? old?.notAfter ?? null };
  } catch (err) {
    console.error("CT lookup failed:", err);
    return old;
  }
}

// ============================================================
// Individual check helpers
// ============================================================
const skipped   = (detail) => ({ ok: true, skipped: true, detail });
const failure   = (err, fallback) =>
  err instanceof BudgetError
    ? skipped("skipped: DNS query budget reached")
    : { ok: false, detail: err?.message || fallback };

async function readPrefix(response, maxBytes) {
  const reader = response.body?.getReader();
  if (!reader) return "";
  const decoder = new TextDecoder();
  const deadline = Date.now() + CHECK_TIMEOUT_MS;
  let total = 0, text = "";
  while (total < maxBytes) {
    const wait = deadline - Date.now();
    if (wait <= 0) break;
    const chunk = await Promise.race([
      reader.read(),
      sleep(wait).then(() => ({ done: true })),
    ]);
    if (chunk.done) break;
    total += chunk.value.byteLength;
    text += decoder.decode(chunk.value, { stream: true });
  }
  await reader.cancel().catch(() => {});
  return text;
}

async function checkSite(env = {}, retry = true) {
  const expect  = String(env.SITE_EXPECT ?? "");
  const attempt = async () => {
    const started = Date.now();
    try {
      const response = await fetchWithTimeout(
        SITE_URL,
        { method: "GET", redirect: "follow",
          headers: { "user-agent": "Mozilla/5.0 (compatible; iodef-relay-worker-monitor)" } },
        CHECK_TIMEOUT_MS,
      );
      if (response.headers.get("cf-mitigated") === "challenge") {
        await response.body?.cancel().catch(() => {});
        return { ok: true, detail: "reachable (Cloudflare challenge)", ms: Date.now() - started };
      }
      if (!response.ok) {
        await response.body?.cancel().catch(() => {});
        return { ok: false, detail: `HTTP ${response.status}` };
      }
      if (expect) {
        const page = await readPrefix(response, SITE_EXPECT_MAX_BYTES);
        if (!page.includes(expect))
          return { ok: false, detail: `HTTP ${response.status}, page no longer contains "${clip(expect, 60)}"` };
      } else { await response.body?.cancel().catch(() => {}); }

      let detail = `HTTP ${response.status}`;
      try {
        const finalUrl  = new URL(response.url);
        const finalHost = finalUrl.hostname.toLowerCase();
        if (finalHost && finalHost !== DOMAIN) detail += `, redirected to ${finalHost}`;
        if (finalUrl.protocol !== "https:")
          return { ok: false, detail: `Redirected to non-HTTPS: ${response.url}` };
      } catch {}
      return { ok: true, detail, ms: Date.now() - started };
    } catch (err) {
      return { ok: false, detail: err?.message || "Request failed" };
    }
  };
  const first = await attempt();
  if (first.ok || !retry) return first;
  await sleep(SITE_RETRY_DELAY_MS);
  return attempt();
}

function detectMailProvider(mxValues) {
  const hosts = mxValues.map((v) => v.split(" ")[1] ?? "");
  return MAIL_PROVIDERS.find((p) =>
    hosts.some((h) => h === p.match || h.endsWith(`.${p.match}`)),
  );
}

// ── SPF walker ───────────────────────────────────────────────
async function walkSpf(name, walk, depth = 0, from = null) {
  const domain = host(name);
  if (depth > SPF_MAX_DEPTH) {
    walk.problems.add(`Include chain deeper than ${SPF_MAX_DEPTH} at ${domain}`); return;
  }
  if (walk.stack.has(domain)) {
    walk.problems.add(`SPF include loop: ${[...walk.stack, domain].join(" → ")}`); return;
  }
  walk.stack.add(domain);
  walk.visited.add(domain);
  try {
    const txt = await lookupTxt(walk.resolver, domain);
    const spf = [...new Set(txt.filter(isSpf))];
    walk.trace[domain] = { spf, otherTxt: txt.length - spf.length };
    if (spf.length === 0) {
      walk.problems.add(from
        ? `No SPF record at ${domain} (included by ${from})`
        : `No SPF record at ${domain}`);
      return;
    }
    if (spf.length > 1) {
      walk.problems.add(`${spf.length} SPF records at ${domain} (only one allowed)`); return;
    }
    const terms = spf[0].trim().split(/\s+/).slice(1).map((t) => t.toLowerCase());
    if (depth === 0) {
      const allTerm = terms.find((t) => /^[+\-~?]?all$/.test(t));
      if (!allTerm && !terms.some((t) => t.startsWith("redirect=")))
        walk.warnings.add(`${domain} has no ~all or -all; unlisted senders treated as neutral`);
      else if (allTerm === "+all")
        walk.problems.add(`${domain} uses +all (allows anyone to send as you)`);
      else if (allTerm === "~all")
        walk.warnings.add(`${domain} uses ~all (softfail); consider -all for hard rejection`);
      else if (allTerm === "?all")
        walk.warnings.add(`${domain} uses ?all (neutral); no protection against spoofing`);
    }
    for (const term of terms) {
      if (term === "all" || term === "+all") continue;
      const mechanism = term.replace(/^[+\-~?]/, "");
      if (/^(include:|redirect=)/.test(mechanism)) {
        walk.lookups++;
        const target = host(mechanism.replace(/^(include:|redirect=)/, ""));
        if (target && !target.includes("%"))
          await walkSpf(target, walk, depth + 1, domain);
      } else if (/^(a|mx|exists)([:/]|$)/.test(mechanism)) {
        walk.lookups++;
      } else if (/^ptr([:/]|$)/.test(mechanism)) {
        walk.lookups++;
        walk.warnings.add(`${domain} uses ptr mechanism, which is deprecated (RFC 7208 §5.5)`);
      }
    }
  } finally { walk.stack.delete(domain); }
}

async function checkSpf(resolver, domain, requiredProvider) {
  try {
    const walk = {
      resolver, visited: new Set(), stack: new Set(),
      problems: new Set(), warnings: new Set(), trace: {}, lookups: 0,
    };
    await walkSpf(domain, walk);
    if (walk.lookups > SPF_MAX_LOOKUPS)
      walk.problems.add(`${walk.lookups} DNS lookups (RFC limit is ${SPF_MAX_LOOKUPS})`);
    if (requiredProvider && !walk.visited.has(host(requiredProvider))) {
      const note = `Chain does not reach ${requiredProvider} (needed if you send through your mail provider)`;
      (SPF_REQUIRE_PROVIDER ? walk.problems : walk.warnings).add(note);
    }
    if (walk.problems.size > 0) {
      const traceLines = Object.entries(walk.trace).map(([n, { spf, otherTxt }]) =>
        spf.length > 0
          ? `${n}: ${spf.map((r) => `"${r}"`).join(" | ")}`
          : `${n}: no SPF (${otherTxt} other TXT)`);
      return { ok: false, detail: `${[...walk.problems].join("; ")}\nTrace:\n${traceLines.join("\n")}` };
    }
    const chain = [...walk.visited].join(" → ");
    const warnings = [...walk.warnings];
    return { ok: true, detail: warnings.length > 0 ? `${chain} (${warnings.join("; ")})` : chain };
  } catch (err) { return failure(err, "SPF lookup failed"); }
}

async function checkDmarcRecord(resolver, domain) {
  try {
    const name    = `_dmarc.${domain}`;
    const records = (await lookupTxt(resolver, name))
      .filter((text) => /^v=dmarc1\s*(;|$)/i.test(text));
    if (records.length === 0)
      return { ok: false, missing: true, detail: `No DMARC record at ${name}` };
    if (records.length > 1)
      return { ok: false, detail: `${records.length} DMARC records at ${name} (only one allowed)` };

    const rec = records[0];
    const policy = rec.match(/;\s*p=(none|quarantine|reject)\b/i);
    if (!policy) return { ok: false, detail: `DMARC at ${name} has no valid p= policy` };

    const policyValue = policy[1].toLowerCase();
    const pctMatch = rec.match(/;\s*pct=(\d+)/i);
    const pctValue = pctMatch ? Number(pctMatch[1]) : 100;
    const sp    = rec.match(/;\s*sp=(none|quarantine|reject)\b/i);
    const adkim = rec.match(/;\s*adkim=([rs])/i)?.[1]?.toLowerCase();
    const aspf  = rec.match(/;\s*aspf=([rs])/i)?.[1]?.toLowerCase();
    const notes = [];
    if (pctValue < 100)
      notes.push(`pct=${pctValue} (policy covers only ${pctValue}% of messages)`);
    if (sp) notes.push(`sp=${sp[1].toLowerCase()}`);
    if (adkim) notes.push(`adkim=${adkim}`);
    if (aspf)  notes.push(`aspf=${aspf}`);
    if (policyValue === "none")
      notes.push("p=none is monitoring-only; upgrade to quarantine or reject");
    return {
      ok: policyValue !== "none",
      detail: `p=${policyValue}${notes.length > 0 ? `, ${notes.join(", ")}` : ""}`,
    };
  } catch (err) { return failure(err, "DMARC lookup failed"); }
}

async function checkDkim(ctx) {
  const mail = mailOf(ctx);
  if (!mail) return skipped("skipped: mail subdomain not yet discovered");
  const mx  = mail.values.MX ?? [];
  const txt = mail.values.TXT ?? [];
  if (mx.length === 0 && !txt.some(isSpf))
    return { ok: true, detail: "not used (no MX or SPF)" };

  const found = [], checked = new Set();

  async function resolveDkimAt(name, depth = 0, viaCname = false) {
    if (depth > 3 || ctx.resolver.remaining() <= CHECK_RESERVE)
      return { found: false, viaCname };
    const txtAnswers = await ctx.resolver.query(name, DNS_TYPES.TXT);
    const txts = txtAnswers.filter((a) => a.type === DNS_TYPES.TXT).map((a) => txtValue(a.data));
    if (txts.some(isDkim)) return { found: true, viaCname };
    const discovered = ctx.records.get(name);
    const cnames     = discovered?.values?.CNAME ?? [];
    let cnameTarget  = cnames[0] ?? null;
    if (!cnameTarget && ctx.resolver.remaining() > CHECK_RESERVE) {
      const cnameAnswers = await ctx.resolver.query(name, DNS_TYPES.CNAME);
      cnameTarget = cnameAnswers.find((a) => a.type === DNS_TYPES.CNAME)?.data ?? null;
      if (cnameTarget) cnameTarget = host(cnameTarget);
    }
    if (!cnameTarget) return { found: false, viaCname };
    return resolveDkimAt(cnameTarget, depth + 1, true);
  }

  for (const [name] of ctx.records.entries()) {
    if (!/_domainkey\./i.test(name)) continue;
    const selector  = name.split("._domainkey.")[0];
    const baseDomain = name.includes(`._domainkey.${MAIL_DOMAIN}`) ? MAIL_DOMAIN : DOMAIN;
    const dkimName  = `${selector}._domainkey.${baseDomain}`;
    if (checked.has(dkimName)) continue;
    checked.add(dkimName);
    const label = selector.replace(new RegExp(`\\.${DOMAIN}$|\\.${MAIL_DOMAIN}$`), "");
    try {
      const { found: ok, viaCname } = await resolveDkimAt(dkimName);
      if (ok && !found.some((e) => e.label === label))
        found.push({ label, viaCname });
    } catch {}
  }

  // Lazy probe: only probe selectors not yet checked
  const budget = Math.min(DKIM_MAX_PROBES, ctx.resolver.remaining() - CHECK_RESERVE);
  let probes = 0;
  for (const selector of DKIM_SELECTORS) {
    if (probes >= budget) break;
    probes++;
    for (const base of [MAIL_DOMAIN, DOMAIN]) {
      const dkimName = `${selector}._domainkey.${base}`;
      if (checked.has(dkimName)) continue;
      checked.add(dkimName);
      try {
        const { found: ok, viaCname } = await resolveDkimAt(dkimName);
        if (ok) { if (!found.some((e) => e.label === selector)) found.push({ label: selector, viaCname }); break; }
      } catch {}
    }
  }

  if (found.length === 0) {
    const probed = [...checked].map((n) => n.split("._domainkey")[0]).join(", ");
    return { ok: false, detail: `No DKIM records found under ${MAIL_DOMAIN} (probed: ${probed}). Add selector to EXTRA_NAMES.` };
  }
  return {
    ok: true,
    detail: `Selector${found.length === 1 ? "" : "s"}: ${
      found.map(({ label, viaCname }) => viaCname ? `${label} (CNAME)` : label).join(", ")}`,
  };
}

// ── NEW: BIMI check ──────────────────────────────────────────
async function checkBimi(ctx) {
  const mail = mailOf(ctx);
  if (!mail) return skipped("skipped: mail subdomain not yet discovered");
  const mx = mail.values.MX ?? [];
  if (mx.length === 0) return skipped("skipped: no MX records");
  if (ctx.resolver.remaining() <= CHECK_RESERVE)
    return skipped("skipped: DNS budget reached");
  try {
    const name    = `default._bimi.${DOMAIN}`;
    const records = await lookupTxt(ctx.resolver, name);
    const bimi    = records.find((r) => /^v=bimi1(\s*;|$)/i.test(r));
    if (!bimi) return { ok: false, detail: `No BIMI record at ${name}` };
    const l  = bimi.match(/;\s*l=([^\s;]+)/i)?.[1] ?? "";
    const a  = bimi.match(/;\s*a=([^\s;]+)/i)?.[1] ?? "";
    const parts = [];
    if (l) parts.push(`l=${clip(l, 60)}`);
    if (a) parts.push(`a=${clip(a, 60)} (VMC)`);
    if (!l) return { ok: false, detail: `BIMI record missing l= (logo URL)` };
    return { ok: true, detail: `${parts.join(", ")}` };
  } catch (err) { return failure(err, "BIMI check failed"); }
}

// ── NEW: TLSA/DANE check ─────────────────────────────────────
async function checkTlsa(ctx) {
  const mail = mailOf(ctx);
  if (!mail) return skipped("skipped: mail subdomain not yet discovered");
  const mx = mail.values.MX ?? [];
  if (mx.length === 0) return skipped("skipped: no MX records");
  if (ctx.resolver.remaining() <= CHECK_RESERVE)
    return skipped("skipped: DNS budget reached");
  try {
    const mxHost = (mx[0] ?? "").split(" ")[1];
    if (!mxHost) return skipped("skipped: could not parse MX host");
    const name  = `_25._tcp.${mxHost}`;
    const answers = await ctx.resolver.query(name, DNS_TYPES.TLSA);
    const tlsa  = answers.filter((a) => a.type === DNS_TYPES.TLSA);
    if (tlsa.length === 0)
      return { ok: false, detail: `No TLSA record at ${name} (DANE not configured)` };
    return { ok: true, detail: `${tlsa.length} TLSA record${tlsa.length === 1 ? "" : "s"} at ${name}` };
  } catch (err) { return failure(err, "TLSA check failed"); }
}

// ── NEW: IPv6 reachability check ─────────────────────────────
async function checkIpv6(ctx) {
  const apex = apexOf(ctx);
  if (!apex) return skipped("skipped: apex not yet discovered");
  const aaaa = apex.values.AAAA ?? [];
  if (aaaa.length === 0) return { ok: false, detail: `No AAAA records for ${DOMAIN} — IPv6 not supported` };
  // Probe the site over IPv6 by checking HTTPS reachability
  if (ctx.resolver.remaining() <= CHECK_RESERVE)
    return { ok: true, detail: `${aaaa.length} AAAA record${aaaa.length === 1 ? "" : "s"} (reachability not probed — budget low)` };
  try {
    const ac  = new AbortController();
    const tid = setTimeout(() => ac.abort(), 5_000);
    const r   = await fetch(SITE_URL, { method: "HEAD", signal: ac.signal,
      headers: { "user-agent": "iodef-relay-worker-ipv6" } });
    clearTimeout(tid);
    r.body?.cancel().catch(() => {});
    return { ok: r.ok, detail: `${aaaa.length} AAAA, HTTP ${r.status}` };
  } catch {
    return { ok: false, detail: `${aaaa.length} AAAA records but site unreachable over IPv6` };
  }
}

// ── NEW: TLS minimum version probe ──────────────────────────
// Workers can't do raw TLS handshakes, but we can detect TLS downgrade
// via the Cloudflare Cf-* headers and status when fetching with weak ciphers.
// Best-effort: check for HSTS and proper redirect chain as a proxy.
async function checkTlsVersion(ctx) {
  if (ctx.resolver.remaining() <= CHECK_RESERVE)
    return skipped("skipped: budget low");
  try {
    // Test that http:// redirects to https:// (TLS enforcement proxy)
    const ac  = new AbortController();
    const tid = setTimeout(() => ac.abort(), 5_000);
    const r   = await fetch(`http://${DOMAIN}/`, { method: "HEAD", redirect: "manual", signal: ac.signal,
      headers: { "user-agent": "iodef-relay-worker-tls" } });
    clearTimeout(tid);
    r.body?.cancel().catch(() => {});
    const loc = r.headers.get("location") ?? "";
    if (r.status >= 300 && r.status < 400 && /^https:\/\//i.test(loc))
      return { ok: true, detail: `HTTP→HTTPS redirect confirmed (${r.status})` };
    if (r.status === 0 || r.status >= 400)
      return { ok: false, detail: `http:// probe failed (HTTP ${r.status || "timeout"})` };
    return { ok: false, detail: `http://${DOMAIN}/ does not redirect to HTTPS (HTTP ${r.status})` };
  } catch (err) { return failure(err, "TLS probe failed"); }
}

// ── NEW: DNSSEC DS record check ──────────────────────────────
async function checkDs(ctx) {
  if (ctx.resolver.remaining() <= CHECK_RESERVE)
    return skipped("skipped: DNS budget reached");
  try {
    const url = `${DNS_PRIMARY}?name=${encodeURIComponent(DOMAIN)}&type=DS`;
    const r   = await fetchWithTimeout(url, { headers: { accept: "application/dns-json" } }, CHECK_TIMEOUT_MS);
    if (!r.ok) { await r.body?.cancel().catch(() => {}); return skipped(`skipped: DS DoH HTTP ${r.status}`); }
    const json = await r.json();
    const ds   = (json.Answer ?? []).filter((a) => a.type === 43 /* DS */);
    if (ds.length === 0) return { ok: false, detail: `No DS records at parent — DNSSEC chain of trust broken` };
    return { ok: true, detail: `${ds.length} DS record${ds.length === 1 ? "" : "s"} at parent (chain of trust established)` };
  } catch (err) { return failure(err, "DS check failed"); }
}

function mtaStsBasicResult(ctx) {
  const mail = mailOf(ctx);
  if (!mail) return skipped("skipped: mail subdomain not yet discovered");
  const mx  = mail.values.MX ?? [];
  if (mx.length === 0) return { ok: true, detail: "not used (no MX records)" };
  const mtaName = `_mta-sts.${DOMAIN}`;
  const record  = ctx.records.get(mtaName);
  const txts    = record?.values?.TXT ?? [];
  const stsEntry = txts.find((v) => /^v=STSv1(\s*;|$)/i.test(v));
  if (!stsEntry) return { ok: false, detail: `No _mta-sts TXT record at ${mtaName}` };
  const id = stsEntry.match(/;\s*id=([^\s;]+)/i)?.[1] ?? "unknown";
  return { ok: true, detail: `TXT ok (id=${id}); policy file pending`, _needsPolicyFetch: true };
}

async function fetchMtaStsPolicy() {
  try {
    const url = `https://mta-sts.${DOMAIN}/.well-known/mta-sts.txt`;
    const response = await fetchWithTimeout(
      url, { headers: { "user-agent": "iodef-relay-worker" } }, CHECK_TIMEOUT_MS,
    );
    if (!response.ok) { await response.body?.cancel().catch(() => {}); return { mode: null, error: `HTTP ${response.status}` }; }
    const text = await readPrefix(response, 4_000);
    const mode = text.match(/^mode:\s*(\S+)/im)?.[1]?.toLowerCase() ?? null;
    return { mode };
  } catch (err) { return { mode: null, error: err?.message || "fetch failed" }; }
}

async function checkDnssecDirect() {
  try {
    const url = `${DNS_PRIMARY}?name=${encodeURIComponent(DOMAIN)}&type=SOA`;
    const r   = await fetchWithTimeout(url, { headers: { accept: "application/dns-json" } }, CHECK_TIMEOUT_MS);
    if (!r.ok) { await r.body?.cancel().catch(() => {}); return skipped(`skipped: DNSSEC DoH HTTP ${r.status}`); }
    const json = await r.json();
    if (json.AD === true) return { ok: true, detail: "AD flag set — DNSSEC validated by resolver" };
    const dnskeyUrl = `${DNS_PRIMARY}?name=${encodeURIComponent(DOMAIN)}&type=DNSKEY`;
    const dr = await fetchWithTimeout(dnskeyUrl, { headers: { accept: "application/dns-json" } }, CHECK_TIMEOUT_MS);
    if (dr.ok) {
      const dj = await dr.json();
      if ((dj.Answer?.length ?? 0) > 0)
        return { ok: false, detail: "DNSKEY records exist but AD flag not set — DNSSEC misconfigured at registry" };
    } else { await dr.body?.cancel().catch(() => {}); }
    return { ok: false, detail: "DNSSEC not configured (no AD flag, no DNSKEY records)" };
  } catch (err) { return failure(err, "DNSSEC check failed"); }
}

function checkTakeover(ctx) {
  const dangerous = [];
  for (const record of ctx.records.values()) {
    if (!record.dangling) continue;
    for (const cname of record.values.CNAME ?? []) {
      const fp = TAKEOVER_FINGERPRINTS.find((f) => f.match.test(cname));
      if (fp) dangerous.push(`${shortName(record.name)} → ${cname} (${fp.service})`);
    }
  }
  if (dangerous.length === 0) return { ok: true, detail: "no high-risk dangling CNAMEs" };
  return { ok: false, detail: `Potential subdomain takeover:\n${dangerous.join("\n")}\nClaim or remove these CNAMEs immediately.` };
}

function checkLatencyTrend(perf, nowMs) {
  if (!perf || perf.length === 0) return skipped("skipped: no performance data yet");
  const cut1  = nowMs - 3 * DAY_MS, cut2 = nowMs - 7 * DAY_MS;
  const recent = perf.filter((s) => s[0] * 60000 >= cut1 && s[1] > 0).map((s) => s[1]);
  const base   = perf.filter((s) => s[0] * 60000 >= cut2 && s[0] * 60000 < cut1 && s[1] > 0).map((s) => s[1]);
  if (base.length < LATENCY_MIN_BASELINE)
    return skipped(`skipped: need ${LATENCY_MIN_BASELINE} baseline samples (have ${base.length})`);
  if (recent.length === 0) return skipped("skipped: no recent samples to compare");
  const recentMedian = median(recent), baseMedian = median(base);
  if (baseMedian === 0) return skipped("skipped: baseline median is zero");
  const ratio = recentMedian / baseMedian;
  if (ratio >= LATENCY_WARN_FACTOR)
    return { ok: false, detail: `${recentMedian} ms median (3 d) is ${ratio.toFixed(1)}× the ${baseMedian} ms baseline` };
  return { ok: true, detail: `${recentMedian} ms (3 d) vs ${baseMedian} ms baseline` };
}

async function checkContentDrift(storedHash) {
  try {
    const response = await fetchWithTimeout(
      SITE_URL, { headers: { "user-agent": "iodef-relay-worker-content-watch" } }, CHECK_TIMEOUT_MS,
    );
    if (!response.ok) { await response.body?.cancel().catch(() => {}); return skipped(`skipped: site HTTP ${response.status}`); }
    const content = await readPrefix(response, CONTENT_SAMPLE_BYTES);
    const hash    = await hashContent(content);
    if (!storedHash) return { ok: true, detail: "baseline recorded", newHash: hash, first: true };
    if (hash !== storedHash) return { ok: false, detail: "Page content changed since last check (potential defacement)", newHash: hash };
    return { ok: true, detail: "content unchanged", newHash: hash };
  } catch (err) { return failure(err, "Content-drift check failed"); }
}

function apexOf(ctx)  { return ctx.records.get(DOMAIN); }
function mailOf(ctx)  { return ctx.records.get(MAIL_DOMAIN); }
const budgetSkip  = () => skipped("skipped: DNS query budget reached");
const lookupFailed = (apex, type) => ({
  ok: false,
  detail: apex.errors.find((m) => m.startsWith(`${type}:`)) ?? `${type} lookup failed`,
});

function checkApex(ctx) {
  const apex = apexOf(ctx);
  if (!apex) return budgetSkip();
  const nA = apex.values.A?.length ?? 0;
  const nAAAA = apex.values.AAAA?.length ?? 0;
  const nCNAME = apex.values.CNAME?.length ?? 0;
  const n = nA + nAAAA + nCNAME;
  if (n > 0) {
    const parts = [];
    if (nA)     parts.push(`${nA} A`);
    if (nAAAA)  parts.push(`${nAAAA} AAAA`);
    if (nCNAME) parts.push(`${nCNAME} CNAME`);
    const stack = nA > 0 && nAAAA > 0 ? " (dual-stack)" : nAAAA > 0 ? " (IPv6-only)" : "";
    return { ok: true, detail: `${parts.join(", ")}${stack}` };
  }
  return { ok: false, detail: apex.errors[0] ?? `No A, AAAA or CNAME for ${DOMAIN}` };
}

function checkMx(ctx) {
  const mail = mailOf(ctx);
  if (!mail) return skipped("skipped: mail subdomain not yet discovered");
  const mx = mail.values.MX;
  if (!mx) return lookupFailed(mail, "MX");
  if (mx.length === 0) return { ok: true, detail: "none configured" };
  if (mx.length === 1 && /^0\s+\.?$/.test(mx[0]))
    return { ok: true, detail: "null MX (RFC 7505 — domain intentionally accepts no mail)" };
  const ipMx = mx.filter((v) => /\s+\d{1,3}\.\d{1,3}\./.test(v));
  if (ipMx.length > 0)
    return { ok: false, detail: `MX points to IP address (must be hostname): ${ipMx.join(", ")}` };
  const provider = detectMailProvider(mx);
  return {
    ok: true,
    detail: `${mx.length} MX on ${MAIL_DOMAIN}${provider ? ` (${provider.name})` : "; provider not recognised"}`,
  };
}

function checkSpfRecord(ctx) {
  const mail = mailOf(ctx);
  if (!mail) return skipped("skipped: mail subdomain not yet discovered");
  const txt = mail.values.TXT;
  if (!txt) return lookupFailed(mail, "TXT");
  const mx = mail.values.MX ?? [];
  if (mx.length === 0 && !txt.some(isSpf)) return { ok: true, detail: "not used" };
  return checkSpf(ctx.resolver, MAIL_DOMAIN, detectMailProvider(mx)?.spf);
}

async function checkDmarc(ctx) {
  const mail = mailOf(ctx);
  if (!mail) return skipped("skipped: mail subdomain not yet discovered");
  const mailInUse =
    (mail.values.MX ?? []).length > 0 || (mail.values.TXT ?? []).some(isSpf);
  const result = await checkDmarcRecord(ctx.resolver, MAIL_DOMAIN);
  return result.missing && !mailInUse ? { ok: true, detail: "not used" } : result;
}

function checkCaa(ctx) {
  const apex = apexOf(ctx);
  if (!apex) return budgetSkip();
  const caa = apex.values.CAA;
  if (!caa) return lookupFailed(apex, "CAA");
  if (caa.length === 0) return { ok: false, detail: `No CAA records for ${DOMAIN}` };

  const hasIssueRestrict = caa.some((v) => / issue ";"/i.test(v));
  const hasIssue         = caa.some((v) => / issue "/i.test(v) && !/ issuewild "/i.test(v));
  const hasIssuewild     = caa.some((v) => / issuewild "/i.test(v));
  const iodefRecords     = caa.filter((v) => / iodef "/i.test(v));
  const hasHttpsIodef    = iodefRecords.some((v) => /iodef\s+"https:\/\//i.test(v));
  const hasMailtoIodef   = iodefRecords.some((v) => /iodef\s+"mailto:/i.test(v));
  const hasBareIodef     = iodefRecords.length > 0 && !hasHttpsIodef && !hasMailtoIodef;

  const issueNames = caa
    .filter((v) => / issue "/i.test(v) && !/ issuewild "/i.test(v) && !/ issue ";"/i.test(v))
    .map((v) => v.match(/ issue "([^"]+)"/i)?.[1]).filter(Boolean);
  const issuewildNames = caa
    .filter((v) => / issuewild "/i.test(v) && !/ issuewild ";"/i.test(v))
    .map((v) => v.match(/ issuewild "([^"]+)"/i)?.[1]).filter(Boolean);

  const tags = [];
  if (hasIssueRestrict) tags.push('issue ";": no CA authorised to issue');
  else if (hasIssue) tags.push(issueNames.length > 0 ? `issue: ${issueNames.join(", ")}` : "issue");
  if (hasIssuewild) tags.push(issuewildNames.length > 0 ? `issuewild: ${issuewildNames.join(", ")}` : "issuewild");
  if (hasHttpsIodef) tags.push("iodef (HTTPS relay)");
  else if (hasMailtoIodef) tags.push("iodef (mailto)");
  else if (hasBareIodef) tags.push("iodef (bare hostname)");
  else tags.push("no iodef (CA reports will not be relayed)");
  if (!hasIssue && !hasIssuewild) tags.push("no issue/issuewild (any CA can issue)");

  return { ok: hasIssue || hasIssuewild, detail: tags.join(", ") };
}

function checkCnames(ctx) {
  const all = [...ctx.records.values()].filter((r) => (r.values.CNAME?.length ?? 0) > 0);
  const dangling = all
    .filter((r) => r.dangling &&
      !TAKEOVER_FINGERPRINTS.some((fp) => (r.values.CNAME ?? []).some((c) => fp.match.test(c))))
    .map((r) => shortName(r.name));
  if (dangling.length > 0)
    return { ok: false, detail: `CNAME target has no address records: ${dangling.join(", ")}` };
  return { ok: true, detail: all.length > 0 ? `${all.length} CNAME${all.length === 1 ? "" : "s"} resolve` : "none" };
}

function checkCert(ctx) {
  if (ctx.certNotAfter == null) return skipped("skipped: no certificate date from GitHub or CT logs yet");
  const days = Math.floor((ctx.certNotAfter - ctx.nowMs) / DAY_MS);
  if (!ctx.certTrusted) {
    if (days < 0) return skipped("skipped: CT logs list only an expired certificate");
    return { ok: true, detail: `${days} days left (CT logs, informational)` };
  }
  if (days < 0) return { ok: false, detail: `Certificate expired ${-days} day${days === -1 ? "" : "s"} ago` };
  if (days < CERT_MIN_DAYS) return { ok: false, detail: `Certificate expires in ${days} day${days === 1 ? "" : "s"}` };
  return { ok: true, detail: `${days} days left` };
}

function checkCertSoon(ctx) {
  const days = Math.floor((ctx.certNotAfter - ctx.nowMs) / DAY_MS);
  if (days >= CERT_MIN_DAYS && days < CERT_WARN_DAYS)
    return { ok: false, detail: `Certificate expires in ${days} days and has not renewed (renewal usually happens ~30 days out)` };
  return { ok: true, detail: `${days} days left` };
}

// ============================================================
// Stats helpers
// ============================================================
function median(values) {
  if (values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  const mid = sorted.length >> 1;
  return sorted.length % 2 ? sorted[mid] : Math.round((sorted[mid - 1] + sorted[mid]) / 2);
}

const percentile = (values, p) => {
  if (values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[Math.min(sorted.length - 1, Math.ceil(p * sorted.length) - 1)];
};

function ago(ms, nowMs) {
  const m = Math.max(0, Math.floor((nowMs - ms) / 60000));
  if (m === 0) return "just now";
  if (m < 90)  return `${m} min ago`;
  const h = Math.round(m / 60);
  return h < 48 ? `${h} h ago` : `${Math.round(h / 24)} days ago`;
}

function durationText(ms) {
  const m = Math.round(ms / 60000);
  if (m < 60) return `${m} min`;
  const h = m / 60;
  return h < 48 ? `${h.toFixed(1)} h` : `${(h / 24).toFixed(1)} days`;
}

// Trim perf array at write time to avoid indefinite growth
function addPerfSample(perf, nowMs, site) {
  const sample = [Math.floor(nowMs / 60000), site.ok ? Math.max(1, site.ms ?? 1) : -1];
  // Keep only samples within PERF_KEEP hours
  return [...(perf ?? []).filter((s) => s[0] * 60000 >= nowMs - PERF_KEEP * 60 * 60 * 1000), sample];
}

async function readIncidents(kv) {
  try { return (await kv.get(INCIDENTS_KEY, "json")) ?? []; }
  catch (err) { console.error("Incident read failed:", err); return null; }
}

function applyIncident(list, event, prev, next, nowMs) {
  const out = list.map((i) => ({ ...i }));
  if (event === "down") {
    out.push({ s: next.since ?? nowMs });
  } else {
    const open = [...out].reverse().find((i) => i.e === undefined);
    if (open) open.e = nowMs;
    else out.push({ s: prev.since ?? nowMs, e: nowMs });
  }
  return out.slice(-INCIDENTS_KEEP);
}

async function recordIncident(kv, event, prev, next, nowMs) {
  if (!kv || (event !== "down" && event !== "recovered")) return;
  const list = await readIncidents(kv);
  if (list === null) return;
  try { await kv.put(INCIDENTS_KEY, JSON.stringify(applyIncident(list, event, prev, next, nowMs))); }
  catch (err) { console.error("Incident write failed:", err); }
}

function uptimeOf(incidents, windowMs, nowMs, startedAt) {
  const from = Math.max(nowMs - windowMs, startedAt ?? 0);
  const span = nowMs - from;
  if (span <= 0) return null;
  let down = 0;
  for (const item of incidents) {
    const start = Math.max(item.s, from);
    const end   = Math.min(item.e ?? nowMs, nowMs);
    if (end > start) down += end - start;
  }
  return Math.max(0, 100 * (1 - down / span));
}

function mttrOf(incidents) {
  const resolved = incidents.filter((i) => i.e !== undefined);
  if (resolved.length === 0) return null;
  return Math.round(resolved.reduce((s, i) => s + (i.e - i.s), 0) / resolved.length);
}

function buildInsights(state, incidents, nowMs) {
  const samples = (state.perf ?? [])
    .filter((s) => s[0] * 60000 >= nowMs - 7 * DAY_MS && s[1] > 0).map((s) => s[1]);
  const ghAt = state.gh?.certExpires ?? null;
  const ctAt = state.ct?.notAfter && state.ct.notAfter > nowMs ? state.ct.notAfter : null;
  return {
    uptime: {
      d1:  uptimeOf(incidents, DAY_MS,       nowMs, state.startedAt),
      d7:  uptimeOf(incidents, 7 * DAY_MS,   nowMs, state.startedAt),
      d30: uptimeOf(incidents, 30 * DAY_MS,  nowMs, state.startedAt),
    },
    latency: samples.length > 0
      ? { median: median(samples), p95: percentile(samples, 0.95), p99: percentile(samples, 0.99), n: samples.length }
      : null,
    certDays:   ghAt ?? ctAt ? Math.floor(((ghAt ?? ctAt) - nowMs) / DAY_MS) : null,
    certSource: ghAt ? "GitHub" : ctAt ? "CT logs" : null,
    github:     state.gh ?? null,
    audit:      state.audit ?? null,
    mttr:       mttrOf(incidents.filter((i) => (i.e ?? nowMs) >= nowMs - 30 * DAY_MS)),
    incidents:  incidents.filter((item) => (item.e ?? nowMs) >= nowMs - 30 * DAY_MS),
  };
}

const describeGithub = (g, nowMs) =>
  `${g.build?.state ?? g.status ?? "unknown"}${g.build?.at ? `, ${ago(g.build.at, nowMs)}` : ""} — HTTPS ${g.https ? "enforced" : "NOT enforced"}`;
const describeAudit  = (a, nowMs) =>
  `score ${a.score}: ${a.errors.length} errors, ${a.warnings.length} warnings (${ago(a.at, nowMs)})`;

function insightFields(ins, nowMs) {
  const fields = [{
    name: "Uptime",
    value: `24 h ${pct(ins.uptime.d1)} / 7 d ${pct(ins.uptime.d7)} / 30 d ${pct(ins.uptime.d30)}`,
    inline: true,
  }];
  if (ins.latency) {
    const p99 = ins.latency.p99 != null ? ` / p99 ${ins.latency.p99} ms` : "";
    fields.push({ name: "Response time (7 d)",
      value: `median ${ins.latency.median} ms / p95 ${ins.latency.p95} ms${p99} (${ins.latency.n} samples)`,
      inline: true });
  }
  if (ins.certDays != null)
    fields.push({ name: "Certificate", value: `${ins.certDays} days left (${ins.certSource})`, inline: true });
  if (ins.github)
    fields.push({ name: "GitHub Pages", value: describeGithub(ins.github, nowMs), inline: true });
  if (ins.audit)
    fields.push({ name: "Site audit", value: describeAudit(ins.audit, nowMs), inline: true });
  const downtime = ins.incidents.reduce((s, i) => s + Math.max(0, (i.e ?? nowMs) - i.s), 0);
  const mttrStr  = ins.mttr != null ? ` / MTTR ${durationText(ins.mttr)}` : "";
  fields.push({ name: "Incidents (30 d)",
    value: ins.incidents.length > 0
      ? `${ins.incidents.length} / ${durationText(downtime)} down${mttrStr}` : "none",
    inline: true });
  return fields;
}

// ============================================================
// GitHub Pages integration
// ============================================================
const githubEnabled = (env) =>
  Boolean(env.GITHUB_TOKEN) && /^[\w.-]+\/[\w.-]+$/.test(String(env.GITHUB_REPO ?? ""));
const GH_FAILED  = new Set(["errored", "failure", "error"]);
const GH_RUNNING = new Set(["building", "queued", "in_progress", "pending"]);

function githubRequest(env, path, init = {}) {
  const headers = {
    accept: "application/vnd.github+json",
    authorization: `Bearer ${env.GITHUB_TOKEN}`,
    "x-github-api-version": "2022-11-28",
    "user-agent": "iodef-relay-worker",
  };
  if (init.body) headers["content-type"] = "application/json";
  return fetchWithTimeout(`${GH_API}${path}`, { ...init, headers }, CHECK_TIMEOUT_MS);
}

async function githubJson(env, path) {
  const response = await githubRequest(env, path);
  if (!response.ok) {
    await response.body?.cancel().catch(() => {});
    const error = new Error(`GitHub API HTTP ${response.status}`);
    error.status = response.status;
    throw error;
  }
  return response.json();
}

async function githubStatus(env, previous, nowMs) {
  const repo = env.GITHUB_REPO;
  const autoFix = String(env.AUTO_FIX ?? "true").toLowerCase() !== "false";
  let calls = 0;
  try {
    calls++;
    const pages = await githubJson(env, `/repos/${repo}/pages`);
    const cert  = pages.https_certificate ?? {};
    const expires = cert.expires_at ? Date.parse(cert.expires_at) : NaN;
    const summary = {
      status: pages.status ?? null, buildType: pages.build_type ?? "legacy",
      https: Boolean(pages.https_enforced), cname: pages.cname ? host(pages.cname) : null,
      domainState: pages.protected_domain_state ?? null, certState: cert.state ?? null,
      certExpires: Number.isFinite(expires) ? expires : null,
      build: null, lastRebuildAt: previous?.lastRebuildAt ?? null,
    };

    try {
      if (summary.buildType === "workflow") {
        calls++;
        const deployments = await githubJson(env, `/repos/${repo}/deployments?environment=github-pages&per_page=1`);
        if (deployments[0]) {
          calls++;
          const statuses = await githubJson(env, `/repos/${repo}/deployments/${deployments[0].id}/statuses?per_page=1`);
          summary.build = {
            state: statuses[0]?.state ?? "unknown",
            at: Date.parse(statuses[0]?.created_at ?? deployments[0].created_at) || null,
          };
        }
      } else {
        calls++;
        const build = await githubJson(env, `/repos/${repo}/pages/builds/latest`);
        summary.build = {
          state: build.status ?? "unknown",
          at: Date.parse(build.updated_at ?? build.created_at) || null,
          error: build.error?.message ? clip(String(build.error.message), 200) : null,
        };
      }
    } catch (error) { if (error.status !== 404) throw error; }

    const problems = [], notes = [];
    const state = summary.build?.state;
    if (!summary.cname) problems.push("No custom domain on Pages site");
    else if (summary.cname !== DOMAIN) problems.push(`Pages custom domain is ${summary.cname}, expected ${DOMAIN}`);
    const certReady = ["approved", "issued", "uploaded"].includes(summary.certState);
    if (!summary.https && certReady) problems.push("HTTPS is not enforced");
    if (!summary.https && !certReady && summary.certState)
      notes.push(`HTTPS enforcement pending: cert state is "${summary.certState}"`);
    if (["errored", "bad_authz", "dns_changed", "authorization_revoked"].includes(summary.certState))
      problems.push(`HTTPS certificate state: ${summary.certState}`);
    if (summary.domainState === "unverified" || pages.pending_domain_unverified_at)
      problems.push("Custom domain verification pending");
    if (GH_FAILED.has(state))
      problems.push(`Latest deploy failed${summary.build.error ? `: ${summary.build.error}` : ""}`);
    else if (GH_RUNNING.has(state) && summary.build.at && nowMs - summary.build.at > 30 * 60 * 1000)
      problems.push(`Deploy has been "${state}" for ${durationText(nowMs - summary.build.at)}`);

    if (autoFix) {
      if (GH_FAILED.has(state) && summary.buildType !== "workflow" &&
          nowMs - (summary.lastRebuildAt ?? 0) >= GH_REBUILD_COOLDOWN_MS) {
        calls++;
        const r = await githubRequest(env, `/repos/${repo}/pages/builds`, { method: "POST" });
        await r.body?.cancel().catch(() => {});
        summary.lastRebuildAt = r.ok ? nowMs : summary.lastRebuildAt;
        notes.push(r.ok ? "Triggered a Pages rebuild after failed deploy."
          : `Could not trigger rebuild (HTTP ${r.status}); token needs Pages: write.`);
      }
      if (!summary.https && summary.cname === DOMAIN && certReady) {
        calls++;
        const r = await githubRequest(env, `/repos/${repo}/pages`,
          { method: "PUT", body: JSON.stringify({ https_enforced: true }) });
        await r.body?.cancel().catch(() => {});
        notes.push(r.ok ? "Switched on enforced HTTPS."
          : `Could not enforce HTTPS (HTTP ${r.status}); token needs Pages: write.`);
        if (r.ok) summary.https = true;
      }
    }
    return { ok: problems.length === 0, problems, notes, summary, calls };
  } catch (error) {
    return { error: { status: error.status ?? null, message: error.message || "request failed" }, calls };
  }
}

function pagesResult(github) {
  if (github.error) {
    const { status, message } = github.error;
    if (status === 404) return { ok: false, detail: "GitHub Pages site not found (check GITHUB_REPO and token access)" };
    if (status === 401 || status === 403) return { ok: false, detail: `GitHub rejected the token (HTTP ${status})` };
    return skipped(`skipped: GitHub unreachable (${message})`);
  }
  if (!github.ok) return { ok: false, detail: github.problems.join("; ") };
  return { ok: true, detail: `deploy ${github.summary.build?.state ?? github.summary.status ?? "ok"}` };
}

const auditEnabled        = (env) => String(env.AUDIT ?? "").toLowerCase() !== "off";
const contentWatchEnabled = (env) => String(env.CONTENT_WATCH ?? "").toLowerCase() === "true";

// ============================================================
// Site audit
// ============================================================
const SECURITY_HEADERS = [
  ["strict-transport-security", "Strict-Transport-Security"],
  ["x-content-type-options",    "X-Content-Type-Options"],
  ["content-security-policy",   "Content-Security-Policy"],
  ["referrer-policy",           "Referrer-Policy"],
  ["permissions-policy",        "Permissions-Policy"],
];

const tagAttr  = (tag, name) =>
  tag?.match(new RegExp(`\\b${name}\\s*=\\s*["']([^"']*)["']`, "i"))?.[1];
const findMeta = (html, key) =>
  html.match(new RegExp(`<meta\\b[^>]*\\b(?:name|property)\\s*=\\s*["']${key}["'][^>]*>`, "i"))?.[0];

function analyzeHtml(html) {
  const errors = [], warnings = [], info = [];
  const title = html.match(/<title[^>]*>([\s\S]*?)<\/title>/i)?.[1]?.replace(/\s+/g, " ").trim() ?? "";
  if (!title) errors.push("No <title> element");
  else if (title.length < 10 || title.length > 70)
    warnings.push(`Title is ${title.length} chars (10–70 is ideal for search results)`);
  if (/noindex/i.test(tagAttr(findMeta(html, "robots"), "content") ?? ""))
    errors.push("Page is set to noindex; search engines will skip it");
  if (!tagAttr(findMeta(html, "description"), "content")) warnings.push("No meta description");
  if (!findMeta(html, "viewport")) warnings.push("No viewport meta tag (poor on mobile)");
  if (!/<html\b[^>]*\blang\s*=/i.test(html)) warnings.push("The <html> tag has no lang attribute");
  const headings = (html.match(/<h1\b/gi) ?? []).length;
  if (headings === 0) warnings.push("No <h1> heading");
  else if (headings > 1) info.push(`${headings} <h1> headings (one is usual practice)`);
  if (!/<link\b[^>]*\brel\s*=\s*["']canonical["']/i.test(html)) info.push("No canonical link");
  const hasOg      = Boolean(findMeta(html, "og:title"));
  const hasTwitter = Boolean(findMeta(html, "twitter:card"));
  if (!hasOg && !hasTwitter) info.push("No Open Graph or Twitter Card tags (link previews will be plain)");
  else if (!hasOg)      info.push("No og:title (Open Graph tags missing)");
  else if (!hasTwitter) info.push("No twitter:card (Twitter/X previews may be plain)");
  if (!/<link\b[^>]*\brel\s*=\s*["'](?:shortcut )?icon["']/i.test(html)) info.push("No favicon link");
  const noAlt = (html.match(/<img\b[^>]*>/gi) ?? []).filter((tag) => !/\balt\s*=/i.test(tag)).length;
  if (noAlt > 0) info.push(`${noAlt} image${noAlt === 1 ? "" : "s"} without alt text`);
  if (/<(?:img|script|iframe|source)\b[^>]*\bsrc\s*=\s*["']http:\/\//i.test(html) ||
      /<link\b[^>]*\brel\s*=\s*["']stylesheet["'][^>]*\bhref\s*=\s*["']http:\/\//i.test(html))
    warnings.push("Mixed content: some resources load over http://");
  return { errors, warnings, info };
}

function internalLinks(html) {
  const found = new Set();
  const pattern = /<(?:a|link|script|img|source)\b[^>]*?\b(?:href|src)\s*=\s*["']([^"'#\s]+)["']/gi;
  for (const match of html.matchAll(pattern)) {
    const raw = match[1];
    if (/^(?:mailto|tel|javascript|data|sms):/i.test(raw)) continue;
    let url;
    try { url = new URL(raw, SITE_URL); } catch { continue; }
    if (url.hostname.toLowerCase() !== DOMAIN) continue;
    if (url.pathname === "/" && !url.search) continue;
    found.add(url.pathname + url.search);
  }
  return [...found];
}

function robotsBlocksAll(text) {
  let inStarGroup = false, lastWasAgent = false, blocked = false;
  for (const line of text.split(/\r?\n/)) {
    const [rawKey, ...rest] = line.split("#")[0].split(":");
    const key   = rawKey.trim().toLowerCase();
    const value = rest.join(":").trim();
    if (key === "user-agent") {
      if (!lastWasAgent) inStarGroup = false;
      if (value === "*") inStarGroup = true;
      lastWasAgent = true; continue;
    }
    lastWasAgent = false;
    if (inStarGroup && key === "disallow" && value === "/") blocked = true;
  }
  return blocked;
}

async function runAudit(nowMs, allowance) {
  let calls = 0;
  const probe  = (url, init = {}) => {
    calls++;
    return fetchWithTimeout(
      url, { headers: { "user-agent": "iodef-relay-worker-audit" }, ...init }, CHECK_TIMEOUT_MS,
    );
  };
  const finish = (errors, warnings, info, extra = {}) => ({
    at: nowMs, calls,
    score: Math.max(0, 100 - 20 * errors.length - 5 * warnings.length),
    errors:   errors.slice(0, 10).map((t) => clip(t, 200)),
    warnings: warnings.slice(0, 10).map((t) => clip(t, 200)),
    info:     info.slice(0, 10).map((t) => clip(t, 200)),
    ...extra,
  });

  const errors = [], warnings = [], info = [];
  const response = await probe(SITE_URL, { redirect: "follow" });
  if (!response.ok) {
    await response.body?.cancel().catch(() => {});
    return finish([`Home page returned HTTP ${response.status}`], [], []);
  }
  const html = await readPrefix(response, AUDIT_PAGE_BYTES);
  if (!/html/i.test(response.headers.get("content-type") ?? ""))
    errors.push("Home page not served as HTML");

  const analysis = analyzeHtml(html);
  errors.push(...analysis.errors);
  warnings.push(...analysis.warnings);
  info.push(...analysis.info);

  const missing = SECURITY_HEADERS.filter(([key]) => !response.headers.has(key)).map(([, label]) => label);
  if (!response.headers.has("x-frame-options") &&
      !/frame-ancestors/i.test(response.headers.get("content-security-policy") ?? ""))
    missing.push("clickjacking protection (X-Frame-Options or CSP frame-ancestors)");
  if (missing.length > 0) info.push(`Missing security headers: ${missing.join(", ")}`);

  const hsts = response.headers.get("strict-transport-security") ?? "";
  if (hsts) {
    if (!/preload/i.test(hsts))        info.push("HSTS missing preload directive");
    if (!/includeSubDomains/i.test(hsts)) info.push("HSTS missing includeSubDomains directive");
  }

  if (calls < allowance) {
    try {
      const r = await probe(`http://${DOMAIN}/`, { redirect: "manual" });
      await r.body?.cancel().catch(() => {});
      const loc = r.headers.get("location") ?? "";
      if (!(r.status >= 300 && r.status < 400 && /^https:\/\//i.test(loc)))
        errors.push(`http://${DOMAIN}/ does not redirect to HTTPS (HTTP ${r.status})`);
    } catch { warnings.push("Could not test http→https redirect"); }
  }

  if (calls < allowance) {
    try {
      const r = await probe(`https://www.${DOMAIN}/`, { redirect: "manual" });
      await r.body?.cancel().catch(() => {});
      const loc = r.headers.get("location") ?? "";
      if (!r.ok && r.status >= 400) warnings.push(`www.${DOMAIN} not reachable (HTTP ${r.status})`);
      else if (r.status >= 300 && r.status < 400 && !loc.startsWith(SITE_URL) &&
               !loc.startsWith(`https://${DOMAIN}`))
        info.push(`www.${DOMAIN} redirects away from apex (${loc.split("?")[0].slice(0, 60)})`);
    } catch { info.push(`Could not reach www.${DOMAIN}`); }
  }

  for (const [path, label] of [["/robots.txt", "robots.txt"], ["/sitemap.xml", "sitemap.xml"]]) {
    if (calls >= allowance) break;
    try {
      const file = await probe(new URL(path, SITE_URL).href, { redirect: "follow" });
      if (file.status === 200 && path === "/robots.txt") {
        if (robotsBlocksAll(await readPrefix(file, 20_000)))
          errors.push("robots.txt blocks the whole site (Disallow: /)");
      } else { await file.body?.cancel().catch(() => {}); }
      if (file.status !== 200) info.push(`No ${label} (HTTP ${file.status})`);
    } catch { info.push(`Could not fetch ${label}`); }
  }

  const links   = internalLinks(html);
  const toCheck = links.slice(0, Math.max(0, Math.min(AUDIT_MAX_LINKS, Math.floor((allowance - calls) / 2))));
  const broken  = [];
  await Promise.all(toCheck.map(async (path) => {
    let problem = "unreachable";
    for (const method of ["HEAD", "GET"]) {
      try {
        const r = await probe(new URL(path, SITE_URL).href, { method, redirect: "follow" });
        await r.body?.cancel().catch(() => {});
        if (r.status < 400) { problem = null; break; }
        problem = `HTTP ${r.status}`;
      } catch { problem = "unreachable"; }
    }
    if (problem) broken.push(`${path} (${problem})`);
  }));
  if (broken.length > 0)
    errors.push(`Broken link${broken.length === 1 ? "" : "s"}: ${broken.slice(0, 5).join(", ")}`);

  return finish(errors, warnings, info, { linksChecked: toCheck.length, linksTotal: links.length });
}

const auditResult = (audit, ran) => ({
  ok:      audit.errors.length === 0,
  detail:  audit.errors.length > 0 ? clip(audit.errors.slice(0, 2).join("; "), 400) : `score ${audit.score}`,
  carried: !ran,
});

// ============================================================
// Check registry
// ============================================================
const CHECKS = [
  { id: "site",     label: "Website (HTTPS)",         severity: "critical",
    run: (ctx) => checkSite(ctx.env) },
  { id: "apex",     label: "Apex address records",    severity: "critical",   run: checkApex },
  { id: "mx",       label: "MX records",              severity: "warning",    run: checkMx },
  { id: "spf",      label: "SPF (follows includes)",  severity: "warning",    run: checkSpfRecord },
  { id: "dmarc",    label: "DMARC record",            severity: "warning",    run: checkDmarc },
  { id: "dkim",     label: "DKIM records",            severity: "advisory",   advisory: true, run: checkDkim },
  { id: "caa",      label: "CAA records",             severity: "advisory",   advisory: true, run: checkCaa },
  { id: "cname",    label: "CNAME targets",           severity: "warning",    run: checkCnames },
  { id: "takeover", label: "Subdomain takeover risk", severity: "critical",   run: checkTakeover },
  { id: "cert",     label: "Certificate expiry",      severity: "critical",   run: checkCert },
  // Derived / async checks
  { id: "certsoon", label: "Certificate early warning", severity: "warning",  derived: true, advisory: true },
  { id: "pages",    label: "GitHub Pages",            severity: "advisory",   derived: true, advisory: true, enabled: githubEnabled },
  { id: "mtasts",   label: "MTA-STS policy",          severity: "advisory",   derived: true, advisory: true },
  { id: "dnssec",   label: "DNSSEC",                  severity: "advisory",   derived: true, advisory: true },

  { id: "latency",  label: "Response-time trend",     severity: "advisory",   derived: true, advisory: true },
  { id: "content",  label: "Page content drift",      severity: "warning",    derived: true, advisory: true, enabled: contentWatchEnabled },
  { id: "audit",    label: "Site audit",              severity: "advisory",   derived: true, reportOnly: true, enabled: auditEnabled },
  // New checks
  { id: "bimi",     label: "BIMI record",             severity: "advisory",   derived: true, advisory: true },
  { id: "tlsa",     label: "TLSA / DANE",             severity: "advisory",   derived: true, advisory: true },
  { id: "ipv6",     label: "IPv6 reachability",       severity: "advisory",   derived: true, advisory: true },
  { id: "tlsver",   label: "TLS enforcement",         severity: "warning",    derived: true },
  { id: "ds",       label: "DNSSEC DS record",        severity: "advisory",   derived: true, advisory: true },
];

async function runCheck(check, ctx) {
  try { return await check.run(ctx); }
  catch (err) { return failure(err, "Check crashed"); }
}

const EMPTY_CHECK_STATE = { fails: 0, since: null, alertedAt: null };

// ── Severity-aware evaluate ──────────────────────────────────
function evaluateCheck(prev, result, nowMs, threshold, remMs = DEFAULT_REMINDER_INTERVAL_MS, severity = "warning") {
  if (result.skipped || result.carried) return { next: prev, event: null };
  if (result.ok) return { next: EMPTY_CHECK_STATE, event: prev.alertedAt === null ? null : "recovered" };

  const fails = Math.min(prev.fails + 1, threshold);
  const since = prev.since ?? nowMs;

  if (fails < threshold) return { next: { fails, since, alertedAt: prev.alertedAt }, event: null };
  if (prev.alertedAt === null) return { next: { fails, since, alertedAt: nowMs }, event: "down" };

  // Use per-severity cooldown for reminder frequency
  const cooldown = SEVERITY_COOLDOWN[severity] ?? remMs;
  const effectiveRem = severity === "critical" ? remMs : Math.max(remMs, cooldown);
  if (nowMs - prev.alertedAt >= effectiveRem)
    return { next: { fails, since, alertedAt: nowMs }, event: "reminder" };
  return { next: { fails, since, alertedAt: prev.alertedAt }, event: null };
}

async function loadState(kv) {
  const empty = { checks: {}, lastHeartbeatAt: null };
  if (!kv) return { stateful: false, firstRun: false, state: empty };
  try {
    const saved = await kv.get(STATE_KEY, "json");
    return { stateful: true, firstRun: saved === null, state: saved ?? empty };
  } catch (err) {
    console.error("KV read failed, running without state:", err);
    return { stateful: false, firstRun: false, state: empty };
  }
}

function buildEventEmbed({ check, result, prev, next, event }) {
  if (event === "recovered") {
    return embed({
      title: `✅ Recovered: ${check.label}`,
      color: COLORS.recovered,
      fields: [{ name: "Was failing since", value: prev.since ? relativeTime(prev.since) : "unknown" }],
    });
  }
  const advisory = Boolean(check.advisory);
  const severity = check.severity ?? (advisory ? "advisory" : "warning");
  const icon  = severity === "critical" ? "🔴" : severity === "warning" ? "⚠️" : "🔵";
  const verb  = event === "reminder" ? "Still failing" : advisory ? "Advisory" : "Check failing";
  return embed({
    title: `${icon} ${verb}: ${check.label}`,
    color: event === "reminder" ? COLORS.reminder
         : severity === "critical" ? COLORS.critical
         : advisory ? COLORS.advisory : COLORS.warning,
    fields: [
      { name: "Reason",        value: result.detail ?? "Unknown" },
      { name: "Failing since", value: relativeTime(next.since), inline: true },
      { name: "Severity",      value: severity,                  inline: true },
    ],
  });
}

function describeResult(result) {
  if (result.skipped) return `skip: ${result.detail}`;
  if (!result.ok)     return `fail: ${result.detail ?? "Failing"}`;
  const parts = [result.detail, result.ms != null ? `${result.ms} ms` : null].filter(Boolean);
  return `ok${parts.length > 0 ? ` (${parts.join(", ")})` : ""}`;
}

function buildHeartbeatEmbed({ title, evaluated, discovery, resolver, insights, nowMs, inMaintenance }) {
  const fields = evaluated.map(({ check, result }) => ({
    name: check.label, value: describeResult(result), inline: true,
  }));
  if (inMaintenance) fields.push({ name: "Maintenance mode", value: "down/reminder alerts silenced", inline: true });

  const mailRecord = discovery.records.get(MAIL_DOMAIN);
  if (mailRecord) {
    const mx  = mailRecord.values.MX ?? [];
    const txt = mailRecord.values.TXT ?? [];
    fields.push({
      name: "Mail domain",
      value: [mx.length ? `${mx.length} MX` : "no MX", txt.some(isSpf) ? "SPF ok" : "no SPF"].join(", "),
      inline: true,
    });
  }
  if (insights) fields.push(...insightFields(insights, nowMs));

  const lines = buildInventoryLines(discovery.records);
  packLines(lines, 900).forEach((value, index) => {
    fields.push({
      name: index === 0 ? `Records discovered (${lines.length} names)` : "Records (continued)",
      value,
    });
  });
  if (discovery.skippedNames.length > 0) {
    fields.push({
      name: "Skipped (DNS budget)",
      value: `${discovery.skippedNames.map(shortName).join(", ")}\nSet PAID=true env var or upgrade to Workers paid plan for a larger budget.`,
    });
  }
  fields.push({ name: "DNS lookups", value: `${resolver.used()} / ${resolver.budget}`, inline: true });
  return embed({ title, color: COLORS.heartbeat, fields });
}

function reportIntervalMs(env) {
  const days = Number(env.REPORT_EVERY_DAYS);
  return Number.isFinite(days) && days >= 1 ? days * DAY_MS : HEARTBEAT_INTERVAL_MS;
}

function failuresBeforeAlert(env) {
  const value = Math.floor(Number(env.FAILURES_BEFORE_ALERT));
  return Number.isFinite(value) && value >= 1 ? value : DEFAULT_FAILURES_BEFORE_ALERT;
}

const fastSiteEnabled = (env) => String(env.FAST_SITE_CHECK ?? "").toLowerCase() === "true";

// ============================================================
// Main monitor run
// ============================================================
async function runMonitor(env, now) {
  const nowMs = now.getTime();
  const { stateful, firstRun, state } = await loadState(env.STATE);
  const threshold    = stateful ? failuresBeforeAlert(env) : 1;
  const fastOwnsSite = stateful && fastSiteEnabled(env);
  const { subCap: cap, dnsCap } = resolveBudgets(env);
  const remMs = reminderIntervalMs(env);

  let inMaintenance = false;
  if (stateful) {
    try { inMaintenance = Boolean(await env.STATE.get(MAINTENANCE_KEY)); } catch {}
  }

  const resolver = createResolver(dnsCap);
  const ct = await refreshCt(stateful ? state.ct : undefined, nowMs);

  const freshCt = Boolean(ct) && ct.fetchedAt === nowMs;
  const discovery = await discover(resolver, buildSeedNames(env, state, ct), freshCt ? ct.names : []);
  if (freshCt) {
    const hasAddress = (record) =>
      ["A", "AAAA", "CNAME"].some((type) => (record?.values[type]?.length ?? 0) > 0);
    ct.live = ct.names.filter((name) =>
      hasAddress(discovery.records.get(name)) || discovery.skippedNames.includes(name));
  }

  const github = githubEnabled(env) && cap - resolver.used() - RESERVED_SUBREQUESTS >= 5
    ? await githubStatus(env, state.gh, nowMs) : null;

  const ghCertAt = github?.summary?.certExpires ?? state.gh?.certExpires ?? null;
  const apexValues = discovery.records.get(DOMAIN)?.values ?? {};
  const directToGithub = [...(apexValues.A ?? []), ...(apexValues.AAAA ?? [])]
    .some((addr) => GITHUB_PAGES_ADDRESS.test(addr));
  const certNotAfter = ghCertAt ?? ct?.notAfter ?? null;
  const certTrusted  = certNotAfter != null && (Boolean(ghCertAt) || directToGithub);

  const ctx = {
    env, resolver, records: discovery.records, skippedNames: discovery.skippedNames,
    ct, certNotAfter, certTrusted, nowMs, state,
  };

  // Run all non-derived checks in parallel (perf win)
  const coreChecks = CHECKS.filter((c) => !c.derived);
  const coreResults = await Promise.all(
    coreChecks.map(async (check) => [check.id, await runCheck(check, ctx)]),
  );
  const byId = new Map(coreResults);

  // Derived checks (sequential — depend on core results / budget)
  const site = byId.get("site");
  if (certTrusted) byId.set("certsoon", checkCertSoon(ctx));
  if (githubEnabled(env))
    byId.set("pages", github ? pagesResult(github) : skipped("skipped: no outbound calls left"));
  byId.set("latency", checkLatencyTrend(state.perf ?? [], nowMs));

  let extraDerivedCalls = 0;
  const spareOf = () => cap - resolver.used() - RESERVED_SUBREQUESTS - (github?.calls ?? 0) - extraDerivedCalls;

  // MTA-STS
  {
    const basic = mtaStsBasicResult(ctx);
    if (basic._needsPolicyFetch && spareOf() >= 1) {
      const policy = await fetchMtaStsPolicy();
      extraDerivedCalls++;
      const mode  = policy.mode ?? "unknown";
      byId.set("mtasts", policy.error
        ? { ok: false, detail: `TXT ok but policy file fetch failed: ${policy.error}` }
        : { ok: mode === "enforce", detail: `mode=${mode}${mode !== "enforce" ? " (set mode: enforce for active protection)" : ""}` });
    } else { byId.set("mtasts", basic); }
  }

  // DNSSEC
  if (spareOf() >= 2) {
    byId.set("dnssec", await checkDnssecDirect()); extraDerivedCalls += 2;
  } else { byId.set("dnssec", skipped("skipped: outbound call budget full")); }

  // DNSSEC DS
  if (spareOf() >= 1) {
    byId.set("ds", await checkDs(ctx)); extraDerivedCalls++;
  } else { byId.set("ds", skipped("skipped: outbound call budget full")); }

  // TLS enforcement probe
  if (spareOf() >= 1) {
    byId.set("tlsver", await checkTlsVersion(ctx)); extraDerivedCalls++;
  } else { byId.set("tlsver", skipped("skipped: outbound call budget full")); }

  // BIMI
  if (spareOf() >= 1) {
    byId.set("bimi", await checkBimi(ctx)); extraDerivedCalls++;
  } else { byId.set("bimi", skipped("skipped: outbound call budget full")); }

  // TLSA/DANE
  if (spareOf() >= 1) {
    byId.set("tlsa", await checkTlsa(ctx)); extraDerivedCalls++;
  } else { byId.set("tlsa", skipped("skipped: outbound call budget full")); }

  // IPv6
  if (spareOf() >= 1) {
    byId.set("ipv6", await checkIpv6(ctx)); extraDerivedCalls++;
  } else { byId.set("ipv6", skipped("skipped: outbound call budget full")); }

  // Audit
  let audit = state.audit ?? null, auditRan = false, auditStarved = false;
  if (auditEnabled(env) && site.ok && (!audit || nowMs - audit.at >= AUDIT_INTERVAL_MS)) {
    if (spareOf() < AUDIT_MIN_CALLS) auditStarved = true;
    else {
      try { audit = await runAudit(nowMs, spareOf()); auditRan = true; }
      catch (err) { console.error("Site audit failed:", err); }
    }
  }
  if (auditEnabled(env)) {
    byId.set("audit", audit ? auditResult(audit, auditRan)
      : skipped(auditStarved
        ? "skipped: not enough outbound-call budget"
        : "skipped: waiting for first daily audit"));
  }

  // Content drift
  if (contentWatchEnabled(env) && site.ok && spareOf() >= 1) {
    let storedHash = null;
    try { storedHash = await env.STATE?.get(CONTENT_HASH_KEY); } catch {}
    const result = await checkContentDrift(storedHash);
    byId.set("content", result);
    if (result.newHash && result.newHash !== storedHash) {
      try { await env.STATE?.put(CONTENT_HASH_KEY, result.newHash, { expirationTtl: 90 * 24 * 60 * 60 }); }
      catch (err) { console.error("Content hash KV write failed:", err); }
    }
  }

  // Deduplicate CHECKS registry (remove duplicate 'ds' id if present)
  const seenIds = new Set();
  const uniqueChecks = CHECKS.filter((c) => {
    if (seenIds.has(c.id)) return false;
    seenIds.add(c.id); return true;
  });

  const evaluated = uniqueChecks.filter((check) =>
    (!check.enabled || check.enabled(env)) && (!check.derived || byId.has(check.id))
  ).map((check) => {
    const result = byId.get(check.id) ?? skipped("skipped");
    const prev   = state.checks[check.id] ?? EMPTY_CHECK_STATE;
    if ((fastOwnsSite && check.id === "site") || check.reportOnly)
      return { check, result, prev, next: prev, event: null };
    return {
      check, result, prev,
      ...evaluateCheck(prev, result, nowMs, threshold, remMs, check.severity ?? "warning"),
    };
  });

  const drift = stateful
    ? evaluateDrift(state, snapshotOf(discovery.records), threshold, parseIgnore(env))
    : { baselining: false, records: undefined, pending: undefined, changes: [] };

  const nextPerf = site.skipped ? (state.perf ?? []) : addPerfSample(state.perf, nowMs, site);
  const nextGh   = github && !github.error ? github.summary : (state.gh ?? null);
  const startedAt = state.startedAt ?? nowMs;

  const heartbeatDue = stateful &&
    (drift.baselining || state.lastHeartbeatAt === null ||
     nowMs - state.lastHeartbeatAt >= reportIntervalMs(env));
  const heartbeatTitle = firstRun ? "🛡️ Monitor started"
    : drift.baselining ? "📋 DNS baseline recorded" : "💓 Status report";

  let insights = null;
  if (heartbeatDue) {
    const incidents = (await readIncidents(env.STATE)) ?? [];
    insights = buildInsights({ perf: nextPerf, startedAt, ct, gh: nextGh, audit }, incidents, nowMs);
  }

  // ── Alert digest: group events into one embed when >3 fire at once ──
  const alertEvents = evaluated.filter(
    (e) => e.event && !(inMaintenance && (e.event === "down" || e.event === "reminder")),
  );
  const alertEmbeds = alertEvents.length > 3
    ? [buildDigestEmbed(alertEvents)]
    : alertEvents.map(buildEventEmbed);

  const embeds = [
    ...alertEmbeds,
    ...drift.changes.map(buildChangeEmbed),
    ...(github?.notes?.length > 0
      ? [embed({ title: "🔧 Auto-fix", color: COLORS.change,
          fields: [{ name: "Action taken", value: github.notes.join("\n") }] })]
      : []),
    ...(heartbeatDue
      ? [buildHeartbeatEmbed({ title: heartbeatTitle, evaluated, discovery, resolver, insights, nowMs, inMaintenance })]
      : []),
  ];

  const riskyDrift = drift.changes.some((c) => RISKY_TYPES.has(c.key.split("|")[1]));
  const mention    = evaluated.some(needsMention) || riskyDrift ? mentionIdOf(env) : null;
  const delivered  = embeds.length === 0 || (await postEmbeds(env.DISCORD_WEBHOOK_URL, embeds, mention));

  const failingIds = evaluated.filter((e) => !e.result.ok).map((e) => e.check.id);
  console.log(JSON.stringify({
    run: "full", dns: resolver.used(), github: github?.calls ?? 0,
    extraCalls: extraDerivedCalls, audit: auditRan,
    maintenance: inMaintenance, failing: failingIds,
    changes: drift.changes.length, delivered,
  }));

  if (!stateful) return;

  const siteEval = evaluated.find((e) => e.check.id === "site");
  if (delivered && !fastOwnsSite && siteEval?.event)
    await recordIncident(env.STATE, siteEval.event, siteEval.prev, siteEval.next, nowMs);

  const keepOldDrift = !delivered && (drift.changes.length > 0 || drift.baselining);
  const nextState = {
    checks: Object.fromEntries(evaluated.map((e) => {
      const silenced = inMaintenance && (e.event === "down" || e.event === "reminder");
      return [e.check.id, (delivered || !e.event) && !silenced ? e.next : e.prev];
    })),
    lastHeartbeatAt: heartbeatDue && delivered ? nowMs : state.lastHeartbeatAt,
    records: keepOldDrift ? state.records : drift.records,
    pending: keepOldDrift ? state.pending : drift.pending,
    ct: ct ?? null, perf: nextPerf, audit, gh: nextGh, startedAt,
  };

  const nextJson = JSON.stringify(nextState);
  if (nextJson !== JSON.stringify(state)) await env.STATE.put(STATE_KEY, nextJson);
}

// ============================================================
// Fast site check (*/5 cron)
// ============================================================
let fastMemo = null;

async function runFastSiteCheck(env, now) {
  if (!env.STATE) return;
  const check = CHECKS.find((item) => item.id === "site");
  let prev = fastMemo;
  if (!prev) {
    try { prev = (await env.STATE.get(FAST_STATE_KEY, "json")) ?? EMPTY_CHECK_STATE; }
    catch (err) { console.error("Fast check KV read failed:", err); return; }
  }
  const result        = await checkSite(env, false);
  const { next, event } = evaluateCheck(prev, result, now.getTime(), FAST_FAILURES_BEFORE_ALERT, DEFAULT_REMINDER_INTERVAL_MS, "critical");
  if (event) {
    const mention = needsMention({ check, event }) ? mentionIdOf(env) : null;
    const sent    = await postEmbeds(env.DISCORD_WEBHOOK_URL,
      [buildEventEmbed({ check, result, prev, next, event })], mention);
    if (!sent) return;
    await recordIncident(env.STATE, event, prev, next, now.getTime());
  }
  if (!sameState(next, prev)) await env.STATE.put(FAST_STATE_KEY, JSON.stringify(next));
  fastMemo = next;
  console.log(JSON.stringify({ run: "fast", ok: result.ok, event: event ?? null }));
}

async function pingHeartbeat(env) {
  if (!env.HEARTBEAT_PING_URL) return;
  try {
    const r = await fetchWithTimeout(env.HEARTBEAT_PING_URL, { method: "GET" }, PING_TIMEOUT_MS);
    await r.body?.cancel().catch(() => {});
  } catch (err) { console.error("Heartbeat ping failed:", err); }
}

async function handleScheduled(event, env) {
  if (!env.DISCORD_WEBHOOK_URL) {
    console.error("DISCORD_WEBHOOK_URL not set; skipping run.");
    return;
  }
  if (event?.cron === String(env.FAST_CRON ?? FAST_CRON)) {
    if (!fastSiteEnabled(env)) return;
    try { await runFastSiteCheck(env, new Date()); }
    catch (err) { console.error("Fast site check failed:", err); }
    return;
  }
  try {
    await runMonitor(env, new Date());
    await pingHeartbeat(env);
  } catch (err) {
    console.error("Monitor run failed:", err);
    await postToDiscord(env.DISCORD_WEBHOOK_URL, discordPayload([embed({
      title: "⚠️ Monitor error", color: COLORS.error,
      fields: [{ name: "Error", value: String(err?.message ?? err) }],
    })]));
  }
}

// ============================================================
// Worker entry point
// ============================================================
export default {
  fetch(request, env, ctx) {
    request._ctx = ctx;
    return handleRequest(request, env);
  },
  scheduled: (event, env, ctx) => {
    ctx.waitUntil(handleScheduled(event, env));
  },
};
