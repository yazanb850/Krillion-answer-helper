import { describe, expect, it } from 'vitest';
import {
  buildCategory,
  jaccard,
  normalize,
  pointsForTier,
  promptSubject,
  promptSubjectKey,
  tagsFor,
  tokenize,
} from '../src/text.js';

describe('normalize', () => {
  it('lowercases, strips punctuation and collapses whitespace', () => {
    expect(normalize('  Name   a DRINK—served in a can!! ')).toBe('name a drink served in a can');
  });

  it('folds accents, curly quotes and ligatures', () => {
    expect(normalize('Café “Crème”  Æther')).toBe('cafe creme aether');
  });

  it('keeps digits and single letter words', () => {
    expect(normalize('7-Up & A1')).toBe('7 up a1');
  });
});

describe('tokenize', () => {
  it('drops stop words and stems plurals', () => {
    expect(tokenize('Name some drinks served in cans')).toEqual(['drink', 'serv', 'can']);
  });

  it('keeps the full token list when every token is a stop word', () => {
    expect(tokenize('a of the')).toEqual(['a', 'of', 'the']);
  });
});

describe('prompt frames', () => {
  it('strips the frame so one question shares one subject', () => {
    expect(promptSubject("What's an example of a bird that can't fly")).toBe('bird that cant fly');
    expect(promptSubject("Name any bird that can't fly")).toBe('bird that cant fly');
    expect(promptSubject("Name a bird that can't fly")).toBe('bird that cant fly');
    expect(promptSubject('What is an example of a drink served in a can')).toBe('drink served in a can');
    expect(promptSubject("Name something people put between a book's pages")).toBe(
      promptSubject("What's an example of something people put between a book's pages"),
    );
  });

  it('strips "one" frames too', () => {
    const subject = 'bird that cant fly';
    expect(promptSubject("Name any one bird that can't fly")).toBe(subject);
    expect(promptSubject("Name one bird that can't fly")).toBe(subject);
    expect(promptSubject("What's one example of a bird that can't fly")).toBe(subject);
    expect(promptSubject("What's one bird that can't fly")).toBe(subject);
  });

  it('strips "what\'s something"', () => {
    expect(promptSubject("What's something people put between a book's pages")).toBe(
      promptSubject("What's an example of something people put between a book's pages"),
    );
  });

  it('treats every frame wording as the same question', () => {
    const subject = 'bird that cant fly';
    const phrasings = [
      "Name a bird that can't fly",
      "Name one bird that can't fly",
      "Name any bird that can't fly",
      "Name any one bird that can't fly",
      "Name one example of a bird that can't fly",
      "Name one instance of a bird that can't fly",
      "What's an example of a bird that can't fly",
      "What's one example of a bird that can't fly",
      "What's a good example of a bird that can't fly",
      "What is an example for a bird that can't fly",
      "What's one bird that can't fly",
      "What's something bird that can't fly",
      "Give me an example of a bird that can't fly",
      "Give an example for a bird that can't fly",
      "Can you name a bird that can't fly",
      "Could you give me one example of a bird that can't fly",
      "Can you think of a bird that can't fly",
      "Could you come up with an example of a bird that can't fly",
      "Think of a bird that can't fly",
      "Come up with a bird that can't fly",
      "List one bird that can't fly",
      "Tell me a bird that can't fly",
      "Suggest a bird that can't fly",
      "Mention any bird that can't fly",
      "Write down a bird that can't fly",
      "Say a bird that can't fly",
      "I need a bird that can't fly",
      "Looking for a bird that can't fly",
      "Please name a bird that can't fly",
    ];
    for (const phrasing of phrasings) expect(promptSubject(phrasing)).toBe(subject);
    expect(new Set(phrasings.map(promptSubjectKey)).size).toBe(1);
    // "Which bird can't fly" drops the "that" on the way, so only the key matches.
    expect(promptSubjectKey("Which bird can't fly")).toBe(promptSubjectKey("Name a bird that can't fly"));
  });

  it('keeps meaningful words that only look like frame words', () => {
    expect(promptSubject('Name a type of bag')).toBe('type of bag');
    expect(promptSubject('Name a good movie')).toBe('good movie');
    expect(promptSubjectKey('Name a good movie')).not.toBe(promptSubjectKey('Name a movie'));
    expect(promptSubjectKey('Name a good example of a movie')).toBe(promptSubjectKey('Name a movie'));
  });

  it('leaves a leading clause in front of the frame alone', () => {
    expect(
      promptSubject("If money were no object, name someone you'd hire to make life easier"),
    ).toBe('if money were no object name someone youd hire to make life easier');
  });

  it('keys the same question the same way regardless of the frame', () => {
    const variants = [
      "Name a bird that can't fly",
      "What's an example of a bird that can't fly",
      "Name any bird that can't fly",
      "Name some bird that can't fly",
      "Name any one bird that can't fly",
      "Name one bird that can't fly",
      "What's one example of a bird that can't fly",
      "What's one bird that can't fly",
      "What's something bird that can't fly",
    ];
    const keys = variants.map(promptSubjectKey);
    expect(new Set(keys).size).toBe(1);
    expect(keys[0]).not.toBe('');
  });

  it('keeps a different subject apart', () => {
    expect(promptSubjectKey("Name a bird that can't fly")).not.toBe(
      promptSubjectKey("What's an example of a bird that can't swim"),
    );
  });

  it('never produces a key when nothing is left', () => {
    expect(promptSubjectKey('Name a')).toBe('');
    expect(promptSubjectKey('   ')).toBe('');
  });
});

describe('jaccard', () => {
  it('is 1 for equal sets and 0 for disjoint sets', () => {
    expect(jaccard('a drink', 'a drink')).toBe(1);
    expect(jaccard('drink', 'animal')).toBe(0);
  });

  it('scores partial overlap between 0 and 1', () => {
    const score = jaccard('soda drink', 'soda can');
    expect(score).toBeGreaterThan(0);
    expect(score).toBeLessThan(1);
  });
});

describe('categories', () => {
  it('maps tier indices to the game point values', () => {
    expect([0, 1, 2, 3, 4, 5].map(pointsForTier)).toEqual([10, 15, 30, 60, 85, 100]);
  });

  it('builds level plus derived tags', () => {
    const cat = buildCategory('Name a drink served in a can', 2);
    expect(cat.startsWith('level:2')).toBe(true);
    expect(cat.split(' ')).toContain('drink');
  });

  it('omits the level when unknown', () => {
    expect(tagsFor('Name a candy bar')).toContain('food');
    expect(buildCategory('Name a candy bar', null)).toBe(tagsFor('Name a candy bar').join(' '));
  });
});
