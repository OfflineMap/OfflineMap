#!/usr/bin/env python3
import json
import math
import io
import sqlite3
import struct
import subprocess
import sys
import zlib
from pathlib import Path

try:
    from PIL import Image, ImageDraw
except ImportError:
    Image = None
    ImageDraw = None


PBF_PATH = Path("/Users/tndk/Downloads/south-korea-260708.osm.pbf")
WORK_DIR = Path("/private/tmp/relink_osm_tiles_v2")
OUTPUT_PATH = Path("assets/maps/demo.mbtiles")
TILE_SIZE = 256
RENDER_SCALE = 2
KOREA_BBOX = (124.0, 33.0, 132.0, 39.5)
DAEGU_BBOX = (128.30, 35.55, 128.90, 36.10)
DAEGU_CENTER = (128.6014, 35.8714)


def run(command):
    subprocess.run(command, check=True)


def lon_lat_to_world(lon, lat, zoom):
    lat = max(min(lat, 85.05112878), -85.05112878)
    sin_lat = math.sin(math.radians(lat))
    size = TILE_SIZE * (2**zoom)
    x = (lon + 180.0) / 360.0 * size
    y = (0.5 - math.log((1 + sin_lat) / (1 - sin_lat)) / (4 * math.pi)) * size
    return x, y


def lon_lat_to_tile(lon, lat, zoom):
    x, y = lon_lat_to_world(lon, lat, zoom)
    return int(x // TILE_SIZE), int(y // TILE_SIZE)


def tile_bounds(x, y, zoom):
    n = 2.0**zoom
    west = x / n * 360.0 - 180.0
    east = (x + 1) / n * 360.0 - 180.0
    north = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * y / n))))
    south = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * (y + 1) / n))))
    return west, south, east, north


def tile_specs_for_bbox(bbox, zooms):
    west, south, east, north = bbox
    specs = []
    for zoom in zooms:
        min_x, max_y = lon_lat_to_tile(west, south, zoom)
        max_x, min_y = lon_lat_to_tile(east, north, zoom)
        for x in range(min_x, max_x + 1):
            for y in range(min_y, max_y + 1):
                specs.append((zoom, x, y))
    return specs


def png_chunk(kind, payload):
    return (
        struct.pack(">I", len(payload))
        + kind
        + payload
        + struct.pack(">I", zlib.crc32(kind + payload) & 0xFFFFFFFF)
    )


def encode_png_rgb(width, height, pixels):
    rows = []
    for y in range(height):
        start = y * width * 3
        rows.append(b"\x00" + bytes(pixels[start : start + width * 3]))
    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + png_chunk(b"IHDR", header)
        + png_chunk(b"IDAT", zlib.compress(b"".join(rows), 5))
        + png_chunk(b"IEND", b"")
    )


