---
tags: [pattern, frontend, embed, fallback, third-party, css]
date: 2026-05-21
related: ../lessons/web-scraping.md
---

# Graceful Third-Party Embed Fallback

When a third-party widget (X/Twitter timeline, Instagram embed, YouTube player, Spotify player) might not paint because the upstream service is rate-limiting, the account is new, the embed token expired, or the visitor's browser blocked it — the section needs to look intentional either way.

The naive embed leaves a collapsed 0×0 iframe with literal placeholder text ("Posts by @username") bleeding through. Looks broken. Hurts trust more than no widget at all.

## The pattern

Layer the widget anchor and a polished fallback CTA in the same container, with the fallback **absolutely positioned on top** at higher z-index. After a polling delay, JS checks if the widget actually painted (iframe ≥ 200×200) and only then hides the fallback.

If the widget never paints, the fallback stays. The section looks intentional in either state.

## Why "swap to fallback on failure" is wrong

The intuitive approach: try to load the widget, on failure swap in a fallback. Two problems:

1. **There is no "failure" event.** Twitter's widgets.js inserts the iframe successfully and returns. The 429 happens inside the iframe load, which is opaque to the parent page. No try/catch will catch it.
2. **Race condition.** If you hide the anchor with `display:none` before `widgets.js` scans the DOM, widgets.js misses it and the widget never has a chance to paint. If you hide it after, the script may have already laid out a 0×0 placeholder.

The overlay-with-poll pattern sidesteps both: the widget anchor stays in DOM (so widgets.js finds it) but is visually masked from the start by the absolutely-positioned fallback. The widget races to grow the iframe under the fallback; once it does, JS removes the fallback.

## Minimum implementation

```astro
<div id="x-embed-host" class="relative w-full max-w-xl overflow-hidden" style="min-height: 360px;">
  <!-- Widget anchor — visually muted so the placeholder text never leaks. -->
  <a
    id="x-timeline-anchor"
    class="twitter-timeline"
    data-theme="dark"
    data-chrome="noheader nofooter transparent"
    data-dnt="true"
    href={`https://twitter.com/${handle}`}
    style="position: absolute; left: 0; right: 0; top: 0; bottom: 0; opacity: 0; pointer-events: none; color: transparent;"
  >
    Posts by @{handle}
  </a>

  <!-- Fallback overlay: shown by default, hidden once widget paints. -->
  <div id="x-fallback" class="absolute inset-0 z-10 flex flex-col items-center justify-center gap-4 px-6 py-12 text-center">
    <!-- X logo SVG -->
    <p>Catch our latest posts and reposts directly on X.</p>
    <a href={`https://x.com/${handle}`} target="_blank" rel="noopener noreferrer" class="btn-primary">
      View @{handle} on X
    </a>
  </div>
</div>

<script async src="https://platform.twitter.com/widgets.js" charset="utf-8"></script>

<script is:inline>
  (function () {
    const host = document.getElementById('x-embed-host');
    const fallback = document.getElementById('x-fallback');

    const swapIfWidgetPainted = () => {
      const iframe = host.querySelector('iframe');
      if (!iframe) return false;
      const r = iframe.getBoundingClientRect();
      if (r.width >= 200 && r.height >= 200) {
        fallback.style.display = 'none';
        host.style.minHeight = '';
        return true;
      }
      return false;
    };

    // Poll for ~6 seconds.
    let attempts = 0;
    const tick = () => {
      if (swapIfWidgetPainted()) return;
      if (++attempts < 12) setTimeout(tick, 500);
    };
    setTimeout(tick, 800);
  })();
</script>
```

## The four properties that matter

| CSS / attribute | Why |
|---|---|
| `position: absolute; inset: 0` (on anchor) | Anchor stays in DOM but doesn't consume layout space |
| `opacity: 0; pointer-events: none; color: transparent` | Hides placeholder text and clicks during the brief gap before widgets.js runs |
| `min-height: 360px` (on host) | Reserves space so the page doesn't reflow when the widget paints late |
| `z-index: 10` (on fallback) | Fallback covers the anchor; iframe sits behind until poll detects real size |

## When the widget DOES paint, things to verify

- The fallback is removed cleanly (no flicker).
- The widget's iframe has its own scroll inside the host bounds.
- The host's `min-height` is cleared so the iframe can grow naturally.

## Why polling, not MutationObserver

MutationObserver fires on DOM change. The iframe IS in the DOM from the moment widgets.js inserts it — but at 0×0. The size change happens later inside the iframe load, which doesn't mutate the parent. Polling `getBoundingClientRect()` is the only reliable signal.

A 500ms tick × 12 attempts = 6 seconds. Twitter's widget usually paints in 1-3s when it can; 6s catches slow networks and gives up if syndication is rate-limiting.

## Generalizes to

- Instagram embeds (similar 0×0 collapse on private accounts)
- Spotify embeds (regional restrictions)
- YouTube embeds (age-restricted, removed videos)
- Any third-party widget that "loads" but might not render

Replace the `iframe` selector with whatever the widget creates. The poll-then-swap shape holds.

## Code-location reference

Built once in a production Astro homepage as a `SocialFeed.astro` component. Verified on deploy via a screenshot-validating agent.
