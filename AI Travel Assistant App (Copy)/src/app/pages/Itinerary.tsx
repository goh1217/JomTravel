import { useParams, useNavigate } from "react-router";
import { motion, AnimatePresence } from "motion/react";
import {
  MapPin,
  Calendar,
  Clock,
  Navigation,
  Cloud,
  Umbrella,
  CheckCircle,
  FileText,
  Package,
  ChevronLeft,
  ChevronRight,
  Map,
  Info,
} from "lucide-react";
import { useState } from "react";
import { MockMap, MapLocation } from "../components/MockMap";
import {
  MOCK_ITINERARIES,
  generateItineraryFromTrip,
  getActivityTransport,
  getTransportOptions,
  type Budget,
  type StateItinerary,
} from "../data/malaysiaData";

const typeColor: Record<string, string> = {
  food: "bg-orange-100 text-orange-700 border-orange-200",
  culture: "bg-purple-100 text-purple-700 border-purple-200",
  shopping: "bg-pink-100 text-pink-700 border-pink-200",
  nature: "bg-green-100 text-green-700 border-green-200",
  sightseeing: "bg-blue-100 text-blue-700 border-blue-200",
};

const transportBadgeColor: Record<string, string> = {
  budget: "bg-green-50 text-green-700 border-green-200",
  moderate: "bg-blue-50 text-blue-700 border-blue-200",
  luxury: "bg-purple-50 text-purple-700 border-purple-200",
};

type Tab = "itinerary" | "transport" | "docs" | "packing";

