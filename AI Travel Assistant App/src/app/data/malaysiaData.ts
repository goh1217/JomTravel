// ── Malaysia Travel Data ──────────────────────────────────────────────────────

export const MALAYSIA_STATES = [
  { id: "kuala-lumpur", name: "Kuala Lumpur", emoji: "🏙️", region: "Federal Territory", highlight: "Twin Towers, Batu Caves" },
  { id: "selangor", name: "Selangor", emoji: "🌆", region: "Central", highlight: "Shah Alam, Sunway Lagoon" },
  { id: "penang", name: "Penang", emoji: "🎨", region: "North", highlight: "George Town, Penang Hill" },
  { id: "perak", name: "Perak", emoji: "☕", region: "North", highlight: "Ipoh, Gua Tempurung" },
  { id: "johor", name: "Johor", emoji: "🦁", region: "South", highlight: "Johor Bahru, Desaru" },
  { id: "pahang", name: "Pahang", emoji: "🌿", region: "East Coast", highlight: "Cameron Highlands, Genting" },
  { id: "terengganu", name: "Terengganu", emoji: "🏝️", region: "East Coast", highlight: "Redang, Perhentian" },
  { id: "kelantan", name: "Kelantan", emoji: "🎭", region: "East Coast", highlight: "Kota Bharu, Craft Village" },
  { id: "kedah", name: "Kedah / Langkawi", emoji: "⛵", region: "North", highlight: "Langkawi, Alor Setar" },
  { id: "melaka", name: "Melaka", emoji: "🏛️", region: "South", highlight: "Jonker Street, A Famosa" },
  { id: "negeri-sembilan", name: "Negeri Sembilan", emoji: "🏡", region: "Central", highlight: "Seremban, Port Dickson" },
  { id: "sabah", name: "Sabah", emoji: "🏔️", region: "East Malaysia", highlight: "Mt Kinabalu, Sipadan" },
  { id: "sarawak", name: "Sarawak", emoji: "🦧", region: "East Malaysia", highlight: "Kuching, Mulu Caves" },
  { id: "perlis", name: "Perlis", emoji: "🌾", region: "North", highlight: "Kangar, Wang Kelian" },
  { id: "putrajaya", name: "Putrajaya", emoji: "🕌", region: "Federal Territory", highlight: "Pink Mosque, Gardens" },
];

// ── Transport suggestions by budget ──────────────────────────────────────────
export type Budget = "budget" | "moderate" | "luxury";

export interface TransportOption {
  icon: string;
  label: string;
  detail: string;
  color: string;
}

export const getTransportOptions = (
  budget: Budget,
  stateId: string
): TransportOption[] => {
  const hasLRT = ["kuala-lumpur", "selangor"].includes(stateId);
  const hasBRT = ["kuala-lumpur", "selangor", "penang"].includes(stateId);

  if (budget === "budget") {
    const options: TransportOption[] = [
      { icon: "🚌", label: "RapidKL Bus", detail: "RM 1.00–2.50 / ride", color: "bg-green-100 text-green-700 border-green-200" },
    ];
    if (hasLRT)
      options.push({ icon: "🚇", label: "LRT / MRT", detail: "RM 1.20–5.00 / trip", color: "bg-blue-100 text-blue-700 border-blue-200" });
    if (!hasLRT && hasBRT)
      options.push({ icon: "🚌", label: "Rapid Penang", detail: "RM 1.40–2.50 / ride", color: "bg-teal-100 text-teal-700 border-teal-200" });
    if (!hasLRT && !hasBRT)
      options.push({ icon: "🚌", label: "Express Bus", detail: "RM 3–8 / trip", color: "bg-amber-100 text-amber-700 border-amber-200" });
    return options;
  }

  if (budget === "moderate") {
    const options: TransportOption[] = [
      { icon: "🚗", label: "Grab", detail: "RM 8–25 / ride", color: "bg-green-100 text-green-700 border-green-200" },
    ];
    if (hasLRT)
      options.push({ icon: "🚇", label: "LRT / MRT", detail: "RM 1.20–5.00 / trip", color: "bg-blue-100 text-blue-700 border-blue-200" });
    else
      options.push({ icon: "🚌", label: "Local Bus", detail: "RM 1–3 / ride", color: "bg-slate-100 text-slate-600 border-slate-200" });
    return options;
  }

  // luxury
  return [
    { icon: "🚙", label: "Rent-a-Car", detail: "RM 80–200 / day", color: "bg-purple-100 text-purple-700 border-purple-200" },
    { icon: "⭐", label: "Grab Premium", detail: "RM 25–60 / ride", color: "bg-amber-100 text-amber-700 border-amber-200" },
  ];
};

