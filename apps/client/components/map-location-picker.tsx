'use client';

import { PointerEvent as ReactPointerEvent, useEffect, useMemo, useRef, useState } from 'react';
import { LocateFixed, Minus, Plus } from 'lucide-react';

type Coordinates = { latitude: number; longitude: number };
type MapPoint = { x: number; y: number };
const TILE_SIZE = 256;
const DEFAULT_CENTER = { latitude: 9.09, longitude: 36.55 };

function project({ latitude, longitude }: Coordinates, zoom: number): MapPoint {
  const worldSize = TILE_SIZE * 2 ** zoom;
  const latitudeRad = Math.max(-85.0511, Math.min(85.0511, latitude)) * Math.PI / 180;
  return {
    x: (longitude + 180) / 360 * worldSize,
    y: (1 - Math.asinh(Math.tan(latitudeRad)) / Math.PI) / 2 * worldSize,
  };
}

function unproject({ x, y }: MapPoint, zoom: number): Coordinates {
  const worldSize = TILE_SIZE * 2 ** zoom;
  return {
    longitude: x / worldSize * 360 - 180,
    latitude: Math.atan(Math.sinh(Math.PI * (1 - 2 * y / worldSize))) * 180 / Math.PI,
  };
}

export function MapLocationPicker({ value, onChange }: { value: Coordinates | null; onChange: (value: Coordinates) => void }) {
  const mapRef = useRef<HTMLDivElement>(null);
  const dragRef = useRef<{ x: number; y: number; center: Coordinates; moved: boolean } | null>(null);
  const [center, setCenter] = useState<Coordinates>(value || DEFAULT_CENTER);
  const [zoom, setZoom] = useState(14);
  const [size, setSize] = useState({ width: 640, height: 300 });
  const [locating, setLocating] = useState(false);

  useEffect(() => {
    if (value) setCenter(value);
  }, [value?.latitude, value?.longitude]);

  useEffect(() => {
    const element = mapRef.current;
    if (!element) return;
    const observer = new ResizeObserver(([entry]) => setSize({ width: entry.contentRect.width, height: entry.contentRect.height }));
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  const layout = useMemo(() => {
    const centerPixel = project(center, zoom);
    const left = centerPixel.x - size.width / 2;
    const top = centerPixel.y - size.height / 2;
    const minTileX = Math.floor(left / TILE_SIZE) - 1;
    const maxTileX = Math.floor((left + size.width) / TILE_SIZE) + 1;
    const minTileY = Math.floor(top / TILE_SIZE) - 1;
    const maxTileY = Math.floor((top + size.height) / TILE_SIZE) + 1;
    const worldTiles = 2 ** zoom;
    const tiles: Array<{ key: string; src: string; left: number; top: number }> = [];
    for (let tileX = minTileX; tileX <= maxTileX; tileX++) {
      for (let tileY = minTileY; tileY <= maxTileY; tileY++) {
        if (tileY < 0 || tileY >= worldTiles) continue;
        const wrappedX = ((tileX % worldTiles) + worldTiles) % worldTiles;
        tiles.push({
          key: `${zoom}-${tileX}-${tileY}`,
          src: `https://tile.openstreetmap.org/${zoom}/${wrappedX}/${tileY}.png`,
          left: tileX * TILE_SIZE - left,
          top: tileY * TILE_SIZE - top,
        });
      }
    }
    const pin = value ? project(value, zoom) : null;
    return {
      tiles,
      pin: pin ? { left: pin.x - left, top: pin.y - top } : null,
    };
  }, [center, zoom, size, value]);

  function handlePointerDown(event: ReactPointerEvent<HTMLDivElement>) {
    if (event.button !== 0) return;
    event.currentTarget.setPointerCapture(event.pointerId);
    dragRef.current = { x: event.clientX, y: event.clientY, center, moved: false };
  }

  function handlePointerMove(event: ReactPointerEvent<HTMLDivElement>) {
    const drag = dragRef.current;
    if (!drag) return;
    const dx = event.clientX - drag.x;
    const dy = event.clientY - drag.y;
    if (Math.abs(dx) + Math.abs(dy) > 4) drag.moved = true;
    if (!drag.moved) return;
    const centerPx = project(drag.center, zoom);
    setCenter(unproject({ x: centerPx.x - dx, y: centerPx.y - dy }, zoom));
  }

  function handlePointerUp(event: ReactPointerEvent<HTMLDivElement>) {
    const drag = dragRef.current;
    if (!drag) return;
    if (!drag.moved && mapRef.current) {
      const bounds = mapRef.current.getBoundingClientRect();
      const centerPx = project(center, zoom);
      const selected = unproject({
        x: centerPx.x - size.width / 2 + event.clientX - bounds.left,
        y: centerPx.y - size.height / 2 + event.clientY - bounds.top,
      }, zoom);
      onChange(selected);
    }
    dragRef.current = null;
  }

  function locateMe() {
    if (!navigator.geolocation) return;
    setLocating(true);
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        const position = { latitude: coords.latitude, longitude: coords.longitude };
        setCenter(position);
        onChange(position);
        setZoom(16);
        setLocating(false);
      },
      () => setLocating(false),
      { enableHighAccuracy: true, timeout: 12000 },
    );
  }

  return <div className="map-picker-wrap">
    <div
      className="map-picker"
      ref={mapRef}
      role="application"
      aria-label="Map location picker. Click to select a location or drag to move the map."
      onPointerDown={handlePointerDown}
      onPointerMove={handlePointerMove}
      onPointerUp={handlePointerUp}
      onPointerCancel={() => { dragRef.current = null; }}
    >
      {layout.tiles.map((tile) => <img key={tile.key} className="map-tile" src={tile.src} alt="" draggable={false} style={{ left: tile.left, top: tile.top }} />)}
      {layout.pin && <span className="map-pin" style={{ left: layout.pin.left, top: layout.pin.top }} aria-hidden="true"><i /></span>}
      <div className="map-controls" onPointerDown={(event) => event.stopPropagation()}>
        <button type="button" aria-label="Zoom in" onClick={() => setZoom((current) => Math.min(19, current + 1))}><Plus size={19} /></button>
        <button type="button" aria-label="Zoom out" onClick={() => setZoom((current) => Math.max(3, current - 1))}><Minus size={19} /></button>
        <button type="button" aria-label="Use my current location" onClick={locateMe} disabled={locating}><LocateFixed size={19} /></button>
      </div>
      <span className="map-attribution">© <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noreferrer">OpenStreetMap contributors</a></span>
    </div>
    <p className="map-hint">Click the map to place your business pin. Drag to explore. {value ? `Selected: ${value.latitude.toFixed(6)}, ${value.longitude.toFixed(6)}` : 'The map opens near Nekemte.'}</p>
  </div>;
}
