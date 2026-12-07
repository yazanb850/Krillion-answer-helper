/**
 * The bot speaks a handful of fixed phrases. Translations beyond English are
 * intentionally small and conversational: Klingon and Krillish are approximations
 * of fictional languages, Mandarin and Hindi/Indian are plain translations, and
 * Ido is adapted from Esperanto.
 */
export const LANGUAGES = ['english', 'klingon', 'mandarin', 'indian', 'ido', 'krillish'];

const TEMPLATES = {
  english: {
    about:
      'Krillion Answer Helper — indexes prompt/answer banks and answers prompts. Commands use /p or /portik.',
    help:
      '/p ans <text> — look up an answer; /p lang <language> — switch language; /p mute or /p unmute; /p stats; /p about; /p help. Languages: {languages}.',
    stats: 'Prompts: {prompts}, answers: {answers}, verified: {verified}, with spread: {spread}.',
    unknown: 'Unknown command. Try /p help.',
    answerPrefix: 'Best answer for “{query}”: {answer} (confidence {band}, {score}).',
    noAnswer: 'No confident answer found for “{query}”.',
    muted: 'Bot replies muted.',
    unmuted: 'Bot replies unmuted.',
    languageSet: 'Language set to {language}.',
    invalidLanguage: 'Unknown language. Choose: {languages}.',
  },
  klingon: {
    about: 'Krillion Answer Helper — nuqneH! jIjang. /p pagh /portik.',
    help:
      '/p ans <text> — jIjang; /p lang <Hol>; /p mute /p unmute; /p stats; /p about; /p help. Hol: {languages}.',
    stats: 'ghantoH: {prompts}, jang: {answers}, verified: {verified}, spread: {spread}.',
    unknown: 'pagh jIyaj. /p help.',
    answerPrefix: 'jang “{query}”: {answer} ({band}, {score}).',
    noAnswer: 'pagh jang “{query}”.',
    muted: 'mute.',
    unmuted: 'muteHa’.',
    languageSet: 'Hol: {language}.',
    invalidLanguage: 'Hol pagh. {languages}.',
  },
  mandarin: {
    about: 'Krillion 答案助手——建立题目与答案库并回答问题。命令前缀 /p 或 /portik。',
    help:
      '/p ans <text> — 查询答案；/p lang <语言> — 切换语言；/p mute 或 /p unmute；/p stats；/p about；/p help。语言：{languages}。',
    stats: '题目：{prompts}，答案：{answers}，已确认：{verified}，有分布：{spread}。',
    unknown: '未知命令。试试 /p help。',
    answerPrefix: '“{query}”的最佳答案：{answer}（置信度 {band}，{score}）。',
    noAnswer: '没有找到“{query}”的可靠答案。',
    muted: '已静音。',
    unmuted: '已取消静音。',
    languageSet: '语言已切换为 {language}。',
    invalidLanguage: '未知语言。可选：{languages}。',
  },
  indian: {
    about:
      'Krillion Answer Helper — sawaal aur jawab ka bank, aur jawab dhoondta hai. Command prefix /p ya /portik.',
    help:
      '/p ans <text> — jawab dhoondo; /p lang <language>; /p mute ya /p unmute; /p stats; /p about; /p help. Bhashayein: {languages}.',
    stats: 'Sawaal: {prompts}, jawab: {answers}, verified: {verified}, spread: {spread}.',
    unknown: 'Anjaan command. /p help try karein.',
    answerPrefix: '“{query}” ka best jawab: {answer} ({band}, {score}).',
    noAnswer: '“{query}” ka koi bharosemand jawab nahi mila.',
    muted: 'Bot replies band.',
    unmuted: 'Bot replies chalu.',
    languageSet: 'Bhasha set: {language}.',
    invalidLanguage: 'Anjaan bhasha. Options: {languages}.',
  },
  ido: {
    about:
      'Krillion Answer Helper — indexas demandi/respondi banki e responsas. Komandi per /p o /portik.',
    help:
      '/p ans <text> — serchez respondo; /p lang <linguo>; /p mute o /p unmute; /p stats; /p about; /p help. Lingui: {languages}.',
    stats: 'Demandi: {prompts}, respondi: {answers}, verifikita: {verified}, spread: {spread}.',
    unknown: 'Nekonocata komando. Probez /p help.',
    answerPrefix: 'Maxim bona respondo por “{query}”: {answer} ({band}, {score}).',
    noAnswer: 'Nula fidinda respondo por “{query}”.',
    muted: 'Respondi silencigita.',
    unmuted: 'Respondi audebla.',
    languageSet: 'Linguo: {language}.',
    invalidLanguage: 'Nekonocata linguo: {languages}.',
  },
  krillish: {
    about: 'Krill-Answer Helper — krill banki, kree answer. /p, /portik.',
    help:
      '/p ans <text> — kree; /p lang <kril>; /p mute /p unmute; /p stats; /p about; /p help. Kril: {languages}.',
    stats: 'Krill: {prompts}, kree: {answers}, vek: {verified}, spread: {spread}.',
    unknown: 'Krr? /p help.',
    answerPrefix: 'Kree “{query}”: {answer} ({band}, {score}).',
    noAnswer: 'No kree “{query}”.',
    muted: 'Krill shh.',
    unmuted: 'Krill kree.',
    languageSet: 'Kril {language}.',
    invalidLanguage: 'No kril. {languages}.',
  },
};

const ALIASES = {
  en: 'english',
  english: 'english',
  tlh: 'klingon',
  klingon: 'klingon',
  zh: 'mandarin',
  cn: 'mandarin',
  chinese: 'mandarin',
  mandarin: 'mandarin',
  hi: 'indian',
  in: 'indian',
  hindi: 'indian',
  indian: 'indian',
  io: 'ido',
  ido: 'ido',
  kr: 'krillish',
  krill: 'krillish',
  krillish: 'krillish',
};

export function resolveLanguage(input) {
  if (typeof input !== 'string') return null;
  return ALIASES[input.trim().toLowerCase()] ?? null;
}

function fill(template, values) {
  return template.replace(/\{(\w+)\}/g, (match, key) =>
    Object.prototype.hasOwnProperty.call(values, key) ? String(values[key]) : match,
  );
}

export function translate(language, key, values = {}) {
  const dict = TEMPLATES[language] ?? TEMPLATES.english;
  const template = dict[key] ?? TEMPLATES.english[key] ?? '';
  return fill(template, { languages: LANGUAGES.join(', '), ...values });
}
