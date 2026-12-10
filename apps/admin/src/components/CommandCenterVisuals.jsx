import React, { useMemo, useState } from 'react';
import { Activity, Flame, MapPin, TrendingUp, Zap } from 'lucide-react';

/**
 * Lightweight animated SVG sparkline for KPI cards.
 */
export function MiniSparkline({ points = [12, 18, 15, 22, 19, 27, 32], color = '#10b981', id = 'spark' }) {
  const width = 92;
  const height = 28;
  const min = Math.min(...points);
  const max = Math.max(...points);
  const span = max - min || 1;

  const coords = points.map((val, idx) => {
    const x = (idx / (points.length - 1)) * width;
    const y = height - 3 - ((val - min) / span) * (height - 6);
    return `${x.toFixed(1)},${y.toFixed(1)}`;
  });

  const linePath = `M ${coords.join(' L ')}`;
  const areaPath = `${linePath} L ${width},${height} L 0,${height} Z`;

  return (
    <svg width={width} height={height} viewBox={`0 0 ${width} ${height}`} className="overflow-visible">
      <defs>
        <linearGradient id={`grad-${id}`} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor={color} stopOpacity="0.28" />
          <stop offset="100%" stopColor={color} stopOpacity="0.0" />
        </linearGradient>
      </defs>
      <path d={areaPath} fill={`url(#grad-${id})`} />
      <path
        d={linePath}
        fill="none"
        stroke={color}
        strokeWidth="2"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <circle
        cx={coords[coords.length - 1].split(',')[0]}
        cy={coords[coords.length - 1].split(',')[1]}
        r="3"
        fill={color}
      />
    </svg>
  );
}

/**
 * Command-center visualizations:
 * 1. Bengaluru & Mysuru Zone Demand vs. Supply Pulse
 * 2. Live Activity Event Stream
 * 3. Horizontal Dispatch Funnel Bar
 * 4. Interactive Category Share Donut Chart
 */
