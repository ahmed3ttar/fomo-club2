"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");

const {
  orderStatusCopy,
  publicNotification,
  recapShape,
  safeDestination,
} = require("../privacy");
const {dailyPollTemplate, moodDayKey} = require("../calendar");

test("notification data is allowlisted and contains no identity fields", () => {
  const message = publicNotification({
    title: "طلب جديد",
    body: "الـQueue زادت واحد.",
    destination: "boost",
    type: "boost_created",
  });
  assert.deepEqual(Object.keys(message.data).sort(), ["destination", "type"]);
  assert.equal(message.data.destination, "boost");
  assert.equal("user_id" in message.data, false);
  assert.equal("user_name" in message.data, false);
  assert.equal("item_name" in message.data, false);
});

test("unknown destinations fail closed to orders", () => {
  assert.equal(safeDestination("../../admin"), "orders");
});

test("status copy never includes order details", () => {
  assert.match(orderStatusCopy("served"), /المهمة تمت/);
  assert.doesNotMatch(orderStatusCopy("served"), /user|item|email/i);
});

test("weekly recap shape is aggregate-only", () => {
  const recap = recapShape({boostsSent: 2, participants: 4});
  assert.equal(recap.boosts_sent, 2);
  assert.equal(recap.participants, 4);
  assert.equal("participant_ids" in recap, false);
  assert.equal("names" in recap, false);
});

test("automatic daily poll is deterministic and always has three safe options", () => {
  const date = new Date("2026-08-09T09:00:00.000Z");
  const first = dailyPollTemplate(date);
  const second = dailyPollTemplate(date);
  assert.deepEqual(first, second);
  assert.equal(typeof first.question, "string");
  assert.equal(first.options.length, 3);
  assert.equal(first.options.every((value) => typeof value === "string"), true);
});

test("agency mood keys follow Cairo day boundaries", () => {
  assert.equal(
    moodDayKey(new Date("2026-01-01T22:30:00.000Z")),
    "2026-01-02",
  );
});