class Canvas:
    def __init__(self, color=(238, 240, 233)):
        self.use_pillow = Image is not None and ImageDraw is not None
        if self.use_pillow:
            size = TILE_SIZE * RENDER_SCALE
            self.image = Image.new("RGB", (size, size), color)
            self.draw = ImageDraw.Draw(self.image)
        else:
            self.pixels = list(color) * (TILE_SIZE * TILE_SIZE)

    def _scaled_points(self, points):
        return [
            (int(round(x * RENDER_SCALE)), int(round(y * RENDER_SCALE)))
            for x, y in points
        ]

    def set_pixel(self, x, y, color):
        if 0 <= x < TILE_SIZE and 0 <= y < TILE_SIZE:
            offset = (y * TILE_SIZE + x) * 3
            self.pixels[offset : offset + 3] = color

    def draw_line(self, points, width, color):
        if len(points) < 2:
            return
        if self.use_pillow:
            self.draw.line(
                self._scaled_points(points),
                fill=color,
                width=max(1, int(round(width * RENDER_SCALE))),
                joint="curve",
            )
            return

        brush = max(1, int(width))
        half = brush // 2
        for (x1, y1), (x2, y2) in zip(points, points[1:]):
            distance = max(abs(x2 - x1), abs(y2 - y1), 1)
            steps = int(distance)
            for i in range(steps + 1):
                t = i / steps
                x = int(x1 + (x2 - x1) * t)
                y = int(y1 + (y2 - y1) * t)
                for yy in range(y - half, y - half + brush):
                    for xx in range(x - half, x - half + brush):
                        self.set_pixel(xx, yy, color)

    def fill_polygon(self, points, color):
        if len(points) < 3:
            return
        if self.use_pillow:
            self.draw.polygon(self._scaled_points(points), fill=color)
            return

        min_y = max(0, int(min(y for _, y in points)))
        max_y = min(TILE_SIZE - 1, int(max(y for _, y in points)))
        for y in range(min_y, max_y + 1):
            intersections = []
            scan_y = y + 0.5
            for index, (x1, y1) in enumerate(points):
                x2, y2 = points[(index + 1) % len(points)]
                if y1 == y2:
                    continue
                if (y1 <= scan_y < y2) or (y2 <= scan_y < y1):
                    intersections.append(x1 + (scan_y - y1) / (y2 - y1) * (x2 - x1))
            intersections.sort()
            for index in range(0, len(intersections) - 1, 2):
                start = max(0, int(math.ceil(intersections[index])))
                end = min(TILE_SIZE - 1, int(math.floor(intersections[index + 1])))
                for x in range(start, end + 1):
                    self.set_pixel(x, y, color)

    def to_png(self):
        if self.use_pillow:
            image = self.image.resize((TILE_SIZE, TILE_SIZE), Image.Resampling.LANCZOS)
            output = io.BytesIO()
            image.save(output, format="PNG", optimize=True)
            return output.getvalue()
        return encode_png_rgb(TILE_SIZE, TILE_SIZE, self.pixels)


def make_geojsons():
    WORK_DIR.mkdir(parents=True, exist_ok=True)
    korea_extract = WORK_DIR / "korea_extract.osm.pbf"
    korea_filtered = WORK_DIR / "korea_roads_filtered.osm.pbf"
    korea_geojson = WORK_DIR / "korea_roads_filtered.geojson"
    daegu_extract = WORK_DIR / "daegu_extract.osm.pbf"
    daegu_filtered = WORK_DIR / "daegu_filtered.osm.pbf"
    daegu_geojson = WORK_DIR / "daegu_filtered.geojson"

    if not korea_geojson.exists():
        run([
            "osmium",
            "extract",
            "--bbox",
            ",".join(map(str, KOREA_BBOX)),
            "--set-bounds",
            "-O",
            "-o",
            str(korea_extract),
            str(PBF_PATH),
        ])
        run([
            "osmium",
            "tags-filter",
            "-O",
            "-o",
            str(korea_filtered),
            str(korea_extract),
            "w/highway=motorway,trunk,primary",
            "w/waterway=river,canal",
        ])
        run(["osmium", "export", "-O", "-o", str(korea_geojson), str(korea_filtered)])

    if not daegu_geojson.exists():
        run([
            "osmium",
            "extract",
            "--bbox",
            ",".join(map(str, DAEGU_BBOX)),
            "--set-bounds",
            "-O",
            "-o",
            str(daegu_extract),
            str(PBF_PATH),
        ])
        run([
            "osmium",
            "tags-filter",
            "-O",
            "-o",
            str(daegu_filtered),
            str(daegu_extract),
            "w/highway",
            "w/waterway",
            "a/natural=water,wood",
            "a/landuse=residential,commercial,retail,industrial,forest,grass,meadow",
            "a/leisure=park,garden",
            "a/building",
        ])
        run(["osmium", "export", "-O", "-o", str(daegu_geojson), str(daegu_filtered)])

    return korea_geojson, daegu_geojson


