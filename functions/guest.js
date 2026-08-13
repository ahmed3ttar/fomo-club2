"use strict";

const MAX_LINES = 20;
const MAX_ITEMS = 50;

function cleanString(value, maxLength) {
  return String(value || "").trim().slice(0, maxLength);
}

function cleanStringList(value, limit = 20) {
  if (!Array.isArray(value)) return [];
  return [...new Set(value.map((entry) => cleanString(entry, 80)).filter(Boolean))]
    .slice(0, limit);
}

function optionAllowed(value, allowed) {
  const normalized = cleanString(value, 80);
  if (!normalized) return "";
  return cleanStringList(allowed).includes(normalized) ? normalized : null;
}

function normalizeGuestLines(rawLines, catalogById) {
  if (!Array.isArray(rawLines) || rawLines.length === 0 || rawLines.length > MAX_LINES) {
    throw new Error("invalid-lines");
  }

  let total = 0;
  const lines = rawLines.map((raw) => {
    if (!raw || typeof raw !== "object" || Array.isArray(raw)) {
      throw new Error("invalid-line");
    }
    const itemId = cleanString(raw.item_id, 48);
    const catalog = catalogById.get(itemId);
    if (!catalog || catalog.is_active !== true || catalog.inventory_available !== true) {
      throw new Error("unavailable-item");
    }
    const quantity = Number(raw.quantity);
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > 10) {
      throw new Error("invalid-quantity");
    }
    total += quantity;
    if (total > MAX_ITEMS) throw new Error("too-many-items");

    const size = optionAllowed(raw.size, catalog.sizes);
    const variant = optionAllowed(raw.variant, catalog.variants);
    const sugar = optionAllowed(raw.sugar, catalog.sugars);
    const milk = optionAllowed(raw.milk, catalog.milks);
    const temperature = optionAllowed(raw.temperature, catalog.temperatures);
    if ([size, variant, sugar, milk, temperature].some((value) => value === null)) {
      throw new Error("invalid-option");
    }

    return {
      item_id: itemId,
      item_name: cleanString(catalog.name, 100),
      image_asset: cleanString(catalog.image_asset, 500),
      quantity,
      size,
      variant,
      sugar,
      milk,
      temperature,
      note: cleanString(raw.note, 120),
    };
  });

  return {lines, total};
}

function publicGuestSession(id, data) {
  return {
    session_id: id,
    guest_name: cleanString(data.guest_name, 80),
    room: cleanString(data.room, 80),
    guest_count: Math.max(1, Math.min(10, Number(data.guest_count) || 1)),
    guest_language: cleanString(data.guest_language, 16),
    vip: data.vip === true,
    allergies: cleanString(data.allergies, 160),
    expires_at_ms: data.expires_at && typeof data.expires_at.toMillis === "function"
      ? data.expires_at.toMillis()
      : 0,
  };
}

module.exports = {
  cleanString,
  normalizeGuestLines,
  publicGuestSession,
};
