export class TextUtil {
  static normalize(text: string): string {
    if (!text) {
      return '';
    }
    return text.toLowerCase().replace(/[\s，。！？、；：""''（）()【】\[\].,!?;:]/g, '');
  }

  static bigrams(text: string): string[] {
    const normalized: string = TextUtil.normalize(text);
    if (normalized.length === 0) {
      return [];
    }
    if (normalized.length === 1) {
      return [normalized];
    }
    const result: string[] = [];
    for (let i: number = 0; i < normalized.length - 1; i++) {
      result.push(normalized.substring(i, i + 2));
    }
    return result;
  }

  static termFrequency(tokens: string[]): Map<string, number> {
    const tf: Map<string, number> = new Map<string, number>();
    tokens.forEach((token: string) => {
      const old: number = tf.get(token) ?? 0;
      tf.set(token, old + 1);
    });
    return tf;
  }

  static documentFrequency(corpus: string[]): Map<string, number> {
    const df: Map<string, number> = new Map<string, number>();
    corpus.forEach((doc: string) => {
      const seen: Set<string> = new Set<string>();
      TextUtil.bigrams(doc).forEach((token: string) => {
        if (!seen.has(token)) {
          seen.add(token);
          df.set(token, (df.get(token) ?? 0) + 1);
        }
      });
    });
    return df;
  }

  static tfidf(tokens: string[], df: Map<string, number>, docCount: number): Map<string, number> {
    const tf: Map<string, number> = TextUtil.termFrequency(tokens);
    const vector: Map<string, number> = new Map<string, number>();
    tf.forEach((count: number, token: string) => {
      const idf: number = Math.log((docCount + 1) / ((df.get(token) ?? 0) + 1)) + 1;
      vector.set(token, count * idf);
    });
    return vector;
  }

  static cosine(a: Map<string, number>, b: Map<string, number>): number {
    if (a.size === 0 || b.size === 0) {
      return 0;
    }
    let dot: number = 0;
    a.forEach((value: number, key: string) => {
      const other: number = b.get(key) ?? 0;
      dot += value * other;
    });
    let normA: number = 0;
    a.forEach((value: number) => {
      normA += value * value;
    });
    let normB: number = 0;
    b.forEach((value: number) => {
      normB += value * value;
    });
    if (normA === 0 || normB === 0) {
      return 0;
    }
    return dot / (Math.sqrt(normA) * Math.sqrt(normB));
  }

  static similarity(textA: string, textB: string, extraCorpus: string[]): number {
    if (!textA && !textB) {
      return 0.5;
    }
    if (!textA || !textB) {
      return 0.3;
    }
    const corpus: string[] = [textA, textB];
    extraCorpus.forEach((text: string) => {
      corpus.push(text);
    });
    const df: Map<string, number> = TextUtil.documentFrequency(corpus);
    const a: Map<string, number> = TextUtil.tfidf(TextUtil.bigrams(textA), df, corpus.length);
    const b: Map<string, number> = TextUtil.tfidf(TextUtil.bigrams(textB), df, corpus.length);
    return TextUtil.cosine(a, b);
  }
}
