"use strict";

const {randomBytes} = require("node:crypto");
const {initializeApp} = require("firebase-admin/app");
const {FieldValue, Timestamp, getFirestore} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
const {getRemoteConfig} = require("firebase-admin/remote-config");
const {setGlobalOptions} = require("firebase-functions/v2");
const {onDocumentCreated, onDocumentUpdated} = require("firebase-functions/v2/firestore");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {HttpsError, onCall} = require("firebase-functions/v2/https");
const {logger} = require("firebase-functions");

const {
  orderStatusCopy,
  publicNotification,
  recapShape,
} = require("./privacy");
const {cleanString, normalizeGuestLines, publicGuestSession} = require("./guest");
const {moodBucketForOrder} = require("./agency");
const {
  CAIRO_TIME_ZONE,
  cairoDateParts,
  dailyPollTemplate,
  dayKey,
  moodDayKey,
  weekKey,
} = require("./calendar");

initializeApp();
setGlobalOptions({region: "europe-west1", maxInstances: 10});

const db = getFirestore();
const TOKEN_COLLECTION = "notification_tokens";
const GUEST_ACCESS_COLLECTION = "guest_access";

function chunks(values, size) {
  const output = [];
  for (let index = 0; index < values.length; index += size) {
    output.push(values.slice(index, index + size));
  }
  return output;
}

function uniqueStrings(values) {
  return [...new Set((values || []).filter((value) => typeof value === "string" && value))];
}

async function tokensForUsers(userIds) {
  const ids = uniqueStrings(userIds);
  if (ids.length === 0) return [];
  const documents = [];
  for (const group of chunks(ids, 30)) {
    const snapshot = await db.collection(TOKEN_COLLECTION)
      .where("user_id", "in", group)
      .where("active", "==", true)
      .get();
    documents.push(...snapshot.docs);
  }
  return documents;
}

async function sendToUsers(userIds, payload) {
  const tokenDocuments = await tokensForUsers(userIds);
  const byToken = new Map();
  for (const document of tokenDocuments) {
    const token = document.get("token");
    if (typeof token === "string" && token) byToken.set(token, document.ref);
  }
  const entries = [...byToken.entries()];
  if (entries.length === 0) return;

  for (const group of chunks(entries, 500)) {
    const tokens = group.map(([token]) => token);
    const response = await getMessaging().sendEachForMulticast({
      tokens,
      ...payload,
      android: {
        priority: "high",
        notification: {channelId: "fomo_club_updates", sound: "default"},
      },
      apns: {
        payload: {aps: {sound: "default", contentAvailable: true}},
      },
    });
    const staleDeletes = [];
    response.responses.forEach((result, index) => {
      const code = result.error && result.error.code;
      if (code === "messaging/registration-token-not-registered" ||
          code === "messaging/invalid-registration-token") {
        staleDeletes.push(group[index][1].delete());
      }
    });
    await Promise.all(staleDeletes);
  }
}

async function activePantryUserIds() {
  const snapshot = await db.collection("users").where("active", "==", true).get();
  return snapshot.docs
    .filter((document) => ["pantry", "office_boy", "officeboy", "admin"].includes(document.get("role")))
    .map((document) => document.id);
}

exports.notifyPantryAboutOrder = onDocumentCreated("orders/{orderId}", async (event) => {
  if (!event.data) return;
  const data = event.data.data();
  const recipients = (await activePantryUserIds()).filter((id) => id !== data.user_id);
  const body = data.priority === "emergency"
    ? "في Emergency Override. خد نفس وتعالى نشوف الحكاية."
    : data.priority === "boosted"
      ? "رشوة قانونية بـ50 كوين دخلت الـPriority Lane."
      : typeof data.song_request === "string" && data.song_request.trim()
        ? "الـQueue زادت واحد، ومع الطلب أغنية للـJukebox."
        : "الـQueue زادت واحد. مفيش داعي للذعر… لسه.";
  await sendToUsers(recipients, publicNotification({
    title: data.priority === "vip" ? "VIP دخل الـLane ✨" : "طلب جديد وصل",
    body,
    destination: "orders",
    type: "order_created",
  }));
});

