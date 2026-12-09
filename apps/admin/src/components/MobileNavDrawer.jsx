import React from 'react';
import { X } from 'lucide-react';

/**
 * Slide-up mobile navigation drawer giving ops admins 1-tap access
 * to all 10 Jugaad Admin Console modules on narrow viewports.
 */
export default function MobileNavDrawer({
  isOpen,
  tabs,
  activeTab,
  onSelectTab,
  onClose,
}) {
  if (!isOpen) return null;

  return (
    <div className="fixed inset-0 z-50 md:hidden flex flex-col justify-end" role="dialog" aria-label="Admin Modules">
      <div
        className="absolute inset-0 bg-zinc-950/40 backdrop-blur-xs"
        onClick={onClose}
      />
      <div className="relative bg-white rounded-t-3xl border-t border-zinc-200 p-5 pb-8 shadow-2xl animate-fade-in">
        <div className="flex items-center justify-between mb-4">
          <div>
            <h3 className="text-sm font-extrabold text-zinc-950">Admin Modules</h3>
            <p className="text-[11px] text-zinc-500">Jump to any operations view</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close navigation menu"
            className="p-1.5 rounded-xl bg-zinc-100 text-zinc-600 hover:text-zinc-950"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
        <div className="grid grid-cols-2 gap-2.5">
          {tabs.map((tab) => {
            const Icon = tab.icon;
            const isActive = activeTab === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                onClick={() => {
                  onSelectTab(tab.id);
                  onClose();
                }}
                className={`flex items-center gap-2.5 px-3 py-2.5 rounded-xl text-xs font-semibold border transition-all ${
                  isActive
                    ? 'bg-emerald-700 text-white border-emerald-700 shadow-sm'
                    : 'bg-zinc-50 text-zinc-700 border-zinc-200/80 hover:bg-emerald-50 hover:text-emerald-800'
                }`}
              >
                <Icon className="w-4 h-4 shrink-0" />
                <span className="truncate">{tab.label}</span>
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
}
