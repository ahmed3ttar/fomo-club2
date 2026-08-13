"use strict";

const ALLOWED_DESTINATIONS = new Set([
  "orders",
  "boost",
  "culture",
  "outside_run",
  "hospitality",
]);

function safeDestination(value) {
  const destination = String(value || "orders");
  return ALLOWED_DESTINATIONS.has(destination) ? destination : "orders";
}

function orderStatusCopy(status) {
  return {
    preparing: "طلبك دخل التحضير. الكوباية بتاخد الموضوع بجد.",
    on_the_way: "طلبك في الطريق. اعمل نفسك مش مستنيه.",
    served: "المهمة تمت. بالهنا والشفا يا نجم.",
    cancelled: "الطلب اتلغى من غير دراما ولا اجتماع Follow-up.",
  }[status] || "حالة طلبك اتحدّثت جوّه FOMO Club.";
}

function publicNotification({title, body, destination, type}) {
  return {
    notification: {
      title: String(title).slice(0, 80),
      body: String(body).slice(0, 180),
    },
    data: {
      destination: safeDestination(destination),
      type: String(type || "club_update").slice(0, 40),
    },
  };
}

function recapShape(input) {
  return {
    boosts_sent: Number(input.boostsSent || 0),
    boosts_redeemed: Number(input.boostsRedeemed || 0),
    wishlist_ideas: Number(input.wishlistIdeas || 0),
    wishlist_votes: Number(input.wishlistVotes || 0),
    polls: Number(input.polls || 0),
    poll_votes: Number(input.pollVotes || 0),
    roulette_spins: Number(input.rouletteSpins || 0),
    participants: Number(input.participants || 0),
  };
}

module.exports = {
  orderStatusCopy,
  publicNotification,
  recapShape,
  safeDestination,
};
