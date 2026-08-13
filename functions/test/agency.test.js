"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");

const {moodBucketForOrder, orderItemIds} = require("../agency");

test("mood meter classifies stress-heavy and chill-heavy orders", () => {
  assert.equal(moodBucketForOrder({items: [
    {item_id: "espresso"},
    {item_id: "roi_boost"},
    {item_id: "mint_tea"},
  ]}), "stress");
  assert.equal(moodBucketForOrder({items: [
    {item_id: "feedback_cooler"},
    {item_id: "fresh_juice"},
  ]}), "chill");
});

test("mood meter stays balanced for ties and malformed input", () => {
  assert.equal(moodBucketForOrder({items: [
    {item_id: "espresso"},
    {item_id: "anise"},
  ]}), "balanced");
  assert.equal(moodBucketForOrder(null), "balanced");
  assert.deepEqual(orderItemIds({items: [{item_id: "  espresso "}, null]}), ["espresso"]);
});
