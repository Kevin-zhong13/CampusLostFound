export class PhashUtil {
  static phashFromGray(gray: number[], size: number = 32): string {
    if (gray.length < size * size) {
      return '';
    }
    const lowSize: number = 8;
    const coefficients: number[] = [];
    for (let u: number = 0; u < lowSize; u++) {
      for (let v: number = 0; v < lowSize; v++) {
        let sum: number = 0;
        for (let y: number = 0; y < size; y++) {
          const cy: number = Math.cos(((2 * y + 1) * u * Math.PI) / (2 * size));
          for (let x: number = 0; x < size; x++) {
            const cx: number = Math.cos(((2 * x + 1) * v * Math.PI) / (2 * size));
            sum += gray[y * size + x] * cx * cy;
          }
        }
        coefficients.push(sum);
      }
    }
    const medianValues: number[] = [];
    for (let i: number = 1; i < coefficients.length; i++) {
      medianValues.push(coefficients[i]);
    }
    medianValues.sort((a: number, b: number) => a - b);
    const median: number = medianValues[Math.floor(medianValues.length / 2)];
    const bits: number[] = [];
    for (let i: number = 0; i < coefficients.length; i++) {
      bits.push(i === 0 ? 0 : (coefficients[i] > median ? 1 : 0));
    }
    let hex: string = '';
    for (let i: number = 0; i < 16; i++) {
      const value: number = bits[i * 4] * 8 + bits[i * 4 + 1] * 4 + bits[i * 4 + 2] * 2 + bits[i * 4 + 3];
      hex += value.toString(16);
    }
    return hex;
  }

  static dhashFromGray(gray: number[], width: number = 9, height: number = 8): string {
    if (gray.length < width * height) {
      return '';
    }
    const bits: number[] = [];
    for (let y: number = 0; y < height; y++) {
      for (let x: number = 0; x < width - 1; x++) {
        bits.push(gray[y * width + x] > gray[y * width + x + 1] ? 1 : 0);
      }
    }
    let hex: string = '';
    for (let i: number = 0; i < 16; i++) {
      let value: number = 0;
      for (let j: number = 0; j < 4; j++) {
        value = value * 2 + (bits[i * 4 + j] ?? 0);
      }
      hex += value.toString(16);
    }
    return hex;
  }

  static hammingHex(a: string, b: string): number {
    if (!a || !b || a.length !== 16 || b.length !== 16) {
      return 64;
    }
    let distance: number = 0;
    for (let i: number = 0; i < 16; i++) {
      const va: number = parseInt(a.substring(i, i + 1), 16);
      const vb: number = parseInt(b.substring(i, i + 1), 16);
      distance += PhashUtil.popcount(va ^ vb);
    }
    return distance;
  }

  static popcount(value: number): number {
    let n: number = value;
    let count: number = 0;
    while (n > 0) {
      count += n & 1;
      n = n >> 1;
    }
    return count;
  }

  static similarity(a: string, b: string): number {
    if (!a || !b) {
      return -1;
    }
    return 1 - PhashUtil.hammingHex(a, b) / 64;
  }
}
