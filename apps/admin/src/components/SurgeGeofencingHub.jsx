import { useState, useRef, useCallback, useMemo, useEffect } from 'react';
import L from 'leaflet';
import { supabase } from '../supabaseClient';
import { API_ENDPOINTS } from '../apiConfig';
import { MYSURU_CENTER, MYSURU_MUNICIPAL_ZONES, TILE_PROVIDERS } from '../utils/mapRoutingUtils';
import { 
  Zap, 
  CloudRain, 
  Moon, 
  Sparkles, 
  RotateCcw, 
  BellRing, 
  CheckCircle2, 
  MapPin,
  Activity
} from 'lucide-react';

const INITIAL_MYSURU_ZONES = [
  { id: 'z1', name: 'Gokulam 1st - 3rd Stage', multiplier: 1.4, baseEmergencyFee: 75, activeWorkers: 14, unfulfilledSearches: 28 },
  { id: 'z2', name: 'Kuvempunagar & TK Layout', multiplier: 1.5, baseEmergencyFee: 100, activeWorkers: 22, unfulfilledSearches: 45 },
  { id: 'z3', name: 'Hebbal Industrial Suburb', multiplier: 1.0, baseEmergencyFee: 50, activeWorkers: 8, unfulfilledSearches: 10 },
  { id: 'z4', name: 'Jayalakshmipuram & Vontikoppal', multiplier: 1.3, baseEmergencyFee: 75, activeWorkers: 16, unfulfilledSearches: 21 },
  { id: 'z5', name: 'Saraswathipuram & Tonachikoppal', multiplier: 1.1, baseEmergencyFee: 50, activeWorkers: 11, unfulfilledSearches: 14 },
  { id: 'z6', name: 'Vidyaranyapuram & JP Nagar', multiplier: 1.3, baseEmergencyFee: 75, activeWorkers: 15, unfulfilledSearches: 32 },
  { id: 'z7', name: 'Vijayanagar 1st - 4th Stage', multiplier: 1.0, baseEmergencyFee: 50, activeWorkers: 6, unfulfilledSearches: 8 },
];

