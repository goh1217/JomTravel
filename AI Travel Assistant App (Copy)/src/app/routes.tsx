import { createBrowserRouter } from "react-router";
import { RootLayout } from "./components/RootLayout";
import { Dashboard } from "./pages/Dashboard";
import { PlanTrip } from "./pages/PlanTrip";
import { Itinerary } from "./pages/Itinerary";
import { Profile } from "./pages/Profile";
import { Community } from "./pages/Community";
import { NotFound } from "./pages/NotFound";

export const router = createBrowserRouter([
  {
    path: "/",
    Component: RootLayout,
    children: [
      { index: true, Component: Dashboard },
      { path: "plan", Component: PlanTrip },
      { path: "itinerary/:tripId", Component: Itinerary },
      { path: "profile", Component: Profile },
      { path: "community", Component: Community },
      { path: "*", Component: NotFound },
    ],
  },
]);
