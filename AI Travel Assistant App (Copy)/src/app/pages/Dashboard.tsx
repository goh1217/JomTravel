import { Link } from "react-router";
import { Calendar, MapPin, Clock, TrendingUp, AlertCircle, ChevronRight, Sparkles } from "lucide-react";
import { motion } from "motion/react";

const mockTrips = [
  {
    id: "1",
    destination: "Kuala Lumpur, Malaysia",
    state: "Federal Territory",
    dates: "Apr 15 – Apr 17, 2026",
    status: "upcoming",
    daysUntil: 9,
    image:
      "https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    attractions: 8,
    optimizedRoute: true,
    transport: "🚇 LRT + Grab",
  },
  {
    id: "2",
    destination: "Penang, Malaysia",
    state: "Pulau Pinang",
    dates: "May 10 – May 13, 2026",
    status: "planning",
    daysUntil: 34,
    image:
      "https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    attractions: 6,
    optimizedRoute: false,
    transport: "🚗 Grab + Bus",
  },
];

const weatherAlerts = [
  {
    trip: "Kuala Lumpur",
    message: "40% chance of afternoon rain on Apr 16–17. Bring a light jacket!",
    type: "warning",
  },
];

const trendingDestinations = [
  {
    name: "Langkawi",
    state: "Kedah",
    trending: "+41%",
    image:
      "https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300",
  },
  {
    name: "Cameron Highlands",
    state: "Pahang",
    trending: "+29%",
    image:
      "https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300",
  },
  {
    name: "Melaka",
    state: "Heritage City",
    trending: "+23%",
    image:
      "https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300",
  },
  {
    name: "Kota Kinabalu",
    state: "Sabah",
    trending: "+19%",
    image:
      "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300",
  },
];

const quickStats = [
  { label: "Upcoming Trips", value: "2", icon: Calendar, color: "bg-blue-100 text-blue-600" },
  { label: "States Visited", value: "5", icon: MapPin, color: "bg-red-100 text-red-600" },
  { label: "Hours Saved", value: "31", icon: Clock, color: "bg-green-100 text-green-600" },
];

