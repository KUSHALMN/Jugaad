import { Shield, Lock, Mail, User, Zap } from 'lucide-react';

/**
 * Dedicated Admin Console authentication view.
 * Demo login and default credentials are strictly gated behind `import.meta.env.DEV`.
 */
export default function AdminLoginView({
  isSignUpMode,
  setIsSignUpMode,
  authName,
  setAuthName,
  authEmail,
  setAuthEmail,
  authPassword,
  setAuthPassword,
  authLoading,
  handleAuth,
  handleQuickDemoLogin,
}) {
  return (
    <div className="min-h-screen bg-zinc-950 flex font-sans text-zinc-100 overflow-hidden relative">
      <style dangerouslySetInnerHTML={{__html: `
        @import url('https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@300;400;500;600;700&family=JetBrains+Mono:wght@400;500&display=swap');
        .font-sans { font-family: 'Plus Jakarta Sans', sans-serif; }
        .font-mono { font-family: 'JetBrains Mono', monospace; }
        @keyframes pulse-glow {
          0%, 100% { opacity: 0.15; transform: scale(1); }
          50% { opacity: 0.3; transform: scale(1.1); }
        }
        @keyframes grid-drift {
          0% { background-position: 0 0; }
          100% { background-position: 40px 40px; }
        }
        .animate-pulse-glow-1 {
          animation: pulse-glow 10s infinite ease-in-out;
        }
        .animate-pulse-glow-2 {
          animation: pulse-glow 14s infinite ease-in-out -4s;
        }
        .grid-background {
          background-size: 40px 40px;
          background-image: linear-gradient(to right, rgba(63, 63, 70, 0.15) 1px, transparent 1px),
                            linear-gradient(to bottom, rgba(63, 63, 70, 0.15) 1px, transparent 1px);
          animation: grid-drift 20s linear infinite;
        }
      `}} />

      {/* Global Animated Glow Backdrops */}
      <div className="absolute top-[-20%] left-[-10%] w-[50%] h-[60%] rounded-full bg-orange-500/15 blur-[150px] pointer-events-none animate-pulse-glow-1" />
      <div className="absolute bottom-[-20%] right-[-10%] w-[50%] h-[60%] rounded-full bg-emerald-500/15 blur-[150px] pointer-events-none animate-pulse-glow-2" />

      {/* Left Side: 60% Width Dashboard Visual with Grid and Hero */}
      <div className="hidden lg:flex lg:w-[60%] relative bg-zinc-950 border-r border-zinc-800/60 items-center justify-center overflow-hidden">
        <div className="absolute inset-0 grid-background opacity-40 z-10" />
        <img
          src="/worker_login_hero.png"
          alt="Jugaad Workers"
          className="absolute inset-0 w-full h-full object-cover opacity-45 mix-blend-luminosity scale-105 transition-transform duration-1000"
        />
        <div className="absolute inset-0 bg-gradient-to-tr from-zinc-950 via-zinc-950/80 to-orange-950/30 z-10" />

        <div className="relative z-20 max-w-xl px-12">
          <div className="inline-flex items-center space-x-2 px-3 py-1.5 rounded-full bg-emerald-950/80 border border-emerald-500/40 text-emerald-400 text-xs font-semibold uppercase tracking-wider mb-8 shadow-[0_0_15px_rgba(16,185,129,0.2)]">
            <span className="w-1.5 h-1.5 bg-emerald-400 rounded-full animate-pulse" />
            <span>Jugaad Ops System v1.4</span>
          </div>

          <h1 className="text-5xl font-bold text-white mb-6 leading-tight tracking-tight">
            Empowering India's <span className="text-transparent bg-clip-text bg-gradient-to-r from-orange-400 via-amber-300 to-emerald-400">Blue-Collar</span> Workforce
          </h1>
          <p className="text-lg text-zinc-400 font-normal leading-relaxed mb-8">
            Real-time dispatch, automatic fallback matchmaking, secure automated payout releases, and Aadhaar verification for tradespeople across Mysuru's hyperlocal marketplace.
          </p>

          <div className="grid grid-cols-3 gap-6 pt-6 border-t border-zinc-800/60">
            <div>
              <p className="text-2xl font-bold text-white font-mono">100%</p>
              <p className="text-xs text-zinc-500 uppercase tracking-wider mt-1">Escrow Secured</p>
            </div>
            <div>
              <p className="text-2xl font-bold text-white font-mono">&lt; 15m</p>
              <p className="text-xs text-zinc-500 uppercase tracking-wider mt-1">Avg Dispatch</p>
            </div>
            <div>
              <p className="text-2xl font-bold text-white font-mono">IST</p>
              <p className="text-xs text-zinc-500 uppercase tracking-wider mt-1">Timezone Locked</p>
            </div>
          </div>
        </div>
      </div>

      {/* Right Side: 40% Width Glassmorphic Login Form */}
      <div className="w-full lg:w-[40%] flex flex-col justify-center px-6 sm:px-16 lg:px-20 bg-zinc-950/80 backdrop-blur-md relative z-20">
        <div className="w-full max-w-md mx-auto">
          <div className="mb-10 text-left">
            <div className="inline-flex items-center gap-3 mb-6">
              <img
                src="/jugaad_logo.png"
                alt="Jugaad Logo"
                className="w-12 h-12 rounded-2xl border border-orange-500/35 shadow-[0_4px_20px_rgba(249,115,22,0.2)] object-cover"
              />
              <div>
                <span className="text-xs font-mono uppercase tracking-widest text-emerald-400">Jugaad Ops</span>
                <p className="text-xs text-zinc-500">Command Center</p>
              </div>
            </div>
            <h2 className="text-3xl font-bold text-white tracking-tight mb-2.5">Console Authorization</h2>
            <p className="text-sm text-zinc-400 font-normal">Sign in to control platform parameters and operations.</p>
          </div>

          <form onSubmit={handleAuth} className="space-y-5">
            {isSignUpMode && (
              <div className="space-y-2">
                <label className="text-xs font-semibold text-zinc-400 uppercase tracking-wider">Full Name</label>
                <div className="relative">
                  <User className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4.5 w-4.5 text-zinc-500 transition-colors" />
                  <input
                    type="text"
                    value={authName}
                    onChange={(e) => setAuthName(e.target.value)}
                    className="w-full pl-11 pr-4 py-3 bg-zinc-900/60 border border-zinc-800 rounded-xl text-white text-sm placeholder-zinc-600 focus:outline-none focus:border-orange-500 focus:ring-4 focus:ring-orange-500/10 transition-all font-sans"
                    placeholder="e.g. Administrator"
                  />
                </div>
              </div>
            )}

            <div className="space-y-2">
              <label className="text-xs font-semibold text-zinc-400 uppercase tracking-wider">Email Address</label>
              <div className="relative">
                <Mail className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4.5 w-4.5 text-zinc-500 transition-colors" />
                <input
                  type="email"
                  value={authEmail}
                  onChange={(e) => setAuthEmail(e.target.value)}
                  className="w-full pl-11 pr-4 py-3 bg-zinc-900/60 border border-zinc-800 rounded-xl text-white text-sm placeholder-zinc-600 focus:outline-none focus:border-orange-500 focus:ring-4 focus:ring-orange-500/10 transition-all font-sans"
                  placeholder="admin@jugaad.com"
                  required
                />
              </div>
            </div>

            <div className="space-y-2">
              <label className="text-xs font-semibold text-zinc-400 uppercase tracking-wider">Master Password</label>
              <div className="relative">
                <Lock className="absolute left-3.5 top-1/2 -translate-y-1/2 h-4.5 w-4.5 text-zinc-500 transition-colors" />
                <input
                  type="password"
                  value={authPassword}
                  onChange={(e) => setAuthPassword(e.target.value)}
                  className="w-full pl-11 pr-4 py-3 bg-zinc-900/60 border border-zinc-800 rounded-xl text-white text-sm placeholder-zinc-600 focus:outline-none focus:border-orange-500 focus:ring-4 focus:ring-orange-500/10 transition-all font-sans"
                  placeholder="••••••••"
                  required
                />
              </div>
            </div>

            <button
              type="submit"
              disabled={authLoading}
              className="w-full py-3 bg-gradient-to-r from-orange-500 to-emerald-600 hover:from-orange-400 hover:to-emerald-500 text-white rounded-xl font-semibold text-sm transition-all shadow-[0_4px_20px_rgba(249,115,22,0.3)] active:scale-[0.99] disabled:opacity-50 mt-6 cursor-pointer"
            >
              {authLoading ? 'Authorizing Core Access...' : isSignUpMode ? 'Register Console Operator' : 'Authorize Core Access'}
            </button>

            {import.meta.env.DEV && (
              <button
                type="button"
                onClick={handleQuickDemoLogin}
                disabled={authLoading}
                className="w-full py-2.5 bg-zinc-900 hover:bg-zinc-800 text-zinc-300 hover:text-white border border-zinc-700/80 rounded-xl font-semibold text-xs transition-all flex items-center justify-center space-x-2 cursor-pointer shadow-xs"
              >
                <Zap className="w-3.5 h-3.5 text-amber-400" />
                <span>One-Click Super Admin Access (Demo / Auto-fill)</span>
              </button>
            )}
          </form>

          {import.meta.env.DEV && (
            <div className="mt-4 p-3 bg-zinc-900/60 border border-zinc-800 rounded-xl text-center">
              <span className="text-[11px] text-zinc-400 block font-medium">Default Admin Credentials:</span>
              <span className="text-xs font-mono text-orange-400 font-semibold">admin@jugaad.com</span>
              <span className="text-[10px] text-zinc-500 mx-2">•</span>
              <span className="text-xs font-mono text-emerald-400 font-semibold">admin12345</span>
            </div>
          )}

          <div className="mt-8 text-center border-t border-zinc-900 pt-6">
            <button
              onClick={() => setIsSignUpMode(!isSignUpMode)}
              className="text-xs text-zinc-400 hover:text-orange-400 font-medium transition-colors focus:outline-none cursor-pointer"
            >
              {isSignUpMode ? 'Already registered? Authorize credentials' : 'Create new administrator profile'}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
