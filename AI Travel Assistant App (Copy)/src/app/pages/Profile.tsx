import { useState } from "react";
import {
  User, MapPin, DollarSign, Utensils, History,
  Save, Settings, ChevronRight, Star,
} from "lucide-react";
import { motion } from "motion/react";

export function Profile() {
  const [profile, setProfile] = useState({
    name: "Ahmad Farid",
    email: "ahmad.farid@email.com",
    hometown: "Kuala Lumpur",
    nationality: "Malaysian",
    budget: "moderate",
    dietary: ["Halal"],
    interests: ["Food & Hawker", "Heritage & Culture", "Nature"],
    pace: "balanced",
  });

  const [saved, setSaved] = useState(false);
  const [activeSection, setActiveSection] = useState<string | null>(null);

  const handleSave = () => {
    localStorage.setItem("userProfile", JSON.stringify(profile));
    setSaved(true);
    setTimeout(() => setSaved(false), 2000);
  };

  const toggleArrayItem = (key: "dietary" | "interests", item: string) => {
    setProfile({
      ...profile,
      [key]: profile[key].includes(item)
        ? profile[key].filter((i) => i !== item)
        : [...profile[key], item],
    });
  };

  const travelHistory = [
    {
      destination: "Penang, Malaysia",
      date: "Feb 2026",
      rating: 5,
      image: "https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200",
      transport: "🚗 Grab",
    },
    {
      destination: "Langkawi, Kedah",
      date: "Nov 2025",
      rating: 5,
      image: "https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200",
      transport: "🚙 Rent-a-Car",
    },
    {
      destination: "Melaka, Malaysia",
      date: "Aug 2025",
      rating: 4,
      image: "https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200",
      transport: "🚗 Grab",
    },
    {
      destination: "Cameron Highlands",
      date: "Apr 2025",
      rating: 5,
      image: "https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=200",
      transport: "🚙 Rent-a-Car",
    },
  ];

  const stats = [
    { label: "Total Trips", value: "9", icon: "✈️" },
    { label: "States", value: "7", icon: "🗺️" },
    { label: "Time Saved", value: "31h", icon: "⏰" },
    { label: "Reviews", value: "14", icon: "⭐" },
  ];

  const INTERESTS = [
    { label: "Nature", emoji: "🌿" },
    { label: "Food & Hawker", emoji: "🍜" },
    { label: "Heritage & Culture", emoji: "🏛️" },
    { label: "Beaches & Islands", emoji: "🏝️" },
    { label: "Shopping", emoji: "🛍️" },
    { label: "Nightlife", emoji: "🌃" },
    { label: "Adventure", emoji: "🧗" },
    { label: "Relaxation", emoji: "🧘" },
  ];

  return (
    <div className="bg-slate-50 pb-4">
      {/* Profile Hero */}
      <div className="bg-gradient-to-br from-slate-800 to-blue-900 px-5 pt-5 pb-10">
        <div className="flex items-center justify-between mb-4">
          <p className="text-slate-400 text-xs">Your Profile</p>
          <button className="w-8 h-8 bg-white/10 rounded-full flex items-center justify-center">
            <Settings size={15} className="text-white/70" />
          </button>
        </div>

        <div className="flex items-center gap-4">
          <div className="w-16 h-16 bg-gradient-to-br from-blue-400 to-indigo-500 rounded-2xl flex items-center justify-center shadow-lg">
            <User size={32} className="text-white" />
          </div>
          <div>
            <h1 className="text-white text-xl font-bold">{profile.name}</h1>
            <p className="text-slate-400 text-xs mt-0.5">{profile.email}</p>
            <div className="flex items-center gap-3 mt-1">
              <span className="flex items-center gap-1 text-slate-400 text-xs">
                <MapPin size={11} className="text-blue-400" />
                {profile.hometown}
              </span>
              <span className="text-slate-500 text-xs">🇲🇾 {profile.nationality}</span>
            </div>
          </div>
        </div>
      </div>

      <div className="px-4 -mt-5 space-y-3">
        {/* Stats row */}
        <div className="grid grid-cols-4 gap-2">
          {stats.map((stat) => (
            <div
              key={stat.label}
              className="bg-white rounded-2xl shadow-sm border border-slate-100 p-2.5 text-center"
            >
              <span className="text-base">{stat.icon}</span>
              <p className="text-slate-800 font-bold text-sm mt-0.5">{stat.value}</p>
              <p className="text-slate-400 text-[9px] leading-tight">{stat.label}</p>
            </div>
          ))}
        </div>

        {/* States Visited Badge */}
        <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
          <div className="flex items-center gap-2 mb-3">
            <span className="text-base">🗺️</span>
            <h3 className="text-sm font-bold text-slate-800">Malaysia States Explored</h3>
          </div>
          <div className="flex flex-wrap gap-2">
            {[
              { name: "KL", emoji: "🏙️" },
              { name: "Penang", emoji: "🎨" },
              { name: "Selangor", emoji: "🌆" },
              { name: "Kedah", emoji: "⛵" },
              { name: "Melaka", emoji: "🏛️" },
              { name: "Pahang", emoji: "🌿" },
              { name: "Johor", emoji: "🦁" },
            ].map((state) => (
              <div
                key={state.name}
                className="flex items-center gap-1 px-2.5 py-1 bg-blue-50 border border-blue-200 rounded-full"
              >
                <span className="text-xs">{state.emoji}</span>
                <span className="text-[10px] font-semibold text-blue-700">{state.name}</span>
              </div>
            ))}
          </div>
          <p className="text-[10px] text-slate-400 mt-2">9 more states to explore! 🇲🇾</p>
        </div>

        {/* Travel History */}
        <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
          <div className="flex items-center gap-2 mb-3">
            <History className="text-blue-600" size={16} />
            <h3 className="text-sm font-bold text-slate-800">Recent Malaysia Trips</h3>
          </div>
          <div className="space-y-2">
            {travelHistory.map((trip, idx) => (
              <div key={idx} className="flex items-center gap-3 p-2 rounded-xl hover:bg-slate-50">
                <div className="w-12 h-12 rounded-xl overflow-hidden shrink-0">
                  <img src={trip.image} alt={trip.destination} className="w-full h-full object-cover" />
                </div>
                <div className="flex-1 min-w-0">
                  <p className="text-sm font-semibold text-slate-700 truncate">{trip.destination}</p>
                  <div className="flex items-center gap-2">
                    <p className="text-xs text-slate-400">{trip.date}</p>
                    <span className="text-[10px] text-slate-400">{trip.transport}</span>
                  </div>
                </div>
                <div className="flex gap-0.5 shrink-0">
                  {Array.from({ length: 5 }).map((_, i) => (
                    <Star
                      key={i}
                      size={10}
                      className={i < trip.rating ? "text-yellow-400 fill-yellow-400" : "text-slate-200 fill-slate-200"}
                    />
                  ))}
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Basic Info */}
        <motion.div
          initial={{ opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden"
        >
          <button
            onClick={() => setActiveSection(activeSection === "info" ? null : "info")}
            className="w-full flex items-center justify-between p-4"
          >
            <div className="flex items-center gap-2.5">
              <div className="w-8 h-8 bg-blue-100 rounded-lg flex items-center justify-center">
                <User size={15} className="text-blue-600" />
              </div>
              <span className="text-sm font-semibold text-slate-800">Basic Information</span>
            </div>
            <ChevronRight
              size={16}
              className={`text-slate-400 transition-transform ${activeSection === "info" ? "rotate-90" : ""}`}
            />
          </button>
          {activeSection === "info" && (
            <motion.div
              initial={{ height: 0 }}
              animate={{ height: "auto" }}
              className="px-4 pb-4 space-y-3 border-t border-slate-100 pt-3"
            >
              {[
                { label: "Full Name", key: "name", type: "text" },
                { label: "Email", key: "email", type: "email" },
                { label: "Hometown", key: "hometown", type: "text" },
              ].map((field) => (
                <div key={field.key}>
                  <label className="block text-[10px] font-semibold text-slate-500 uppercase tracking-wide mb-1">
                    {field.label}
                  </label>
                  <input
                    type={field.type}
                    value={profile[field.key as keyof typeof profile] as string}
                    onChange={(e) => setProfile({ ...profile, [field.key]: e.target.value })}
                    className="w-full px-3 py-2.5 border border-slate-200 rounded-xl text-sm focus:ring-2 focus:ring-blue-500 focus:border-transparent bg-slate-50"
                  />
                </div>
              ))}
            </motion.div>
          )}
        </motion.div>

        {/* Travel Preferences */}
        <motion.div
          initial={{ opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.05 }}
          className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden"
        >
          <button
            onClick={() => setActiveSection(activeSection === "prefs" ? null : "prefs")}
            className="w-full flex items-center justify-between p-4"
          >
            <div className="flex items-center gap-2.5">
              <div className="w-8 h-8 bg-purple-100 rounded-lg flex items-center justify-center">
                <DollarSign size={15} className="text-purple-600" />
              </div>
              <span className="text-sm font-semibold text-slate-800">Travel Preferences</span>
            </div>
            <ChevronRight
              size={16}
              className={`text-slate-400 transition-transform ${activeSection === "prefs" ? "rotate-90" : ""}`}
            />
          </button>
          {activeSection === "prefs" && (
            <motion.div
              initial={{ height: 0 }}
              animate={{ height: "auto" }}
              className="px-4 pb-4 space-y-4 border-t border-slate-100 pt-3"
            >
              <div>
                <p className="text-[10px] font-semibold text-slate-500 uppercase tracking-wide mb-2">Daily Budget</p>
                <div className="grid grid-cols-3 gap-2">
                  {[
                    { id: "budget", emoji: "💰", label: "Budget", sub: "< RM100" },
                    { id: "moderate", emoji: "💳", label: "Moderate", sub: "RM100–300" },
                    { id: "luxury", emoji: "💎", label: "Luxury", sub: "> RM300" },
                  ].map((level) => (
                    <button
                      key={level.id}
                      onClick={() => setProfile({ ...profile, budget: level.id })}
                      className={`p-2.5 rounded-xl border-2 text-center transition-all ${
                        profile.budget === level.id
                          ? "border-purple-500 bg-purple-50"
                          : "border-slate-200"
                      }`}
                    >
                      <span className="text-lg block">{level.emoji}</span>
                      <span className={`text-[10px] font-semibold block ${
                        profile.budget === level.id ? "text-purple-700" : "text-slate-500"
                      }`}>
                        {level.label}
                      </span>
                      <span className="text-[9px] text-slate-400">{level.sub}</span>
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <p className="text-[10px] font-semibold text-slate-500 uppercase tracking-wide mb-2">Preferred Transport</p>
                <div className="grid grid-cols-2 gap-2">
                  {[
                    { icon: "🚗", label: "Grab" },
                    { icon: "🚇", label: "LRT / MRT" },
                    { icon: "🚌", label: "RapidKL Bus" },
                    { icon: "🚙", label: "Rent-a-Car" },
                  ].map((t) => (
                    <div
                      key={t.label}
                      className="flex items-center gap-2 p-2.5 rounded-xl border border-slate-200 bg-slate-50"
                    >
                      <span className="text-base">{t.icon}</span>
                      <span className="text-xs text-slate-600">{t.label}</span>
                    </div>
                  ))}
                </div>
              </div>

              <div>
                <p className="text-[10px] font-semibold text-slate-500 uppercase tracking-wide mb-2">Travel Pace</p>
                <div className="space-y-2">
                  {[
                    { value: "relaxed", emoji: "😌", label: "Relaxed — 1–2 activities/day" },
                    { value: "balanced", emoji: "🚶", label: "Balanced — 3–4 activities/day" },
                    { value: "packed", emoji: "⚡", label: "Packed — 5+ activities/day" },
                  ].map((p) => (
                    <button
                      key={p.value}
                      onClick={() => setProfile({ ...profile, pace: p.value })}
                      className={`w-full flex items-center gap-2.5 px-3 py-2.5 rounded-xl border-2 text-left transition-all ${
                        profile.pace === p.value ? "border-blue-500 bg-blue-50" : "border-slate-200"
                      }`}
                    >
                      <span className="text-base">{p.emoji}</span>
                      <span className={`text-xs font-medium ${
                        profile.pace === p.value ? "text-blue-700" : "text-slate-600"
                      }`}>
                        {p.label}
                      </span>
                    </button>
                  ))}
                </div>
              </div>
            </motion.div>
          )}
        </motion.div>

        {/* Dietary & Interests */}
        <motion.div
          initial={{ opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.1 }}
          className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden"
        >
          <button
            onClick={() => setActiveSection(activeSection === "taste" ? null : "taste")}
            className="w-full flex items-center justify-between p-4"
          >
            <div className="flex items-center gap-2.5">
              <div className="w-8 h-8 bg-green-100 rounded-lg flex items-center justify-center">
                <Utensils size={15} className="text-green-600" />
              </div>
              <span className="text-sm font-semibold text-slate-800">Dietary & Interests</span>
            </div>
            <ChevronRight
              size={16}
              className={`text-slate-400 transition-transform ${activeSection === "taste" ? "rotate-90" : ""}`}
            />
          </button>
          {activeSection === "taste" && (
            <motion.div
              initial={{ height: 0 }}
              animate={{ height: "auto" }}
              className="px-4 pb-4 space-y-4 border-t border-slate-100 pt-3"
            >
              <div>
                <p className="text-[10px] font-semibold text-slate-500 uppercase tracking-wide mb-2">Dietary Preferences</p>
                <div className="flex flex-wrap gap-2">
                  {["Halal", "Vegetarian", "Vegan", "Gluten-Free", "No Restrictions"].map((diet) => (
                    <button
                      key={diet}
                      onClick={() => toggleArrayItem("dietary", diet)}
                      className={`px-3 py-1.5 rounded-full border text-xs font-medium transition-all ${
                        profile.dietary.includes(diet)
                          ? "border-green-500 bg-green-50 text-green-700"
                          : "border-slate-200 text-slate-500"
                      }`}
                    >
                      {diet}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <p className="text-[10px] font-semibold text-slate-500 uppercase tracking-wide mb-2">Travel Interests</p>
                <div className="grid grid-cols-2 gap-2">
                  {INTERESTS.map((interest) => (
                    <button
                      key={interest.label}
                      onClick={() => toggleArrayItem("interests", interest.label)}
                      className={`flex items-center gap-2 px-3 py-2 rounded-xl border-2 text-left transition-all text-xs font-medium ${
                        profile.interests.includes(interest.label)
                          ? "border-pink-500 bg-pink-50 text-pink-700"
                          : "border-slate-200 text-slate-600"
                      }`}
                    >
                      <span>{interest.emoji}</span>
                      {interest.label}
                    </button>
                  ))}
                </div>
              </div>
            </motion.div>
          )}
        </motion.div>

        {/* Save */}
        <button
          onClick={handleSave}
          className="w-full flex items-center justify-center gap-2 bg-gradient-to-r from-blue-600 to-indigo-600 text-white py-3.5 rounded-2xl font-semibold text-sm shadow-lg shadow-blue-500/30 transition-all active:scale-95"
        >
          <Save size={17} />
          {saved ? "✓ Saved!" : "Save Preferences"}
        </button>

        <div className="h-2" />
      </div>
    </div>
  );
}