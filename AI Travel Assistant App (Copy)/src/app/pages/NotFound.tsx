import { Link } from "react-router";

export function NotFound() {
  return (
    <div className="flex flex-col items-center justify-center h-full min-h-[400px] px-6 text-center">
      <div className="text-6xl mb-4">🗺️</div>
      <h1 className="text-slate-800 text-2xl font-bold mb-2">Lost in Transit!</h1>
      <p className="text-slate-500 text-sm mb-8">
        This page doesn't exist on our travel map.
      </p>
      <Link
        to="/"
        className="inline-flex items-center gap-2 px-6 py-3 bg-gradient-to-r from-blue-600 to-purple-600 text-white rounded-xl text-sm font-semibold shadow-md shadow-blue-500/25 hover:shadow-lg transition-shadow"
      >
        Back to Home
      </Link>
    </div>
  );
}
