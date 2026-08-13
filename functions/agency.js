"use strict";

const STRESS_ITEM_IDS = new Set([
  "energy_drink",
  "espresso",
  "americano",
  "iced_coffee",
  "deadline_defender",
  "purple_rush",
  "render_shot",
  "roi_boost",
]);

const CHILL_ITEM_IDS = new Set([
  "black_tea",
  "green_tea",
  "mint_tea",
  "anise",
  "chamomile",
  "lemon_mint",
  "fresh_juice",
  "feedback_cooler",
  "aesthetic_matcha",
  "brainstorming_juice",
]);

function orderItemIds(order) {
  if (!order || !Array.isArray(order.items)) return [];
  return order.items
    .map((line) => String((line && line.item_id) || "").trim())
    .filter(Boolean);
}

function moodBucketForOrder(order) {
  const ids = orderItemIds(order);
  let stress = 0;
  let chill = 0;
  for (const id of ids) {
    if (STRESS_ITEM_IDS.has(id)) stress += 1;
    if (CHILL_ITEM_IDS.has(id)) chill += 1;
  }
  if (stress > chill) return "stress";
  if (chill > stress) return "chill";
  return "balanced";
}

module.exports = {
  CHILL_ITEM_IDS,
  STRESS_ITEM_IDS,
  moodBucketForOrder,
  orderItemIds,
};
