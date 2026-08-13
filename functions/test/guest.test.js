"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");

const {normalizeGuestLines, publicGuestSession} = require("../guest");

function catalog() {
  return new Map([
    ["iced_latte", {
      name: "Iced Latte",
      image_asset: "assets/images/fuel/iced_latte.webp",
      is_active: true,
      inventory_available: true,
      sizes: ["Regular", "Large"],
      variants: [],
      sugars: ["Zero Sugar", "Mazbout"],
      milks: ["Full Cream"],
      temperatures: ["Iced"],
    }],
  ]);
}

test("guest lines trust catalog identity and preserve allowlisted options", () => {
  const result = normalizeGuestLines([{
    item_id: "iced_latte",
    item_name: "Spoofed",
    image_asset: "https://bad.example/image.png",
    quantity: 2,
    size: "Large",
    sugar: "Mazbout",
    milk: "Full Cream",
    temperature: "Iced",
    note: "  light ice  ",
  }], catalog());
  assert.equal(result.total, 2);
  assert.equal(result.lines[0].item_name, "Iced Latte");
  assert.equal(result.lines[0].image_asset, "assets/images/fuel/iced_latte.webp");
  assert.equal(result.lines[0].note, "light ice");
});

test("guest lines reject unavailable products and invented custom options", () => {
  const unavailable = catalog();
  unavailable.get("iced_latte").inventory_available = false;
  assert.throws(
    () => normalizeGuestLines([{item_id: "iced_latte", quantity: 1}], unavailable),
    /unavailable-item/,
  );
  assert.throws(
    () => normalizeGuestLines([{
      item_id: "iced_latte",
      quantity: 1,
      size: "Bucket",
    }], catalog()),
    /invalid-option/,
  );
});

test("guest order quantity limits are enforced", () => {
  assert.throws(
    () => normalizeGuestLines([{
      item_id: "iced_latte",
      quantity: 11,
    }], catalog()),
    /invalid-quantity/,
  );
  assert.throws(
    () => normalizeGuestLines(Array.from({length: 6}, () => ({
      item_id: "iced_latte",
      quantity: 10,
    })), catalog()),
    /too-many-items/,
  );
});

test("public guest session excludes host identity and access code", () => {
  const safe = publicGuestSession("session-1", {
    guest_name: "Ahmed",
    room: "Boardroom",
    guest_count: 2,
    guest_language: "arabic",
    vip: true,
    allergies: "nuts",
    access_code: "SECRET",
    host_email: "host@example.com",
    expires_at: {toMillis: () => 12345},
  });
  assert.equal(safe.session_id, "session-1");
  assert.equal(safe.vip, true);
  assert.equal("access_code" in safe, false);
  assert.equal("host_email" in safe, false);
});
