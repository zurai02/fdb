const DEFAULT_SITE_URL = "https://zurai02.is-a.dev/";
const DEFAULT_PRIMARY_STATUS_URL = "https://zurai02.is-a.dev/status";
const DEFAULT_MAX_STALE_MINUTES = 120;
const TIMEOUT_MS = 8000;
const WATCHDOG_STATE_KEY = "watchdog-state";

const COLORS = {
  down: 15158332,
  recovered: 3066993,
  warning: 15944466,
  info: 3447003
};

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (url.pathname === "/health" || url.pathname === "/status") {
      return new Response(JSON.stringify({ status: "ok", service: "watchdog-worker" }), {
        status: 200,
        headers: { "content-type": "application/json" }
      });
    }

    if (url.pathname === "/run" || url.pathname === "/test") {
      const result = await runWatchdog(env);
      return new Response(JSON.stringify(result, null, 2), {
        status: 200,
        headers: { "content-type": "application/json" }
      });
    }

    return new Response("Watchdog Worker Active. Endpoints: /status, /run", {
      status: 200,
      headers: { "content-type": "text/plain" }
    });
  },

  async scheduled(event, env, ctx) {
    ctx.waitUntil(runWatchdog(env));
  }
};

async function fetchWithTimeout(url, options = {}, timeoutMs = TIMEOUT_MS) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

async function runWatchdog(env) {
  const now = new Date();
  const nowMs = now.getTime();
  const primaryStatusUrl = env.PRIMARY_STATUS_URL || DEFAULT_PRIMARY_STATUS_URL;
  const siteUrl = env.SITE_URL || DEFAULT_SITE_URL;
  const maxStaleMs = (Number(env.MAX_STALE_MINUTES) || DEFAULT_MAX_STALE_MINUTES) * 60 * 1000;

  let primaryOk = false;
  let primaryDetails = "";
  let primaryData = null;
  try {
    const res = await fetchWithTimeout(primaryStatusUrl, { method: "GET" });
    if (res.ok) {
      primaryData = await res.json().catch(() => null);
      if (primaryData) {
        primaryOk = primaryData.ok !== false;
        const checksSummary = primaryData.checks
          ? Object.entries(primaryData.checks)
              .map(([k, v]) => `${k}: ${v.ok ? "OK" : "FAIL"}`)
              .join(", ")
          : "N/A";

        const lastTs = primaryData.lastReport || primaryData.startedAt;
        if (lastTs && nowMs - lastTs > maxStaleMs) {
          primaryOk = false;
          const staleHours = ((nowMs - lastTs) / (1000 * 60 * 60)).toFixed(1);
          primaryDetails = `Status is stale (last update ${staleHours}h ago; threshold: ${env.MAX_STALE_MINUTES || DEFAULT_MAX_STALE_MINUTES}m)`;
        } else {
          primaryDetails = `HTTP ${res.status} | Checks: [${checksSummary}]`;
        }
      } else {
        primaryOk = true;
        primaryDetails = `HTTP ${res.status} (non-JSON response)`;
      }
    } else {
      primaryOk = false;
      primaryDetails = `Primary worker returned HTTP ${res.status}`;
    }
  } catch (err) {
    primaryOk = false;
    primaryDetails = `Unreachable: ${err.message}`;
  }

  let siteOk = false;
  let siteDetails = "";
  try {
    const res = await fetchWithTimeout(siteUrl, { method: "GET" });
    siteOk = res.ok;
    siteDetails = `HTTP ${res.status}`;
    await res.body?.cancel().catch(() => {});
  } catch (err) {
    siteOk = false;
    siteDetails = `Unreachable: ${err.message}`;
  }

  let prevState = null;
  if (env.STATE) {
    try {
      prevState = await env.STATE.get(WATCHDOG_STATE_KEY, "json");
    } catch (e) {
      console.error("KV read error:", e);
    }
  }

  const prevPrimaryOk = prevState ? prevState.primaryOk : true;
  const prevSiteOk = prevState ? prevState.siteOk : true;

  const primaryChanged = prevState !== null && primaryOk !== prevPrimaryOk;
  const siteChanged = prevState !== null && siteOk !== prevSiteOk;
  const hasIncident = !primaryOk || !siteOk;

  if (primaryChanged || siteChanged || (prevState === null && hasIncident)) {
    await sendDiscordAlert(env, {
      primaryOk,
      primaryDetails,
      siteOk,
      siteDetails,
      primaryChanged,
      siteChanged,
      now
    });
  }

  const nextState = {
    primaryOk,
    siteOk,
    lastCheck: nowMs,
    primaryDetails,
    siteDetails
  };

  if (env.STATE) {
    try {
      await env.STATE.put(WATCHDOG_STATE_KEY, JSON.stringify(nextState));
    } catch (e) {
      console.error("KV write error:", e);
    }
  }

  return nextState;
}

async function sendDiscordAlert(env, data) {
  if (!env.DISCORD_WEBHOOK_URL) return;

  const isDown = !data.primaryOk || !data.siteOk;
  const title = isDown ? "Watchdog Alert: Issue Detected" : "Watchdog: System Recovered";
  const color = isDown ? COLORS.down : COLORS.recovered;

  const fields = [
    {
      name: "Primary Worker",
      value: `${data.primaryOk ? "OK" : "FAILED / STALE"}\n${data.primaryDetails}`,
      inline: true
    },
    {
      name: "Direct Site Probe",
      value: `${data.siteOk ? "OK" : "DOWN"}\n${data.siteDetails}`,
      inline: true
    }
  ];

  const payload = {
    username: "Watchdog Monitor",
    embeds: [
      {
        title,
        color,
        fields,
        footer: { text: "Secondary Watchdog Worker" },
        timestamp: data.now.toISOString()
      }
    ]
  };

  if (isDown && env.ALERT_MENTION) {
    payload.content = `<@${env.ALERT_MENTION}>`;
  }

  try {
    await fetch(env.DISCORD_WEBHOOK_URL, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(payload)
    });
  } catch (err) {
    console.error("Failed to post to Discord webhook:", err);
  }
}
