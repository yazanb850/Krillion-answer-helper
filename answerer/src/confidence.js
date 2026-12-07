import { jaccard, semanticScore, tokenSet } from './text.js';

/**
 * Confidence bands. Thresholds come from .env (CONF_HIGH/MEDIUM/LOW) and must be
 * strictly increasing. A score below CONF_LOW is "none".
 */
export function createConfidence(config) {
  const { confHigh, confMedium, confLow } = config;

  const bandFor = (score) => {
    if (score >= confHigh) return 'high';
    if (score >= confMedium) return 'medium';
    if (score >= confLow) return 'low';
    return 'none';
  };

  // Fuzzy and semantic matches are never allowed to claim the high band: a wrong
  // prompt match is worse than no match at all. An equivalent match (the same
  // question behind a different frame) is trusted exactly like an exact match.
  const cappedBand = (band, method) => {
    if (method === 'fuzzy' && band === 'high') return 'medium';
    if (method === 'semantic' && (band === 'high' || band === 'medium')) return 'low';
    return band;
  };

  /**
   * Confidence that one answer answers one prompt.
   *   0.45 similarity + 0.20 value + 0.20 confirmations + 0.15 verified
   *   minus 0.35 contradiction penalty.
   * Capped per match method so weak prompt matches stay weak.
   */
  const answerConfidence = ({ similarity, value = 0, confirmations = 0, contradictions = 0, verified = false, method = 'exact' }) => {
    const clamp = (n, min, max) => Math.min(max, Math.max(min, n));
    const sim = clamp(Number(similarity) || 0, 0, 1);
    const points = clamp(Number(value) || 0, 0, 100);
    const confirms = Math.max(0, Number(confirmations) || 0);
    const denies = Math.max(0, Number(contradictions) || 0);
    const raw =
      0.45 * sim +
      0.2 * (points / 100) +
      0.2 * (confirms / (confirms + 3)) +
      0.15 * (verified ? 1 : 0) -
      0.35 * (denies / (denies + 3));
    let score = clamp(raw, 0, 1);
    if (method === 'fuzzy') score = Math.min(score, confMedium - 0.001);
    if (method === 'semantic') score = Math.min(score, confLow + 0.099);
    score = Math.round(score * 1000) / 1000;
    return { score, band: cappedBand(bandFor(score), method) };
  };

  return { bandFor, cappedBand, answerConfidence, thresholds: { high: confHigh, medium: confMedium, low: confLow } };
}

/**
 * Prompt similarity blend: trigram + word similarity + token-set Jaccard, with
 * token overlap used when Postgres trigram data is missing.
 */
export function blendSimilarity({ trgm = 0, word = 0, tokens = null, query = '', text = '' }) {
  const tokenScore = tokens === null ? jaccard(tokenSet(query), tokenSet(text)) : tokens;
  const clamp = (n) => Math.min(1, Math.max(0, Number(n) || 0));
  return Math.round((0.5 * clamp(trgm) + 0.3 * clamp(word) + 0.2 * clamp(tokenScore)) * 1000) / 1000;
}

export { semanticScore };
