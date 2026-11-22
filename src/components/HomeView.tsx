import React, { useState, useMemo } from 'react';
import { useFindIt } from '../services/findItStore';
import {
  ItemReport,
  ITEM_CATEGORIES,
  ItemCategory,
  ItemStatus,
} from '../types/models';
import campusHeroImg from '../assets/images/campus_quad_hero_1791263801378.jpg';
import {
  Search,
  X,
  Plus,
  SlidersHorizontal,
  ArrowUpRight,
  MapPin,
} from 'lucide-react';

interface HomeViewProps {
  onSelectItem: (item: ItemReport) => void;
  onNavigateReport: (initialType?: 'lost' | 'found') => void;
  isMobileViewport?: boolean;
}

export function getStatusMeta(status: ItemStatus): {
  label: string;
  colorClass: string;
  dotClass: string;
} {
  switch (status) {
    case 'lost':
      return {
        label: 'LOST',
        colorClass: 'text-red-600 dark:text-red-400',
        dotClass: 'bg-red-600 dark:bg-red-400',
      };
    case 'found':
      return {
        label: 'FOUND',
        colorClass: 'text-emerald-600 dark:text-emerald-400',
        dotClass: 'bg-emerald-600 dark:bg-emerald-400',
      };
    case 'claimed':
      return {
        label: 'CLAIMED',
        colorClass: 'text-amber-600 dark:text-amber-400',
        dotClass: 'bg-amber-500 dark:bg-amber-400',
      };
    case 'returned':
      return {
        label: 'RETURNED',
        colorClass: 'text-slate-600 dark:text-slate-400',
        dotClass: 'bg-slate-500 dark:bg-slate-400',
      };
  }
}

export function formatCampusDate(isoString: string): string {
  try {
    const date = new Date(isoString);
    return date.toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      year: 'numeric',
    });
  } catch {
    return isoString;
  }
}

const CAMPUS_HUBS = [
  { id: 'All', label: 'All Campus Zones', desk: 'All 14 Building Desks' },
  { id: 'Green Library', label: 'Green Library', desk: '1st Fl Circulation Desk' },
  { id: 'Tresidder', label: 'Tresidder Union', desk: '2nd Fl Info Counter' },
  { id: 'Huang Engineering', label: 'Huang Engineering', desk: 'Atrium Security' },
  { id: 'Arrillaga', label: 'Arrillaga Rec', desk: 'Equipment Issue Desk' },
  { id: 'Sapp Center', label: 'Sapp Science Center', desk: 'Lab Operations Office' },
];

