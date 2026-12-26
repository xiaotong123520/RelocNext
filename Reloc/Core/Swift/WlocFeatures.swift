import Foundation
import CoreLocation

// MARK: - wloc-inspired features (ios151/wloc-ios-source, AGPL-3.0)
//
// Feature ideas audited against wloc 1.3 and re-implemented in RelocNext's
// own code/UI. wloc's two location routes are:
//   1. built-in tunnel + device pairing (developer location) for routes,
//      running loops and joystick;
//   2. no-pairing iAP2 virtual accessory, fixed position only, with an
//      embedded private key.
// RelocNext already runs fixed/route/joystick over the single no-pairing
// virtual-accessory chain, so route 1 is not ported: a packet-tunnel
// appex needs a NetworkExtension entitlement that unsigned/sideloaded
// builds do not get, and pairing needs a pairing file + developer image.
// Embedded credentials are never shipped; users import their own pair
// into the Keychain (see ForkFeatures.MFiCredentialKeychain).
// What wloc had that RelocNext lacked is the running-loop generator
// below, plus an explicit route-mode/diagnostics summary.

// MARK: - Running loop generator

public enum RunningLoopShape: String, CaseIterable, Identifiable, Sendable {
    case circle
    case oval
    case roundedRectangle
    case stadium
    case figureEight

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .circle: return "圆形环线"
        case .oval: return "椭圆环线"
        case .roundedRectangle: return "圆角矩形环线"
        case .stadium: return "操场跑道"
        case .figureEight: return "8 字环线"
        }
    }

    public var systemImage: String {
        switch self {
        case .circle: return "circle.dashed"
        case .oval: return "oval.portrait"
        case .roundedRectangle: return "rectangle.roundedtop"
        case .stadium: return "sportscourt"
        case .figureEight: return "infinity"
        }
    }
}

public enum RunningLoopGenerator {
    /// Builds a closed loop around `center` whose total length is as close
    /// as possible to `lapDistanceMeters`, sampled every ~5 m so the
    /// trajectory engine interpolates smoothly at running pace.
    public static func loopPoints(
        center: RoutePoint,
        lapDistanceMeters: Double,
        shape: RunningLoopShape,
        rotationDegrees: Double = 0
    ) -> [RoutePoint] {
        let lap = min(max(lapDistanceMeters, 100), 20_000)
        // Unit-shape perimeter approximations, scaled so perimeter == lap.
        let unit: [(x: Double, y: Double)]
        switch shape {
        case .circle:
            unit = (0..<96).map { i in
                let a = Double(i) / 96 * 2 * .pi
                return (cos(a), sin(a))
            }
        case .oval:
            unit = (0..<96).map { i in
                let a = Double(i) / 96 * 2 * .pi
                return (cos(a) * 1.6, sin(a))
            }
        case .roundedRectangle:
            unit = roundedRectangleUnitPoints()
        case .stadium:
            unit = stadiumUnitPoints()
        case .figureEight:
            unit = figureEightUnitPoints()
        }
        let perimeter = unitPerimeter(unit)
        guard perimeter > 0 else { return [] }
        let scale = lap / perimeter
        let rot = rotationDegrees * .pi / 180
        var points: [RoutePoint] = unit.map { p in
            let x = (p.x * cos(rot) - p.y * sin(rot)) * scale
            let y = (p.x * sin(rot) + p.y * cos(rot)) * scale
            return offset(center, eastMeters: x, northMeters: y)
        }
        // Densify to ~5 m spacing and close the loop exactly.
        points = densify(points, spacingMeters: 5)
        if let first = points.first { points.append(first) }
        return points
    }