// For per-activity transport label
export const getActivityTransport = (budget: Budget, stateId: string, idx: number): string => {
  const hasLRT = ["kuala-lumpur", "selangor"].includes(stateId);
  if (budget === "budget") {
    if (hasLRT) return idx % 2 === 0 ? "🚇 LRT (RM1.80)" : "🚌 Bus (RM1.50)";
    return "🚌 Express Bus (RM3)";
  }
  if (budget === "moderate") {
    if (hasLRT) return idx % 2 === 0 ? "🚗 Grab (RM12)" : "🚇 LRT (RM2.50)";
    return "🚗 Grab (RM15)";
  }
  // luxury
  return idx % 2 === 0 ? "🚙 Rent-a-Car" : "⭐ Grab Premium";
};

// ── Itinerary templates per state ─────────────────────────────────────────────

export interface Activity {
  time: string;
  title: string;
  location: string;
  duration: string;
  type: string;
  image: string;
  mapX: number;
  mapY: number;
  description: string;
}

export interface DayPlan {
  day: number;
  date: string;
  activities: Activity[];
}

export interface StateItinerary {
  destination: string;
  stateId: string;
  weather: { temp: string; condition: string; rain: number };
  coverImage: string;
  documents: { name: string; status: string }[];
  packing: { clothing: string[]; essentials: string[] };
  itinerary: DayPlan[];
}