export const HomeView: React.FC<HomeViewProps> = ({
  onSelectItem,
  onNavigateReport,
  isMobileViewport = false,
}) => {
  const { items } = useFindIt();

  const [segmentFilter, setSegmentFilter] = useState<'all' | 'lost' | 'found'>('all');
  const [selectedCategory, setSelectedCategory] = useState<'All' | ItemCategory>('All');
  const [selectedHub, setSelectedHub] = useState<string>('All');
  const [statusFilter, setStatusFilter] = useState<'all' | ItemStatus>('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [brokenImages, setBrokenImages] = useState<Record<string, boolean>>({});
  const [heroImgError, setHeroImgError] = useState(false);

  const filteredItems = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return items.filter((item) => {
      const matchesSegment =
        segmentFilter === 'all' || item.type === segmentFilter;
      const matchesCategory =
        selectedCategory === 'All' || item.category === selectedCategory;
      const matchesHub =
        selectedHub === 'All' ||
        item.location.toLowerCase().includes(selectedHub.toLowerCase());
      const matchesStatus =
        statusFilter === 'all' || item.status === statusFilter;
      const matchesSearch =
        q.length === 0 ||
        item.title.toLowerCase().includes(q) ||
        item.description.toLowerCase().includes(q) ||
        item.location.toLowerCase().includes(q) ||
        item.category.toLowerCase().includes(q) ||
        item.reporterName.toLowerCase().includes(q);

      return (
        matchesSegment &&
        matchesCategory &&
        matchesHub &&
        matchesStatus &&
        matchesSearch
      );
    });
  }, [items, segmentFilter, selectedCategory, selectedHub, statusFilter, searchQuery]);

  const counts = useMemo(() => {
    return {
      total: items.length,
      lost: items.filter((i) => i.status === 'lost').length,
      found: items.filter((i) => i.status === 'found').length,
      claimedOrReturned: items.filter(
        (i) => i.status === 'claimed' || i.status === 'returned'
      ).length,
    };
  }, [items]);

  const resetFilters = () => {
    setSegmentFilter('all');
    setSelectedCategory('All');
    setSelectedHub('All');
    setStatusFilter('all');
    setSearchQuery('');
  };

  return (
    <div className="space-y-8">
      {/* Editorial Architectural Campus Hero Banner */}
      <section className="relative rounded-2xl overflow-hidden border border-slate-200 dark:border-slate-800 bg-slate-950 text-white">
        {/* Background Media with Resilient Fallback & Measured Scrim */}
        {!heroImgError && (
          <img
            src={campusHeroImg}
            alt="University campus quad and library"
            referrerPolicy="no-referrer"
            onError={() => setHeroImgError(true)}
            className="absolute inset-0 w-full h-full object-cover object-center opacity-65"
          />
        )}
        <div
          className="absolute inset-0 bg-gradient-to-r from-slate-950/95 via-slate-950/85 to-slate-950/45"
          aria-hidden="true"
        />

        <div className="relative z-10 p-6 sm:p-10 lg:p-12">
          <div
            className={`flex flex-col ${
              isMobileViewport
                ? 'gap-6'
                : 'lg:flex-row lg:items-end lg:justify-between gap-8'
            }`}
          >
            <div className="max-w-2xl">
              <p className="text-xs font-semibold text-blue-400 tracking-wide mb-2.5">
                University Student & Faculty Belongings Registry
              </p>
              <h1 className="font-display text-3xl sm:text-5xl font-normal text-white tracking-tight leading-[1.08] text-balance">
                Every misplaced belonging on campus, tracked from report to recovery.
              </h1>
              <p className="text-sm sm:text-base text-slate-300 mt-3.5 leading-relaxed max-w-xl">
                Replace scattered group chats and bulletin boards with one verified campus directory across libraries, laboratories, dining commons, and recreation centers.
              </p>
            </div>

            <div className="flex flex-wrap items-center gap-3 shrink-0">
              <button
                type="button"
                onClick={() => onNavigateReport('lost')}
                className="py-3 px-5 bg-blue-600 hover:bg-blue-500 text-white text-xs font-semibold rounded-xl transition-colors flex items-center gap-2 whitespace-nowrap cursor-pointer shadow-sm"
              >
                <Plus className="w-4 h-4" />
                <span>Report Lost Item</span>
              </button>
              <button
                type="button"
                onClick={() => onNavigateReport('found')}
                className="py-3 px-5 bg-white/10 hover:bg-white/20 text-white border border-white/20 backdrop-blur-xs text-xs font-semibold rounded-xl transition-colors flex items-center gap-2 whitespace-nowrap cursor-pointer"
              >
                <Plus className="w-4 h-4 text-emerald-400" />
                <span>I Found Something</span>
              </button>
            </div>
          </div>

          {/* Quantitative Campus Ledger Metrics */}
          <div className="mt-8 pt-6 border-t border-white/15 grid grid-cols-2 sm:grid-cols-4 gap-6">
            <div>
              <p className="text-xs text-slate-300">Active Campus Reports</p>
              <p className="text-2xl font-bold text-white font-mono tabular-nums mt-0.5">
                {counts.total}
              </p>
            </div>
            <div>
              <p className="text-xs text-slate-300">Searching Campus (Lost)</p>
              <p className="text-2xl font-bold text-red-400 font-mono tabular-nums mt-0.5">
                {counts.lost}
              </p>
            </div>
            <div>
              <p className="text-xs text-slate-300">Held at Desk (Found)</p>
              <p className="text-2xl font-bold text-emerald-400 font-mono tabular-nums mt-0.5">
                {counts.found}
              </p>
            </div>
            <div>
              <p className="text-xs text-slate-300">Verified & Returned</p>
              <p className="text-2xl font-bold text-amber-300 font-mono tabular-nums mt-0.5">
                {counts.claimedOrReturned}
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* Interactive Campus Building Zones Strip */}
      <section className="space-y-3">
        <div className="flex items-center justify-between px-1">
          <div className="flex items-center gap-2">
            <MapPin className="w-4 h-4 text-blue-600 dark:text-blue-400" />
            <h2 className="text-xs font-bold uppercase tracking-wider text-slate-600 dark:text-slate-400">
              Filter by Campus Building & Recovery Hub
            </h2>
          </div>
          {selectedHub !== 'All' && (
            <button
              type="button"
              onClick={() => setSelectedHub('All')}
              className="text-xs text-blue-600 dark:text-blue-400 hover:underline font-medium cursor-pointer"
            >
              Show all buildings
            </button>
          )}
        </div>

        <div
          className={`grid gap-2.5 ${
            isMobileViewport
              ? 'grid-cols-2'
              : 'grid-cols-2 sm:grid-cols-3 lg:grid-cols-6'
          }`}
        >
          {CAMPUS_HUBS.map((hub) => {
            const isSelected = selectedHub === hub.id;
            const hubCount =
              hub.id === 'All'
                ? items.length
                : items.filter((i) =>
                    i.location.toLowerCase().includes(hub.id.toLowerCase())
                  ).length;

            return (
              <button
                key={hub.id}
                type="button"
                onClick={() => setSelectedHub(hub.id)}
                className={`p-3.5 rounded-xl border text-left transition-all cursor-pointer ${
                  isSelected
                    ? 'bg-slate-900 dark:bg-blue-600 text-white border-slate-900 dark:border-blue-500'
                    : 'bg-white dark:bg-slate-900 text-slate-800 dark:text-slate-200 border-slate-200 dark:border-slate-800 hover:border-slate-300 dark:hover:border-slate-700'
                }`}
              >
                <div className="flex items-center justify-between gap-2">
                  <span className="text-xs font-bold truncate">{hub.label}</span>
                  <span
                    className={`text-xs font-mono tabular-nums font-semibold ${
                      isSelected
                        ? 'text-blue-200'
                        : 'text-slate-400 dark:text-slate-500'
                    }`}
                  >
                    {hubCount}
                  </span>
                </div>
                <p
                  className={`text-[11px] mt-1 truncate ${
                    isSelected
                      ? 'text-slate-300 dark:text-blue-100'
                      : 'text-slate-500 dark:text-slate-400'
                  }`}
                >
                  {hub.desk}
                </p>
              </button>
            );
          })}
        </div>
      </section>

      {/* Search, Segmented Tabs & Category Controls */}
      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-5 space-y-4 transition-colors">
        <div
          className={`flex flex-col ${
            isMobileViewport
              ? 'gap-3'
              : 'md:flex-row md:items-center justify-between gap-4'
          }`}
        >
          {/* Live Search Bar */}
          <div className="relative flex-1">
            <Search className="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder='Search by title, description, or building (e.g., "Library 2nd Floor", "Gymnasium")...'
              className="w-full pl-10 pr-9 py-2.5 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 placeholder:text-slate-400 dark:placeholder:text-slate-500 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none transition-colors"
            />
            {searchQuery && (
              <button
                type="button"
                onClick={() => setSearchQuery('')}
                className="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 dark:hover:text-slate-200"
                aria-label="Clear search query"
              >
                <X className="w-4 h-4" />
              </button>
            )}
          </div>

          {/* Quick Segment Tabs: "All", "Lost Items", "Found Items" */}
          <div className="flex items-center gap-1 p-1 bg-slate-100 dark:bg-slate-950 border border-transparent dark:border-slate-800 rounded-lg shrink-0">
            {(
              [
                { id: 'all', label: 'All' },
                { id: 'lost', label: 'Lost Items' },
                { id: 'found', label: 'Found Items' },
              ] as const
            ).map((tab) => (
              <button
                key={tab.id}
                type="button"
                onClick={() => setSegmentFilter(tab.id)}
                className={`py-1.5 px-3.5 text-xs font-semibold rounded-md transition-colors whitespace-nowrap cursor-pointer ${
                  segmentFilter === tab.id
                    ? 'bg-white dark:bg-slate-800 text-slate-900 dark:text-white shadow-xs'
                    : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
                }`}
              >
                {tab.label}
              </button>
            ))}
          </div>
        </div>

        {/* Category Filter Controls & Lifecycle Status Filter */}
        <div className="pt-3 border-t border-slate-100 dark:border-slate-800 flex flex-col lg:flex-row lg:items-center justify-between gap-3">
          <div className="flex items-center gap-1.5 overflow-x-auto pb-1 lg:pb-0">
            <span className="text-xs font-medium text-slate-400 dark:text-slate-500 mr-1 flex items-center gap-1 shrink-0">
              <SlidersHorizontal className="w-3.5 h-3.5" />
              <span>Category:</span>
            </span>
            {(['All', ...ITEM_CATEGORIES] as const).map((cat) => {
              const active = selectedCategory === cat;
              return (
                <button
                  key={cat}
                  type="button"
                  onClick={() => setSelectedCategory(cat)}
                  className={`py-1.5 px-3 text-xs font-medium rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                    active
                      ? 'bg-slate-900 dark:bg-blue-600 text-white'
                      : 'bg-slate-100 dark:bg-slate-800/80 text-slate-600 dark:text-slate-300 hover:bg-slate-200 dark:hover:bg-slate-700 hover:text-slate-900 dark:hover:text-white'
                  }`}
                >
                  {cat}
                </button>
              );
            })}
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <label
              htmlFor="status-select"
              className="text-xs font-medium text-slate-500 dark:text-slate-400"
            >
              Status:
            </label>
            <select
              id="status-select"
              value={statusFilter}
              onChange={(e) =>
                setStatusFilter(e.target.value as 'all' | ItemStatus)
              }
              className="text-xs font-medium bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 rounded-md px-2.5 py-1.5 text-slate-700 dark:text-slate-200 focus:outline-none focus:border-blue-600 dark:focus:border-blue-500"
            >
              <option value="all">All Statuses</option>
              <option value="lost">LOST (Red)</option>
              <option value="found">FOUND (Green)</option>
              <option value="claimed">CLAIMED (Amber)</option>
              <option value="returned">RETURNED (Slate)</option>
            </select>
          </div>
        </div>
      </div>

      {/* Results Count & Active Filter Reset */}
      <div className="flex items-center justify-between text-xs text-slate-500 dark:text-slate-400 px-1">
        <span className="font-mono tabular-nums">
          Showing {filteredItems.length} of {items.length} campus reports
          {selectedHub !== 'All' ? ` in ${selectedHub}` : ''}
        </span>
        {(segmentFilter !== 'all' ||
          selectedCategory !== 'All' ||
          selectedHub !== 'All' ||
          statusFilter !== 'all' ||
          searchQuery.trim() !== '') && (
          <button
            type="button"
            onClick={resetFilters}
            className="text-blue-600 dark:text-blue-400 hover:underline font-medium cursor-pointer"
          >
            Clear active filters
          </button>
        )}
      </div>

      {/* Item Feed Grid */}
      {filteredItems.length === 0 ? (
        <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-12 text-center">
          <p className="text-base font-semibold text-slate-900 dark:text-white">
            No matching campus items found
          </p>
          <p className="text-sm text-slate-500 dark:text-slate-400 mt-1 max-w-md mx-auto">
            Try searching for a broader building name, switching categories, or logging a new campus report.
          </p>
          <div className="mt-5 flex items-center justify-center gap-3">
            <button
              type="button"
              onClick={resetFilters}
              className="py-2 px-4 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-800 dark:text-slate-200 text-xs font-semibold rounded-lg transition-colors cursor-pointer"
            >
              Reset Filters
            </button>
            <button
              type="button"
              onClick={() => onNavigateReport('lost')}
              className="py-2 px-4 bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 text-white text-xs font-semibold rounded-lg transition-colors cursor-pointer"
            >
              Report Missing Item
            </button>
          </div>
        </div>
      ) : (
        <div
          className={`grid gap-6 ${
            isMobileViewport
              ? 'grid-cols-1'
              : 'grid-cols-1 md:grid-cols-2 lg:grid-cols-3'
          }`}
        >
          {filteredItems.map((item) => {
            const statusMeta = getStatusMeta(item.status);
            const hasValidImage = item.imageUrl && !brokenImages[item.id];

            return (
              <article
                key={item.id}
                onClick={() => onSelectItem(item)}
                className="group bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl overflow-hidden hover:border-blue-500/60 dark:hover:border-blue-500/60 transition-all duration-200 hover:-translate-y-0.5 flex flex-col cursor-pointer"
              >
                {/* 4:3 Media Slot with Resilient Fallback */}
                <div className="aspect-4/3 w-full bg-slate-100 dark:bg-slate-800 relative overflow-hidden border-b border-slate-100 dark:border-slate-800">
                  {hasValidImage ? (
                    <img
                      src={item.imageUrl}
                      alt={item.title}
                      referrerPolicy="no-referrer"
                      onError={() =>
                        setBrokenImages((prev) => ({ ...prev, [item.id]: true }))
                      }
                      className="w-full h-full object-cover group-hover:scale-[1.03] transition-transform duration-200"
                    />
                  ) : (
                    <div className="w-full h-full flex flex-col items-center justify-center p-6 text-center bg-gradient-to-br from-slate-100 to-slate-200/70 dark:from-slate-800 dark:to-slate-900">
                      <span className="text-xs font-mono uppercase tracking-wider text-slate-500 dark:text-slate-400">
                        {item.category}
                      </span>
                      <span className="text-sm font-semibold text-slate-700 dark:text-slate-200 mt-1 line-clamp-1">
                        {item.title}
                      </span>
                    </div>
                  )}
                </div>

                {/* Card Body — Leads directly with quiet unboxed metadata kicker + primary title */}
                <div className="p-5 flex-1 flex flex-col justify-between">
                  <div>
                    {/* Unboxed inline metadata with typographic separators */}
                    <div className="flex items-center gap-1.5 text-xs">
                      <span
                        className={`inline-block w-2 h-2 rounded-full ${statusMeta.dotClass}`}
                        aria-hidden="true"
                      />
                      <span
                        className={`font-bold tracking-tight ${statusMeta.colorClass}`}
                      >
                        {statusMeta.label}
                      </span>
                      <span
                        className="text-slate-300 dark:text-slate-700"
                        aria-hidden="true"
                      >
                        ·
                      </span>
                      <span className="text-slate-600 dark:text-slate-300 font-medium">
                        {item.category}
                      </span>
                      <span
                        className="text-slate-300 dark:text-slate-700"
                        aria-hidden="true"
                      >
                        ·
                      </span>
                      <span className="text-slate-500 dark:text-slate-400 font-mono tabular-nums">
                        {formatCampusDate(item.dateLostOrFound)}
                      </span>
                    </div>

                    <h2 className="text-base font-bold text-slate-900 dark:text-white mt-2 group-hover:text-blue-600 dark:group-hover:text-blue-400 transition-colors line-clamp-1">
                      {item.title}
                    </h2>

                    <p className="text-xs text-slate-600 dark:text-slate-400 mt-1.5 line-clamp-2 leading-relaxed">
                      {item.description}
                    </p>
                  </div>

                  <div className="mt-4 pt-3.5 border-t border-slate-100 dark:border-slate-800 flex items-center justify-between gap-2 text-xs text-slate-500 dark:text-slate-400">
                    <div className="truncate">
                      <span className="font-medium text-slate-700 dark:text-slate-300">
                        {item.location}
                      </span>
                      <span
                        className="mx-1.5 text-slate-300 dark:text-slate-700"
                        aria-hidden="true"
                      >
                        ·
                      </span>
                      <span>{item.reporterName}</span>
                    </div>
                    <ArrowUpRight className="w-4 h-4 text-slate-400 dark:text-slate-500 group-hover:text-blue-600 dark:group-hover:text-blue-400 shrink-0 transition-transform group-hover:translate-x-0.5 group-hover:-translate-y-0.5" />
                  </div>
                </div>
              </article>
            );
          })}
        </div>
      )}

      {/* Editorial 3-Step Campus Recovery Protocol Section */}
      <section className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-2xl p-6 sm:p-8 transition-colors">
        <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 pb-6 border-b border-slate-100 dark:border-slate-800">
          <div>
            <p className="text-xs font-semibold text-blue-600 dark:text-blue-400">
              Standardized University Recovery Workflow
            </p>
            <h2 className="font-display text-2xl sm:text-3xl text-slate-900 dark:text-white mt-1">
              How Campus Belonging Recovery Works
            </h2>
          </div>
          <p className="text-xs text-slate-500 dark:text-slate-400 font-mono">
            Verified `.edu` accounts · 14 Campus Service Desks
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-6 pt-6">
          <div>
            <p className="text-xs font-mono font-semibold text-blue-600 dark:text-blue-400">
              01. Report & Geotag Building
            </p>
            <h3 className="text-sm font-bold text-slate-900 dark:text-white mt-1.5">
              Pinpoint the exact lecture hall or quad
            </h3>
            <p className="text-xs text-slate-600 dark:text-slate-400 mt-1.5 leading-relaxed">
              Submit a Lost or Found report with a photo, category, and building location so students searching by building floor find it immediately.
            </p>
          </div>

          <div>
            <p className="text-xs font-mono font-semibold text-amber-600 dark:text-amber-400">
              02. Verify Ownership via .edu Identity
            </p>
            <h3 className="text-sm font-bold text-slate-900 dark:text-white mt-1.5">
              Coordinate safely with campus peers
            </h3>
            <p className="text-xs text-slate-600 dark:text-slate-400 mt-1.5 leading-relaxed">
              Use the item detail modal to contact the reporter via verified university email or phone and confirm distinguishing marks or serial suffixes.
            </p>
          </div>

          <div>
            <p className="text-xs font-mono font-semibold text-emerald-600 dark:text-emerald-400">
              03. Transition Lifecycle to Returned
            </p>
            <h3 className="text-sm font-bold text-slate-900 dark:text-white mt-1.5">
              Close the loop in My Reports
            </h3>
            <p className="text-xs text-slate-600 dark:text-slate-400 mt-1.5 leading-relaxed">
              Once handed over at a library circulation desk or student union counter, mark the report as Claimed or Returned to keep the directory accurate.
            </p>
          </div>
        </div>
      </section>
    </div>
  );
};
