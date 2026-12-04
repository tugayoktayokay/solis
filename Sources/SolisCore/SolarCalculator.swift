import Foundation

public struct Coordinates: Codable, Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = min(max(latitude, -90.0), 90.0)
        self.longitude = min(max(longitude, -180.0), 180.0)
    }

    /// Approximate coordinates from the current system TimeZone (fallback: Istanbul).
    public static func fromCurrentTimeZone() -> Coordinates {
        let id = TimeZone.current.identifier
        if let known = knownTimeZoneCoords[id] {
            return known
        }
        // Estimate longitude from UTC offset (15 deg per hour), latitude 40 deg N.
        let hours = Double(TimeZone.current.secondsFromGMT()) / 3600.0
        return Coordinates(latitude: 40.0, longitude: hours * 15.0)
    }

    private static let knownTimeZoneCoords: [String: Coordinates] = [
        "Europe/Istanbul": Coordinates(latitude: 41.0082, longitude: 28.9784),
        "Europe/London": Coordinates(latitude: 51.5074, longitude: -0.1278),
        "Europe/Berlin": Coordinates(latitude: 52.5200, longitude: 13.4050),
        "Europe/Paris": Coordinates(latitude: 48.8566, longitude: 2.3522),
        "Europe/Amsterdam": Coordinates(latitude: 52.3676, longitude: 4.9041),
        "America/New_York": Coordinates(latitude: 40.7128, longitude: -74.0060),
        "America/Los_Angeles": Coordinates(latitude: 34.0522, longitude: -118.2437),
        "America/Chicago": Coordinates(latitude: 41.8781, longitude: -87.6298),
        "Asia/Tokyo": Coordinates(latitude: 35.6762, longitude: 139.6503),
        "Asia/Dubai": Coordinates(latitude: 25.2048, longitude: 55.2708)
    ]
}

/// NOAA solar elevation calculator (zero external dependencies, no location permissions required).
public enum SolarCalculator {
    /// Returns solar elevation angle in degrees above horizon for a given UTC date and coordinates.
    public static func solarElevation(date: Date, coordinates: Coordinates) -> Double {
        let julianDay = date.timeIntervalSince1970 / 86400.0 + 2440587.5
        let julianCentury = (julianDay - 2451545.0) / 36525.0

        let geomMeanLongSun = (280.46646 + julianCentury * (36000.76983 + julianCentury * 0.0003032))
            .truncatingRemainder(dividingBy: 360.0)
        let geomMeanAnomSun = 357.52911 + julianCentury * (35999.05029 - 0.0001537 * julianCentury)
        let eccentEarthOrbit = 0.016708634 - julianCentury * (0.000042037 + 0.0000001267 * julianCentury)

        let mRad = deg2rad(geomMeanAnomSun)
        let sunEqOfCtr = sin(mRad) * (1.914602 - julianCentury * (0.004817 + 0.000014 * julianCentury))
            + sin(2 * mRad) * (0.019993 - 0.000101 * julianCentury)
            + sin(3 * mRad) * 0.000289

        let sunTrueLong = geomMeanLongSun + sunEqOfCtr
        let omega = 125.04 - 1934.136 * julianCentury
        let sunAppLong = sunTrueLong - 0.00569 - 0.00478 * sin(deg2rad(omega))

        let meanObliqEcliptic = 23.0 + (26.0 + ((21.448 - julianCentury * (46.815 + julianCentury * (0.00059 - julianCentury * 0.001813)))) / 60.0) / 60.0
        let obliqCorr = meanObliqEcliptic + 0.00256 * cos(deg2rad(omega))

        let sinDecl = sin(deg2rad(obliqCorr)) * sin(deg2rad(sunAppLong))
        let declRad = asin(min(max(sinDecl, -1.0), 1.0))

        let y = pow(tan(deg2rad(obliqCorr / 2.0)), 2.0)
        let l0Rad = deg2rad(geomMeanLongSun)
        let eqOfTime = 4.0 * rad2deg(
            y * sin(2.0 * l0Rad)
            - 2.0 * eccentEarthOrbit * sin(mRad)
            + 4.0 * eccentEarthOrbit * y * sin(mRad) * cos(2.0 * l0Rad)
            - 0.5 * y * y * sin(4.0 * l0Rad)
            - 1.25 * eccentEarthOrbit * eccentEarthOrbit * sin(2.0 * mRad)
        )

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0)!
        let comps = utcCal.dateComponents([.hour, .minute, .second], from: date)
        let utcMinutes = Double(comps.hour ?? 0) * 60.0
            + Double(comps.minute ?? 0)
            + Double(comps.second ?? 0) / 60.0

        var trueSolarTime = (utcMinutes + eqOfTime + 4.0 * coordinates.longitude)
            .truncatingRemainder(dividingBy: 1440.0)
        if trueSolarTime < 0 { trueSolarTime += 1440.0 }

        let hourAngleDeg = trueSolarTime / 4.0 - 180.0
        let latRad = deg2rad(coordinates.latitude)
        let haRad = deg2rad(hourAngleDeg)

        let cosZenith = sin(latRad) * sin(declRad) + cos(latRad) * cos(declRad) * cos(haRad)
        let zenithDeg = rad2deg(acos(min(max(cosZenith, -1.0), 1.0)))
        return 90.0 - zenithDeg
    }

    private static func deg2rad(_ deg: Double) -> Double { deg * .pi / 180.0 }
    private static func rad2deg(_ rad: Double) -> Double { rad * 180.0 / .pi }
}
