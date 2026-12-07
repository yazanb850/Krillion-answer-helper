/**
 * Text normalization shared by the scraper and mirrored in answerer/src/text.js.
 * Keep the two implementations byte-for-byte equivalent: they define the
 * matching key (prompts.text_norm / answers.text_norm).
 */
export function normalize(input: string): string {
  return input
    .normalize('NFKD')
    // Strip combining marks (é -> e).
    .replace(/[\u0300-\u036f]/g, '')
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

export const TIER_POINTS = [10, 15, 30, 60, 85, 100] as const;

export function pointsForTier(tier: number): number {
  return TIER_POINTS[Math.min(Math.max(tier, 0), TIER_POINTS.length - 1)] ?? 10;
}

/**
 * `cat` is free-form. It always starts with "level:N" (when the level is known)
 * followed by cheap keyword tags derived from the prompt text. Nothing in the
 * matcher depends on these tags; they exist for browsing and filtering.
 */
const TAG_RULES: Array<[string, RegExp]> = [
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

export function tagsFor(text: string, limit = 3): string[] {
  const haystack = ` ${normalize(text)} `;
  const tags: string[] = [];
  for (const [tag, pattern] of TAG_RULES) {
    if (pattern.test(haystack)) {
      tags.push(tag);
      if (tags.length >= limit) break;
    }
  }
  return tags;
}

export function buildCategory(text: string, level: number | null | undefined): string {
  const parts: string[] = [];
  if (typeof level === 'number' && Number.isFinite(level)) parts.push(`level:${level}`);
  parts.push(...tagsFor(text));
  return parts.join(' ');
}