exports.updateAgencyMoodOnOrderCreated = onDocumentCreated(
  "orders/{orderId}",
  async (event) => {
    if (!event.data) return;
    const orderId = event.params.orderId;
    const bucket = moodBucketForOrder(event.data.data());
    const day = moodDayKey();
    const moodRef = db.collection("agency_mood_daily").doc(day);
    const eventRef = db.collection("agency_mood_events").doc(orderId);
    await db.runTransaction(async (transaction) => {
      const recorded = await transaction.get(eventRef);
      if (recorded.exists) return;
      const increments = {
        day_key: day,
        total_orders: FieldValue.increment(1),
        stress_orders: FieldValue.increment(bucket === "stress" ? 1 : 0),
        chill_orders: FieldValue.increment(bucket === "chill" ? 1 : 0),
        balanced_orders: FieldValue.increment(bucket === "balanced" ? 1 : 0),
        updated_at: FieldValue.serverTimestamp(),
      };
      transaction.set(moodRef, increments, {merge: true});
      transaction.set(eventRef, {
        order_id: orderId,
        day_key: day,
        bucket,
        created_at: FieldValue.serverTimestamp(),
      });
    });
  },
);

exports.notifyMemberAboutOrderStatus = onDocumentUpdated("orders/{orderId}", async (event) => {
  if (!event.data) return;
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before.status === after.status || typeof after.user_id !== "string") return;
  await sendToUsers([after.user_id], publicNotification({
    title: "أبديت من البانتري",
    body: orderStatusCopy(after.status),
    destination: "orders",
    type: "order_status",
  }));
});

