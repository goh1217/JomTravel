import { Outlet, NavLink } from "react-router";
import { Home, Compass, Plus, Users, User } from "lucide-react";

const navItems = [
  { to: "/", icon: Home, label: "Home", end: true, special: false },
  { to: "/itinerary/1", icon: Compass, label: "Trips", end: false, special: false },
  { to: "/plan", icon: Plus, label: "Plan", end: false, special: true },
  { to: "/community", icon: Users, label: "Explore", end: false, special: false },
  { to: "/profile", icon: User, label: "Profile", end: false, special: false },
];

export function RootLayout() {
  return (
    <div className="min-h-screen bg-gradient-to-br from-slate-800 via-blue-900 to-indigo-900 flex items-center justify-center">
      {/* Phone Frame */}
      <div className="relative w-full max-w-[430px] h-screen sm:h-[calc(100svh-2.5rem)] bg-slate-50 sm:rounded-[2.8rem] overflow-hidden shadow-[0_32px_80px_rgba(0,0,0,0.55)] flex flex-col sm:border-[5px] sm:border-slate-700">

        {/* Status Bar */}
        <div className="bg-slate-900 h-9 flex items-center justify-between px-6 shrink-0">
          <span className="text-white text-[11px] font-semibold tracking-wide">9:41</span>
          <div className="w-20 h-4 bg-slate-800 rounded-full" />
          <div className="flex items-center gap-1.5">
            <div className="flex gap-[3px] items-end">
              <div className="w-1 h-2 bg-white/50 rounded-sm" />
              <div className="w-1 h-2.5 bg-white/70 rounded-sm" />
              <div className="w-1 h-3 bg-white rounded-sm" />
            </div>
            <div className="w-5 h-2.5 border border-white/60 rounded-[3px] flex items-center p-0.5">
              <div className="flex-1 h-full bg-green-400 rounded-[2px]" />
            </div>
          </div>
        </div>

        {/* App Header */}
        <div className="bg-white px-5 pt-2.5 pb-2.5 flex items-center justify-between shrink-0 border-b border-slate-100 shadow-sm">
          <div>
            <div className="flex items-center gap-1.5">
              <div className="w-6 h-6 bg-gradient-to-br from-blue-600 to-indigo-700 rounded-md flex items-center justify-center">
                <span className="text-white text-[10px]">🇲🇾</span>
              </div>
              <span className="text-sm font-bold bg-gradient-to-r from-blue-600 to-indigo-700 bg-clip-text text-transparent tracking-tight">
                Jom Travel
              </span>
            </div>
            <p className="text-[9px] text-slate-400 ml-7 -mt-0.5">Malaysia AI Travel Assistant</p>
          </div>
          <div className="flex items-center gap-2">
            <button className="w-8 h-8 rounded-full bg-slate-100 flex items-center justify-center text-slate-500">
              <svg width="16" height="16" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth={2}>
                <path d="M15 17h5l-1.405-1.405A2.032 2.032 0 0118 14.158V11a6.002 6.002 0 00-4-5.659V5a2 2 0 10-4 0v.341C7.67 6.165 6 8.388 6 11v3.159c0 .538-.214 1.055-.595 1.436L4 17h5m6 0v1a3 3 0 11-6 0v-1m6 0H9" />
              </svg>
            </button>
            <div className="w-8 h-8 bg-gradient-to-br from-blue-500 to-purple-600 rounded-full flex items-center justify-center text-white text-xs font-bold shadow-sm">
              A
            </div>
          </div>
        </div>

        {/* Content */}
        <main className="flex-1 overflow-y-auto overscroll-contain">
          <Outlet />
        </main>

        {/* Bottom Navigation */}
        <div className="bg-white border-t border-slate-100 shrink-0 shadow-[0_-4px_20px_rgba(0,0,0,0.06)]">
          <div className="h-16 flex items-center justify-around px-2">
            {navItems.map((item) => {
              if (item.special) {
                return (
                  <NavLink
                    key={item.to}
                    to={item.to}
                    className="flex flex-col items-center gap-1"
                  >
                    <div className="-mt-6 w-[52px] h-[52px] bg-gradient-to-br from-blue-600 to-purple-600 rounded-2xl flex items-center justify-center shadow-lg shadow-blue-500/40 ring-4 ring-white">
                      <item.icon className="text-white" size={22} />
                    </div>
                    <span className="text-[9px] text-slate-400 mt-0.5">{item.label}</span>
                  </NavLink>
                );
              }
              return (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.end}
                  className={({ isActive }) =>
                    `flex flex-col items-center gap-0.5 py-1.5 px-3 rounded-xl transition-colors relative ${
                      isActive ? "text-blue-600" : "text-slate-400"
                    }`
                  }
                >
                  {({ isActive }) => (
                    <>
                      <item.icon size={21} strokeWidth={isActive ? 2.5 : 1.8} />
                      <span className="text-[10px] font-medium">{item.label}</span>
                      {isActive && (
                        <span className="absolute top-0.5 left-1/2 -translate-x-1/2 w-5 h-0.5 bg-blue-600 rounded-full" />
                      )}
                    </>
                  )}
                </NavLink>
              );
            })}
          </div>
          <div className="h-1.5" />
        </div>
      </div>
    </div>
  );
}