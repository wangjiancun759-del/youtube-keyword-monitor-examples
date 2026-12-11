"""Run YouTube Keyword Monitor and print the videos it returns.

pip install apify-client
APIFY_TOKEN=... python python_example.py
"""
import os

from apify_client import ApifyClient

client = ApifyClient(os.environ["APIFY_TOKEN"])

run_input = {
    "keywords": ["notion", '"notion ai"'],  # YouTube search syntax works: "exact phrase", -exclude
    "uploadedWithin": "today",  # hour, today, week, month, year
    "maxResultsPerKeyword": 20,  # read before filters; about 20 per YouTube page
    "minViews": 0,
    "includeShorts": False,
    # True: return only videos not returned by earlier runs. Direct API runs share one memory.
    "onlyNew": False,
}

# Starts the run and waits for it to finish.
run = client.actor("duongtuanvu1111/youtube-keyword-monitor").call(run_input=run_input)

for video in client.dataset(run["defaultDatasetId"]).iterate_items():
    if video["status"] != "ok":
        print(f"ERROR {video['keyword']}: {video['error']}")
        continue
    print(f"{video['publishedText']:>10}  {video['viewCount'] or 0:>7} views  {video['channelName']}")
    print(f"    {video['title']}")
    print(f"    {video['url']}  (keywords: {', '.join(video['matchedKeywords'])})")
