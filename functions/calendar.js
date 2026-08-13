"use strict";

const CAIRO_TIME_ZONE = "Africa/Cairo";
const DAILY_POLL_TEMPLATES = [
  {
    question: "إيه اللي ينقذ مود الوكالة النهارده؟",
    options: ["قهوة في هدوء", "سناك مفاجأة", "خمس دقايق من غير Meeting"],
  },
  {
    question: "لو الـDeadline له مشروب، هيبقى إيه؟",
    options: ["إسبريسو من غير تفاوض", "آيس كوفي تنكر الواقع", "مياه ونمثل إننا متزنين"],
  },
  {
    question: "أنهي جملة بتبدأ بيها المصيبة غالبًا؟",
    options: ["تعديل بسيط", "Quick Call؟", "بصوا أنا عندي فكرة"],
  },
  {
    question: "النهارده محتاجين إيه أكتر؟",
    options: ["تركيز خارق", "ضحكة من غير Context", "العميل يقول Approved"],
  },
  {
    question: "لو الميتنج اتلغى فجأة، هتعمل إيه؟",
    options: ["أطلب قهوة احتفال", "أقفل اللابتوب ثانية", "أدور على الميتنج اللي بعده"],
  },
  {
    question: "مين بطل اليوم الحقيقي؟",
    options: ["اللي سمّى الفايل Final Final", "اللي جاب سناك", "اللي قال خلّوها بكرة"],
  },
  {
    question: "نقفل الأسبوع بإيه؟",
    options: ["دفعة للتيم", "روليت محترمة", "صمت جماعي فاخر"],
  },
];

function cairoDateParts(date = new Date()) {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: CAIRO_TIME_ZONE,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(date);
  return Object.fromEntries(parts
    .filter((part) => part.type !== "literal")
    .map((part) => [part.type, part.value]));
}

function dayKey(date = new Date()) {
  const parts = cairoDateParts(date);
  return `daily_${parts.year}${parts.month}${parts.day}`;
}

function moodDayKey(date = new Date()) {
  const parts = cairoDateParts(date);
  return `${parts.year}-${parts.month}-${parts.day}`;
}

function dailyPollTemplate(date = new Date()) {
  const key = dayKey(date);
  const score = [...key]
    .reduce((total, character) => total + character.charCodeAt(0), 0);
  return DAILY_POLL_TEMPLATES[score % DAILY_POLL_TEMPLATES.length];
}

function weekKey(date = new Date()) {
  const parts = cairoDateParts(date);
  const midnightUtc = Date.UTC(
    Number(parts.year),
    Number(parts.month) - 1,
    Number(parts.day),
  );
  const weekday = new Date(midnightUtc).getUTCDay();
  const daysAfterMonday = (weekday + 6) % 7;
  const monday = new Date(midnightUtc - (daysAfterMonday * 86400000));
  return `week_${monday.getUTCFullYear()}${String(monday.getUTCMonth() + 1)
    .padStart(2, "0")}${String(monday.getUTCDate()).padStart(2, "0")}`;
}

module.exports = {
  CAIRO_TIME_ZONE,
  cairoDateParts,
  dailyPollTemplate,
  dayKey,
  moodDayKey,
  weekKey,
};