exports.awardFomoCoinsOnServedOrder = onDocumentUpdated(
  "orders/{orderId}",
  async (event) => {
    if (!event.data) return;
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (before.status === "served" || after.status !== "served" ||
        after.source !== "employee_app" || typeof after.user_id !== "string" ||
        !after.user_id) return;

    const orderId = event.params.orderId;
    const rewardRef = db.collection("fomo_coin_rewards").doc(orderId);
    const walletRef = db.collection("fomo_wallets").doc(after.user_id);
    await db.runTransaction(async (transaction) => {
      const [reward, wallet] = await Promise.all([
        transaction.get(rewardRef),
        transaction.get(walletRef),
      ]);
      if (reward.exists) return;
      if (wallet.exists) {
        transaction.update(walletRef, {
          balance: FieldValue.increment(10),
          lifetime_earned: FieldValue.increment(10),
          updated_at: FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(walletRef, {
          user_id: after.user_id,
          balance: 110,
          lifetime_earned: 110,
          created_at: FieldValue.serverTimestamp(),
          updated_at: FieldValue.serverTimestamp(),
        });
      }
      transaction.set(rewardRef, {
        order_id: orderId,
        user_id: after.user_id,
        amount: 10,
        created_at: FieldValue.serverTimestamp(),
      });
    });
  },
);

exports.notifyBoostRecipient = onDocumentCreated("boosts/{boostId}", async (event) => {
  if (!event.data) return;
  const data = event.data.data();
  if (typeof data.recipient_id !== "string") return;
  await sendToUsers([data.recipient_id], publicNotification({
    title: data.is_secret ? "حد رمى مفاجأة ومشي 👀" : "دفعة معنوية وصلت",
    body: data.is_secret
      ? "اسم المرسل مستخبي لحد ما تستلم. السيناريو متقفل كويس."
      : "في قهوة أو سناك مستنيين موافقتك—من غير ضغط اجتماعي.",
    destination: "boost",
    type: "boost_created",
  }));
});

exports.notifyPantryAboutGuest = onDocumentCreated("guest_sessions/{sessionId}", async () => {
  await sendToUsers(await activePantryUserIds(), publicNotification({
    title: "ضيف على الرادار",
    body: "في Hospitality Brief جديد. الـVIP Lane بتلمّع نفسها.",
    destination: "hospitality",
    type: "guest_created",
  }));
});

exports.notifyOutsideRunMembers = onDocumentUpdated("group_runs/{runId}", async (event) => {
  if (!event.data) return;
  const before = event.data.before.data();
  const after = event.data.after.data();
  const meaningfulChange = before.status !== after.status ||
    before.participant_count !== after.participant_count ||
    before.paid_count !== after.paid_count;
  if (!meaningfulChange) return;
  await sendToUsers(after.participant_ids || [], publicNotification({
    title: "Outside Run اتحرّك",
    body: after.status === "locked"
      ? "الفاتورة اتقفلت. كل واحد يبص على نصيبه من غير أكروبات حسابية."
      : "في أبديت جديد في الأوردر الجماعي.",
    destination: "outside_run",
    type: "outside_run_update",
  }));
});

async function remoteDefaultValue(key, fallback) {
  try {
    const template = await getRemoteConfig().getTemplate();
    const parameter = template.parameters[key];
    const value = parameter && parameter.defaultValue && parameter.defaultValue.value;
    return typeof value === "string" && value.trim() ? value.trim() : fallback;
  } catch (error) {
    logger.warn(`Remote Config fallback used for ${key}`, {code: error.code || "unknown"});
    return fallback;
  }
}

async function syncCultureDirectory() {
  const users = await db.collection("users").where("active", "==", true).get();
  const activeIds = new Set(users.docs.map((document) => document.id));
  const existing = await db.collection("culture_members").get();
  const operations = [];
  for (const user of users.docs) {
    operations.push({
      ref: db.collection("culture_members").doc(user.id),
      data: {
        display_name: String(user.get("display_name") || "عضو FOMO").slice(0, 80),
        active: true,
        updated_at: FieldValue.serverTimestamp(),
      },
    });
  }
  const stale = existing.docs.filter((document) => !activeIds.has(document.id));
  for (const group of chunks(operations, 400)) {
    const batch = db.batch();
    group.forEach((operation) => batch.set(operation.ref, operation.data, {merge: true}));
    await batch.commit();
  }
  for (const group of chunks(stale, 400)) {
    const batch = db.batch();
    group.forEach((document) => batch.delete(document.ref));
    await batch.commit();
  }
}

async function ensureDailyPoll() {
  const id = dayKey();
  const reference = db.collection("polls").doc(id);
  if ((await reference.get()).exists) return;
  const automatic = dailyPollTemplate();
  const questionOverride = await remoteDefaultValue(
    "daily_poll_question",
    "AUTO",
  );
  const optionsText = await remoteDefaultValue(
    "daily_poll_options_json",
    "AUTO",
  );
  const question = questionOverride === "AUTO"
    ? automatic.question
    : questionOverride;
  let options = automatic.options;
  if (optionsText !== "AUTO") {
    try {
      options = JSON.parse(optionsText);
    } catch (_) {
      options = automatic.options;
    }
  }
  if (!Array.isArray(options) || options.length !== 3 || options.some((value) => typeof value !== "string")) {
    options = automatic.options;
  }
  await reference.create({
    day_key: id,
    question: question.slice(0, 180),
    option_ids: ["a", "b", "c"],
    option_labels: {a: options[0].slice(0, 80), b: options[1].slice(0, 80), c: options[2].slice(0, 80)},
    status: "open",
    created_by: "system",
    closes_at: Timestamp.fromMillis(Date.now() + (22 * 60 * 60 * 1000)),
    created_at: FieldValue.serverTimestamp(),
    updated_at: FieldValue.serverTimestamp(),
  });
}

exports.prepareDailyCulture = onSchedule(
  {schedule: "0 7 * * *", timeZone: CAIRO_TIME_ZONE, timeoutSeconds: 120},
  async () => {
    await syncCultureDirectory();
    await ensureDailyPoll();
  },
);

async function buildWeeklyRecap() {
  const currentWeek = weekKey();
  const lowerBound = Timestamp.fromMillis(Date.now() - (8 * 24 * 60 * 60 * 1000));
  const [boostsRaw, wishlistRaw, pollsRaw, rouletteRaw] = await Promise.all([
    db.collection("boosts").where("created_at", ">=", lowerBound).get(),
    db.collection("wishlist").where("created_at", ">=", lowerBound).get(),
    db.collection("polls").where("created_at", ">=", lowerBound).get(),
    db.collection("roulette_rounds").where("created_at", ">=", lowerBound).get(),
  ]);
  const inCurrentWeek = (document) => {
    const stamp = document.get("created_at");
    return stamp && typeof stamp.toDate === "function" && weekKey(stamp.toDate()) === currentWeek;
  };
  const boosts = boostsRaw.docs.filter(inCurrentWeek);
  const wishlist = wishlistRaw.docs.filter(inCurrentWeek);
  const polls = pollsRaw.docs.filter(inCurrentWeek);
  const roulette = rouletteRaw.docs.filter(inCurrentWeek);
  const participants = new Set();
  let boostsRedeemed = 0;
  boosts.forEach((document) => {
    participants.add(document.get("sender_id"));
    participants.add(document.get("recipient_id"));
    if (document.get("status") === "redeemed") boostsRedeemed += 1;
  });
  let wishlistVotes = 0;
  wishlist.forEach((document) => {
    participants.add(document.get("creator_id"));
    const voters = uniqueStrings(document.get("voter_ids"));
    voters.forEach((id) => participants.add(id));
    wishlistVotes += voters.length;
  });
  const voteSnapshots = await Promise.all(polls.map((document) => document.ref.collection("votes").get()));
  let pollVotes = 0;
  voteSnapshots.forEach((snapshot) => {
    pollVotes += snapshot.size;
    snapshot.docs.forEach((document) => participants.add(document.get("user_id") || document.id));
  });
  let rouletteSpins = 0;
  roulette.forEach((document) => {
    uniqueStrings(document.get("participant_ids")).forEach((id) => participants.add(id));
    if (document.get("status") === "spun") rouletteSpins += 1;
  });
  participants.delete(undefined);
  participants.delete("");
  await db.collection("culture_recaps").doc(currentWeek).set({
    week_key: currentWeek,
    ...recapShape({
      boostsSent: boosts.length,
      boostsRedeemed,
      wishlistIdeas: wishlist.length,
      wishlistVotes,
      polls: polls.length,
      pollVotes,
      rouletteSpins,
      participants: participants.size,
    }),
    updated_by: "system",
    updated_at: FieldValue.serverTimestamp(),
  }, {merge: true});
}

exports.refreshWeeklyCultureRecap = onSchedule(
  {schedule: "0 18 * * *", timeZone: CAIRO_TIME_ZONE, timeoutSeconds: 180},
  buildWeeklyRecap,
);

function callableText(value, maxLength) {
  return String(value || "").trim().slice(0, maxLength);
}

function requireCaller(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "Guest authentication is required.");
  }
  return request.auth.uid;
}