    public static func makeSavedRoute(
        name: String,
        center: RoutePoint,
        lapDistanceMeters: Double,
        shape: RunningLoopShape,
        paceSecondsPerKm: Double,
        laps: Int,
        rotationDegrees: Double = 0
    ) -> SavedRoute? {
        let points = loopPoints(
            center: center,
            lapDistanceMeters: lapDistanceMeters,
            shape: shape,
            rotationDegrees: rotationDegrees
        )
        guard points.count >= 8 else { return nil }
        let pace = min(max(paceSecondsPerKm, 180), 900)
        let speed = 1000.0 / pace
        let lapDistance = RouteGeometry.totalDistance(of: points)
        let waypoint = RouteWaypoint(
            name: name,
            latitude: center.latitude,
            longitude: center.longitude,
            altitude: center.altitude
        )
        return SavedRoute(
            name: name,
            waypoints: [waypoint],
            points: points,
            preset: .running,
            speedMetersPerSecond: speed,
            loopMode: .loop,
            totalDistanceMeters: lapDistance,
            isFreehand: false,
            targetDistanceMeters: lapDistance * Double(max(laps, 1)),
            targetLaps: max(laps, 1)
        )
    }

    private static func roundedRectangleUnitPoints() -> [(x: Double, y: Double)] {
        // 2:1.4 rounded rectangle, corner radius 0.45 of half-height.
        let hw = 1.0, hh = 0.7, r = 0.32
        var pts: [(x: Double, y: Double)] = []
        let corners: [(cx: Double, cy: Double, start: Double)] = [
            (hw - r, hh - r, 0), (-(hw - r), hh - r, .pi / 2),
            (-(hw - r), -(hh - r), .pi), (hw - r, -(hh - r), 3 * .pi / 2)
        ]
        for corner in corners {
            for i in 0..<12 {
                let a = corner.start + Double(i) / 12 * .pi / 2
                pts.append((corner.cx + r * cos(a), corner.cy + r * sin(a)))
            }
        }
        return pts
    }


    private static func stadiumUnitPoints() -> [(x: Double, y: Double)] {
        // Capsule / athletics track: two straights + semicircle ends.
        let straight = 1.2
        let r = 0.55
        var pts: [(x: Double, y: Double)] = []
        // right semicircle
        for i in 0..<24 {
            let a = -Double.pi / 2 + Double(i) / 24 * .pi
            pts.append((straight / 2 + r * cos(a), r * sin(a)))
        }
        // left semicircle
        for i in 0..<24 {
            let a = Double.pi / 2 + Double(i) / 24 * .pi
            pts.append((-straight / 2 + r * cos(a), r * sin(a)))
        }
        return pts
    }

    private static func figureEightUnitPoints() -> [(x: Double, y: Double)] {
        // Lemniscate of Bernoulli approximated in unit space.
        var pts: [(x: Double, y: Double)] = []
        for i in 0..<120 {
            let t = Double(i) / 120 * 2 * .pi
            let s = sin(t)
            let denom = 1 + s * s
            let x = cos(t) / denom
            let y = sin(t) * cos(t) / denom
            pts.append((x * 1.8, y * 1.8))
        }
        return pts
    }

    private static func unitPerimeter(_ unit: [(x: Double, y: Double)]) -> Double {
        guard unit.count > 1 else { return 0 }
        var total = 0.0
        for i in unit.indices {
            let a = unit[i], b = unit[(i + 1) % unit.count]
            total += hypot(b.x - a.x, b.y - a.y)
        }
        return total
    }

    private static func offset(_ center: RoutePoint, eastMeters: Double, northMeters: Double) -> RoutePoint {
        let earth = 6_371_000.0
        let lat = center.latitude + (northMeters / earth) * 180 / .pi
        let lonScale = max(cos(center.latitude * .pi / 180), 0.01)
        let lon = center.longitude + (eastMeters / (earth * lonScale)) * 180 / .pi
        return RoutePoint(latitude: lat, longitude: lon, altitude: center.altitude)
    }