export const MOCK_ITINERARIES: Record<string, StateItinerary> = {
  "1": {
    destination: "Kuala Lumpur, Malaysia",
    stateId: "kuala-lumpur",
    weather: { temp: "32°C", condition: "Partly Cloudy", rain: 40 },
    coverImage:
      "https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    documents: [
      { name: "MyKad / Passport", status: "verified" },
      { name: "Hotel Booking", status: "verified" },
      { name: "Travel Insurance", status: "pending" },
    ],
    packing: {
      clothing: [
        "Light breathable shirt (humid weather)",
        "Comfortable walking shoes",
        "Modest attire for temples & mosques",
        "Light rain jacket",
      ],
      essentials: [
        "Touch 'n Go card (for LRT/bus)",
        "Portable charger",
        "Sun cream SPF50+",
        "Insect repellent",
      ],
    },
    itinerary: [
      {
        day: 1,
        date: "Apr 15",
        activities: [
          {
            time: "09:00",
            title: "Petronas Twin Towers & KLCC",
            location: "KLCC, KL",
            duration: "2h",
            type: "sightseeing",
            image:
              "https://images.unsplash.com/photo-1736249296811-409726108046?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 240,
            mapY: 70,
            description: "Visit the iconic 88-floor towers and KLCC park.",
          },
          {
            time: "12:00",
            title: "Lunch at Jalan Alor Food Street",
            location: "Bukit Bintang, KL",
            duration: "1.5h",
            type: "food",
            image:
              "https://images.unsplash.com/photo-1689198920518-39a33be29d2b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 200,
            mapY: 140,
            description: "Hawker food heaven — satay, char kuey teow, durian.",
          },
          {
            time: "14:30",
            title: "KL Tower Observation Deck",
            location: "Bukit Nanas, KL",
            duration: "1.5h",
            type: "sightseeing",
            image:
              "https://images.unsplash.com/photo-1740447160347-150f1f29be92?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 170,
            mapY: 100,
            description: "421m tower with panoramic views over KL city.",
          },
          {
            time: "17:30",
            title: "Bukit Bintang Shopping Strip",
            location: "Bukit Bintang, KL",
            duration: "2h",
            type: "shopping",
            image:
              "https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 210,
            mapY: 160,
            description: "Pavilion KL, Starhill Gallery & street vendors.",
          },
        ],
      },
      {
        day: 2,
        date: "Apr 16",
        activities: [
          {
            time: "08:00",
            title: "Batu Caves Temple Complex",
            location: "Gombak, KL",
            duration: "2h",
            type: "culture",
            image:
              "https://images.unsplash.com/photo-1651607770337-2b3c011c4322?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 120,
            mapY: 40,
            description: "Iconic Hindu temple — 272 steps to limestone caves.",
          },
          {
            time: "11:00",
            title: "Merdeka Square & Masjid Jamek",
            location: "City Centre, KL",
            duration: "1.5h",
            type: "culture",
            image:
              "https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 165,
            mapY: 110,
            description: "Historic square where Malaysian independence was declared.",
          },
          {
            time: "13:00",
            title: "Petaling Street Chinatown",
            location: "Chinatown, KL",
            duration: "2h",
            type: "shopping",
            image:
              "https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 150,
            mapY: 135,
            description: "Vibrant street market with local souvenirs and food.",
          },
        ],
      },
    ],
  },

  "2": {
    destination: "Penang, Malaysia",
    stateId: "penang",
    weather: { temp: "30°C", condition: "Sunny", rain: 20 },
    coverImage:
      "https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    documents: [
      { name: "MyKad / Passport", status: "verified" },
      { name: "Hotel Booking", status: "verified" },
      { name: "Travel Insurance", status: "verified" },
    ],
    packing: {
      clothing: [
        "Light summer clothing",
        "Comfortable walking shoes",
        "Modest attire for temples",
        "Hat & sunglasses",
      ],
      essentials: [
        "Rapid Penang bus card",
        "Portable charger",
        "Sun cream SPF50+",
        "Camera / phone",
      ],
    },
    itinerary: [
      {
        day: 1,
        date: "May 10",
        activities: [
          {
            time: "09:00",
            title: "George Town Street Art Walk",
            location: "George Town, Penang",
            duration: "2.5h",
            type: "culture",
            image:
              "https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 200,
            mapY: 90,
            description: "Famous iron rod caricatures & murals by Ernest Zacharevic.",
          },
          {
            time: "12:00",
            title: "Gurney Drive Hawker Centre",
            location: "Gurney Drive, Penang",
            duration: "1.5h",
            type: "food",
            image:
              "https://images.unsplash.com/photo-1750574500723-41b37958116b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 260,
            mapY: 60,
            description: "Penang's most loved Char Koay Teow, Assam Laksa & Cendol.",
          },
          {
            time: "14:30",
            title: "Kek Lok Si Temple",
            location: "Air Itam, Penang",
            duration: "2h",
            type: "culture",
            image:
              "https://images.unsplash.com/photo-1678782915569-c10468c7ff7a?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 120,
            mapY: 130,
            description: "Southeast Asia's largest Buddhist temple on a hilltop.",
          },
        ],
      },
      {
        day: 2,
        date: "May 11",
        activities: [
          {
            time: "08:00",
            title: "Penang Hill Funicular Ride",
            location: "Penang Hill, Penang",
            duration: "2h",
            type: "nature",
            image:
              "https://images.unsplash.com/photo-1679962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 110,
            mapY: 70,
            description: "Cable car to 830m summit with island panorama.",
          },
          {
            time: "11:00",
            title: "Clan Jetties & Heritage Trail",
            location: "Weld Quay, Penang",
            duration: "2h",
            type: "culture",
            image:
              "https://images.unsplash.com/photo-1662218455304-de6c022b3724?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 240,
            mapY: 150,
            description: "Chinese clan jetties dating back 200+ years.",
          },
          {
            time: "14:00",
            title: "Penang Botanical Garden",
            location: "Waterfall, Penang",
            duration: "1.5h",
            type: "nature",
            image:
              "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400",
            mapX: 145,
            mapY: 105,
            description: "130-year-old gardens with monkeys and waterfall trails.",
          },
        ],
      },
    ],
  },
};