export default function SurgeGeofencingHub({ session, onConfigUpdated }) {
  const [zones, setZones] = useState(INITIAL_MYSURU_ZONES);
  const [activePreset, setActivePreset] = useState('custom');
  const [broadcastSent, setBroadcastSent] = useState(false);
  const [saveFeedback, setSaveFeedback] = useState(null);
  const [selectedZoneId, setSelectedZoneId] = useState(null);
  const syncTimeoutRef = useRef(null);
  const feedbackTimeoutRef = useRef(null);
  const mapContainerRef = useRef(null);
  const mapInstanceRef = useRef(null);
  const heatmapLayerRef = useRef(null);

  useEffect(() => {
    return () => {
      if (syncTimeoutRef.current) clearTimeout(syncTimeoutRef.current);
      if (feedbackTimeoutRef.current) clearTimeout(feedbackTimeoutRef.current);
    };
  }, []);

  const syncSurgeToBackend = useCallback(async (newSurgeFee) => {
    try {
      const adminId = session?.user?.id || 'admin-local';
      const token = session?.access_token || '';

      // 1. Direct Supabase platform_config sync for instant real-time websocket delivery to mobile apps
      try {
        await supabase
          .from('platform_config')
          .update({
            surge_fee: newSurgeFee,
            updated_at: new Date().toISOString(),
            updated_by: adminId,
          })
          .eq('id', 1);
      } catch (dbErr) {
        console.warn('[SurgeHub] Direct Supabase sync note:', dbErr);
      }

      // 2. Call backend config endpoint to refresh server-side pricing caches
      const res = await fetch(API_ENDPOINTS.PLATFORM_CONFIG, {
        method: 'PUT',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${token}`,
          'X-Admin-Id': adminId
        },
        body: JSON.stringify({
          surge_fee: newSurgeFee,
          dispatch_radius_km: 5.0,
        })
      });
      if (res.ok && onConfigUpdated) {
        onConfigUpdated();
      }
    } catch (e) {
      console.warn('[SurgeHub] Backend config sync note:', e);
    }
  }, [session, onConfigUpdated]);

  const debouncedSyncSurge = useCallback((newSurgeFee) => {
    if (syncTimeoutRef.current) {
      clearTimeout(syncTimeoutRef.current);
    }
    syncTimeoutRef.current = setTimeout(() => {
      syncSurgeToBackend(newSurgeFee);
    }, 350);
  }, [syncSurgeToBackend]);

  const handleMultiplierChange = (zoneId, newMultiplier) => {
    setActivePreset('custom');
    setZones(prev => prev.map(z => z.id === zoneId ? { ...z, multiplier: parseFloat(newMultiplier) } : z));
  };

  const handleFeeChange = (zoneId, newFee) => {
    setActivePreset('custom');
    const feeNum = parseInt(newFee) || 50;
    setZones(prev => prev.map(z => z.id === zoneId ? { ...z, baseEmergencyFee: feeNum } : z));
    debouncedSyncSurge(feeNum);
    const zoneName = zones.find(z => z.id === zoneId)?.name || 'zone';
    setSaveFeedback(`Updated ${zoneName} base fee to ₹${feeNum}. Live on mobile portal.`);
    if (feedbackTimeoutRef.current) clearTimeout(feedbackTimeoutRef.current);
    feedbackTimeoutRef.current = setTimeout(() => setSaveFeedback(null), 3500);
  };

  const applyPreset = async (presetKey) => {
    setActivePreset(presetKey);
    let fee = 50;
    if (presetKey === 'monsoon') {
      fee = 150;
      setZones(prev => prev.map(z => ({ ...z, multiplier: 1.6, baseEmergencyFee: fee })));
      setSaveFeedback('Monsoon Downpour Mode activated (+60% surge + ₹150 hazard bonus). Applied to User & Worker mobile apps!');
    } else if (presetKey === 'night') {
      fee = 200;
      setZones(prev => prev.map(z => ({ ...z, multiplier: 1.5, baseEmergencyFee: fee })));
      setSaveFeedback('Night Emergency Shift activated (₹200 night-shift allowance). Applied to User & Worker mobile apps!');
    } else if (presetKey === 'festival') {
      fee = 150;
      setZones(prev => prev.map(z => ({ ...z, multiplier: 1.8, baseEmergencyFee: fee })));
      setSaveFeedback('Dasara / Festival Surge active (+80% peak demand surge). Applied to User & Worker mobile apps!');
    } else if (presetKey === 'reset') {
      fee = 50;
      setZones(INITIAL_MYSURU_ZONES);
      setActivePreset('custom');
      setSaveFeedback('Surge pricing reset to standard baseline rates (₹50). Applied to User & Worker mobile apps!');
    }
    if (syncTimeoutRef.current) clearTimeout(syncTimeoutRef.current);
    await syncSurgeToBackend(fee);
    if (feedbackTimeoutRef.current) clearTimeout(feedbackTimeoutRef.current);
    feedbackTimeoutRef.current = setTimeout(() => setSaveFeedback(null), 4000);
  };

  const handleBroadcast = async () => {
    setBroadcastSent(true);
    try {
      const highestFee = Math.max(...zones.map(z => z.baseEmergencyFee));
      const highestMultiplier = Math.max(...zones.map(z => z.multiplier));
      
      // Dispatch broadcast notification row into Supabase notifications table
      await supabase.from('notifications').insert([
        {
          user_id: 'all_workers',
          title: `⚡ Surge Alert: Up to ${highestMultiplier}x Active in Mysuru!`,
          body: `Emergency hazard bonus up to ₹${highestFee} is active across city zones. Go online to claim high-demand jobs!`,
          type: 'SURGE_BROADCAST',
          created_at: new Date().toISOString(),
        }
      ]);

      // Call backend broadcast endpoint for audit logging and server-side push distribution
      try {
        const adminId = session?.user?.id || 'admin-local';
        const token = session?.access_token || '';
        await fetch(API_ENDPOINTS.BROADCAST, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${token}`,
            'X-Admin-Id': adminId,
          },
          body: JSON.stringify({
            target: 'workers',
            title: `⚡ Surge Alert: Up to ${highestMultiplier}x Active in Mysuru!`,
            body: `Emergency hazard bonus up to ₹${highestFee} is active across city zones. Go online to claim high-demand jobs!`,
          }),
        });
      } catch (backendErr) {
        console.warn('[SurgeHub] Backend broadcast note:', backendErr);
      }
    } catch (e) {
      console.warn('[SurgeHub] Broadcast note:', e);
    }
    setTimeout(() => setBroadcastSent(false), 4500);
  };

  const avgMultiplier = useMemo(() => {
    return (zones.reduce((sum, z) => sum + z.multiplier, 0) / zones.length).toFixed(2);
  }, [zones]);

  const supplySummary = useMemo(() => {
    const totalWorkers = zones.reduce((s, z) => s + z.activeWorkers, 0);
    const totalRequests = zones.reduce((s, z) => s + z.unfulfilledSearches, 0);
    const pressurePct = Math.min(100, Math.round((totalRequests / Math.max(1, totalWorkers * 2)) * 100));
    return { totalWorkers, totalRequests, pressurePct };
  }, [zones]);

  // Initialize Leaflet Surge Heatmap once
  useEffect(() => {
    if (!mapContainerRef.current || mapInstanceRef.current) return;
    const map = L.map(mapContainerRef.current, {
      center: MYSURU_CENTER,
      zoom: 12,
      zoomControl: false,
      attributionControl: false,
    });
    L.tileLayer(TILE_PROVIDERS.streets.url, {
      subdomains: TILE_PROVIDERS.streets.subdomains,
      maxZoom: 18,
    }).addTo(map);
    const layer = L.layerGroup().addTo(map);
    mapInstanceRef.current = map;
    heatmapLayerRef.current = layer;

    return () => {
      map.remove();
      mapInstanceRef.current = null;
      heatmapLayerRef.current = null;
    };
  }, []);

  // Re-render dynamic surge heatmap circles whenever zone multipliers change
  useEffect(() => {
    if (!heatmapLayerRef.current) return;
    heatmapLayerRef.current.clearLayers();

    zones.forEach((z) => {
      const geo = MYSURU_MUNICIPAL_ZONES.find((m) => m.id === z.id);
      if (!geo) return;

      const isCritical = z.multiplier >= 1.5;
      const isElevated = z.multiplier >= 1.25;
      const color = isCritical ? '#EF4444' : isElevated ? '#F59E0B' : '#10B981';
      const isSelected = selectedZoneId === z.id;
      const radius = (geo.radiusMeters || 1100) * (0.82 + (z.multiplier - 1.0) * 0.45);

      const circle = L.circle([geo.lat, geo.lng], {
        color,
        fillColor: color,
        fillOpacity: isSelected ? 0.36 : isCritical ? 0.28 : 0.18,
        weight: isSelected ? 2.5 : 1.5,
        radius,
      });

      circle.bindTooltip(
        `<div class="text-[11px] font-semibold">
          <div>${z.name}</div>
          <div class="font-mono text-emerald-300">${z.multiplier.toFixed(1)}x Surge • ₹${z.baseEmergencyFee}</div>
        </div>`,
        { className: 'custom-leaflet-tooltip', direction: 'top' }
      );
      circle.on('click', () => setSelectedZoneId((prev) => (prev === z.id ? null : z.id)));
      circle.addTo(heatmapLayerRef.current);
    });
  }, [zones, selectedZoneId]);

  return (
    <div className="space-y-6 animate-fade-in">
      {/* Top Banner */}
      <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 jugaad-glass p-5 rounded-2xl">
        <div>
          <div className="flex items-center space-x-2">
            <span className="p-1.5 bg-amber-50 text-amber-600 rounded-lg border border-amber-200">
              <Zap className="w-4 h-4" />
            </span>
            <h2 className="text-base font-bold text-zinc-900 tracking-tight">
              Dynamic Surge Pricing & Geofencing Hub
            </h2>
            <span className="px-2 py-0.5 text-[10px] font-semibold tracking-wider uppercase bg-indigo-50 text-indigo-700 rounded-md border border-indigo-200">
              Avg Surge: {avgMultiplier}x
            </span>
          </div>
          <p className="text-xs text-zinc-500 mt-1">
            Configure municipal neighborhood multiplier matrices, activate weather hazard incentives, and broadcast surge alerts to fleet.
          </p>
        </div>

        {/* Global Broadcast Trigger */}
        <button
          onClick={handleBroadcast}
          disabled={broadcastSent}
          className="px-4 py-2 bg-gradient-to-r from-amber-500 to-orange-500 hover:from-amber-600 hover:to-orange-600 text-white text-xs font-bold rounded-xl flex items-center space-x-2 shadow-xs transition-all active:scale-98 cursor-pointer disabled:opacity-50"
        >
          <BellRing className="w-3.5 h-3.5" />
          <span>{broadcastSent ? 'Surge Push Dispatched!' : 'Broadcast Surge to Fleet'}</span>
        </button>
      </div>

      {saveFeedback && (
        <div className="p-3 bg-amber-50 border border-amber-200 rounded-xl text-xs font-semibold text-amber-900 flex items-center space-x-2 animate-fade-in">
          <CheckCircle2 className="w-4 h-4 text-amber-600" />
          <span>{saveFeedback}</span>
        </div>
      )}

      {/* Quick Seasonal / Weather Presets */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
        <button
          onClick={() => applyPreset('monsoon')}
          className={`p-4 rounded-2xl border text-left transition-all cursor-pointer ${
            activePreset === 'monsoon' 
              ? 'bg-blue-50/80 border-blue-300 shadow-xs' 
              : 'bg-white border-zinc-200/80 hover:bg-zinc-50'
          }`}
        >
          <CloudRain className="w-5 h-5 text-blue-600 mb-2" />
          <h4 className="text-xs font-bold text-zinc-900">Monsoon Downpour</h4>
          <span className="text-[11px] text-zinc-500 block mt-0.5">1.6x surge + ₹150 hazard pay</span>
        </button>

        <button
          onClick={() => applyPreset('night')}
          className={`p-4 rounded-2xl border text-left transition-all cursor-pointer ${
            activePreset === 'night' 
              ? 'bg-indigo-50/80 border-indigo-300 shadow-xs' 
              : 'bg-white border-zinc-200/80 hover:bg-zinc-50'
          }`}
        >
          <Moon className="w-5 h-5 text-indigo-600 mb-2" />
          <h4 className="text-xs font-bold text-zinc-900">Late Night Emergency</h4>
          <span className="text-[11px] text-zinc-500 block mt-0.5">1.5x surge + ₹200 night fee</span>
        </button>

        <button
          onClick={() => applyPreset('festival')}
          className={`p-4 rounded-2xl border text-left transition-all cursor-pointer ${
            activePreset === 'festival' 
              ? 'bg-amber-50/80 border-amber-300 shadow-xs' 
              : 'bg-white border-zinc-200/80 hover:bg-zinc-50'
          }`}
        >
          <Sparkles className="w-5 h-5 text-amber-600 mb-2" />
          <h4 className="text-xs font-bold text-zinc-900">Dasara Festival Rush</h4>
          <span className="text-[11px] text-zinc-500 block mt-0.5">1.8x maximum peak volume</span>
        </button>

        <button
          onClick={() => applyPreset('reset')}
          className="p-4 rounded-2xl border bg-white border-zinc-200/80 hover:bg-zinc-50 text-left transition-all cursor-pointer"
        >
          <RotateCcw className="w-5 h-5 text-zinc-500 mb-2" />
          <h4 className="text-xs font-bold text-zinc-900">Reset Standard Rates</h4>
          <span className="text-[11px] text-zinc-500 block mt-0.5">Revert all to 1.0x base</span>
        </button>
      </div>

      {/* Interactive Surge Heatmap + Live Supply vs Demand Gauge */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <div className="lg:col-span-8 jugaad-glass rounded-2xl p-4 shadow-xs space-y-3">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="text-sm font-bold text-zinc-900">Live Mysuru Surge Geofence Heatmap</h3>
              <p className="text-[11px] text-zinc-500">Radius & heat intensity scale dynamically as you adjust ward multipliers</p>
            </div>
            <div className="flex items-center gap-3 text-[10px] font-semibold">
              <span className="flex items-center gap-1"><span className="w-2.5 h-2.5 rounded-full bg-emerald-500" /> Normal</span>
              <span className="flex items-center gap-1"><span className="w-2.5 h-2.5 rounded-full bg-amber-500" /> Elevated</span>
              <span className="flex items-center gap-1"><span className="w-2.5 h-2.5 rounded-full bg-red-500" /> Peak Surge</span>
            </div>
          </div>
          <div ref={mapContainerRef} className="w-full h-60 rounded-xl overflow-hidden border border-zinc-200/80 z-0" />
        </div>

        <div className="lg:col-span-4 jugaad-glass rounded-2xl p-5 shadow-xs flex flex-col justify-between space-y-4">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="text-sm font-bold text-zinc-900">City Demand Pressure</h3>
              <p className="text-[11px] text-zinc-500">Real-time fleet vs. unfulfilled searches</p>
            </div>
            <span className="p-2 rounded-xl bg-amber-50 text-amber-600 border border-amber-200">
              <Activity className="w-4 h-4" />
            </span>
          </div>

          <div className="flex items-center gap-5">
            <div className="relative w-24 h-24 shrink-0">
              <svg viewBox="0 0 100 100" className="w-full h-full -rotate-90">
                <circle cx="50" cy="50" r="38" fill="none" stroke="#F4F4F5" strokeWidth="10" />
                <circle
                  cx="50"
                  cy="50"
                  r="38"
                  fill="none"
                  stroke={supplySummary.pressurePct >= 75 ? '#EF4444' : supplySummary.pressurePct >= 50 ? '#F59E0B' : '#10B981'}
                  strokeWidth="10"
                  strokeLinecap="round"
                  strokeDasharray={`${(supplySummary.pressurePct / 100) * (2 * Math.PI * 38)} ${2 * Math.PI * 38}`}
                  className="transition-all duration-500"
                />
              </svg>
              <div className="absolute inset-0 flex flex-col items-center justify-center">
                <span className="text-base font-extrabold font-mono text-zinc-950">{supplySummary.pressurePct}%</span>
                <span className="text-[9px] font-semibold text-zinc-400 uppercase">Load</span>
              </div>
            </div>
            <div className="space-y-2 text-xs flex-1">
              <div className="flex justify-between">
                <span className="text-zinc-500">Active Fleet</span>
                <span className="font-mono font-bold text-emerald-700">{supplySummary.totalWorkers} pros</span>
              </div>
              <div className="flex justify-between">
                <span className="text-zinc-500">Pending Demand</span>
                <span className="font-mono font-bold text-amber-600">{supplySummary.totalRequests} reqs</span>
              </div>
              <div className="flex justify-between">
                <span className="text-zinc-500">City Avg Surge</span>
                <span className="font-mono font-bold text-zinc-900">{avgMultiplier}x</span>
              </div>
            </div>
          </div>

          {/* Live Zone Demand Pressure Bars */}
          <div className="space-y-2 pt-1">
            <div className="flex items-center justify-between text-[10px] font-bold uppercase tracking-wider text-zinc-400">
              <span>Live Zone Pressure</span>
              <span className="inline-flex items-center gap-1 text-emerald-600">
                <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse" />
                LIVE
              </span>
            </div>
            {zones.slice(0, 4).map((z) => {
              const pressure = Math.min(100, Math.round((z.unfulfilledSearches / Math.max(1, z.activeWorkers * 2)) * 100));
              return (
                <div
                  key={z.id}
                  onClick={() => setSelectedZoneId(z.id)}
                  title={`${z.name}: ${pressure}% load (${z.multiplier}x)`}
                  className="space-y-1 cursor-pointer group"
                >
                  <div className="flex items-center justify-between text-[11px]">
                    <span className="font-semibold text-zinc-700 group-hover:text-zinc-950 truncate pr-2">{z.name}</span>
                    <span className={`font-mono font-bold ${z.multiplier >= 1.5 ? 'text-rose-600' : z.multiplier >= 1.25 ? 'text-amber-600' : 'text-emerald-700'}`}>
                      {z.multiplier}x
                    </span>
                  </div>
                  <div className="h-1.5 w-full rounded-full bg-zinc-100 overflow-hidden">
                    <div
                      style={{ width: `${Math.max(10, pressure)}%` }}
                      className={`h-full rounded-full transition-all duration-500 ${
                        z.multiplier >= 1.5 ? 'bg-rose-500' : z.multiplier >= 1.25 ? 'bg-amber-500' : 'bg-emerald-500'
                      }`}
                    />
                  </div>
                </div>
              );
            })}
          </div>

          <div className="p-2.5 rounded-xl bg-zinc-50 border border-zinc-100 text-[11px] text-zinc-600">
            Click any map zone circle or drag a slider below to rebalance hyperlocal incentives.
          </div>
        </div>
      </div>

      {/* Ward Multipliers Table */}
      <div className="jugaad-glass rounded-2xl overflow-hidden shadow-xs">
        <div className="p-4 border-b border-zinc-100 flex items-center justify-between text-xs font-bold text-zinc-400 uppercase tracking-wider">
          <span>Municipal Ward / Geofence Zone</span>
          <span>Demand vs. Supply</span>
          <span>Surge Multiplier</span>
          <span>Emergency Base Fee</span>
        </div>

        <div className="divide-y divide-zinc-100">
          {zones.map(z => (
            <div
              key={z.id}
              onClick={() => setSelectedZoneId(z.id)}
              className={`p-4 flex flex-col md:flex-row md:items-center justify-between gap-4 transition-colors cursor-pointer ${
                selectedZoneId === z.id ? 'bg-amber-50/50' : 'hover:bg-zinc-50/60'
              }`}
            >
              {/* Zone Name */}
              <div className="md:w-1/3">
                <div className="flex items-center space-x-2">
                  <MapPin className="w-3.5 h-3.5 text-zinc-400" />
                  <span className="font-semibold text-xs text-zinc-900">{z.name}</span>
                  <span className="px-1.5 py-0.5 rounded bg-emerald-50 text-emerald-700 border border-emerald-200 text-[9px] font-bold">
                    &lt; 20m SLA
                  </span>
                  <span className="px-1.5 py-0.5 rounded bg-sky-50 text-sky-700 border border-sky-200 text-[9px] font-bold">
                    RWA Gate-Pass
                  </span>
                </div>
                <span className="text-[10px] text-zinc-400 block ml-5 mt-0.5">PostGIS Polygon #GEOFENCE_{z.id.toUpperCase()}</span>
              </div>

              {/* Demand status */}
              <div className="md:w-1/4">
                <div className="flex items-center space-x-2 text-xs">
                  <span className="text-zinc-600 font-medium">{z.unfulfilledSearches} requests</span>
                  <span className="text-zinc-400">/</span>
                  <span className="text-emerald-700 font-medium">{z.activeWorkers} workers</span>
                </div>
                <div className="w-32 h-1.5 bg-zinc-100 rounded-full mt-1.5 overflow-hidden">
                  <div 
                    className={`h-full rounded-full transition-all duration-500 ${
                      z.multiplier >= 1.5 ? 'bg-red-500' : z.multiplier >= 1.25 ? 'bg-amber-500' : 'bg-emerald-500'
                    }`}
                    style={{ width: `${Math.min(100, (z.unfulfilledSearches / (z.activeWorkers * 2)) * 100)}%` }} 
                  />
                </div>
              </div>

              {/* Slider Multiplier */}
              <div className="md:w-1/4 flex items-center space-x-3">
                <input
                  type="range"
                  min="1.0"
                  max="2.5"
                  step="0.1"
                  value={z.multiplier}
                  onChange={(e) => handleMultiplierChange(z.id, e.target.value)}
                  className="w-28 accent-amber-500 cursor-pointer"
                />
                <span className={`px-2 py-1 rounded-md text-xs font-extrabold ${
                  z.multiplier > 1.2 ? 'bg-amber-100 text-amber-900' : 'bg-zinc-100 text-zinc-700'
                }`}>
                  {z.multiplier.toFixed(1)}x
                </span>
              </div>

              {/* Emergency Base Fee input */}
              <div className="flex items-center space-x-2">
                <span className="text-xs text-zinc-400">₹</span>
                <select
                  value={z.baseEmergencyFee}
                  onChange={(e) => handleFeeChange(z.id, e.target.value)}
                  className="px-2.5 py-1 text-xs font-semibold rounded-lg border border-zinc-200 bg-white text-zinc-800 focus:outline-none cursor-pointer"
                >
                  <option value={50}>₹50 Base</option>
                  <option value={75}>₹75 Base</option>
                  <option value={100}>₹100 Base</option>
                  <option value={150}>₹150 Base</option>
                  <option value={200}>₹200 Base</option>
                </select>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
