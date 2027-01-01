import React from 'react';

/**
 * Compact conversion funnel card visualizing impression -> tap -> booking
 * events from `GET /v1/admin/recommendation-funnel`.
 */
export default function RecommendationFunnelCard({ funnel }) {
  const impressions = Number(funnel?.impressions || 0);
  const taps = Number(funnel?.taps || 0);
  const bookings = Number(funnel?.bookings || 0);
  const ctr = impressions > 0 ? ((taps / impressions) * 100).toFixed(1) : '0.0';
  const conv = taps > 0 ? ((bookings / taps) * 100).toFixed(1) : '0.0';

  const stages = [
    { label: 'Impressions', value: impressions, pct: impressions > 0 ? 100 : 0, color: '#64748B' },
    { label: 'Taps', value: taps, pct: impressions > 0 ? Math.min(100, (taps / impressions) * 100) : 0, color: '#059669' },
    { label: 'Bookings', value: bookings, pct: impressions > 0 ? Math.min(100, (bookings / impressions) * 100) : 0, color: '#047857' },
  ];

  return (
    <div
      data-testid="recommendation-funnel-card"
      className="bg-white rounded-2xl border border-slate-200 p-5 shadow-sm"
    >
      <div className="flex items-center justify-between mb-4">
        <div>
          <h3 className="text-sm font-extrabold text-slate-900">Recommendation Funnel</h3>
          <p className="text-xs text-slate-500">Impression → Tap → Booking conversion</p>
        </div>
        <div className="flex items-center gap-2 text-xs font-bold">
          <span className="px-2.5 py-1 rounded-full bg-emerald-50 text-emerald-700 border border-emerald-200">
            CTR {ctr}%
          </span>
          <span className="px-2.5 py-1 rounded-full bg-slate-100 text-slate-700 border border-slate-200">
            Book {conv}%
          </span>
        </div>
      </div>

      <div className="space-y-3">
        {stages.map((s) => (
          <div key={s.label}>
            <div className="flex justify-between text-xs font-semibold text-slate-700 mb-1">
              <span>{s.label}</span>
              <span>{s.value}</span>
            </div>
            <div className="w-full h-2.5 bg-slate-100 rounded-full overflow-hidden">
              <div
                className="h-full rounded-full transition-all duration-300"
                style={{ width: `${s.pct}%`, backgroundColor: s.color }}
              />
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