function activeGuestSession(snapshot) {
  if (!snapshot.exists) return false;
  const data = snapshot.data();
  const expiry = data.expires_at;
  return ["scheduled", "checked_in"].includes(data.status) &&
    expiry && typeof expiry.toMillis === "function" && expiry.toMillis() > Date.now();
}

exports.startOfficeGuestSession = onCall(
  {maxInstances: 20, timeoutSeconds: 20},
  async (request) => {
    const uid = requireCaller(request);
    const guestName = cleanString(request.data && request.data.guest_name, 80);
    const allergies = cleanString(request.data && request.data.allergies, 160);
    if (guestName.length < 2) {
      throw new HttpsError("invalid-argument", "Guest name is required.");
    }

    const nowMs = Date.now();
    const expiresAt = Timestamp.fromMillis(nowMs + (8 * 60 * 60 * 1000));
    const sessionRef = db.collection("guest_sessions").doc();
    const accessRef = db.collection(GUEST_ACCESS_COLLECTION).doc(uid);
    const rateRef = db.collection("office_guest_starts").doc(uid);
    const accessCode = randomBytes(4).toString("hex").toUpperCase();
    const session = {
      host_uid: "office_static_qr",
      host_name: "FOMO Office",
      host_email: "",
      guest_name: guestName,
      guest_language: "arabic",
      room: "Reception · الاستقبال",
      guest_count: 1,
      allergies,
      service_protocol: "welcome",
      status: "checked_in",
      access_code: accessCode,
      expires_at: expiresAt,
      scheduled_for: null,
      vip: false,
      boardroom: false,
      deep_focus: false,
      no_knock: false,
      leave_quietly: false,
      initial_order_id: "office_static_qr",
      created_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp(),
    };

    await db.runTransaction(async (transaction) => {
      const rate = await transaction.get(rateRef);
      const previous = rate.exists ? rate.get("last_started_at") : null;
      if (previous && typeof previous.toMillis === "function" &&
          nowMs - previous.toMillis() < 10000) {
        throw new HttpsError(
          "resource-exhausted",
          "Please wait a few seconds before starting another visit.",
        );
      }
      transaction.set(sessionRef, session);
      transaction.set(accessRef, {
        user_id: uid,
        session_id: sessionRef.id,
        expires_at: expiresAt,
        created_at: FieldValue.serverTimestamp(),
        updated_at: FieldValue.serverTimestamp(),
      }, {merge: true});
      transaction.set(rateRef, {
        user_id: uid,
        last_started_at: FieldValue.serverTimestamp(),
      }, {merge: true});
    });

    return publicGuestSession(sessionRef.id, {...session, expires_at: expiresAt});
  },
);

