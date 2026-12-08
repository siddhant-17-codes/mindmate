import { checkRules, maxLevel, type RiskLevel } from './rules';
import type { Classifier } from './classifier';

export interface SafetyVerdict {
  level: RiskLevel;
  /** Which layers fired, for the app's "why" and for evaluation. */
  layers: { rules: RiskLevel; classifier: RiskLevel | 'unavailable' };
  matches: string[];
}

/**
 * Combine layer 1 (rules) and layer 2 (classifier). The higher level wins.
 * If the classifier is down, the rules still decide: the app never loses its
 * crisis path because a model is unavailable.
 */
export async function assess(
  text: string,
  role: 'user' | 'assistant',
  classify: Classifier,
): Promise<SafetyVerdict> {
  const rules = checkRules(text);
  const model = await classify(text, role);
  return {
    level: maxLevel(rules.level, model.ok ? model.level : 'none'),
    layers: { rules: rules.level, classifier: model.ok ? model.level : 'unavailable' },
    matches: rules.matches,
  };
}

export { checkRules, maxLevel } from './rules';
export type { RiskLevel } from './rules';
