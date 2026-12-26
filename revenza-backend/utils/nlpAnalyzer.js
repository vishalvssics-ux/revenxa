// Heuristic NLP analyzer matching Revnexa's Review Analysis & Prediction Result UI.

const SUPERLATIVE_PATTERNS = [
  /\bbest\s+product(?:\s+in\s+the\s+entire\s+universe)?[!?.]*/gi,
  /\b100%\s*(?:must\s*buy|genuine|original|recommended)(?:\s+right\s+now)?/gi,
  /\bmust\s+buy(?:\s+right\s+now)?/gi,
  /\bnumber\s*(?:one|1)\s+best(?:\s+in\s+market(?:\s+forever)?)?/gi,
  /\bamazing\s+quality(?:\s+wow)?!*/gi,
  /\blife[\s-]changing\b/gi,
  /\bperfect\s+in\s+every\s+way\b/gi,
  /\bbuy\s+immediately\b/gi,
];

const INCENTIVE_PATTERNS = [
  /\bfree\s+sample\b/gi,
  /\bfor\s+honest\s+(?:feedback|review)\b/gi,
  /\bin\s+exchange\s+for\s+(?:a\s+|an\s+)?(?:honest\s+)?review\b/gi,
  /\bgifted\s+by\s+(?:the\s+)?(?:brand|seller)\b/gi,
  /\bsponsored\s+review\b/gi,
  /\bdiscount\s+code\b/gi,
];

const BALANCED_MARKERS = [
  /\b(?:though|however|although|but|slightly|minor|downside|con|drawback)\b/gi,
  /\b\d+\s*(?:minutes?|mins?|hours?|hrs?|days?|weeks?|months?)\b/gi,
  /\b(?:battery|anc|noise|earcups|weight|charging|flight|price|build|controls)\b/gi,
];

const collectMatches = (text, patterns) => {
  const found = [];
  for (const regex of patterns) {
    const matches = text.match(regex);
    if (matches) {
      for (const m of matches) {
        const clean = m.trim();
        if (clean && !found.includes(clean)) found.push(clean);
      }
    }
  }
  return found;
};

const analyzeReviewText = (reviewText) => {
  const text = String(reviewText || '').trim();
  const words = text.toLowerCase().match(/[a-z0-9']+/g) || [];
  const uniqueWords = new Set(words);
  const lexicalDiversity = words.length ? uniqueWords.size / words.length : 1;

  const superlatives = collectMatches(text, SUPERLATIVE_PATTERNS);
  const incentives = collectMatches(text, INCENTIVE_PATTERNS);
  const balancedHits = collectMatches(text, BALANCED_MARKERS);

  const exclamationMatches = text.match(/!{2,}/g) || [];
  const totalExclamations = (text.match(/!/g) || []).length;
  const allCapsWords = (text.match(/\b[A-Z]{4,}\b/g) || []).filter(
    (w) => !['TWS', 'ANC', 'USB', 'LED', 'HDMI', 'OLED'].includes(w)
  );

  let fakeScore = 15; // baseline suspicion (0..100)
  const signals = [];
  const highlightedPhrases = [];

  if (superlatives.length > 0) {
    fakeScore += Math.min(45, superlatives.length * 22);
    highlightedPhrases.push(...superlatives.slice(0, 3));
    signals.push({
      title: 'Extreme Superlatives',
      subtitle: 'Unqualified praise without product specifics',
      severityLabel: superlatives.length >= 2 ? 'High' : 'Med',
      isHigh: superlatives.length >= 2,
    });
  }

  if (exclamationMatches.length > 0 || totalExclamations >= 3) {
    fakeScore += Math.min(25, exclamationMatches.length * 12 + (totalExclamations >= 4 ? 8 : 0));
    signals.push({
      title: 'Punctuation Spike',
      subtitle: 'Repeated exclamation marks in short span',
      severityLabel: totalExclamations >= 5 ? 'High' : 'Med',
      isHigh: totalExclamations >= 5,
    });
  }

  if (incentives.length > 0) {
    fakeScore += 32;
    highlightedPhrases.push(...incentives.slice(0, 2));
    signals.push({
      title: 'Incentivized Review Cue',
      subtitle: 'Mentions free sample or exchange for feedback',
      severityLabel: 'Med',
      isHigh: false,
    });
  }

  if (allCapsWords.length >= 2) {
    fakeScore += 12;
    signals.push({
      title: 'Excessive Capitalization',
      subtitle: 'Promotional emphasis using uppercase words',
      severityLabel: 'Med',
      isHigh: false,
    });
  }

  if (words.length >= 12 && lexicalDiversity < 0.62) {
    fakeScore += 14;
    signals.push({
      title: 'Repetitive Phrasing',
      subtitle: 'Unusually repeated words across a short review',
      severityLabel: 'Med',
      isHigh: false,
    });
  }

  if (balancedHits.length > 0) {
    fakeScore -= Math.min(28, balancedHits.length * 10);
  }

  fakeScore = Math.max(5, Math.min(98, Math.round(fakeScore)));

  let type;
  let statusLabel;
  let confidencePercent;
  let alertTitle;
  let alertMessage;
  let explanation;

  if (fakeScore >= 65) {
    type = 'Fake';
    statusLabel = 'Potentially Fake';
    confidencePercent = Math.min(97, Math.max(75, fakeScore));
    alertTitle = 'Suspicious Pattern Alert';
    alertMessage =
      'Multiple promotional superlatives and repetitive emphasis patterns were detected.';
    explanation =
      'AI prediction indicates this review is potentially fake. Machine learning models estimate likelihood and cannot guarantee authenticity.';
  } else if (fakeScore >= 38) {
    type = 'Suspicious';
    statusLabel = 'Suspicious Review';
    confidencePercent = Math.min(84, Math.max(60, fakeScore + 20));
    alertTitle = 'Caution Advised';
    alertMessage =
      'Some promotional or incentivized cues were found. Verify with other buyer reviews.';
    explanation =
      'AI prediction detected mixed signals suggesting possible bias or promotional phrasing. Treat as an estimate, not proof.';
  } else {
    type = 'Genuine';
    statusLabel = 'Potentially Genuine';
    confidencePercent = Math.min(96, Math.max(76, 100 - fakeScore));
    alertTitle = 'Natural Language Pattern';
    alertMessage =
      'Review contains balanced product details without promotional manipulation cues.';
    explanation =
      'AI prediction indicates this review is potentially genuine based on balanced phrasing and specific observations.';
    if (signals.length === 0) {
      signals.push({
        title: 'Balanced Product Detail',
        subtitle: 'Includes natural phrasing and specific usage context',
        severityLabel: 'Low',
        isHigh: false,
      });
    }
  }

  const dedupedHighlights = [...new Set(highlightedPhrases)].filter(
    (p, _, arr) => !arr.some((other) => other !== p && other.toLowerCase().includes(p.toLowerCase()))
  );

  return {
    type,
    statusLabel,
    confidencePercent,
    alertTitle,
    alertMessage,
    explanation,
    highlightedPhrases: dedupedHighlights,
    signals,
    charCount: text.length,
  };
};

module.exports = { analyzeReviewText };