def iter_parts(geometry):
    kind = geometry.get("type")
    coords = geometry.get("coordinates") or []
    if kind == "LineString":
        yield False, coords
    elif kind == "Polygon":
        for ring in coords:
            yield True, ring
    elif kind == "MultiLineString":
        for line in coords:
            yield False, line
    elif kind == "MultiPolygon":
        for polygon in coords:
            for ring in polygon:
                yield True, ring


def feature_kind(properties):
    if "building" in properties:
        return "building"
    if properties.get("natural") == "water" or properties.get("waterway"):
        return "water"
    if properties.get("natural") == "wood" or properties.get("landuse") in {"forest", "grass", "meadow"}:
        return "green"
    if properties.get("leisure") in {"park", "garden"}:
        return "green"
    if properties.get("landuse") in {"residential", "commercial", "retail", "industrial"}:
        return "land"
    if properties.get("highway"):
        return "road"
    return "other"


def visible_at(kind, properties, zoom):
    highway = properties.get("highway")
    if zoom <= 8:
        return highway in {"motorway", "trunk", "primary"} or properties.get("waterway") in {"river", "canal"}
    if zoom <= 10:
        return kind in {"road", "water"}
    if zoom <= 14:
        return kind in {"road", "water", "green", "land"}
    return kind in {"road", "water", "green", "land", "building"}


def road_style(properties, zoom):
    highway = properties.get("highway")
    if properties.get("waterway"):
        return 3, (104, 174, 198), None
    if highway in {"motorway", "trunk"}:
        return max(3, zoom - 8), (244, 198, 89), (205, 153, 48)
    if highway in {"primary", "secondary"}:
        return max(2, zoom - 9), (255, 226, 142), (208, 181, 112)
    if highway in {"tertiary", "unclassified"}:
        return max(2, zoom - 11), (255, 255, 247), (202, 204, 196)
    if highway in {"residential", "living_street", "service"}:
        return max(1, zoom - 12), (255, 255, 255), (210, 213, 205)
    if highway:
        return 1, (245, 245, 238), None
    return 1, (190, 190, 190), None


def load_features(path, zooms, specs):
    wanted = {spec: [] for spec in specs}
    specs_by_zoom = {}
    for spec in specs:
        specs_by_zoom.setdefault(spec[0], set()).add(spec)

    with path.open() as file:
        data = json.load(file)

    for index, feature in enumerate(data["features"], start=1):
        if index % 25000 == 0:
            print(f"indexed {path.name}: {index}/{len(data['features'])}", flush=True)
        geometry = feature.get("geometry") or {}
        properties = feature.get("properties") or {}
        kind = feature_kind(properties)
        if kind == "other":
            continue
        parts = []
        lon_values = []
        lat_values = []
        for is_area, coords in iter_parts(geometry):
            clean = [(float(lon), float(lat)) for lon, lat, *_ in coords]
            if len(clean) >= 2:
                parts.append((is_area, clean))
                lon_values.extend(lon for lon, _ in clean)
                lat_values.extend(lat for _, lat in clean)
        if not parts:
            continue
        min_lon, max_lon = min(lon_values), max(lon_values)
        min_lat, max_lat = min(lat_values), max(lat_values)
        for zoom in zooms:
            if not visible_at(kind, properties, zoom):
                continue
            min_x, max_y = lon_lat_to_tile(min_lon, min_lat, zoom)
            max_x, min_y = lon_lat_to_tile(max_lon, max_lat, zoom)
            zoom_specs = specs_by_zoom.get(zoom, set())
            for x in range(min_x, max_x + 1):
                for y in range(min_y, max_y + 1):
                    spec = (zoom, x, y)
                    if spec in zoom_specs:
                        wanted[spec].append((kind, properties, parts))
    return wanted