    private static func densify(_ points: [RoutePoint], spacingMeters: Double) -> [RoutePoint] {
        guard points.count > 1 else { return points }
        var out: [RoutePoint] = []
        for i in points.indices {
            let a = points[i], b = points[(i + 1) % points.count]
            out.append(a)
            let dist = RouteGeometry.distanceMeters(from: a, to: b)
            let steps = Int(dist / spacingMeters)
            if steps > 1 {
                for s in 1..<steps {
                    let t = Double(s) / Double(steps)
                    out.append(RoutePoint(
                        latitude: a.latitude + (b.latitude - a.latitude) * t,
                        longitude: a.longitude + (b.longitude - a.longitude) * t,
                        altitude: a.altitude + (b.altitude - a.altitude) * t
                    ))
                }
            }
        }
        return out
    }
}

extension RelocViewModel {
    /// Creates a wloc-style running loop around the current target pin and
    /// saves it as a normal saved route (runs over the existing
    /// virtual-accessory trajectory chain; no tunnel/pairing needed).
    @discardableResult
    public func addRunningLoopRoute(
        name: String,
        lapDistanceMeters: Double,
        shape: RunningLoopShape,
        paceSecondsPerKm: Double,
        laps: Int,
        rotationDegrees: Double = 0
    ) -> SavedRoute? {
        let center = RoutePoint(
            latitude: targetLocation.latitude,
            longitude: targetLocation.longitude,
            altitude: targetLocation.altitude
        )
        guard let route = RunningLoopGenerator.makeSavedRoute(
            name: name,
            center: center,
            lapDistanceMeters: lapDistanceMeters,
            shape: shape,
            paceSecondsPerKm: paceSecondsPerKm,
            laps: laps,
            rotationDegrees: rotationDegrees
        ) else { return nil }
        savedRoutes.insert(route, at: 0)
        activeSavedRouteID = route.id
        store.saveSavedRoutes(savedRoutes)
        RelocAppShortcuts.updateAppShortcutParameters()
        return route
    }
}

// MARK: - Route-mode & diagnostics summary (wloc diagnostics idea)

public enum LocationRouteMode: String, CaseIterable, Identifiable, Sendable {
    /// RelocNext's single route: no pairing, no tunnel, no VPN.
    case virtualAccessory
    /// wloc's second route; documented for comparison, not shipped.
    case tunnelPairing

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .virtualAccessory: return "虚拟外设（不配对）"
        case .tunnelPairing: return "隧道配对（未内置）"
        }
    }

    public var detail: String {
        switch self {
        case .virtualAccessory:
            return "固定点、路线、跑步环线、摇杆都走同一条注入链，不配对、不开隧道、不占 VPN。"
        case .tunnelPairing:
            return "wloc 的第二路线，需要配对文件和隧道扩展权限，未签名侧载拿不到，RelocNext 不内置。"
        }
    }
}

public struct WlocDiagnosticsSummary: Sendable {
    public var routeMode: LocationRouteMode
    public var hasImportedCredentials: Bool
    public var hasBundledCredentials: Bool
    public var signerReady: Bool
    public var savedRouteCount: Int
    public var favoriteCount: Int

    public var lines: [String] {
        let credLine: String
        if hasImportedCredentials {
            credLine = "MFi 凭据：已导入（钥匙串）"
        } else if hasBundledCredentials {
            credLine = "MFi 凭据：包内已嵌入（可直接注入）"
        } else {
            credLine = "MFi 凭据：缺失，请在设置中导入 certificate.p7b + identity.pk8"
        }
        let injectLine = signerReady
            ? "注入引擎：就绪（跑步环线 / 定点 / 摇杆可用）"
            : "注入引擎：未就绪（凭证无法构造成功）"
        return [
            "定位路线：\(routeMode.title)",
            routeMode.detail,
            credLine,
            injectLine,
            "已保存路线 \(savedRouteCount) 条 · 收藏 \(favoriteCount) 个"
        ]
    }
}

extension RelocViewModel {
    public var wlocDiagnosticsSummary: WlocDiagnosticsSummary {
        WlocDiagnosticsSummary(
            routeMode: .virtualAccessory,
            hasImportedCredentials: hasImportedMFiCredentials,
            hasBundledCredentials: hasBundledMFiCredentials,
            signerReady: hasMFiCredentials,
            savedRouteCount: savedRoutes.count,
            favoriteCount: favorites.count
        )
    }
}
