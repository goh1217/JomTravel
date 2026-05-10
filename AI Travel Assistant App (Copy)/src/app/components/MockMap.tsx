export interface MapLocation {
  index: number;
  title: string;
  location: string;
  type: string;
  x: number;
  y: number;
  time: string;
}

interface MockMapProps {
  locations: MapLocation[];
  activeIndex: number;
  onSelectLocation: (index: number) => void;
  stateId?: string;
}

const typeColors: Record<string, string> = {
  culture: "#8B5CF6",
  food: "#F97316",
  sightseeing: "#3B82F6",
  nature: "#10B981",
  shopping: "#EC4899",
};

export function MockMap({ locations, activeIndex, onSelectLocation, stateId }: MockMapProps) {
  const activeLocation = locations[activeIndex];
  const routePoints = locations.map((l) => `${l.x},${l.y}`).join(" ");

  // Calculate label position to avoid going off-screen
  const getLabelPos = (x: number, y: number) => {
    const lx = Math.max(68, Math.min(x, 312));
    const above = y > 70;
    const ly = above ? y - 52 : y + 28;
    return { lx, ly, above };
  };

  // Determine map style based on state
  const isPenang = stateId === "penang";
  const isHighlands = stateId === "pahang";
  const isIsland = stateId === "kedah" || stateId === "terengganu";

  return (
    <div className="rounded-2xl overflow-hidden shadow-md border border-slate-200 bg-white">
      {/* Header */}
      <div className="px-4 pt-3 pb-1.5 flex items-center justify-between">
        <div className="flex items-center gap-2">
          <div className="w-2 h-2 rounded-full bg-blue-500 animate-pulse" />
          <span className="text-xs font-semibold text-slate-700">Route Map</span>
        </div>
        <span className="text-[10px] text-slate-400 bg-slate-100 px-2 py-0.5 rounded-full">
          {locations.length} stops • AI optimised
        </span>
      </div>

      {/* SVG Map */}
      <svg
        viewBox="0 0 380 230"
        className="w-full"
        xmlns="http://www.w3.org/2000/svg"
      >
        <defs>
          <linearGradient id="mapBg" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor={isHighlands ? "#E8F5E9" : isIsland ? "#E0F2FE" : "#EEF6FB"} />
            <stop offset="100%" stopColor={isHighlands ? "#C8E6C9" : isIsland ? "#BAE6FD" : "#D5EAF7"} />
          </linearGradient>
          <filter id="pinShadow" x="-30%" y="-30%" width="160%" height="160%">
            <feDropShadow dx="0" dy="2" stdDeviation="2.5" floodOpacity="0.22" />
          </filter>
          <filter id="labelShadow" x="-10%" y="-20%" width="120%" height="140%">
            <feDropShadow dx="0" dy="2" stdDeviation="3" floodOpacity="0.14" />
          </filter>
        </defs>

        {/* Background */}
        <rect width="380" height="230" fill="url(#mapBg)" />

        {/* Minor grid roads */}
        {[28, 58, 88, 118, 148, 178, 208].map((y) => (
          <line
            key={`gh${y}`}
            x1="0" y1={y} x2="380" y2={y}
            stroke="#C0D9EC" strokeWidth="1" opacity="0.55"
          />
        ))}
        {[38, 78, 118, 158, 198, 238, 278, 318, 358].map((x) => (
          <line
            key={`gv${x}`}
            x1={x} y1="0" x2={x} y2="230"
            stroke="#C0D9EC" strokeWidth="1" opacity="0.55"
          />
        ))}

        {/* Major roads */}
        <line x1="0" y1="108" x2="380" y2="108" stroke="#AACFE6" strokeWidth="3.5" />
        <line x1="0" y1="53" x2="380" y2="53" stroke="#AACFE6" strokeWidth="2.5" />
        <line x1="0" y1="168" x2="380" y2="168" stroke="#AACFE6" strokeWidth="2.5" />
        <line x1="188" y1="0" x2="188" y2="230" stroke="#AACFE6" strokeWidth="3.5" />
        <line x1="98" y1="0" x2="98" y2="230" stroke="#AACFE6" strokeWidth="2.5" />
        <line x1="278" y1="0" x2="278" y2="230" stroke="#AACFE6" strokeWidth="2.5" />

        {/* Road labels — Malaysian context */}
        {!isPenang && !isHighlands && !isIsland && (
          <>
            <text x="10" y="105" fontSize="6" fill="#94B4C8" fontWeight="500">JALAN AMPANG</text>
            <text x="10" y="165" fontSize="6" fill="#94B4C8" fontWeight="500">JALAN BUKIT BINTANG</text>
          </>
        )}
        {isPenang && (
          <>
            <text x="10" y="105" fontSize="6" fill="#94B4C8" fontWeight="500">JALAN PENANG</text>
            <text x="10" y="165" fontSize="6" fill="#94B4C8" fontWeight="500">LEBUH FARQUHAR</text>
          </>
        )}
        {isHighlands && (
          <>
            <text x="10" y="105" fontSize="6" fill="#94B4C8" fontWeight="500">JALAN TANAH RATA</text>
            <text x="10" y="165" fontSize="6" fill="#94B4C8" fontWeight="500">JALAN BOH</text>
          </>
        )}
        {isIsland && (
          <>
            <text x="10" y="105" fontSize="6" fill="#94B4C8" fontWeight="500">JALAN PANTAI CENANG</text>
            <text x="10" y="165" fontSize="6" fill="#94B4C8" fontWeight="500">JALAN KUAH</text>
          </>
        )}

        {/* River / water feature */}
        {!isHighlands && (
          <>
            <path
              d={isIsland
                ? "M330,0 Q340,50 330,100 Q320,150 335,200 Q345,220 330,230"
                : "M348,0 Q355,45 350,90 Q345,135 352,180 Q358,210 348,230"}
              stroke={isIsland ? "#60B8E0" : "#8BC4E0"}
              strokeWidth="9"
              fill="none"
              opacity="0.5"
              strokeLinecap="round"
            />
            <text
              x={isIsland ? "338" : "352"}
              y="115"
              fontSize="6"
              fill="#6AAFC8"
              fontWeight="500"
              transform={isIsland ? "rotate(90, 338, 115)" : "rotate(90, 352, 115)"}
            >
              {isIsland ? "ANDAMAN SEA" : isPenang ? "PENANG STRAIT" : "SUNGAI KLANG"}
            </text>
          </>
        )}

        {/* Park / green area */}
        {!isIsland && (
          <>
            <rect
              x={isPenang ? "150" : "162"}
              y={isHighlands ? "60" : "80"}
              width="52"
              height="52"
              rx="7"
              fill={isHighlands ? "#6DB66D" : "#A8D5A2"}
              opacity="0.5"
            />
            <text
              x={isPenang ? "176" : "188"}
              y={isHighlands ? "89" : "109"}
              textAnchor="middle"
              fontSize="6"
              fill={isHighlands ? "#2D6B2D" : "#5A9E58"}
              fontWeight="600"
            >
              {isPenang ? "BOTANICAL" : isHighlands ? "TEA" : "KLCC"}
            </text>
            <text
              x={isPenang ? "176" : "188"}
              y={isHighlands ? "97" : "117"}
              textAnchor="middle"
              fontSize="6"
              fill={isHighlands ? "#2D6B2D" : "#5A9E58"}
              fontWeight="600"
            >
              {isPenang ? "GARDEN" : isHighlands ? "ESTATE" : "PARK"}
            </text>
          </>
        )}

        {/* LRT line indicator for KL */}
        {!isPenang && !isHighlands && !isIsland && (
          <>
            <line x1="0" y1="130" x2="280" y2="130" stroke="#E11D48" strokeWidth="3" opacity="0.4" strokeDasharray="8 4" />
            <text x="10" y="128" fontSize="5.5" fill="#E11D48" fontWeight="700" opacity="0.7">LRT KELANA JAYA</text>
          </>
        )}

        {/* Grab pickup zone indicator */}
        <circle cx="310" cy="185" r="18" fill="#00B14F" opacity="0.12" />
        <text x="310" y="189" textAnchor="middle" fontSize="6" fill="#00B14F" fontWeight="700">GRAB</text>
        <text x="310" y="197" textAnchor="middle" fontSize="5" fill="#00B14F">ZONE</text>

        {/* Route dashed line */}
        <polyline
          points={routePoints}
          fill="none"
          stroke="#3B82F6"
          strokeWidth="2.5"
          strokeDasharray="9 5"
          strokeLinecap="round"
          strokeLinejoin="round"
          opacity="0.72"
        />

        {/* Midpoint dots on route */}
        {locations.slice(0, -1).map((loc, i) => {
          const next = locations[i + 1];
          const mx = (loc.x + next.x) / 2;
          const my = (loc.y + next.y) / 2;
          return (
            <circle key={`mp${i}`} cx={mx} cy={my} r="3" fill="#93C5FD" opacity="0.85" />
          );
        })}

        {/* Location pins */}
        {locations.map((loc, i) => {
          const isActive = i === activeIndex;
          const color = typeColors[loc.type] || "#3B82F6";
          const r = isActive ? 16 : 12;
          return (
            <g key={i} onClick={() => onSelectLocation(i)} style={{ cursor: "pointer" }}>
              <circle cx={loc.x} cy={loc.y + 3} r={r + 1} fill="rgba(0,0,0,0.15)" />
              {isActive && (
                <circle
                  cx={loc.x} cy={loc.y} r={r + 7}
                  fill="none"
                  stroke={color}
                  strokeWidth="1.5"
                  opacity="0.35"
                />
              )}
              <circle
                cx={loc.x} cy={loc.y} r={r}
                fill={isActive ? color : "white"}
                stroke={color}
                strokeWidth="2.5"
                filter="url(#pinShadow)"
              />
              <text
                x={loc.x} y={loc.y + 4.5}
                textAnchor="middle"
                fontSize={isActive ? "11" : "9"}
                fontWeight="800"
                fill={isActive ? "white" : color}
              >
                {i + 1}
              </text>
            </g>
          );
        })}

        {/* Active location callout */}
        {activeLocation && (() => {
          const { lx, ly, above } = getLabelPos(activeLocation.x, activeLocation.y);
          const lineY1 = above ? activeLocation.y - 18 : activeLocation.y + 18;
          const lineY2 = above ? ly + 28 : ly;
          return (
            <g>
              <line
                x1={activeLocation.x} y1={lineY1}
                x2={lx} y2={lineY2}
                stroke="#94A3B8" strokeWidth="1"
                strokeDasharray="3 2" opacity="0.6"
              />
              <rect
                x={lx - 65} y={ly}
                width="130" height="30"
                rx="9"
                fill="white"
                stroke="#E2E8F0"
                strokeWidth="1"
                filter="url(#labelShadow)"
              />
              <text
                x={lx} y={ly + 12}
                textAnchor="middle"
                fontSize="8.5"
                fontWeight="700"
                fill="#1E293B"
              >
                {activeLocation.title.length > 22
                  ? activeLocation.title.substring(0, 22) + "…"
                  : activeLocation.title}
              </text>
              <text
                x={lx} y={ly + 23}
                textAnchor="middle"
                fontSize="7"
                fill="#64748B"
              >
                {activeLocation.location} · {activeLocation.time}
              </text>
            </g>
          );
        })()}
      </svg>

      {/* Stop legend */}
      <div className="px-4 pb-3 pt-1 flex items-center gap-2 overflow-x-auto no-scrollbar">
        {locations.map((loc, i) => {
          const color = typeColors[loc.type] || "#3B82F6";
          const isActive = i === activeIndex;
          return (
            <button
              key={i}
              onClick={() => onSelectLocation(i)}
              className={`flex items-center gap-1.5 px-2.5 py-1 rounded-full shrink-0 transition-all border text-xs ${
                isActive
                  ? "border-blue-300 bg-blue-50 text-blue-700"
                  : "border-slate-200 bg-white text-slate-500 hover:border-slate-300"
              }`}
            >
              <span
                className="w-4 h-4 rounded-full flex items-center justify-center text-[8px] text-white font-bold shrink-0"
                style={{ backgroundColor: color }}
              >
                {i + 1}
              </span>
              <span className="truncate max-w-[70px]">{loc.location}</span>
            </button>
          );
        })}
      </div>
    </div>
  );
}