// ── Generate itinerary from PlanTrip state selection ──────────────────────────

const STATE_TEMPLATES: Record<string, Partial<StateItinerary>> = {
  "kuala-lumpur": MOCK_ITINERARIES["1"],
  "penang": MOCK_ITINERARIES["2"],
  "kedah": {
    destination: "Langkawi, Kedah",
    stateId: "kedah",
    weather: { temp: "31°C", condition: "Sunny", rain: 15 },
    coverImage: "https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    itinerary: [
      {
        day: 1, date: "", activities: [
          { time: "09:00", title: "Langkawi Sky Bridge", location: "Gunung Mat Cincang", duration: "3h", type: "nature", image: "https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 130, mapY: 80, description: "125m curved suspension bridge over jungle canopy." },
          { time: "13:00", title: "Cenang Beach & Seafood", location: "Pantai Cenang", duration: "2h", type: "food", image: "https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 190, mapY: 160, description: "Fresh seafood by the beach." },
          { time: "16:00", title: "Kilim Karst Geoforest", location: "Kilim River", duration: "2h", type: "nature", image: "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 280, mapY: 90, description: "Mangrove boat tour with eagles & bats." },
        ]
      }
    ],
  },
  "melaka": {
    destination: "Melaka, Malaysia",
    stateId: "melaka",
    weather: { temp: "30°C", condition: "Partly Cloudy", rain: 25 },
    coverImage: "https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    itinerary: [
      {
        day: 1, date: "", activities: [
          { time: "09:00", title: "A Famosa & St Paul's Hill", location: "Heritage Zone, Melaka", duration: "2h", type: "culture", image: "https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 180, mapY: 80, description: "16th-century Portuguese fortress ruins." },
          { time: "12:00", title: "Jonker Street Food Tour", location: "Jonker Walk, Melaka", duration: "2h", type: "food", image: "https://images.unsplash.com/photo-1689198920518-39a33be29d2b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 200, mapY: 130, description: "Cendol, Nyonya Laksa & Chicken Rice Balls." },
          { time: "15:00", title: "Baba Nyonya Heritage Museum", location: "Heeren Street, Melaka", duration: "1.5h", type: "culture", image: "https://images.unsplash.com/photo-1651607770337-2b3c011c4322?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 220, mapY: 115, description: "Peranakan Chinese culture & antiques." },
        ]
      }
    ],
  },
  "pahang": {
    destination: "Cameron Highlands, Pahang",
    stateId: "pahang",
    weather: { temp: "19°C", condition: "Cool & Misty", rain: 55 },
    coverImage: "https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    itinerary: [
      {
        day: 1, date: "", activities: [
          { time: "09:00", title: "BOH Tea Plantation Tour", location: "Sungai Palas, Cameron", duration: "2.5h", type: "nature", image: "https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 150, mapY: 90, description: "Walk through endless green tea terraces." },
          { time: "12:30", title: "Strawberry Picking Farm", location: "Tringkap, Cameron", duration: "1.5h", type: "nature", image: "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 200, mapY: 120, description: "Pick fresh strawberries and try local preserves." },
          { time: "15:00", title: "Mossy Forest Hike", location: "Gunung Brinchang", duration: "2h", type: "nature", image: "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 130, mapY: 150, description: "Cloud forest trek at 2000m altitude." },
        ]
      }
    ],
  },
  "sabah": {
    destination: "Kota Kinabalu, Sabah",
    stateId: "sabah",
    weather: { temp: "28°C", condition: "Sunny", rain: 20 },
    coverImage: "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
    itinerary: [
      {
        day: 1, date: "", activities: [
          { time: "06:00", title: "Mount Kinabalu Base Trek", location: "Kundasang, Sabah", duration: "4h", type: "nature", image: "https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 140, mapY: 70, description: "Southeast Asia's highest peak at 4095m." },
          { time: "12:00", title: "KK Waterfront Seafood", location: "KK Waterfront", duration: "1.5h", type: "food", image: "https://images.unsplash.com/photo-1689198920518-39a33be29d2b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 220, mapY: 140, description: "Fresh seafood overlooking the South China Sea." },
          { time: "15:00", title: "Tunku Abdul Rahman Marine Park", location: "KK Islands, Sabah", duration: "3h", type: "nature", image: "https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 280, mapY: 110, description: "Snorkelling & diving around 5 pristine islands." },
        ]
      }
    ],
  },
};

// Fill in defaults for states without templates
MALAYSIA_STATES.forEach((state) => {
  if (!STATE_TEMPLATES[state.id]) {
    STATE_TEMPLATES[state.id] = {
      destination: `${state.name}, Malaysia`,
      stateId: state.id,
      weather: { temp: "30°C", condition: "Partly Cloudy", rain: 30 },
      coverImage: "https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600",
      itinerary: [
        {
          day: 1, date: "", activities: [
            { time: "09:00", title: `Explore ${state.name} City Centre`, location: state.name, duration: "2h", type: "sightseeing", image: "https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 190, mapY: 80, description: state.highlight },
            { time: "12:00", title: "Local Hawker Food Lunch", location: state.name, duration: "1h", type: "food", image: "https://images.unsplash.com/photo-1750574500723-41b37958116b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 230, mapY: 130, description: "Taste authentic local cuisine." },
            { time: "14:30", title: "Cultural Heritage Site", location: state.name, duration: "2h", type: "culture", image: "https://images.unsplash.com/photo-1651607770337-2b3c011c4322?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400", mapX: 160, mapY: 150, description: "Discover local history and traditions." },
          ]
        }
      ],
    };
  }
});

export function generateItineraryFromTrip(tripData: {
  stateId: string;
  startDate: string;
  endDate: string;
  budget: Budget;
  interests: string[];
  pace: string;
}): StateItinerary {
  const template = STATE_TEMPLATES[tripData.stateId] || STATE_TEMPLATES["kuala-lumpur"];
  const base = {
    destination: template.destination || "Malaysia",
    stateId: tripData.stateId,
    weather: template.weather || { temp: "30°C", condition: "Partly Cloudy", rain: 30 },
    coverImage: template.coverImage || MOCK_ITINERARIES["1"].coverImage,
    documents: [
      { name: "MyKad / Passport", status: "verified" },
      { name: "Hotel Booking", status: "verified" },
      { name: "Travel Insurance", status: "pending" },
    ],
    packing: {
      clothing: [
        "Light breathable clothing",
        "Comfortable walking shoes",
        "Modest attire for temples",
        tripData.stateId === "pahang" ? "Warm jacket for highlands" : "Light rain jacket",
      ],
      essentials: [
        "Touch 'n Go card",
        "Portable charger",
        "Sun cream SPF50+",
        "Insect repellent",
      ],
    },
    itinerary: (template.itinerary || []).map((day, i) => ({
      ...day,
      date: tripData.startDate
        ? new Date(new Date(tripData.startDate).getTime() + i * 86400000).toLocaleDateString("en-MY", { month: "short", day: "numeric" })
        : day.date,
    })),
  } as StateItinerary;

  return base;
}
