import { useState } from "react";
import { useNavigate } from "react-router";
import { motion, AnimatePresence } from "motion/react";
import {
  MapPin,
  Calendar,
  Users,
  Wallet,
  Heart,
  Sparkles,
  ArrowRight,
  ArrowLeft,
} from "lucide-react";
import {
  MALAYSIA_STATES,
  getTransportOptions,
  type Budget,
} from "../data/malaysiaData";

type TripData = {
  stateId: string;
  stateName: string;
  startDate: string;
  endDate: string;
  travelers: number;
  budget: Budget;
  dietary: string[];
  interests: string[];
  pace: string;
};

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

export function PlanTrip() {
  const navigate = useNavigate();
  const [step, setStep] = useState(1);
  const [tripData, setTripData] = useState<TripData>({
    stateId: "",
    stateName: "",
    startDate: "",
    endDate: "",
    travelers: 1,
    budget: "moderate",
    dietary: [],
    interests: [],
    pace: "balanced",
  });

  const totalSteps = 4;

  const handleNext = () => {
    if (step < totalSteps) {
      setStep(step + 1);
    } else {
      const tripId = Math.random().toString(36).substring(7);
      localStorage.setItem(`trip-${tripId}`, JSON.stringify(tripData));
      navigate(`/itinerary/${tripId}`);
    }
  };

  const handleBack = () => {
    if (step > 1) setStep(step - 1);
  };

  const canProceed = () => {
    switch (step) {
      case 1:
        return tripData.stateId && tripData.startDate && tripData.endDate;
      case 2:
        return tripData.travelers > 0;
      case 3:
        return tripData.interests.length > 0;
      case 4:
        return true;
      default:
        return false;
    }
  };

  const toggleArrayItem = (array: string[], item: string) =>
    array.includes(item) ? array.filter((i) => i !== item) : [...array, item];

  const stepTitles = ["Which State?", "Travel Details", "Your Interests", "Budget & Pace"];
  const stepColors = [
    "from-blue-500 to-blue-700",
    "from-purple-500 to-purple-700",
    "from-pink-500 to-rose-600",
    "from-green-500 to-emerald-600",
  ];
  const stepIcons = [MapPin, Users, Heart, Wallet];
  const StepIcon = stepIcons[step - 1];

  const transportOptions = getTransportOptions(tripData.budget, tripData.stateId);

  return (
    <div className="flex flex-col min-h-full bg-slate-50">
      {/* Header */}
      <div className={`bg-gradient-to-br ${stepColors[step - 1]} px-5 pt-5 pb-8`}>
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 bg-white/20 backdrop-blur-sm rounded-xl flex items-center justify-center">
            <StepIcon className="text-white" size={20} />
          </div>
          <div>
            <h1 className="text-white text-xl font-bold">{stepTitles[step - 1]}</h1>
            <p className="text-white/70 text-xs">Step {step} of {totalSteps}</p>
          </div>
        </div>

        {/* Progress dots */}
        <div className="flex items-center gap-2 mt-4">
          {Array.from({ length: totalSteps }, (_, i) => (
            <div
              key={i}
              className={`h-1.5 rounded-full transition-all ${
                i < step ? "bg-white" : "bg-white/30"
              } ${i === step - 1 ? "w-8" : "w-4"}`}
            />
          ))}
        </div>
      </div>

      {/* Card */}
      <div className="px-4 -mt-4 flex-1">
        <motion.div
          key={step}
          initial={{ opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.25 }}
          className="bg-white rounded-2xl shadow-md border border-slate-100 p-5 min-h-[400px] flex flex-col"
        >
          <AnimatePresence mode="wait">
            {/* Step 1 – State Selector */}
            {step === 1 && (
              <motion.div
                key="s1"
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                className="flex-1 space-y-4"
              >
                <div>
                  <label className="block text-xs font-semibold text-slate-600 mb-2 uppercase tracking-wide">
                    Select Malaysian State
                  </label>
                  <div className="grid grid-cols-2 gap-2 max-h-52 overflow-y-auto pr-0.5">
                    {MALAYSIA_STATES.map((state) => (
                      <button
                        key={state.id}
                        onClick={() =>
                          setTripData({ ...tripData, stateId: state.id, stateName: state.name })
                        }
                        className={`flex items-center gap-2 p-3 rounded-xl border-2 transition-all text-left ${
                          tripData.stateId === state.id
                            ? "border-blue-500 bg-blue-50"
                            : "border-slate-200 bg-slate-50 hover:border-slate-300"
                        }`}
                      >
                        <span className="text-base shrink-0">{state.emoji}</span>
                        <div className="min-w-0">
                          <p className={`text-xs font-semibold truncate ${
                            tripData.stateId === state.id ? "text-blue-700" : "text-slate-700"
                          }`}>
                            {state.name}
                          </p>
                          <p className="text-[9px] text-slate-400 truncate">{state.highlight}</p>
                        </div>
                      </button>
                    ))}
                  </div>
                </div>

                {/* Dates */}
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block text-xs font-semibold text-slate-600 mb-1.5 uppercase tracking-wide">
                      Start Date
                    </label>
                    <input
                      type="date"
                      value={tripData.startDate}
                      onChange={(e) => setTripData({ ...tripData, startDate: e.target.value })}
                      className="w-full px-3 py-3 border border-slate-200 rounded-xl text-sm focus:ring-2 focus:ring-blue-500 focus:border-transparent bg-slate-50"
                    />
                  </div>
                  <div>
                    <label className="block text-xs font-semibold text-slate-600 mb-1.5 uppercase tracking-wide">
                      End Date
                    </label>
                    <input
                      type="date"
                      value={tripData.endDate}
                      onChange={(e) => setTripData({ ...tripData, endDate: e.target.value })}
                      className="w-full px-3 py-3 border border-slate-200 rounded-xl text-sm focus:ring-2 focus:ring-blue-500 focus:border-transparent bg-slate-50"
                    />
                  </div>
                </div>

                {tripData.stateId && (
                  <div className="bg-blue-50 border border-blue-200 rounded-xl px-3 py-2.5 flex items-center gap-2">
                    <span className="text-lg">{MALAYSIA_STATES.find(s => s.id === tripData.stateId)?.emoji}</span>
                    <div>
                      <p className="text-xs font-semibold text-blue-800">{tripData.stateName}</p>
                      <p className="text-[10px] text-blue-600">{MALAYSIA_STATES.find(s => s.id === tripData.stateId)?.highlight}</p>
                    </div>
                  </div>
                )}
              </motion.div>
            )}

            {/* Step 2 – Travelers & Dietary */}
            {step === 2 && (
              <motion.div
                key="s2"
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                className="flex-1 space-y-4"
              >
                <div>
                  <label className="block text-xs font-semibold text-slate-600 mb-1.5 uppercase tracking-wide">
                    Number of Travelers
                  </label>
                  <div className="flex items-center gap-4 bg-slate-50 border border-slate-200 rounded-xl p-3">
                    <button
                      onClick={() =>
                        setTripData({ ...tripData, travelers: Math.max(1, tripData.travelers - 1) })
                      }
                      className="w-9 h-9 rounded-lg bg-white border border-slate-200 flex items-center justify-center text-slate-600 shadow-sm"
                    >
                      −
                    </button>
                    <span className="flex-1 text-center font-bold text-lg text-slate-800">
                      {tripData.travelers}
                    </span>
                    <button
                      onClick={() =>
                        setTripData({ ...tripData, travelers: tripData.travelers + 1 })
                      }
                      className="w-9 h-9 rounded-lg bg-white border border-slate-200 flex items-center justify-center text-slate-600 shadow-sm"
                    >
                      +
                    </button>
                  </div>
                </div>

                <div>
                  <label className="block text-xs font-semibold text-slate-600 mb-2 uppercase tracking-wide">
                    Dietary Preferences
                  </label>
                  <div className="flex flex-wrap gap-2">
                    {["Halal", "Vegetarian", "Vegan", "Gluten-Free", "No Restrictions"].map((diet) => (
                      <button
                        key={diet}
                        onClick={() =>
                          setTripData({
                            ...tripData,
                            dietary: toggleArrayItem(tripData.dietary, diet),
                          })
                        }
                        className={`px-3 py-1.5 rounded-full border text-xs font-medium transition-all ${
                          tripData.dietary.includes(diet)
                            ? "border-green-500 bg-green-50 text-green-700"
                            : "border-slate-200 text-slate-500"
                        }`}
                      >
                        {diet}
                      </button>
                    ))}
                  </div>
                  <p className="text-[10px] text-slate-400 mt-2">
                    💡 Most Malaysian hawker food is Halal-friendly. Vegetarian options are widely available.
                  </p>
                </div>
              </motion.div>
            )}

            {/* Step 3 – Interests */}
            {step === 3 && (
              <motion.div
                key="s3"
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                className="flex-1"
              >
                <label className="block text-xs font-semibold text-slate-600 mb-3 uppercase tracking-wide">
                  What interests you? (select at least one)
                </label>
                <div className="grid grid-cols-2 gap-2">
                  {INTERESTS.map((interest) => (
                    <button
                      key={interest.label}
                      onClick={() =>
                        setTripData({
                          ...tripData,
                          interests: toggleArrayItem(tripData.interests, interest.label),
                        })
                      }
                      className={`flex items-center gap-2.5 p-3 rounded-xl border-2 transition-all text-left ${
                        tripData.interests.includes(interest.label)
                          ? "border-pink-500 bg-pink-50"
                          : "border-slate-200 bg-slate-50"
                      }`}
                    >
                      <span className="text-lg">{interest.emoji}</span>
                      <span
                        className={`text-xs font-semibold ${
                          tripData.interests.includes(interest.label)
                            ? "text-pink-700"
                            : "text-slate-600"
                        }`}
                      >
                        {interest.label}
                      </span>
                    </button>
                  ))}
                </div>
              </motion.div>
            )}

            {/* Step 4 – Budget & Pace */}
            {step === 4 && (
              <motion.div
                key="s4"
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                className="flex-1 space-y-4"
              >
                {/* Budget */}
                <div>
                  <label className="block text-xs font-semibold text-slate-600 mb-2 uppercase tracking-wide">
                    Daily Budget Level
                  </label>
                  <div className="grid grid-cols-3 gap-2">
                    {[
                      { id: "budget" as Budget, emoji: "💰", label: "Budget", sub: "< RM100/day" },
                      { id: "moderate" as Budget, emoji: "💳", label: "Moderate", sub: "RM100–300/day" },
                      { id: "luxury" as Budget, emoji: "💎", label: "Luxury", sub: "> RM300/day" },
                    ].map((level) => (
                      <button
                        key={level.id}
                        onClick={() => setTripData({ ...tripData, budget: level.id })}
                        className={`p-3 rounded-xl border-2 transition-all text-center ${
                          tripData.budget === level.id
                            ? "border-purple-500 bg-purple-50"
                            : "border-slate-200 bg-slate-50"
                        }`}
                      >
                        <span className="text-xl block mb-0.5">{level.emoji}</span>
                        <span className={`text-[10px] font-semibold block ${
                          tripData.budget === level.id ? "text-purple-700" : "text-slate-500"
                        }`}>
                          {level.label}
                        </span>
                        <span className="text-[9px] text-slate-400">{level.sub}</span>
                      </button>
                    ))}
                  </div>
                </div>

                {/* Transport recommendation */}
                <div>
                  <label className="block text-xs font-semibold text-slate-600 mb-2 uppercase tracking-wide">
                    Suggested Transport for {tripData.stateName || "your state"}
                  </label>
                  <div className="flex flex-wrap gap-2">
                    {transportOptions.map((opt) => (
                      <div
                        key={opt.label}
                        className={`flex items-center gap-2 px-3 py-2 rounded-xl border text-xs font-semibold ${opt.color}`}
                      >
                        <span className="text-base">{opt.icon}</span>
                        <div>
                          <p>{opt.label}</p>
                          <p className="font-normal opacity-75 text-[10px]">{opt.detail}</p>
                        </div>
                      </div>
                    ))}
                  </div>
                  {tripData.budget === "budget" && (
                    <p className="text-[10px] text-green-700 mt-1.5 bg-green-50 rounded-lg px-2.5 py-1.5 border border-green-200">
                      💡 Great choice! Public transport in Malaysia is affordable and covers major attractions.
                    </p>
                  )}
                  {tripData.budget === "moderate" && (
                    <p className="text-[10px] text-blue-700 mt-1.5 bg-blue-50 rounded-lg px-2.5 py-1.5 border border-blue-200">
                      💡 Grab is the most popular ride-hailing app in Malaysia — reliable and widely available.
                    </p>
                  )}
                  {tripData.budget === "luxury" && (
                    <p className="text-[10px] text-purple-700 mt-1.5 bg-purple-50 rounded-lg px-2.5 py-1.5 border border-purple-200">
                      💡 Renting a car gives maximum flexibility, especially for Cameron Highlands, Langkawi & East Malaysia.
                    </p>
                  )}
                </div>

                {/* Travel Pace */}
                <div>
                  <label className="block text-xs font-semibold text-slate-600 mb-2 uppercase tracking-wide">
                    Travel Pace
                  </label>
                  <div className="space-y-2">
                    {[
                      { value: "relaxed", emoji: "😌", title: "Relaxed Explorer", desc: "1–2 activities/day · lots of downtime" },
                      { value: "balanced", emoji: "🚶", title: "Balanced Traveler", desc: "3–4 activities/day · moderate pace" },
                      { value: "packed", emoji: "⚡", title: "Action-Packed", desc: "5+ activities/day · maximize every moment" },
                    ].map((option) => (
                      <button
                        key={option.value}
                        onClick={() => setTripData({ ...tripData, pace: option.value })}
                        className={`w-full p-3 rounded-xl border-2 transition-all text-left flex items-center gap-3 ${
                          tripData.pace === option.value
                            ? "border-green-500 bg-green-50"
                            : "border-slate-200 bg-slate-50"
                        }`}
                      >
                        <span className="text-2xl">{option.emoji}</span>
                        <div>
                          <p className={`text-xs font-semibold ${
                            tripData.pace === option.value ? "text-green-700" : "text-slate-700"
                          }`}>
                            {option.title}
                          </p>
                          <p className="text-[10px] text-slate-500">{option.desc}</p>
                        </div>
                      </button>
                    ))}
                  </div>
                </div>

                <div className="bg-blue-50 border border-blue-200 rounded-xl p-3.5">
                  <div className="flex items-center gap-2 mb-1">
                    <Sparkles size={14} className="text-blue-600" />
                    <p className="text-xs font-semibold text-blue-900">Ready to generate!</p>
                  </div>
                  <p className="text-[11px] text-blue-700">
                    AI will craft a {tripData.stateName} itinerary with weather-aware scheduling and {tripData.budget === "budget" ? "public transport" : tripData.budget === "moderate" ? "Grab & LRT" : "car rental"} routes.
                  </p>
                </div>
              </motion.div>
            )}
          </AnimatePresence>

          {/* Navigation */}
          <div className="flex items-center justify-between mt-6 pt-4 border-t border-slate-100">
            <button
              onClick={handleBack}
              disabled={step === 1}
              className="flex items-center gap-1.5 px-4 py-2.5 text-slate-500 disabled:opacity-30 rounded-xl hover:bg-slate-50 transition-colors"
            >
              <ArrowLeft size={16} />
              <span className="text-sm">Back</span>
            </button>

            <button
              onClick={handleNext}
              disabled={!canProceed()}
              className={`flex items-center gap-1.5 px-5 py-2.5 rounded-xl text-white text-sm font-semibold transition-all shadow-sm ${
                canProceed()
                  ? `bg-gradient-to-r ${stepColors[step - 1]} shadow-md`
                  : "bg-slate-300 cursor-not-allowed"
              }`}
            >
              {step === totalSteps ? "Generate Itinerary" : "Next"}
              <ArrowRight size={16} />
            </button>
          </div>
        </motion.div>
      </div>
      <div className="h-6" />
    </div>
  );
}