exports.redeemGuestPass = onCall(
  {maxInstances: 20, timeoutSeconds: 20},
  async (request) => {
    const uid = requireCaller(request);
    const sessionId = callableText(request.data && request.data.session_id, 80);
    const code = callableText(request.data && request.data.code, 12).toUpperCase();
    if (!/^[A-Za-z0-9]{10,80}$/.test(sessionId) || !/^[A-Z0-9]{8}$/.test(code)) {
      throw new HttpsError("invalid-argument", "Invalid guest pass.");
    }

    const sessionRef = db.collection("guest_sessions").doc(sessionId);
    const session = await sessionRef.get();
    if (!activeGuestSession(session) || session.get("access_code") !== code) {
      throw new HttpsError("permission-denied", "This guest pass is invalid or expired.");
    }

    await db.collection(GUEST_ACCESS_COLLECTION).doc(uid).set({
      user_id: uid,
      session_id: sessionId,
      expires_at: session.get("expires_at"),
      created_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp(),
    }, {merge: true});

    return publicGuestSession(sessionId, session.data());
  },
);

exports.placeGuestOrder = onCall(
  {maxInstances: 30, timeoutSeconds: 30},
  async (request) => {
    const uid = requireCaller(request);
    const sessionId = callableText(request.data && request.data.session_id, 80);
    const rawLines = request.data && request.data.items;
    const accessRef = db.collection(GUEST_ACCESS_COLLECTION).doc(uid);
    const sessionRef = db.collection("guest_sessions").doc(sessionId);
    const [access, session] = await Promise.all([accessRef.get(), sessionRef.get()]);
    const accessExpiry = access.exists ? access.get("expires_at") : null;
    const hasAccess = access.exists &&
      access.get("session_id") === sessionId &&
      accessExpiry && typeof accessExpiry.toMillis === "function" &&
      accessExpiry.toMillis() > Date.now();
    if (!hasAccess || !activeGuestSession(session)) {
      throw new HttpsError("permission-denied", "This guest pass has expired.");
    }

    const ids = [...new Set((Array.isArray(rawLines) ? rawLines : [])
      .map((line) => callableText(line && line.item_id, 48))
      .filter(Boolean))];
    if (ids.length === 0 || ids.length > 20) {
      throw new HttpsError("invalid-argument", "Choose at least one menu item.");
    }
    const catalogSnapshots = await Promise.all(
      ids.map((id) => db.collection("catalog").doc(id).get()),
    );
    const catalogById = new Map(
      catalogSnapshots.filter((document) => document.exists)
        .map((document) => [document.id, document.data()]),
    );

    let normalized;
    try {
      normalized = normalizeGuestLines(rawLines, catalogById);
    } catch (error) {
      logger.info("Guest order validation rejected", {reason: error.message});
      throw new HttpsError(
        error.message === "unavailable-item" ? "failed-precondition" : "invalid-argument",
        "One or more menu choices changed. Refresh and try again.",
      );
    }

    const guest = session.data();
    const vip = guest.vip === true;
    const orderRef = db.collection("orders").doc();
    await orderRef.create({
      items: normalized.lines,
      item_count: normalized.total,
      user_id: uid,
      user_name: callableText(guest.guest_name, 80) || "FOMO Guest",
      user_email: "",
      host_name: callableText(guest.host_name, 80),
      desk: callableText(guest.room, 80),
      status: "pending",
      priority: vip ? "vip" : "standard",
      priority_rank: vip ? 0 : 3,
      source: "guest_qr",
      mood: "chilling",
      scheduled_for: null,
      confirmed_present: true,
      emergency_reason: "",
      guest_session_id: sessionId,
      guest_name: callableText(guest.guest_name, 80),
      guest_language: callableText(guest.guest_language, 16),
      guest_count: Math.max(1, Math.min(10, Number(guest.guest_count) || 1)),
      allergies: callableText(guest.allergies, 160),
      room: callableText(guest.room, 80),
      service_protocol: "guest_choice",
      package_protocol: "guest_choice",
      queue_lane: vip ? "vip" : "standard",
      vip,
      boardroom: guest.boardroom === true,
      deep_focus: guest.deep_focus === true,
      no_knock: guest.no_knock === true,
      leave_quietly: guest.leave_quietly === true,
      created_at: FieldValue.serverTimestamp(),
      updated_at: FieldValue.serverTimestamp(),
    });

    return {order_id: orderRef.id};
  },
);

exports._test = {cairoDateParts, dailyPollTemplate, dayKey, moodDayKey, weekKey};
