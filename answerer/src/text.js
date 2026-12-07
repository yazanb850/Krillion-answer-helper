/**
 * Normalization and matching helpers. The normalize() implementation is a mirror
 * of scraper/src/text.ts and defines the shared matching key; keep them in sync.
 */
const COMBINING = /[\u0300-\u036f]/g;

export function normalize(input) {
  return String(input)
    .normalize('NFKD')
    .replace(COMBINING, '')
    .replace(/[\u2018\u2019\u201b\u2032]/g, "'")
    .replace(/[\u201c\u201d\u2033]/g, '"')
    .replace(/[\u00df]/g, 'ss')
    .replace(/[\u00c6\u00e6]/g, 'ae')
    .replace(/[\u0152\u0153]/g, 'oe')
    .replace(/[\u00d8\u00f8]/g, 'o')
    .toLowerCase()
    .replace(/[^a-z0-9']+/g, ' ')
    .replace(/'/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

const STOP_WORDS = new Set([
  'a', 'an', 'the', 'and', 'or', 'of', 'to', 'in', 'on', 'at', 'for', 'with',
  'is', 'are', 'was', 'were', 'be', 'been', 'being', 'do', 'does', 'did',
  'you', 'your', 'yours', 'i', 'me', 'my', 'we', 'our', 'they', 'them', 'their',
  'it', 'its', 'that', 'this', 'these', 'those', 'as', 'by', 'from', 'into',
  'something', 'someone', 'some', 'any', 'thing', 'things', 'name', 'named', 'type', 'kind',
  'very', 'can', 'could', 'will', 'would', 'should', 'has', 'have', 'had',
]);

/** Very light suffix stripping so "drinks"/"drink" and "eating"/"eat" collide. */
function stem(word) {
  if (word.length <= 3) return word;
  if (word.endsWith('ies') && word.length > 4) return `${word.slice(0, -3)}y`;
  if (word.endsWith('sses')) return word.slice(0, -2);
  if (word.endsWith('ing') && word.length > 5) return word.slice(0, -3);
  if (word.endsWith('ed') && word.length > 4) return word.slice(0, -2);
  if (word.endsWith('s') && !word.endsWith('ss') && word.length > 3) return word.slice(0, -1);
  return word;
}

/**
 * Frames that stand in front of one and the same question.
 *
 * The live bank (POST /api/krillion/deal, and the local `prompts` table) is
 * authored in one imperative style: "Name a …", "Name something …",
 * "Name a type of …". The same question asked again is free to wear any frame
 * — "What's an example of …", "What's one …", "Name any one …",
 * "Can you give me an example of …" — so a literal list of phrasings can never
 * be complete. The frame is described as a grammar instead:
 *
 *   [can you] [please] [what | what's | which] [is | are] [i need]
 *   [a | an | the | one | any | some | something | …]
 *   [good | obvious | … example | examples | instance | instances]
 *   [of | for] [name | give | list | tell | suggest | think of | come up with | …] [me]
 *   [a | an | the | …]
 *
 * Every part is optional and the loop repeats, so any stack of them is
 * stripped, including combinations nobody wrote into a list. Words that carry
 * meaning stay in the subject: "type", "kind", "thing" and "good" are only
 * treated as frame words when they introduce "example"/"instance", because
 * "Name a type of bag" is a narrower question than "Name a bag".
 */
const FRAME_DETERMINERS = new Set([
  'a', 'an', 'the', 'any', 'some', 'one', 'another',
  'something', 'anything', 'someone', 'anyone', 'somebody', 'anybody',
  'thing', 'things',
]);
const FRAME_QUALIFIERS = new Set([
  'good', 'great', 'typical', 'common', 'obvious', 'classic', 'simple',
  'valid', 'acceptable', 'possible', 'nice', 'perfect', 'decent', 'real',
  'single', 'other',
]);
const FRAME_NOUNS = new Set(['example', 'examples', 'instance', 'instances']);
const FRAME_PREPOSITIONS = new Set(['of', 'for']);
const FRAME_QUESTION_WORDS = new Set(['what', 'whats', 'which']);
const FRAME_AUXILIARIES = new Set(['can', 'could', 'would', 'will', 'do']);
const FRAME_PRONOUNS = new Set(['you', 'anyone', 'someone', 'anybody', 'somebody']);
const FRAME_BE = new Set(['is', 'are', 'was', 'were']);
const FRAME_VERBS = new Set([
  'name', 'give', 'list', 'tell', 'suggest', 'mention', 'say', 'write',
  'think', 'come', 'provide', 'state', 'offer', 'guess', 'pick', 'choose',
]);

/**
 * Removes one leading frame from normalized text. "Name any one" becomes '',
 * "Give me one example of a bird that can't fly" becomes "bird that cant fly",
 * and text without a frame is returned unchanged.
 */
function stripFrame(text) {
  const tokens = text.split(' ').filter(Boolean);
  let i = 0;
  for (;;) {
    const start = i;
    const at = (offset = 0) => tokens[i + offset];

    // "can you", "could you please", "please"
    if (FRAME_AUXILIARIES.has(at()) && FRAME_PRONOUNS.has(at(1))) {
      i += 2;
      if (at() === 'please') i += 1;
    } else if (at() === 'please') {
      i += 1;
    }

    // "what", "what's", "which", optionally followed by "is"/"are"
    if (FRAME_QUESTION_WORDS.has(at())) {
      i += 1;
      if (FRAME_BE.has(at())) i += 1;
    }

    // "i need a …", "i want …", "looking for …"
    if (at() === 'i' && (at(1) === 'need' || at(1) === 'want')) {
      i += 2;
    } else if (at() === 'im' && at(1) === 'looking' && at(2) === 'for') {
      i += 3;
    } else if (at() === 'looking' && at(1) === 'for') {
      i += 2;
    }

    // any stack of determiners/quantifiers: "any one", "a", "something"
    while (FRAME_DETERMINERS.has(at())) i += 1;

    // "a good example …": a qualifier only counts when it introduces the noun
    while (FRAME_QUALIFIERS.has(at()) && FRAME_NOUNS.has(at(1))) i += 1;

    // "example of", "instance for"
    if (FRAME_NOUNS.has(at())) {
      i += 1;
      if (FRAME_PREPOSITIONS.has(at())) i += 1;
    }

    // the request itself: "name", "give me", "think of", "come up with", "write down"
    if (FRAME_VERBS.has(at())) {
      const verb = at();
      i += 1;
      if (verb === 'write' && (at() === 'down' || at() === 'out')) i += 1;
      if (verb === 'think' && at() === 'of') i += 1;
      if (verb === 'come' && at() === 'up') {
        i += 1;
        if (at() === 'with') i += 1;
      }
      // "what's the name of the capital" == "name the capital"
      if (verb === 'name' && at() === 'of') i += 1;
      if (at() === 'me' || at() === 'us') i += 1;
    }

    if (i === start) break;
  }
  return tokens.slice(i).join(' ');
}

/** The question with its frame stripped, normalised. */
export function promptSubject(input) {
  const text = normalize(input);
  if (!text) return '';
  const subject = stripFrame(text);
  if (!subject) return '';
  // A leftover leading determiner ("any bird…") is frame, never subject.
  const tokens = subject.split(' ');
  while (tokens.length > 1 && FRAME_DETERMINERS.has(tokens[0])) tokens.shift();
  return tokens.join(' ').trim();
}

/**
 * Key two prompts share only when their question is the same: the frame is
 * stripped, then the subject is compared as a stemmed token set. An empty key
 * never matches anything, so a bare "Name a" cannot claim to be a question.
 */
export function promptSubjectKey(input) {
  const subject = promptSubject(input);
  if (!subject) return '';
  return [...tokenSet(subject)].sort().join(' ');
}

export function tokenize(text) {
  const tokens = normalize(text)
    .split(' ')
    .filter((token) => token !== '');
  const meaningful = tokens.filter((token) => !STOP_WORDS.has(token));
  const source = meaningful.length > 0 ? meaningful : tokens;
  return [...new Set(source.map(stem))];
}

export function tokenSet(text) {
  return new Set(tokenize(text));
}

export function jaccard(a, b) {
  const left = a instanceof Set ? a : tokenSet(a);
  const right = b instanceof Set ? b : tokenSet(b);
  if (left.size === 0 && right.size === 0) return 1;
  if (left.size === 0 || right.size === 0) return 0;
  let intersection = 0;
  for (const token of left) if (right.has(token)) intersection += 1;
  return intersection / (left.size + right.size - intersection);
}

/**
 * A deliberately small, dependency-free synonym layer used by the "semantic"
 * pass. Local-only, no AI: it only widens a handful of common Krillion words.
 */
const SYNONYM_GROUPS = [
  ['soda', 'pop', 'cola', 'coke', 'softdrink'],
  ['candy', 'sweet', 'chocolate', 'lolly'],
  ['car', 'auto', 'automobile', 'vehicle'],
  ['movie', 'film', 'flick'],
  ['song', 'tune', 'track', 'music'],
  ['phone', 'mobile', 'cellphone', 'smartphone'],
  ['tv', 'television', 'telly'],
  ['money', 'cash', 'currency', 'buck'],
  ['doctor', 'physician', 'md'],
  ['kid', 'child', 'children', 'baby'],
  ['beverage', 'drink', 'beverages', 'drinks'],
  ['food', 'meal', 'dish'],
];

const SYNONYMS = new Map();
for (const group of SYNONYM_GROUPS) {
  const canonical = group[0];
  for (const word of group) {
    if (!SYNONYMS.has(word)) SYNONYMS.set(word, new Set());
    const target = SYNONYMS.get(word);
    for (const sibling of group) if (sibling !== word) target.add(sibling);
    target.add(canonical);
  }
}

function expandedTokens(text) {
  const expanded = new Set(tokenize(text));
  for (const token of [...expanded]) {
    for (const synonym of SYNONYMS.get(token) ?? []) expanded.add(stem(synonym));
  }
  return expanded;
}

export const TIER_POINTS = [10, 15, 30, 60, 85, 100];

export function pointsForTier(tier) {
  return TIER_POINTS[Math.min(Math.max(tier, 0), TIER_POINTS.length - 1)] ?? 10;
}

// Same keyword rules as scraper/src/text.ts; cat always starts with level:N.
const TAG_RULES = [
  ['drink', /\b(drink|beverage|soda|coffee|tea|juice|beer|wine|cocktail)\b/],
  ['food', /\b(food|eat|snack|meal|dish|fruit|vegetable|pizza|burger|dessert|candy|chocolate)\b/],
  ['animal', /\b(animal|dog|cat|bird|fish|insect|reptile|mammal|zoo|pet)\b/],
  ['place', /\b(place|country|city|town|location|destination|travel|beach|island|mountain)\b/],
  ['person', /\b(person|people|celebrity|actor|singer|athlete|president|character|fictional)\b/],
  ['media', /\b(movie|film|show|tv|series|book|novel|song|album|band|game)\b/],
  ['brand', /\b(brand|company|logo|store|shop|product)\b/],
  ['sport', /\b(sport|team|player|olympic|football|soccer|basketball|baseball|tennis)\b/],
  ['object', /\b(object|thing|item|tool|gadget|appliance|furniture|toy)\b/],
  ['body', /\b(body|human|organ|bone|face|hand|foot|hair|skin)\b/],
  ['clothing', /\b(cloth|clothing|wear|shirt|shoe|hat|dress|pants|jacket)\b/],
  ['nature', /\b(nature|weather|plant|flower|tree|ocean|sky|star|planet)\b/],
  ['verb', /\b(name something you|name a verb|activity|hobby|thing you do)\b/],
];

export function tagsFor(text, limit = 3) {
  const haystack = ` ${normalize(text)} `;
  const tags = [];
  for (const [tag, pattern] of TAG_RULES) {
    if (pattern.test(haystack)) {
      tags.push(tag);
      if (tags.length >= limit) break;
    }
  }
  return tags;
}

export function buildCategory(text, level) {
  const parts = [];
  if (typeof level === 'number' && Number.isFinite(level)) parts.push(`level:${level}`);
  parts.push(...tagsFor(text));
  return parts.join(' ');
}

/** Token overlap after stemming and synonym expansion. Bounded to 0.55. */
export function semanticScore(query, candidate) {
  const left = expandedTokens(query);
  const right = expandedTokens(candidate);
  if (left.size === 0 || right.size === 0) return 0;
  let intersection = 0;
  for (const token of left) if (right.has(token)) intersection += 1;
  const raw = intersection / (left.size + right.size - intersection);
  return Math.min(0.55, raw);
}
