import { describe, expect, it } from 'vitest';
import { blendSimilarity, createConfidence } from '../src/confidence.js';

const confidence = createConfidence({ confHigh: 0.75, confMedium: 0.55, confLow: 0.35 });

describe('bands', () => {
  it('uses the configured thresholds', () => {
    expect(confidence.bandFor(0.75)).toBe('high');
    expect(confidence.bandFor(0.6)).toBe('medium');
    expect(confidence.bandFor(0.4)).toBe('low');
    expect(confidence.bandFor(0.2)).toBe('none');
  });
});

describe('answerConfidence', () => {
  it('scores an exact, verified, well-confirmed answer highly', () => {
    const { score, band } = confidence.answerConfidence({
      similarity: 1,
      value: 100,
      confirmations: 12,
      contradictions: 0,
      verified: true,
      method: 'exact',
    });
    expect(score).toBeGreaterThan(0.9);
    expect(band).toBe('high');
  });

  it('penalises contradictions', () => {
    const clean = confidence.answerConfidence({ similarity: 1, value: 100, confirmations: 6, contradictions: 0, verified: true });
    const dirty = confidence.answerConfidence({ similarity: 1, value: 100, confirmations: 6, contradictions: 6, verified: true });
    expect(dirty.score).toBeLessThan(clean.score);
  });

  it('trusts an equivalent match like an exact one', () => {
    const { band } = confidence.answerConfidence({
      similarity: 1,
      value: 100,
      confirmations: 50,
      verified: true,
      method: 'equivalent',
    });
    expect(band).toBe('high');
  });

  it('never lets fuzzy matches claim the high band', () => {
    const { band } = confidence.answerConfidence({
      similarity: 1,
      value: 100,
      confirmations: 50,
      verified: true,
      method: 'fuzzy',
    });
    expect(band).not.toBe('high');
  });

  it('keeps semantic matches at the low band', () => {
    const { band, score } = confidence.answerConfidence({
      similarity: 1,
      value: 100,
      confirmations: 50,
      verified: true,
      method: 'semantic',
    });
    expect(band).toBe('low');
    expect(score).toBeLessThan(0.45);
  });

  it('is bounded to 0..1', () => {
    expect(confidence.answerConfidence({ similarity: 0, value: 0, confirmations: 0, contradictions: 99 }).score).toBe(0);
    expect(confidence.answerConfidence({ similarity: 5, value: 500, confirmations: 500, verified: true }).score).toBeLessThanOrEqual(1);
  });
});

describe('blendSimilarity', () => {
  it('blends trigram, word similarity and token overlap', () => {
    const score = blendSimilarity({ trgm: 1, word: 1, query: 'name a drink', text: 'name a drink' });
    expect(score).toBe(1);
    expect(blendSimilarity({ trgm: 0, word: 0, query: 'drink', text: 'animal' })).toBe(0);
  });
});
