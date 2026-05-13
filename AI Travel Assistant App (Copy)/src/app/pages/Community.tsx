import { useState } from "react";
import { motion } from "motion/react";
import { Search, Star, TrendingUp, MapPin, Clock, Users, ThumbsUp, Filter, Heart } from "lucide-react";

const communityItineraries = [
  {
    id: 1,
    destination: "Kuala Lumpur City Break",
    state: "Federal Territory",
    author: "Ahmad Farid",
    duration: "3 days",
    rating: 4.9,
    reviews: 214,
    likes: 1204,
    image:
      "https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
    tags: ["City", "Food", "Sightseeing"],
    description: "KLCC, Batu Caves, Bukit Bintang & the best Nasi Lemak spots in KL.",
    transport: "🚇 LRT + Grab",
  },
  {
    id: 2,
    destination: "Penang Heritage & Hawker Trail",
    state: "Pulau Pinang",
    author: "Mei Ling Tan",
    duration: "4 days",
    rating: 5.0,
    reviews: 389,
    likes: 2876,
    image:
      "https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
    tags: ["Heritage", "Food", "Culture"],
    description: "George Town murals, Kek Lok Si, Penang Hill & the ultimate hawker food crawl.",
    transport: "🚗 Grab + Bus",
  },
  {
    id: 3,
    destination: "Langkawi Island Escape",
    state: "Kedah",
    author: "Nurul Hana",
    duration: "5 days",
    rating: 4.8,
    reviews: 176,
    likes: 987,
    image:
      "https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
    tags: ["Beach", "Nature", "Relaxation"],
    description: "Sky Bridge, Kilim Mangroves, Cenang beach & duty-free shopping.",
    transport: "🚙 Rent-a-Car",
  },
  {
    id: 4,
    destination: "Cameron Highlands Cool Escape",
    state: "Pahang",
    author: "David Lim",
    duration: "3 days",
    rating: 4.7,
    reviews: 142,
    likes: 734,
    image:
      "https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
    tags: ["Nature", "Tea", "Relaxation"],
    description: "BOH Tea Plantation, strawberry farms & misty mossy forest hikes.",
    transport: "🚙 Rent-a-Car",
  },
  {
    id: 5,
    destination: "Melaka Historical Walk",
    state: "Melaka",
    author: "Siti Rahayu",
    duration: "2 days",
    rating: 4.9,
    reviews: 298,
    likes: 1567,
    image:
      "https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
    tags: ["Heritage", "Food", "History"],
    description: "A Famosa, Jonker Street night market & authentic Nyonya cuisine.",
    transport: "🚗 Grab + Walk",
  },
  {
    id: 6,
    destination: "Sabah Wild Adventure",
    state: "Sabah",
    author: "James Ongkili",
    duration: "7 days",
    rating: 5.0,
    reviews: 89,
    likes: 643,
    image:
      "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
    tags: ["Adventure", "Nature", "Diving"],
    description: "Mt Kinabalu base trek, Sipadan diving & Kota Kinabalu waterfront.",
    transport: "🚙 Rent-a-Car + Boat",
  },
];

const topContributors = [
  { name: "Mei Ling Tan", trips: 18, rating: 5.0, avatar: "ML", state: "Penang" },
  { name: "Ahmad Farid", trips: 11, rating: 4.9, avatar: "AF", state: "KL" },
  { name: "Siti Rahayu", trips: 14, rating: 4.9, avatar: "SR", state: "Melaka" },
];

const allTags = Array.from(
  new Set(communityItineraries.flatMap((it) => it.tags))
);