def project_part(part, tile_x, tile_y, zoom):
    origin_x = tile_x * TILE_SIZE
    origin_y = tile_y * TILE_SIZE
    points = []
    for lon, lat in part:
        world_x, world_y = lon_lat_to_world(lon, lat, zoom)
        points.append((world_x - origin_x, world_y - origin_y))
    return points


def draw_tile(features, tile_x, tile_y, zoom):
    canvas = Canvas()
    areas = []
    lines = []
    for kind, properties, parts in features:
        for is_area, part in parts:
            points = project_part(part, tile_x, tile_y, zoom)
            if is_area and kind in {"green", "water", "land", "building"} and len(points) >= 3:
                areas.append((kind, points))
            elif kind in {"road", "water"}:
                lines.append((kind, properties, points))

    area_colors = {
        "land": (225, 229, 220),
        "green": (199, 225, 188),
        "water": (123, 184, 211),
        "building": (194, 193, 187),
    }
    for kind, points in areas:
        canvas.fill_polygon(points, area_colors[kind])

    for _, properties, points in lines:
        width, _, casing = road_style(properties, zoom)
        if casing:
            canvas.draw_line(points, width + 2, casing)
    for _, properties, points in lines:
        width, color, _ = road_style(properties, zoom)
        canvas.draw_line(points, width, color)

    return canvas.to_png()


def write_mbtiles(output_path, specs, indexed_features):
    if output_path.exists():
        output_path.unlink()
    output_path.parent.mkdir(parents=True, exist_ok=True)
    connection = sqlite3.connect(output_path)
    try:
        connection.execute("create table metadata (name text, value text)")
        connection.execute(
            "create table tiles (zoom_level integer, tile_column integer, tile_row integer, tile_data blob)"
        )
        connection.execute("create unique index tile_index on tiles (zoom_level, tile_column, tile_row)")
        metadata = {
            "name": "relink korea daegu offline map",
            "type": "baselayer",
            "version": "1",
            "description": "Korea low zoom and Daegu high zoom raster tiles rendered from Geofabrik OpenStreetMap PBF.",
            "format": "png",
            "minzoom": "6",
            "maxzoom": "16",
            "center": f"{DAEGU_CENTER[0]},{DAEGU_CENTER[1]},14",
            "bounds": ",".join(map(str, KOREA_BBOX)),
            "attribution": "Map data © OpenStreetMap contributors",
        }
        connection.executemany("insert into metadata (name, value) values (?, ?)", metadata.items())
        for index, (zoom, x, y) in enumerate(specs, start=1):
            png = draw_tile(indexed_features.get((zoom, x, y), []), x, y, zoom)
            tms_y = (2**zoom - 1) - y
            connection.execute(
                "insert into tiles (zoom_level, tile_column, tile_row, tile_data) values (?, ?, ?, ?)",
                (zoom, x, tms_y, png),
            )
            if index % 200 == 0:
                print(f"rendered {index}/{len(specs)} tiles", flush=True)
        connection.commit()
    finally:
        connection.close()


def main():
    if not PBF_PATH.exists():
        raise FileNotFoundError(PBF_PATH)
    project_root = Path(__file__).resolve().parents[1]
    output_path = project_root / OUTPUT_PATH

    korea_geojson, daegu_geojson = make_geojsons()
    korea_specs = tile_specs_for_bbox(KOREA_BBOX, range(6, 11))
    daegu_specs = tile_specs_for_bbox(DAEGU_BBOX, range(11, 17))
    specs = sorted(set(korea_specs + daegu_specs))
    print(f"korea low zoom tiles: {len(korea_specs)}")
    print(f"daegu high zoom tiles: {len(daegu_specs)}")

    indexed = {}
    indexed.update(load_features(korea_geojson, range(6, 11), set(korea_specs)))
    indexed.update(load_features(daegu_geojson, range(11, 17), set(daegu_specs)))
    write_mbtiles(output_path, specs, indexed)
    print(f"wrote {output_path}")


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(exc, file=sys.stderr)
        sys.exit(1)
