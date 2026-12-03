import L from 'leaflet';

/**
 * Creates custom high-tech SVG DivIcons for Leaflet map markers.
 * Designed to look pristine on both light street and dark operational map tiles.
 */

export function createWorkerVehicleIcon(worker, isSelected = false) {
  const statusColor = 
    worker.status === 'en_route' ? '#10b981' : 
    worker.status === 'in_progress' ? '#f59e0b' : '#3b82f6';

  const isEnRoute = worker.status === 'en_route';
  const isInProgress = worker.status === 'in_progress';
  const heading = worker.heading || 0;
  const initial = (worker.trade && worker.trade[0]) ? worker.trade[0].toUpperCase() : 'W';

  const html = `
    <div class="relative flex items-center justify-center cursor-pointer select-none" style="width: 44px; height: 44px;">
      ${(isEnRoute || isInProgress) ? `
        <!-- Expanding concentric radar pulse + glow aura -->
        <div class="absolute inset-0 rounded-full radar-beacon-ring" style="border: 1.5px solid ${statusColor}; background: ${statusColor}1A;"></div>
        <div class="absolute inset-1 rounded-full vehicle-aura-pulse" style="background: ${statusColor}; opacity: 0.26;"></div>
      ` : `
        <div class="absolute inset-1.5 rounded-full" style="background: ${statusColor}18;"></div>
      `}

      ${isSelected ? `
        <!-- High-visibility selection halo -->
        <div class="absolute -inset-1 rounded-full border-2 border-orange-500 animate-ping opacity-60"></div>
      ` : ''}

      <!-- Main Marker Badge -->
      <div 
        class="relative w-8 h-8 rounded-full flex items-center justify-center shadow-md transition-transform hover:scale-110"
        style="
          background: #ffffff;
          border: 2.5px solid ${statusColor};
          box-shadow: 0 2px 8px rgba(0,0,0,0.18);
        "
      >
        <span class="text-xs font-black tracking-wider" style="color: ${statusColor};">${initial}</span>

        ${isEnRoute ? `
          <!-- Vehicle Direction Heading Indicator -->
          <div 
            class="absolute -top-2 w-3 h-3 flex items-center justify-center transition-transform duration-300" 
            style="transform: rotate(${heading}deg);"
          >
            <svg viewBox="0 0 10 10" class="w-2.5 h-2.5" fill="${statusColor}">
              <polygon points="5,0 10,10 5,7 0,10" />
            </svg>
          </div>
        ` : ''}
      </div>

      <!-- Live Speed / Battery Tiny Tag -->
      <div 
        class="absolute -bottom-2 bg-white text-[9px] font-mono font-bold text-zinc-700 px-1.5 py-0.2 rounded-md border border-zinc-200 shadow-xs whitespace-nowrap"
      >
        ${worker.status === 'en_route' ? `${worker.speed || 28}km/h` : `${worker.battery || 85}%`}
      </div>
    </div>
  `;

  return L.divIcon({
    html,
    className: 'custom-worker-div-icon',
    iconSize: [44, 44],
    iconAnchor: [22, 22],
    popupAnchor: [0, -22],
  });
}

/**
 * Creates pulsing destination pin for dispatched customers.
 */
export function createCustomerDestinationIcon(customerName, etaMins) {
  const html = `
    <div class="relative flex items-center justify-center select-none" style="width: 50px; height: 50px;">
      <!-- Expanding Radar Wave -->
      <div class="absolute inset-0 rounded-full radar-beacon-ring bg-orange-500/25 border border-orange-400"></div>

      <!-- Core Customer Marker -->
      <div 
        class="relative w-7 h-7 rounded-full bg-orange-500 border-2 border-white flex items-center justify-center shadow-lg"
        style="box-shadow: 0 4px 12px rgba(249, 115, 22, 0.45);"
      >
        <svg class="w-3.5 h-3.5 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5" d="M17.657 16.657L13.414 20.9a1.998 1.998 0 01-2.827 0l-4.244-4.243a8 8 0 1111.314 0z" />
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5" d="M15 11a3 3 0 11-6 0 3 3 0 016 0z" />
        </svg>
      </div>

      <!-- ETA Pill Label -->
      <div 
        class="absolute -bottom-3 left-1/2 -translate-x-1/2 bg-white text-zinc-800 text-[9px] font-bold px-2 py-0.5 rounded-full border border-orange-200 whitespace-nowrap shadow-sm flex items-center space-x-1"
      >
        <span>${customerName.split(' ')[0]}</span>
        <span class="text-emerald-600 font-extrabold">• ${etaMins}m</span>
      </div>
    </div>
  `;

  return L.divIcon({
    html,
    className: 'custom-customer-div-icon',
    iconSize: [50, 50],
    iconAnchor: [25, 25],
    popupAnchor: [0, -25],
  });
}

/**
 * Creates high-contrast demand surge badge for municipal wards.
 */
export function createZoneDemandIcon(zone) {
  const isHigh = zone.demand === 'Very High' || zone.demand === 'High';
  const html = `
    <div 
      class="cursor-pointer transition-transform hover:scale-105 flex items-center space-x-1.5 px-2.5 py-1 rounded-xl shadow-sm backdrop-blur-md"
      style="
        background: rgba(255, 255, 255, 0.95);
        border: 1px solid ${zone.color}66;
        box-shadow: 0 2px 8px rgba(0,0,0,0.06);
      "
    >
      <span class="w-2 h-2 rounded-full inline-block animate-pulse" style="background: ${zone.color};"></span>
      <span class="text-[11px] font-bold text-zinc-900 whitespace-nowrap">${zone.name}</span>
      ${isHigh ? `
        <span 
          class="text-[9px] font-extrabold px-1.5 py-0.5 rounded-md whitespace-nowrap"
          style="background: ${zone.color}15; color: ${zone.color}; border: 1px solid ${zone.color}33;"
        >
          ${zone.surge}
        </span>
      ` : ''}
    </div>
  `;

  return L.divIcon({
    html,
    className: 'custom-zone-div-icon',
    iconSize: [120, 28],
    iconAnchor: [60, 14],
  });
}

/**
 * Creates a live job pin icon (pulsing orange for Emergency, emerald for 30s Video / Standard).
 */
export function createJobPinIcon(job) {
  const isEmergency = job?.job_type === 'emergency' || (job?.surcharge_amount || 0) > 0;
  const hasVideo = Boolean(job?.diagnosis_video_url || job?.video_url);
  const bg = isEmergency ? '#f97316' : '#10b981';
  const ring = isEmergency ? 'rgba(249,115,22,0.32)' : 'rgba(16,185,129,0.28)';

  const html = `
    <div class="relative flex items-center justify-center select-none" style="width: 40px; height: 40px;">
      <div class="absolute inset-0 rounded-full radar-beacon-ring" style="background: ${ring}; border: 1px solid ${bg};"></div>
      <div class="relative w-7 h-7 rounded-full border-2 border-white flex items-center justify-center shadow-lg text-white text-[10px] font-extrabold" style="background: ${bg};">
        ${isEmergency ? '⚡' : 'J'}
      </div>
      ${hasVideo ? `
        <div class="absolute -top-1 -right-1 px-1 py-0.2 rounded-full bg-emerald-600 text-white text-[8px] font-extrabold border border-white shadow-xs">
          30s
        </div>
      ` : ''}
    </div>
  `;

  return L.divIcon({
    html,
    className: 'custom-job-div-icon',
    iconSize: [40, 40],
    iconAnchor: [20, 20],
    popupAnchor: [0, -20],
  });
}
