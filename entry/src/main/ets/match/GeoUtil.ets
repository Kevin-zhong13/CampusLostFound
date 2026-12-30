export class GeoUtil {
  static readonly CAMPUS_MIN_LAT: number = 32.0300;
  static readonly CAMPUS_MAX_LAT: number = 32.0450;
  static readonly CAMPUS_MIN_LNG: number = 118.7850;
  static readonly CAMPUS_MAX_LNG: number = 118.8050;

  static haversine(lat1: number, lng1: number, lat2: number, lng2: number): number {
    const earthRadius: number = 6371000;
    const dLat: number = GeoUtil.rad(lat2 - lat1);
    const dLng: number = GeoUtil.rad(lng2 - lng1);
    const a: number = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
      Math.cos(GeoUtil.rad(lat1)) * Math.cos(GeoUtil.rad(lat2)) *
      Math.sin(dLng / 2) * Math.sin(dLng / 2);
    const c: number = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return earthRadius * c;
  }

  static rad(degree: number): number {
    return degree * Math.PI / 180;
  }

  static pixelToGeo(nx: number, ny: number): number[] {
    const lng: number = GeoUtil.CAMPUS_MIN_LNG + nx * (GeoUtil.CAMPUS_MAX_LNG - GeoUtil.CAMPUS_MIN_LNG);
    const lat: number = GeoUtil.CAMPUS_MAX_LAT - ny * (GeoUtil.CAMPUS_MAX_LAT - GeoUtil.CAMPUS_MIN_LAT);
    return [lat, lng];
  }

  static distanceText(meters: number): string {
    if (meters < 1000) {
      return Math.round(meters).toString() + ' 米';
    }
    return (meters / 1000).toFixed(1) + ' 公里';
  }
}
