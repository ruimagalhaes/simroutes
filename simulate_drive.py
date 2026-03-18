#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# ///
"""
Simulate car movement on iOS Simulator following actual street routes.
Uses OSRM for routing and xcrun simctl to inject GPS coordinates.
"""

import argparse
import json
import math
import subprocess
import sys
import time
import urllib.request


def find_simulator(name_filter="iPhone 17 Pro"):
    """Find a booted simulator matching the name filter."""
    result = subprocess.run(
        ["xcrun", "simctl", "list", "devices", "--json"],
        capture_output=True, text=True
    )
    devices = json.loads(result.stdout).get("devices", {})

    for runtime, device_list in devices.items():
        for device in device_list:
            if name_filter in device["name"] and device["state"] == "Booted":
                return device["udid"], device["name"]

    for runtime, device_list in devices.items():
        for device in device_list:
            if name_filter in device["name"] and device["isAvailable"]:
                return device["udid"], device["name"]

    return None, None


def fetch_route(start_lat, start_lon, end_lat, end_lon):
    """Fetch actual road route from OSRM and return list of (lat, lon) points."""
    # OSRM uses lon,lat order
    url = (
        f"https://router.project-osrm.org/route/v1/driving/"
        f"{start_lon},{start_lat};{end_lon},{end_lat}"
        f"?overview=full&geometries=geojson"
    )
    req = urllib.request.Request(url, headers={"User-Agent": "simulate-drive/1.0"})
    with urllib.request.urlopen(req, timeout=10) as resp:
        data = json.loads(resp.read())

    if data.get("code") != "Ok" or not data.get("routes"):
        print("ERROR: Could not fetch route from OSRM.")
        print(f"Response: {data}")
        sys.exit(1)

    route = data["routes"][0]
    # GeoJSON coordinates are [lon, lat], flip to (lat, lon)
    coords = [(c[1], c[0]) for c in route["geometry"]["coordinates"]]
    distance = route["distance"]  # meters
    duration = route["duration"]  # seconds

    return coords, distance, duration


def bearing(lat1, lon1, lat2, lon2):
    """Calculate compass bearing from point 1 to point 2 in degrees."""
    lat1, lon1, lat2, lon2 = map(math.radians, [lat1, lon1, lat2, lon2])
    dlon = lon2 - lon1
    x = math.sin(dlon) * math.cos(lat2)
    y = math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dlon)
    return (math.degrees(math.atan2(x, y)) + 360) % 360


def haversine_m(lat1, lon1, lat2, lon2):
    """Distance in meters between two GPS points."""
    R = 6_371_000
    lat1, lon1, lat2, lon2 = map(math.radians, [lat1, lon1, lat2, lon2])
    dlat = lat2 - lat1
    dlon = lon2 - lon1
    a = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


def resample_route(points, target_count):
    """Resample route points to a target count, evenly spaced by distance."""
    # Calculate cumulative distances
    distances = [0.0]
    for i in range(1, len(points)):
        d = haversine_m(points[i - 1][0], points[i - 1][1], points[i][0], points[i][1])
        distances.append(distances[-1] + d)

    total = distances[-1]
    if total == 0:
        return points

    resampled = []
    for i in range(target_count + 1):
        target_dist = (i / target_count) * total
        # Find the segment containing this distance
        for j in range(1, len(distances)):
            if distances[j] >= target_dist:
                seg_len = distances[j] - distances[j - 1]
                if seg_len == 0:
                    t = 0
                else:
                    t = (target_dist - distances[j - 1]) / seg_len
                lat = points[j - 1][0] + t * (points[j][0] - points[j - 1][0])
                lon = points[j - 1][1] + t * (points[j][1] - points[j - 1][1])
                resampled.append((lat, lon))
                break

    return resampled


def set_location(udid, lat, lon):
    """Set simulator location via simctl."""
    subprocess.run(
        ["xcrun", "simctl", "location", udid, "set", f"{lat},{lon}"],
        capture_output=True
    )


def main():
    parser = argparse.ArgumentParser(description="Simulate car driving on iOS Simulator")
    parser.add_argument("--speed", type=float, default=30.0, help="Speed in km/h (default: 30)")
    parser.add_argument("--steps", type=int, default=150, help="Number of GPS points (default: 150)")
    parser.add_argument("--simulator", type=str, default="iPhone 17 Pro", help="Simulator name filter")
    parser.add_argument("--reverse", action="store_true", help="Drive from B to A instead")
    args = parser.parse_args()

    # Route coordinates
    start_lat, start_lon = 40.204227, -8.413054000000001
    end_lat, end_lon = 40.21851072932667, -8.413353909949526

    if args.reverse:
        start_lat, start_lon, end_lat, end_lon = end_lat, end_lon, start_lat, start_lon

    # Find simulator
    udid, name = find_simulator(args.simulator)
    if not udid:
        print(f"ERROR: No simulator matching '{args.simulator}' found.")
        print("Run 'xcrun simctl list devices' to see available simulators.")
        sys.exit(1)

    # Fetch actual road route
    print(f"Fetching route from OSRM...")
    route_points, route_distance, route_duration = fetch_route(
        start_lat, start_lon, end_lat, end_lon
    )
    print(f"Route found: {len(route_points)} raw points, {route_distance:.0f} m")

    # Resample to target step count for smooth movement
    points = resample_route(route_points, args.steps)

    # Timing
    total_distance = route_distance
    speed_ms = args.speed * 1000 / 3600
    total_time = total_distance / speed_ms
    interval = total_time / args.steps

    print()
    print(f"Simulator:  {name} ({udid[:8]}...)")
    print(f"Distance:   {total_distance:.0f} m (road route)")
    print(f"Speed:      {args.speed} km/h")
    print(f"Duration:   {total_time:.1f} s")
    print(f"Interval:   {interval:.2f} s between {args.steps} points")
    print(f"Direction:  {'B → A (reverse)' if args.reverse else 'A → B'}")
    print()
    print("Starting in 2 seconds... (Ctrl+C to stop)")
    time.sleep(2)

    try:
        for i, (lat, lon) in enumerate(points):
            set_location(udid, lat, lon)
            progress = (i / args.steps) * 100
            remaining = (args.steps - i) * interval
            sys.stdout.write(
                f"\r  [{progress:5.1f}%] lat={lat:.6f} lon={lon:.6f} | {remaining:.0f}s remaining"
            )
            sys.stdout.flush()
            if i < len(points) - 1:
                time.sleep(interval)

        print(f"\n\nArrived at destination.")
    except KeyboardInterrupt:
        print(f"\n\nStopped at point {i}/{args.steps}.")
        sys.exit(0)


if __name__ == "__main__":
    main()