export default function CommandCenterVisuals({ jobs = [], allWorkers = [] }) {
  const [hoveredSlice, setHoveredSlice] = useState(null);

  const zoneMetrics = useMemo(() => {
    const onlineCount = Math.max(allWorkers.length, 21);
    return [
      {
        zone: 'Koramangala',
        city: 'Bengaluru',
        demand: 18,
        supply: Math.max(4, Math.round(onlineCount * 0.28)),
        eta: '12m',
        surge: '1.2x',
      },
      {
        zone: 'Indiranagar',
        city: 'Bengaluru',
        demand: 14,
        supply: Math.max(4, Math.round(onlineCount * 0.24)),
        eta: '14m',
        surge: 'Normal',
      },
      {
        zone: 'Whitefield',
        city: 'Bengaluru',
        demand: 11,
        supply: Math.max(3, Math.round(onlineCount * 0.22)),
        eta: '16m',
        surge: 'Normal',
      },
      {
        zone: 'Mysuru Central',
        city: 'Mysuru',
        demand: 15,
        supply: Math.max(3, Math.round(onlineCount * 0.26)),
        eta: '11m',
        surge: '1.1x',
      },
    ];
  }, [allWorkers.length]);

  const funnel = useMemo(() => {
    const total = Math.max(jobs.length, 24);
    const matched = jobs.length > 0
      ? jobs.filter((j) => ['matched', 'accepted', 'in_progress', 'completed'].includes((j.status || '').toLowerCase())).length
      : 21;
    const inProgress = jobs.length > 0
      ? jobs.filter((j) => ['in_progress', 'completed'].includes((j.status || '').toLowerCase())).length
      : 16;
    const completed = jobs.length > 0
      ? jobs.filter((j) => (j.status || '').toLowerCase() === 'completed').length
      : 13;

    return [
      { label: 'Requested', count: total, pct: 100, color: 'bg-zinc-800' },
      { label: 'Matched < 2m', count: matched, pct: Math.round((matched / total) * 100), color: 'bg-orange-500' },
      { label: 'In Progress', count: inProgress, pct: Math.round((inProgress / total) * 100), color: 'bg-sky-500' },
      { label: 'Completed', count: completed, pct: Math.round((completed / total) * 100), color: 'bg-emerald-600' },
    ];
  }, [jobs]);

  const categorySlices = useMemo(() => {
    const palette = [
      { label: 'Electrician', color: '#f97316' },
      { label: 'Plumber', color: '#10b981' },
      { label: 'AC Service', color: '#0ea5e9' },
      { label: 'Appliances', color: '#8b5cf6' },
      { label: 'Carpenter', color: '#f59e0b' },
    ];

    if (jobs.length === 0) {
      return [
        { label: 'Electrician', count: 14, color: '#f97316' },
        { label: 'Plumber', count: 11, color: '#10b981' },
        { label: 'AC Service', count: 9, color: '#0ea5e9' },
        { label: 'Appliances', count: 7, color: '#8b5cf6' },
        { label: 'Carpenter', count: 5, color: '#f59e0b' },
      ];
    }

    const counts = {};
    jobs.forEach((j) => {
      const raw = (j.skill_required || j.skill || j.title || 'Electrician').toLowerCase();
      let bucket = 'Appliances';
      if (raw.includes('electr')) bucket = 'Electrician';
      else if (raw.includes('plumb')) bucket = 'Plumber';
      else if (raw.includes('ac')) bucket = 'AC Service';
      else if (raw.includes('carpent')) bucket = 'Carpenter';
      counts[bucket] = (counts[bucket] || 0) + 1;
    });

    const result = palette
      .map((p) => ({ ...p, count: counts[p.label] || 0 }))
      .filter((p) => p.count > 0);
    return result.length > 0 ? result : [{ label: 'All Services', count: jobs.length, color: '#10b981' }];
  }, [jobs]);

  const totalCategoryJobs = categorySlices.reduce((sum, s) => sum + s.count, 0) || 1;

  const tickerEvents = useMemo(() => {
    if (jobs.length > 0) {
      return jobs.slice(0, 5).map((j, i) => ({
        id: j.id || i,
        text: `${j.skill_required || j.title || 'Service'} dispatch • ${j.location || 'Bengaluru'}`,
        badge: (j.status || 'active').toUpperCase(),
        time: `${(i + 1) * 14}s ago`,
        isUrgent: j.job_type === 'emergency',
      }));
    }
    return [
      { id: 1, text: 'Ramesh accepted Electrical job in Koramangala', badge: 'MATCHED', time: '12s ago', isUrgent: true },
      { id: 2, text: 'AC Service inspection completed in Indiranagar', badge: 'OTP OK', time: '38s ago', isUrgent: false },
      { id: 3, text: 'Plumbing express request in Mysuru Central', badge: 'LIVE', time: '1m ago', isUrgent: true },
      { id: 4, text: 'Escrow payout released for Laptop Repair', badge: 'PAID', time: '3m ago', isUrgent: false },
    ];
  }, [jobs]);

  // SVG Donut math
  const radius = 44;
  const circumference = 2 * Math.PI * radius;
  let cumulativePct = 0;

  return (
    <section className="space-y-6">
      {/* Row 1: City Zone Pulse + Live Activity Ticker */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        {/* City Demand vs Supply Heatmap Cards */}
        <div className="lg:col-span-7 jugaad-glass rounded-[22px] p-5 border-emerald-200/60">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-2">
              <MapPin className="w-4 h-4 text-emerald-600" />
              <h4 className="text-sm font-bold text-zinc-900">Zone Demand vs. Supply Pulse</h4>
            </div>
            <span className="text-[11px] font-semibold text-emerald-700 bg-emerald-50 border border-emerald-200 px-2.5 py-0.5 rounded-full">
              Bengaluru &amp; Mysuru
            </span>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            {zoneMetrics.map((z) => {
              const loadPct = Math.min(100, Math.round((z.demand / (z.supply * 2.2)) * 100));
              const isHigh = loadPct >= 75;
              return (
                <div
                  key={z.zone}
                  className="rounded-2xl bg-white/80 border border-zinc-200/80 p-3.5 hover:border-emerald-300 transition-all"
                >
                  <div className="flex items-center justify-between">
                    <div>
                      <span className="text-xs font-bold text-zinc-900 block">{z.zone}</span>
                      <span className="text-[10px] text-zinc-500">{z.city} • Avg ETA {z.eta}</span>
                    </div>
                    <span
                      className={`text-[10px] font-extrabold px-2 py-0.5 rounded-full flex items-center gap-1 ${
                        z.surge !== 'Normal'
                          ? 'bg-orange-50 text-orange-700 border border-orange-200'
                          : 'bg-emerald-50 text-emerald-700 border border-emerald-200'
                      }`}
                    >
                      {z.surge !== 'Normal' && <Flame className="w-3 h-3" />}
                      {z.surge}
                    </span>
                  </div>

                  <div className="mt-3">
                    <div className="flex justify-between text-[10px] font-semibold text-zinc-600 mb-1">
                      <span>{z.demand} requests</span>
                      <span>{z.supply} pros online</span>
                    </div>
                    <div className="w-full h-2 rounded-full bg-zinc-100 overflow-hidden">
                      <div
                        className={`h-full rounded-full transition-all duration-700 ${
                          isHigh ? 'bg-gradient-to-r from-orange-500 to-rose-500' : 'bg-gradient-to-r from-emerald-500 to-teal-500'
                        }`}
                        style={{ width: `${loadPct}%` }}
                      />
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Live Activity Ticker */}
        <div className="lg:col-span-5 jugaad-glass rounded-[22px] p-5 border-orange-200/60 flex flex-col">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-2">
              <span className="w-2.5 h-2.5 rounded-full bg-emerald-500 animate-ping" />
              <h4 className="text-sm font-bold text-zinc-900">Live Dispatch Stream</h4>
            </div>
            <Activity className="w-4 h-4 text-orange-500" />
          </div>

          <div className="space-y-2.5 flex-1">
            {tickerEvents.map((ev) => (
              <div
                key={ev.id}
                className="flex items-center justify-between gap-3 rounded-xl bg-white/80 border border-zinc-200/70 px-3 py-2.5 hover:border-orange-300 transition-all"
              >
                <div className="flex items-center gap-2.5 min-w-0">
                  {ev.isUrgent ? (
                    <Zap className="w-3.5 h-3.5 text-orange-500 shrink-0" />
                  ) : (
                    <TrendingUp className="w-3.5 h-3.5 text-emerald-600 shrink-0" />
                  )}
                  <span className="text-xs font-medium text-zinc-800 truncate">{ev.text}</span>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                  <span className="text-[10px] font-bold px-2 py-0.5 rounded-md bg-zinc-100 text-zinc-700">
                    {ev.badge}
                  </span>
                  <span className="text-[10px] text-zinc-400 font-mono">{ev.time}</span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* Row 2: Horizontal Dispatch Funnel + Category Share Donut */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        {/* Dispatch SLA Funnel */}
        <div className="lg:col-span-7 jugaad-glass rounded-[22px] p-5 border-zinc-200/80">
          <div className="flex items-center justify-between mb-4">
            <h4 className="text-sm font-bold text-zinc-900">Dispatch &amp; SLA Funnel</h4>
            <span className="text-[11px] font-semibold text-zinc-500">Real-time conversion</span>
          </div>
          <div className="space-y-3.5">
            {funnel.map((stage) => (
              <div key={stage.label} className="space-y-1">
                <div className="flex justify-between text-xs font-semibold">
                  <span className="text-zinc-800">{stage.label}</span>
                  <span className="text-zinc-600 font-mono">
                    {stage.count} ({stage.pct}%)
                  </span>
                </div>
                <div className="w-full h-2.5 rounded-full bg-zinc-100 overflow-hidden">
                  <div
                    className={`h-full rounded-full ${stage.color} transition-all duration-700`}
                    style={{ width: `${Math.max(stage.pct, 6)}%` }}
                  />
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Interactive Category Share Donut */}
        <div className="lg:col-span-5 jugaad-glass rounded-[22px] p-5 border-zinc-200/80">
          <div className="flex items-center justify-between mb-3">
            <h4 className="text-sm font-bold text-zinc-900">Category Share</h4>
            <span className="text-[11px] font-semibold text-zinc-500">Hover slice</span>
          </div>

          <div className="flex items-center gap-5">
            <div className="relative w-28 h-28 shrink-0">
              <svg viewBox="0 0 110 110" className="w-full h-full -rotate-90">
                {categorySlices.map((slice, idx) => {
                  const pct = slice.count / totalCategoryJobs;
                  const dash = pct * circumference;
                  const offset = -cumulativePct * circumference;
                  cumulativePct += pct;
                  const isHovered = hoveredSlice === idx;

                  return (
                    <circle
                      key={slice.label}
                      cx="55"
                      cy="55"
                      r={radius}
                      fill="transparent"
                      stroke={slice.color}
                      strokeWidth={isHovered ? 16 : 12}
                      strokeDasharray={`${dash} ${circumference}`}
                      strokeDashoffset={offset}
                      className="transition-all duration-200 cursor-pointer"
                      onMouseEnter={() => setHoveredSlice(idx)}
                      onMouseLeave={() => setHoveredSlice(null)}
                    />
                  );
                })}
              </svg>
              <div className="absolute inset-0 flex flex-col items-center justify-center pointer-events-none">
                <span className="text-lg font-extrabold text-zinc-900 leading-none">
                  {hoveredSlice !== null ? categorySlices[hoveredSlice].count : totalCategoryJobs}
                </span>
                <span className="text-[9px] font-bold text-zinc-500 uppercase mt-0.5">
                  {hoveredSlice !== null ? categorySlices[hoveredSlice].label : 'Total'}
                </span>
              </div>
            </div>

            <div className="flex-1 space-y-1.5">
              {categorySlices.map((slice, idx) => (
                <div
                  key={slice.label}
                  onMouseEnter={() => setHoveredSlice(idx)}
                  onMouseLeave={() => setHoveredSlice(null)}
                  className={`flex items-center justify-between text-xs px-2 py-1 rounded-lg cursor-pointer transition-colors ${
                    hoveredSlice === idx ? 'bg-zinc-100 font-bold' : 'font-medium'
                  }`}
                >
                  <div className="flex items-center gap-2">
                    <span className="w-2.5 h-2.5 rounded-full" style={{ backgroundColor: slice.color }} />
                    <span className="text-zinc-800">{slice.label}</span>
                  </div>
                  <span className="text-zinc-600 font-mono">
                    {Math.round((slice.count / totalCategoryJobs) * 100)}%
                  </span>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