export function Dashboard() {
  return (
    <div className="bg-slate-50 pb-4">
      {/* Welcome hero */}
      <div className="bg-gradient-to-br from-blue-600 via-blue-700 to-indigo-800 px-5 pt-5 pb-8">
        <div className="flex items-start justify-between">
          <div>
            <p className="text-blue-200 text-xs mb-0.5">Selamat pagi ☀️</p>
            <h1 className="text-white text-xl font-bold">Traveler Ahmad</h1>
            <p className="text-blue-200 text-xs mt-1">Explore Malaysia — 16 states await</p>
          </div>
          <div className="bg-white/15 backdrop-blur-sm px-3 py-1.5 rounded-full flex items-center gap-1.5">
            <Sparkles size={12} className="text-yellow-300" />
            <span className="text-white text-[10px] font-medium">AI Ready</span>
          </div>
        </div>

        {/* Stats row */}
        <div className="flex gap-3 mt-5">
          {quickStats.map((stat, idx) => (
            <motion.div
              key={stat.label}
              initial={{ opacity: 0, scale: 0.9 }}
              animate={{ opacity: 1, scale: 1 }}
              transition={{ delay: 0.1 * idx }}
              className="flex-1 bg-white/15 backdrop-blur-sm rounded-2xl p-3 text-center"
            >
              <p className="text-white text-lg font-bold">{stat.value}</p>
              <p className="text-blue-200 text-[9px] mt-0.5">{stat.label}</p>
            </motion.div>
          ))}
        </div>
      </div>

      {/* Content with upward overlap */}
      <div className="px-4 -mt-4 space-y-4">
        {/* Weather Alert */}
        {weatherAlerts.length > 0 && (
          <motion.div
            initial={{ opacity: 0, y: -10 }}
            animate={{ opacity: 1, y: 0 }}
            className="bg-amber-50 border border-amber-200 rounded-2xl p-3.5 flex items-start gap-2.5 shadow-sm"
          >
            <AlertCircle className="text-amber-500 shrink-0 mt-0.5" size={16} />
            <div className="flex-1">
              <p className="text-amber-900 text-xs font-semibold mb-0.5">Weather Alert 🌦️</p>
              {weatherAlerts.map((alert, idx) => (
                <p key={idx} className="text-amber-700 text-[11px]">
                  <span className="font-semibold">{alert.trip}:</span> {alert.message}
                </p>
              ))}
            </div>
          </motion.div>
        )}

        {/* My Trips */}
        <section>
          <div className="flex items-center justify-between mb-3">
            <h2 className="text-sm font-bold text-slate-800">My Trips 🇲🇾</h2>
            <Link
              to="/plan"
              className="flex items-center gap-1 text-blue-600 text-xs font-semibold"
            >
              Plan New <ChevronRight size={13} />
            </Link>
          </div>

          <div className="space-y-3">
            {mockTrips.map((trip, idx) => (
              <motion.div
                key={trip.id}
                initial={{ opacity: 0, y: 16 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ delay: 0.1 * idx }}
              >
                <Link to={`/itinerary/${trip.id}`}>
                  <div className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden hover:shadow-md transition-shadow group">
                    <div className="relative h-40">
                      <img
                        src={trip.image}
                        alt={trip.destination}
                        className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
                      />
                      <div className="absolute inset-0 bg-gradient-to-t from-black/65 to-transparent" />

                      {/* Days until badge */}
                      <div className="absolute top-3 right-3 bg-white/90 backdrop-blur-sm px-2.5 py-1 rounded-full">
                        <span className="text-slate-700 text-[10px] font-bold">{trip.daysUntil}d away</span>
                      </div>

                      {/* Status badge */}
                      {trip.optimizedRoute ? (
                        <div className="absolute top-3 left-3 bg-green-500 px-2 py-0.5 rounded-full">
                          <span className="text-white text-[9px] font-bold">✓ AI Optimized</span>
                        </div>
                      ) : (
                        <div className="absolute top-3 left-3 bg-white/30 backdrop-blur-sm px-2 py-0.5 rounded-full">
                          <span className="text-white text-[9px] font-medium">Planning</span>
                        </div>
                      )}

                      {/* Trip info overlay */}
                      <div className="absolute bottom-0 left-0 right-0 p-3.5">
                        <h3 className="text-white font-bold text-base">{trip.destination}</h3>
                        <div className="flex items-center gap-3 mt-1">
                          <span className="flex items-center gap-1 text-white/80 text-[10px]">
                            <Calendar size={10} />
                            {trip.dates}
                          </span>
                          <span className="flex items-center gap-1 text-white/70 text-[10px]">
                            {trip.transport}
                          </span>
                        </div>
                      </div>
                    </div>
                  </div>
                </Link>
              </motion.div>
            ))}
          </div>
        </section>

        {/* Trending Destinations */}
        <section>
          <div className="flex items-center gap-2 mb-3">
            <TrendingUp className="text-blue-600" size={15} />
            <h2 className="text-sm font-bold text-slate-800">Trending in Malaysia</h2>
          </div>
          <div className="flex gap-3 overflow-x-auto no-scrollbar pb-1">
            {trendingDestinations.map((dest, idx) => (
              <motion.div
                key={dest.name}
                initial={{ opacity: 0, scale: 0.9 }}
                animate={{ opacity: 1, scale: 1 }}
                transition={{ delay: 0.1 * idx }}
                className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden cursor-pointer hover:shadow-md transition-shadow shrink-0 w-36"
              >
                <div className="relative h-24">
                  <img
                    src={dest.image}
                    alt={dest.name}
                    className="w-full h-full object-cover"
                  />
                  <div className="absolute top-2 right-2 bg-green-500 px-1.5 py-0.5 rounded-full">
                    <span className="text-white text-[9px] font-bold">{dest.trending}</span>
                  </div>
                </div>
                <div className="px-3 py-2">
                  <p className="text-xs font-semibold text-slate-700 leading-tight">{dest.name}</p>
                  <p className="text-[10px] text-slate-400 mt-0.5">{dest.state}</p>
                </div>
              </motion.div>
            ))}
          </div>
        </section>

        {/* Malaysia States Quick Access */}
        <section>
          <h2 className="text-sm font-bold text-slate-800 mb-3">Plan by State</h2>
          <div className="grid grid-cols-3 gap-2">
            {[
              { id: "kuala-lumpur", name: "KL", emoji: "🏙️" },
              { id: "penang", name: "Penang", emoji: "🎨" },
              { id: "kedah", name: "Langkawi", emoji: "⛵" },
              { id: "melaka", name: "Melaka", emoji: "🏛️" },
              { id: "pahang", name: "Cameron", emoji: "🌿" },
              { id: "sabah", name: "Sabah", emoji: "🏔️" },
            ].map((state) => (
              <Link key={state.id} to="/plan">
                <div className="bg-white border border-slate-100 rounded-2xl p-3 text-center shadow-sm hover:shadow-md hover:border-blue-200 transition-all">
                  <span className="text-xl">{state.emoji}</span>
                  <p className="text-[11px] font-semibold text-slate-700 mt-1">{state.name}</p>
                </div>
              </Link>
            ))}
          </div>
        </section>

        {/* Plan Trip CTA */}
        <motion.div
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.4 }}
        >
          <Link to="/plan">
            <div className="bg-gradient-to-r from-blue-600 to-indigo-600 rounded-2xl p-5 flex items-center justify-between shadow-lg shadow-blue-500/20">
              <div>
                <p className="text-white font-bold text-sm">Plan Your Malaysia Adventure</p>
                <p className="text-blue-200 text-[11px] mt-0.5">AI builds your perfect itinerary by state</p>
              </div>
              <div className="w-10 h-10 bg-white/20 rounded-xl flex items-center justify-center">
                <Sparkles className="text-white" size={20} />
              </div>
            </div>
          </Link>
        </motion.div>

        <div className="h-2" />
      </div>
    </div>
  );
}