export function Community() {
  const [searchQuery, setSearchQuery] = useState("");
  const [selectedTag, setSelectedTag] = useState<string | null>(null);
  const [likedIds, setLikedIds] = useState<number[]>([]);

  const filtered = communityItineraries.filter((it) => {
    const matchSearch =
      it.destination.toLowerCase().includes(searchQuery.toLowerCase()) ||
      it.state.toLowerCase().includes(searchQuery.toLowerCase());
    const matchTag = !selectedTag || it.tags.includes(selectedTag);
    return matchSearch && matchTag;
  });

  const toggleLike = (id: number) => {
    setLikedIds((prev) =>
      prev.includes(id) ? prev.filter((i) => i !== id) : [...prev, id]
    );
  };

  return (
    <div className="bg-slate-50 pb-4">
      {/* Header */}
      <div className="bg-gradient-to-br from-indigo-600 to-blue-700 px-5 pt-5 pb-8">
        <div className="flex items-start justify-between">
          <div>
            <h1 className="text-white text-xl font-bold">Community 🇲🇾</h1>
            <p className="text-indigo-200 text-xs mt-0.5">
              Explore AI-optimised Malaysia itineraries by fellow travellers
            </p>
          </div>
        </div>

        {/* Community stats */}
        <div className="flex gap-3 mt-4">
          {[
            { value: "4.2k", label: "MY Itineraries" },
            { value: "16", label: "States Covered" },
            { value: "96%", label: "Satisfaction" },
          ].map((stat) => (
            <div key={stat.label} className="flex-1 bg-white/15 backdrop-blur-sm rounded-xl p-2.5 text-center">
              <p className="text-white font-bold text-base">{stat.value}</p>
              <p className="text-indigo-200 text-[9px]">{stat.label}</p>
            </div>
          ))}
        </div>
      </div>

      <div className="px-4 -mt-4 space-y-4">
        {/* Search */}
        <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-3 flex items-center gap-2.5">
          <Search className="text-slate-400 shrink-0" size={16} />
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Search states or destinations..."
            className="flex-1 text-sm text-slate-700 outline-none placeholder:text-slate-400 bg-transparent"
          />
          <button className="w-8 h-8 bg-slate-100 rounded-xl flex items-center justify-center">
            <Filter size={14} className="text-slate-500" />
          </button>
        </div>

        {/* Tags */}
        <div className="flex gap-2 overflow-x-auto no-scrollbar pb-0.5">
          <button
            onClick={() => setSelectedTag(null)}
            className={`px-3.5 py-1.5 rounded-full text-xs font-semibold shrink-0 transition-all ${
              selectedTag === null
                ? "bg-indigo-600 text-white shadow-sm"
                : "bg-white border border-slate-200 text-slate-500"
            }`}
          >
            All
          </button>
          {allTags.map((tag) => (
            <button
              key={tag}
              onClick={() => setSelectedTag(tag)}
              className={`px-3.5 py-1.5 rounded-full text-xs font-semibold shrink-0 transition-all ${
                selectedTag === tag
                  ? "bg-indigo-600 text-white shadow-sm"
                  : "bg-white border border-slate-200 text-slate-500"
              }`}
            >
              {tag}
            </button>
          ))}
        </div>

        {/* Top Contributors */}
        <div className="bg-white rounded-2xl shadow-sm border border-slate-100 p-4">
          <div className="flex items-center gap-2 mb-3">
            <TrendingUp className="text-indigo-600" size={15} />
            <h3 className="text-sm font-bold text-slate-800">Top Malaysia Travel Guides</h3>
          </div>
          <div className="flex gap-3">
            {topContributors.map((c, idx) => (
              <div key={idx} className="flex-1 flex flex-col items-center gap-1.5">
                <div className="w-11 h-11 bg-gradient-to-br from-indigo-400 to-blue-500 rounded-full flex items-center justify-center text-white text-xs font-bold shadow-sm">
                  {c.avatar}
                </div>
                <p className="text-[10px] font-semibold text-slate-700 text-center leading-tight">
                  {c.name.split(" ")[0]}
                </p>
                <p className="text-[9px] text-slate-400">{c.state}</p>
                <div className="flex items-center gap-0.5">
                  <Star className="text-yellow-400 fill-yellow-400" size={10} />
                  <span className="text-[9px] text-slate-500">{c.rating}</span>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Itineraries */}
        <div className="space-y-3">
          {filtered.map((itinerary, idx) => (
            <motion.div
              key={itinerary.id}
              initial={{ opacity: 0, y: 12 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: idx * 0.04 }}
              className="bg-white rounded-2xl shadow-sm border border-slate-100 overflow-hidden"
            >
              <div className="relative h-36">
                <img
                  src={itinerary.image}
                  alt={itinerary.destination}
                  className="w-full h-full object-cover"
                />
                <div className="absolute inset-0 bg-gradient-to-t from-black/60 to-transparent" />

                {/* Rating */}
                <div className="absolute top-2.5 right-2.5 bg-white/90 backdrop-blur-sm px-2 py-0.5 rounded-full flex items-center gap-1">
                  <Star className="text-yellow-400 fill-yellow-400" size={11} />
                  <span className="text-[10px] font-bold text-slate-700">{itinerary.rating}</span>
                </div>

                {/* Like button */}
                <button
                  onClick={() => toggleLike(itinerary.id)}
                  className="absolute top-2.5 left-2.5 w-8 h-8 bg-white/20 backdrop-blur-sm rounded-full flex items-center justify-center"
                >
                  <Heart
                    size={14}
                    className={likedIds.includes(itinerary.id) ? "text-red-400 fill-red-400" : "text-white"}
                  />
                </button>

                {/* Destination info */}
                <div className="absolute bottom-2.5 left-3 right-3">
                  <h3 className="text-white font-bold text-sm">{itinerary.destination}</h3>
                  <div className="flex items-center gap-2">
                    <p className="text-white/70 text-[10px]">by {itinerary.author}</p>
                    <span className="text-white/50 text-[10px]">·</span>
                    <span className="flex items-center gap-0.5 text-white/70 text-[10px]">
                      <MapPin size={9} />
                      {itinerary.state}
                    </span>
                  </div>
                </div>
              </div>

              <div className="p-3.5">
                <p className="text-xs text-slate-600 mb-2.5 line-clamp-2">
                  {itinerary.description}
                </p>

                {/* Transport badge */}
                <div className="mb-2.5">
                  <span className="text-[10px] bg-slate-100 text-slate-600 px-2 py-0.5 rounded-full font-medium">
                    {itinerary.transport}
                  </span>
                </div>

                <div className="flex flex-wrap gap-1.5 mb-3">
                  {itinerary.tags.map((tag) => (
                    <span
                      key={tag}
                      className="px-2 py-0.5 bg-indigo-50 text-indigo-600 rounded-full text-[10px] font-semibold"
                    >
                      {tag}
                    </span>
                  ))}
                </div>

                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-3 text-[11px] text-slate-400">
                    <span className="flex items-center gap-1">
                      <Clock size={11} />
                      {itinerary.duration}
                    </span>
                    <span className="flex items-center gap-1">
                      <Users size={11} />
                      {itinerary.reviews}
                    </span>
                    <span className="flex items-center gap-1">
                      <ThumbsUp size={11} />
                      {likedIds.includes(itinerary.id)
                        ? itinerary.likes + 1
                        : itinerary.likes}
                    </span>
                  </div>
                  <button className="px-3.5 py-1.5 bg-indigo-600 text-white rounded-full text-[10px] font-semibold shadow-sm">
                    Clone
                  </button>
                </div>
              </div>
            </motion.div>
          ))}

          {filtered.length === 0 && (
            <div className="text-center py-12">
              <p className="text-slate-400 text-sm">No itineraries found for "{searchQuery}".</p>
            </div>
          )}
        </div>

        {/* Share CTA */}
        <div className="bg-gradient-to-r from-indigo-600 to-blue-600 rounded-2xl p-4 flex items-center justify-between shadow-lg shadow-indigo-500/20">
          <div>
            <p className="text-white font-bold text-sm">Share Your Malaysia Journey</p>
            <p className="text-indigo-200 text-[11px] mt-0.5">Help other Malaysians explore their own backyard</p>
          </div>
          <button className="px-4 py-2 bg-white rounded-xl text-indigo-600 text-xs font-bold shadow-sm">
            Publish
          </button>
        </div>

        <div className="h-2" />
      </div>
    </div>
  );
}
