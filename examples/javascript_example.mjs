// Run YouTube Keyword Monitor and print the videos it returns.
//
// npm install apify-client
// APIFY_TOKEN=... node javascript_example.mjs
import { ApifyClient } from 'apify-client';

const client = new ApifyClient({ token: process.env.APIFY_TOKEN });

const input = {
    keywords: ['notion', '"notion ai"'], // YouTube search syntax works: "exact phrase", -exclude
    uploadedWithin: 'today', // hour, today, week, month, year
    maxResultsPerKeyword: 20, // read before filters; about 20 per YouTube page
    minViews: 0,
    includeShorts: false,
    onlyNew: false, // true: return only videos not returned by earlier runs (direct API runs share one memory)
};

// Starts the run and waits for it to finish.
const run = await client.actor('duongtuanvu1111/youtube-keyword-monitor').call(input);
const { items } = await client.dataset(run.defaultDatasetId).listItems();

for (const video of items) {
    if (video.status !== 'ok') {
        console.log(`ERROR ${video.keyword}: ${video.error}`);
        continue;
    }
    console.log(`${video.publishedText}  ${video.viewCount ?? 0} views  ${video.channelName}`);
    console.log(`    ${video.title}`);
    console.log(`    ${video.url}  (keywords: ${video.matchedKeywords.join(', ')})`);
}
