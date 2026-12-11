# Integration guide

How to get new YouTube videos for your keywords (brand, product, competitor or topic) delivered to Slack, a spreadsheet or your own system, using the [YouTube Keyword Monitor](https://apify.com/duongtuanvu1111/youtube-keyword-monitor) actor.

All options below rely on the same facts:

- Each result row is one video (`title`, `url`, `channelName`, `channelUrl`, `publishedText`, `publishedAtApprox`, `viewCount`, `durationSeconds`, `isShort`, `isLive`, `keyword`, `matchedKeywords`, ...). A keyword whose search fails is one row with `status: "error"` and an `error` text.
- With `"onlyNew": true` (the default), a run returns only videos that earlier runs did not return. When nothing is new the result is an empty array.
- `onlyNew` memory is kept per saved Apify task in a key-value store named `youtube-keyword-monitor-seen` in your account. Runs started straight from the API without a task share one memory. Use one saved task per keyword list, or one direct-call input per keyword list.
- Match `uploadedWithin` to your schedule: `today` for daily runs, `week` for weekly runs. For hourly runs also pick `today`; the memory prevents repeats.
- Videos below `minViews` or outside the duration filter are not remembered, so they are returned later once they pass.

Useful API endpoints (send your token as `Authorization: Bearer <APIFY_TOKEN>`):

| What | Endpoint |
|---|---|
| Run and wait for the rows (max 300 s) | `POST https://api.apify.com/v2/acts/duongtuanvu1111~youtube-keyword-monitor/run-sync-get-dataset-items` |
| Start a run without waiting | `POST https://api.apify.com/v2/acts/duongtuanvu1111~youtube-keyword-monitor/runs` |
| Rows of the last successful run | `GET https://api.apify.com/v2/acts/duongtuanvu1111~youtube-keyword-monitor/runs/last/dataset/items?status=SUCCEEDED` |

Get your token in **Apify Console > Settings > API & Integrations**.

## Option 0: schedule inside Apify (recommended base for all options)

1. Open the [actor page](https://apify.com/duongtuanvu1111/youtube-keyword-monitor) and click **Try for free**.
2. Paste your keywords, one per line. YouTube search syntax works: `"exact phrase"`, `-exclude`. Leave **Only new videos** on.
3. Click **Start** once. This first run is the baseline and returns the videos uploaded in the chosen window.
4. Click **Save as a new task**. Give it a name such as `brand-mentions-daily`. The task now has its own `onlyNew` memory.
5. Go to **Schedules > Create new**, choose daily, and add the task.

Now Apify searches YouTube on every schedule and each run contains only new videos. The sections below send them somewhere you will see them.

## n8n

Import [`n8n/workflow.json`](n8n/workflow.json), or build it yourself:

1. In n8n, create a credential of type **Header Auth**. Set **Name** to `Authorization` and **Value** to `Bearer <your Apify token>`.
2. Add a **Schedule Trigger** node: every day.
3. Add an **HTTP Request** node:
   - Method: `POST`
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~youtube-keyword-monitor/run-sync-get-dataset-items`
   - Authentication: Generic Credential Type, then Header Auth, then the credential from step 1
   - Send Body: on, Body Content Type: JSON, Specify Body: Using JSON
   - JSON: `{"keywords": ["your brand", "\"your product\"", "competitor name"], "uploadedWithin": "today", "onlyNew": true, "maxResultsPerKeyword": 40}`
   - Options, Timeout: `310000` (the sync endpoint waits up to 300 seconds)

   n8n turns each row of the returned array into one item. If there are no new videos, the array is empty and the workflow stops here.
4. Add an **IF** node with the condition `{{ $json.status }}` **is equal to** `ok`. This drops error rows. Send the false branch to a separate channel if you want to hear about them.
5. On the true branch, add a **Slack** node (Send Message) with the text:

   ```
   New video for {{ $json.keyword }}: {{ $json.title }}
   {{ $json.channelName }} · {{ $json.viewCount }} views · {{ $json.publishedText }}
   {{ $json.url }}
   ```

6. After importing the JSON file, open the HTTP Request and Slack nodes and select your own credentials. The file contains placeholders (`REPLACE_WITH_YOUR_CREDENTIAL_ID`) instead of real credentials. Change the keywords and Slack channel, then activate the workflow.

This workflow calls the actor directly, so it uses the shared API memory. If you prefer to keep the schedule in Apify (Option 0), replace the HTTP Request with a GET to the "rows of the last successful run" endpoint and run the n8n workflow a few minutes after the Apify schedule. That endpoint returns the last successful run of the actor in your account, whichever task started it, so it fits best when you have one monitor.

## Make

1. Create a scenario and set its schedule to **Every day**.
2. Add **HTTP > Make a request**:
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~youtube-keyword-monitor/run-sync-get-dataset-items`
   - Method: `POST`
   - Headers: `Authorization` = `Bearer <your Apify token>`
   - Body type: Raw, Content type: JSON (application/json)
   - Request content: `{"keywords": ["your brand"], "uploadedWithin": "today", "onlyNew": true}`
   - Parse response: Yes
   - Timeout: 300
3. Run the module once so Make learns the response structure.
4. Add **Flow Control > Iterator** and map the response **Data** array into it. Each bundle is now one video.
5. Optional: add a **filter** after the Iterator, for example `status` **Equal to** `ok`, or `viewCount` **Greater than** 1000.
6. Add **Slack > Create a Message** and map `keyword`, `title`, `channelName`, `viewCount` and `url` into the text.
7. Save and turn the scenario on.

Make also has an official Apify app. With it you can use **Watch Actor Runs** on the task from Option 0, then **Get Dataset Items**, instead of the HTTP module. That way the task's own `onlyNew` memory is used.

## Zapier, or any webhook receiver, via Apify integrations

This keeps the schedule in Apify (Option 0) and pushes to the other tool when a run finishes.

Zapier:

1. Create a Zap. As the trigger, choose the **Apify** app and the **Finished Task Run** event, connect your Apify account, and select the task from Option 0.
2. Add the action **Apify > Fetch Dataset Items** and map the dataset ID from the trigger.
3. If the step returns several rows at once, add **Looping by Zapier** so each video is handled separately.
4. Add **Slack > Send Channel Message**, **Gmail > Send Email** or any other action, using `title`, `channelName`, `viewCount`, `publishedText` and `url`.

Plain webhook (a Slack workflow webhook, your own backend):

1. Open the task from Option 0 and go to the **Integrations** tab.
2. Add an **HTTP webhook**. Set the event to **Run succeeded** and the URL to your endpoint.
3. Apify sends a JSON payload that includes `resource.defaultDatasetId`. Your endpoint then fetches `https://api.apify.com/v2/datasets/<defaultDatasetId>/items` with your token. With `onlyNew` on, every row is a video you have not received before, so you can insert them into your database keyed on `videoId`.

The same **Integrations** tab also lists ready-made Slack and email integrations. They send one message when the run finishes, not one per video, so use them as a "new videos are in" notice.

## Google Sheets

Simplest way: use the Apify Google Sheets integration.

1. Open the task from Option 0, go to **Integrations**, and add **Google Sheets** (connect your Google account when asked).
2. Choose the spreadsheet and set it to append the run's rows after each successful run.

With `onlyNew` on, the sheet becomes a growing log of every video about your keywords, with `channelName`, `viewCount` and `publishedAtApprox` for pivot tables such as "videos per keyword per week" or "most active channels".

Alternative without an integration: in n8n or Make, follow the steps above and replace the Slack node with **Google Sheets > Append row**.

Do not paste a URL that contains `?token=` into a spreadsheet formula such as `IMPORTDATA`. Anyone with access to the sheet could read your token.

## Plain cron + curl

For a server you already have. No other tool needed.

1. Save the script below as `/usr/local/bin/new-youtube-videos.sh` and make it executable.

   ```bash
   #!/usr/bin/env bash
   set -euo pipefail
   rows=$(curl -sS --fail-with-body -X POST \
     "https://api.apify.com/v2/acts/duongtuanvu1111~youtube-keyword-monitor/run-sync-get-dataset-items" \
     -H "Authorization: Bearer ${APIFY_TOKEN}" \
     -H "Content-Type: application/json" \
     -d '{"keywords": ["your brand", "competitor name"], "uploadedWithin": "today", "onlyNew": true}')
   videos=$(echo "$rows" | jq -r '.[] | select(.status == "ok") | "[\(.keyword)] \(.title) - \(.channelName // "Shorts")\n  \(.url)"')
   if [ -n "$videos" ]; then
     echo "$videos" | mail -s "New YouTube videos for your keywords" you@example.com
   fi
   ```

2. Put the token in a file only your user can read, for example `~/.apify_token` with `chmod 600`.
3. Add a crontab line with `crontab -e`:

   ```
   0 7 * * * APIFY_TOKEN=$(cat ~/.apify_token) /usr/local/bin/new-youtube-videos.sh
   ```

4. Make sure `jq` and a working `mail` command are installed, or replace `mail` with a `curl` POST to a Slack incoming webhook.

The run uses the shared API memory, so keep one keyword list per script.