export function Itinerary() {
  const { tripId } = useParams();
  const navigate = useNavigate();
  const [selectedDay, setSelectedDay] = useState(1);
  const [activeTab, setActiveTab] = useState<Tab>("itinerary");
  const [activeActivityIndex, setActiveActivityIndex] = useState(0);
  const [showMap, setShowMap] = useState(true);

  // Load trip data — from mock store or localStorage (user-generated)
  let tripData: StateItinerary;
  let budget: Budget = "moderate";

  if (tripId && MOCK_ITINERARIES[tripId]) {
    tripData = MOCK_ITINERARIES[tripId];
  } else {
    // Try localStorage
    const stored = tripId ? localStorage.getItem(`trip-${tripId}`) : null;
    if (stored) {
      const parsed = JSON.parse(stored);
      budget = parsed.budget || "moderate";
      tripData = generateItineraryFromTrip(parsed);
    } else {
      tripData = MOCK_ITINERARIES["1"];
    }
  }

  const currentDayData = tripData.itinerary.find((d) => d.day === selectedDay);

  const mapLocations: MapLocation[] =
    currentDayData?.activities.map((act, i) => ({
      index: i,
      title: act.title,
      location: act.location,
      type: act.type,
      x: act.mapX,
      y: act.mapY,
      time: act.time,
    })) || [];

  const transportOptions = getTransportOptions(budget, tripData.stateId);

  const tabs: { id: Tab; label: string }[] = [
    { id: "itinerary", label: "Itinerary" },
    { id: "transport", label: "Transport" },
    { id: "docs", label: "Docs" },
    { id: "packing", label: "Packing" },
  ];

  return (
    <div className="flex flex-col bg-slate-50 min-h-full">
      {/* Hero Banner */}
      <div className="relative h-44 shrink-0">
        <img
          src={tripData.coverImage}
          alt={tripData.destination}
          className="w-full h-full object-cover"
        />
        <div className="absolute inset-0 bg-gradient-to-b from-black/30 via-transparent to-black/60" />

        {/* Back button */}
        <button
          onClick={() => navigate(-1)}
          className="absolute top-4 left-4 w-9 h-9 bg-white/20 backdrop-blur-sm rounded-full flex items-center justify-center"
        >
          <ChevronLeft className="text-white" size={20} />
        </button>

        {/* AI badge */}
        <div className="absolute top-4 right-4 bg-white/20 backdrop-blur-sm px-3 py-1 rounded-full flex items-center gap-1.5">
          <div className="w-1.5 h-1.5 bg-green-400 rounded-full animate-pulse" />
          <span className="text-white text-[10px] font-medium">AI Optimised</span>
        </div>

        {/* Destination info */}
        <div className="absolute bottom-4 left-4 right-4">
          <h1 className="text-white text-xl font-bold drop-shadow-md">
            {tripData.destination}
          </h1>
          <div className="flex items-center gap-3 mt-1">
            <span className="flex items-center gap-1 text-white/90 text-xs">
              <Calendar size={11} />
              {tripData.itinerary[0]?.date || "Trip dates"}
            </span>
            <span className="flex items-center gap-1 text-white/90 text-xs">
              <Cloud size={11} />
              {tripData.weather.temp} · {tripData.weather.condition}
            </span>
          </div>
        </div>
      </div>

      {/* Weather alert */}
      {tripData.weather.rain > 40 && (
        <div className="mx-4 mt-3 bg-amber-50 border border-amber-200 rounded-xl px-3 py-2.5 flex items-center gap-2">
          <Umbrella className="text-amber-500 shrink-0" size={16} />
          <p className="text-amber-800 text-xs">
            <span className="font-semibold">{tripData.weather.rain}% rain</span> chance — pack a waterproof jacket!
          </p>
        </div>
      )}

      {/* Tabs */}
      <div className="flex items-center gap-0 mx-4 mt-3 bg-slate-100 rounded-xl p-1 shrink-0">
        {tabs.map((tab) => (
          <button
            key={tab.id}
            onClick={() => setActiveTab(tab.id)}
            className={`flex-1 py-1.5 rounded-lg text-xs font-semibold transition-all ${
              activeTab === tab.id
                ? "bg-white text-slate-800 shadow-sm"
                : "text-slate-500"
            }`}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {/* Content */}
      <div className="flex-1 px-4 py-3 space-y-3">

        {/* ── ITINERARY TAB ── */}
        {activeTab === "itinerary" && (
          <>
            {/* Day selector */}
            <div className="flex items-center gap-2 overflow-x-auto no-scrollbar pb-1">
              {tripData.itinerary.map((day) => (
                <button
                  key={day.day}
                  onClick={() => {
                    setSelectedDay(day.day);
                    setActiveActivityIndex(0);
                  }}
                  className={`flex items-center gap-1.5 px-4 py-2 rounded-full whitespace-nowrap text-xs font-semibold transition-all shrink-0 ${
                    selectedDay === day.day
                      ? "bg-blue-600 text-white shadow-sm"
                      : "bg-white border border-slate-200 text-slate-600"
                  }`}
                >
                  <span>Day {day.day}</span>
                  {day.date && (
                    <span className={`text-[10px] ${selectedDay === day.day ? "text-blue-200" : "text-slate-400"}`}>
                      {day.date}
                    </span>
                  )}
                </button>
              ))}
            </div>

            {/* Route Map */}
            <div>
              <button
                onClick={() => setShowMap((v) => !v)}
                className="flex items-center gap-1.5 w-full justify-between mb-2"
              >
                <span className="flex items-center gap-1.5 text-xs font-semibold text-slate-700">
                  <Map size={14} className="text-blue-500" />
                  Route Visualisation
                </span>
                <span className="text-[10px] text-blue-500 font-medium">
                  {showMap ? "Hide" : "Show"}
                </span>
              </button>
              <AnimatePresence>
                {showMap && (
                  <motion.div
                    initial={{ opacity: 0, height: 0 }}
                    animate={{ opacity: 1, height: "auto" }}
                    exit={{ opacity: 0, height: 0 }}
                    transition={{ duration: 0.25 }}
                  >
                    <MockMap
                      locations={mapLocations}
                      activeIndex={activeActivityIndex}
                      onSelectLocation={(i) => setActiveActivityIndex(i)}
                      stateId={tripData.stateId}
                    />
                  </motion.div>
                )}
              </AnimatePresence>
            </div>

            {/* Activities */}
            <div className="space-y-3">
              {currentDayData?.activities.map((activity, idx) => {
                const transportLabel = getActivityTransport(budget, tripData.stateId, idx);
                return (
                  <motion.div
                    key={`${selectedDay}-${idx}`}
                    initial={{ opacity: 0, y: 12 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{ delay: idx * 0.07 }}
                  >
                    <button
                      onClick={() => setActiveActivityIndex(idx)}
                      className={`w-full text-left bg-white rounded-2xl shadow-sm border overflow-hidden transition-all ${
                        activeActivityIndex === idx
                          ? "border-blue-300 shadow-blue-100 shadow-md"
                          : "border-slate-100"
                      }`}
                    >
                      {/* Place image */}
                      <div className="relative h-36 overflow-hidden">
                        <img
                          src={activity.image}
                          alt={activity.title}
                          className="w-full h-full object-cover"
                        />
                        <div className="absolute inset-0 bg-gradient-to-t from-black/50 to-transparent" />

                        {/* Type badge */}
                        <div
                          className={`absolute top-2.5 left-2.5 px-2 py-0.5 rounded-full text-[9px] font-bold uppercase border ${
                            typeColor[activity.type] || "bg-blue-100 text-blue-700 border-blue-200"
                          }`}
                        >
                          {activity.type}
                        </div>

                        {/* Time badge */}
                        <div className="absolute top-2.5 right-2.5 bg-black/40 backdrop-blur-sm px-2.5 py-0.5 rounded-full">
                          <span className="text-white text-[10px] font-semibold">{activity.time}</span>
                        </div>

                        {/* Active marker */}
                        {activeActivityIndex === idx && (
                          <div className="absolute bottom-2.5 right-2.5 w-5 h-5 bg-blue-500 rounded-full flex items-center justify-center shadow">
                            <span className="text-white text-[9px] font-bold">{idx + 1}</span>
                          </div>
                        )}
                      </div>

                      {/* Activity info */}
                      <div className="p-3.5">
                        <h3 className="font-semibold text-slate-800 text-sm mb-1">
                          {activity.title}
                        </h3>
                        {activity.description && (
                          <p className="text-[11px] text-slate-500 mb-2 line-clamp-1">{activity.description}</p>
                        )}
                        <div className="flex items-center gap-3 text-xs text-slate-500">
                          <span className="flex items-center gap-1">
                            <MapPin size={11} className="text-slate-400" />
                            {activity.location}
                          </span>
                          <span className="flex items-center gap-1">
                            <Clock size={11} className="text-slate-400" />
                            {activity.duration}
                          </span>
                        </div>

                        {/* Transport to next */}
                        {idx < (currentDayData?.activities.length ?? 0) - 1 && (
                          <div className={`mt-2.5 pt-2.5 border-t border-slate-100 flex items-center gap-1.5`}>
                            <div className={`flex items-center gap-1.5 px-2.5 py-1 rounded-full border text-[10px] font-semibold ${transportBadgeColor[budget]}`}>
                              <Navigation size={10} />
                              <span>{transportLabel}</span>
                            </div>
                            <span className="text-[10px] text-slate-400 ml-1">to next stop</span>
                            <ChevronRight size={11} className="ml-auto text-slate-300" />
                          </div>
                        )}
                      </div>
                    </button>
                  </motion.div>
                );
              })}
            </div>

            {/* Route optimization note */}
            <div className="bg-green-50 border border-green-200 rounded-xl p-3 flex items-start gap-2.5">
              <CheckCircle className="text-green-600 shrink-0 mt-0.5" size={16} />
              <div>
                <p className="text-xs font-semibold text-green-900">Route Optimised! 🇲🇾</p>
                <p className="text-[11px] text-green-700 mt-0.5">
                  AI saved you <strong>2+ hours</strong> by clustering nearby attractions and avoiding peak-hour traffic jams.
                </p>
              </div>
            </div>

            <div className="h-4" />
          </>
        )}

        {/* ── TRANSPORT TAB ── */}
        {activeTab === "transport" && (
          <motion.div
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            className="space-y-3"
          >
            <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
              <div className="flex items-center gap-2 mb-4">
                <span className="text-lg">🚌</span>
                <h3 className="font-semibold text-slate-800">Transport Guide</h3>
                <span className="ml-auto px-2 py-0.5 rounded-full text-[9px] font-bold bg-blue-100 text-blue-700 uppercase">
                  {budget}
                </span>
              </div>
              <div className="space-y-3">
                {transportOptions.map((opt) => (
                  <div
                    key={opt.label}
                    className={`flex items-center gap-3 p-3.5 rounded-xl border ${opt.color}`}
                  >
                    <span className="text-2xl">{opt.icon}</span>
                    <div className="flex-1">
                      <p className="text-sm font-semibold">{opt.label}</p>
                      <p className="text-xs opacity-75">{opt.detail}</p>
                    </div>
                    <CheckCircle size={16} className="opacity-60" />
                  </div>
                ))}
              </div>
            </div>

            {/* Malaysia-specific transport tips */}
            <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
              <div className="flex items-center gap-2 mb-3">
                <Info className="text-blue-600" size={16} />
                <h3 className="font-semibold text-slate-800">Malaysia Transport Tips</h3>
              </div>
              <div className="space-y-3">
                {[
                  {
                    icon: "🚗",
                    title: "Grab",
                    tip: "Malaysia's top ride-hailing app. Download the Grab app and add a Malaysian phone number or payment card.",
                    color: "bg-green-50 border-green-200",
                  },
                  {
                    icon: "🚇",
                    title: "LRT / MRT / Monorail",
                    tip: "Available in KL & Selangor. Use Touch 'n Go card for cashless travel across all lines.",
                    color: "bg-blue-50 border-blue-200",
                  },
                  {
                    icon: "🚌",
                    title: "RapidKL / Rapid Penang",
                    tip: "Buses run throughout major cities. Touch 'n Go card accepted. Download the MyRapid app for routes.",
                    color: "bg-amber-50 border-amber-200",
                  },
                  {
                    icon: "🚙",
                    title: "Rent-a-Car",
                    tip: "Best for Cameron Highlands, Langkawi & East Malaysia. Requires valid licence. Drive on the left.",
                    color: "bg-purple-50 border-purple-200",
                  },
                ].map((item) => (
                  <div key={item.title} className={`p-3 rounded-xl border ${item.color}`}>
                    <div className="flex items-center gap-2 mb-1">
                      <span className="text-base">{item.icon}</span>
                      <p className="text-xs font-semibold text-slate-800">{item.title}</p>
                    </div>
                    <p className="text-[11px] text-slate-600 ml-6">{item.tip}</p>
                  </div>
                ))}
              </div>
            </div>

            {/* Touch n Go CTA */}
            <div className="bg-gradient-to-r from-blue-600 to-indigo-600 rounded-2xl p-4 flex items-center justify-between">
              <div>
                <p className="text-white font-bold text-sm">Touch 'n Go eWallet</p>
                <p className="text-blue-200 text-[11px] mt-0.5">Pay for LRT, bus, parking & more</p>
              </div>
              <div className="w-10 h-10 bg-white/20 rounded-xl flex items-center justify-center">
                <span className="text-xl">💳</span>
              </div>
            </div>

            <div className="h-4" />
          </motion.div>
        )}

        {/* ── DOCS TAB ── */}
        {activeTab === "docs" && (
          <motion.div
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            className="space-y-3"
          >
            <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
              <div className="flex items-center gap-2 mb-4">
                <FileText className="text-blue-600" size={18} />
                <h3 className="font-semibold text-slate-800">Travel Documents</h3>
              </div>
              <div className="space-y-2">
                {tripData.documents.map((doc, idx) => (
                  <div
                    key={idx}
                    className="flex items-center justify-between p-3 bg-slate-50 rounded-xl"
                  >
                    <div className="flex items-center gap-2.5">
                      <div className="w-8 h-8 bg-blue-100 rounded-lg flex items-center justify-center">
                        <FileText size={14} className="text-blue-600" />
                      </div>
                      <span className="text-sm text-slate-700">{doc.name}</span>
                    </div>
                    <div className={`flex items-center gap-1.5 text-xs font-medium ${
                      doc.status === "verified" ? "text-green-600" : "text-amber-600"
                    }`}>
                      {doc.status === "verified" ? (
                        <><CheckCircle size={14} /> Verified</>
                      ) : (
                        <><Info size={14} /> Pending</>
                      )}
                    </div>
                  </div>
                ))}
              </div>
              <button className="w-full mt-3 py-2.5 border border-dashed border-slate-300 rounded-xl text-xs text-slate-400 hover:border-blue-300 hover:text-blue-400 transition-colors">
                + Add Document
              </button>
            </div>

            {/* Malaysia-specific doc tips */}
            <div className="bg-amber-50 border border-amber-200 rounded-xl p-3.5">
              <p className="text-xs font-semibold text-amber-900 mb-1.5">🇲🇾 Malaysia Entry Tips</p>
              <ul className="space-y-1">
                {[
                  "Malaysian citizens: MyKad is sufficient for travel within Malaysia.",
                  "Foreign visitors: Valid passport required. Check visa requirements.",
                  "Sabah & Sarawak: Malaysian citizens need MyKad/passport even for domestic travel.",
                ].map((tip, i) => (
                  <li key={i} className="text-[11px] text-amber-800 flex items-start gap-1.5">
                    <span className="mt-0.5 shrink-0">•</span>
                    {tip}
                  </li>
                ))}
              </ul>
            </div>
            <div className="h-4" />
          </motion.div>
        )}

        {/* ── PACKING TAB ── */}
        {activeTab === "packing" && (
          <motion.div
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            className="space-y-3"
          >
            {/* Clothing */}
            <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
              <div className="flex items-center gap-2 mb-3">
                <Package className="text-purple-600" size={18} />
                <h3 className="font-semibold text-slate-800">Clothing</h3>
              </div>
              <div className="space-y-2">
                {tripData.packing.clothing.map((item, idx) => (
                  <label key={idx} className="flex items-center gap-3 p-2.5 rounded-xl hover:bg-slate-50 cursor-pointer">
                    <div className="w-5 h-5 border-2 border-slate-300 rounded-md shrink-0" />
                    <span className="text-sm text-slate-700">{item}</span>
                  </label>
                ))}
              </div>
            </div>

            {/* Essentials */}
            <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
              <div className="flex items-center gap-2 mb-3">
                <Package className="text-blue-600" size={18} />
                <h3 className="font-semibold text-slate-800">Malaysian Travel Essentials</h3>
              </div>
              <div className="space-y-2">
                {tripData.packing.essentials.map((item, idx) => (
                  <label key={idx} className="flex items-center gap-3 p-2.5 rounded-xl hover:bg-slate-50 cursor-pointer">
                    <div className="w-5 h-5 border-2 border-slate-300 rounded-md shrink-0" />
                    <span className="text-sm text-slate-700">{item}</span>
                  </label>
                ))}
              </div>
            </div>

            {/* Malaysia-specific essentials */}
            <div className="bg-blue-50 border border-blue-200 rounded-xl p-3.5">
              <p className="text-xs font-semibold text-blue-900 mb-1.5">🌴 Malaysia Must-Haves</p>
              <div className="space-y-1">
                {[
                  "🪙 Touch 'n Go card — for LRT, bus, highway tolls",
                  "🦟 Mosquito repellent — especially for outdoor/nature trips",
                  "🔌 No adapter needed — Malaysia uses Type G (3-pin UK)",
                  "💧 Refillable water bottle — stays hydrated in tropical heat",
                ].map((tip, i) => (
                  <p key={i} className="text-[11px] text-blue-800">{tip}</p>
                ))}
              </div>
            </div>
            <div className="h-4" />
          </motion.div>
        )}
      </div>
    </div>
  );
}
