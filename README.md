# youtube-keyword-monitor-examples

Examples for calling the [YouTube Keyword Monitor](https://apify.com/duongtuanvu1111/youtube-keyword-monitor) Apify actor (New Videos Only) from your own code and automation tools.

The actor takes a list of keywords and returns one row per YouTube video:

- it reads YouTube's public search pages (no browser, no login, no YouTube API key),
- many keywords in one run, **deduped**: one row per video, with `keyword` (first match) and `matchedKeywords` (every keyword that found it),
- upload window `hour`, `today`, `week`, `month` or `year`, with its own age check on top of YouTube's filter (YouTube mixes old videos into "today" results),
- filters for minimum views, minimum and maximum duration, Shorts in or out,
- every row has the same 19 fields: `videoId`, `url`, `title`, `channelName`, `channelId`, `channelUrl`, `publishedText`, `publishedAtApprox`, `durationSeconds`, `viewCount`, `isShort`, `isLive`, `descriptionSnippet`, `thumbnailUrl`, `keyword`, `matchedKeywords`, `status`, `error`, `checkedAt`,
- with `onlyNew: true` (the default) it returns only videos that earlier runs did not return, so a daily schedule becomes a feed of new videos.

This repo contains only examples. The actor itself runs on Apify.

## Quick start

1. Create a free Apify account and copy your API token from **Console > Settings > API & Integrations**.
2. Export it. Never commit it.

   ```bash
   export APIFY_TOKEN=your_token_here
   ```

3. Run one of the examples:

   ```bash
   ./examples/curl.sh                                   # curl (+ jq if installed)

   pip install apify-client
   python examples/python_example.py                    # Python

   npm install apify-client
   node examples/javascript_example.mjs                 # Node.js 18+
   ```

Example input:

```json
{
    "keywords": ["notion", "\"notion ai\"", "obsidian notes"],
    "uploadedWithin": "today",
    "onlyNew": true,
    "maxResultsPerKeyword": 20,
    "country": "US",
    "includeShorts": false,
    "minViews": 0
}
```

On 2026-12-11 this input returned 57 videos uploaded in the last day (2 of them found by two keywords, one row each). The same input run again right after returned 4 videos, none of them from the first run.

## What is in here

| Path | What it does |
|---|---|
| [`examples/curl.sh`](examples/curl.sh) | Runs the actor synchronously and prints one line per video |
| [`examples/python_example.py`](examples/python_example.py) | Same with the `apify-client` Python package |
| [`examples/javascript_example.mjs`](examples/javascript_example.mjs) | Same with the `apify-client` npm package |
| [`n8n/workflow.json`](n8n/workflow.json) | n8n workflow: daily schedule, run the actor for new videos, drop error rows, post each video to Slack |
| [`INTEGRATION.md`](INTEGRATION.md) | Step-by-step setup for n8n, Make, Zapier/webhooks, Google Sheets and plain cron |

## Good to know

- `onlyNew` memory (the last 10,000 video IDs) is kept in a key-value store named `youtube-keyword-monitor-seen` in your account, one per saved Apify task. Runs started directly through the API without a task (including these examples) share one memory. The untouched default input (keyword `web scraping`, no task) never uses memory.
- `maxResultsPerKeyword` (1-500, default 20) is how many videos are read per keyword **before** filters and only-new. YouTube returns about 20 per page, so 100 = 5 requests.
- Upload times are approximate: the search page only says "16h ago", so `publishedAtApprox` is accurate to the unit shown.
- Match `uploadedWithin` to your schedule: daily schedule = `today`, weekly = `week`. The window is one unit wide on purpose, so back-to-back runs overlap and the memory removes the overlap.
- Videos skipped by `minViews` or the duration filter are **not** remembered, so they come back once they pass. Videos cut off by your max charge per run also come back on the next run.
- Shorts rows (`includeShorts: true`) have no channel and no duration, because YouTube's search page does not show them.
- Live streams on air are returned with `isLive: true`; scheduled premieres are skipped until they are published.
- A keyword whose search fails becomes one row with `status: "error"`; the other keywords still run.
- Price: $0.60 per 1,000 videos returned (less on Bronze, Silver and Gold), no start fee.

## Links

- Actor page: https://apify.com/duongtuanvu1111/youtube-keyword-monitor
- Actor ID for the API: `duongtuanvu1111~youtube-keyword-monitor`
- Track whole channels instead of keywords: https://apify.com/duongtuanvu1111/youtube-channel-tracker
- Same idea for news articles: https://apify.com/duongtuanvu1111/google-news-monitor
- Apify API docs: https://docs.apify.com/api/v2
- apify-client for Python: https://docs.apify.com/api/client/python
- apify-client for JavaScript: https://docs.apify.com/api/client/js
