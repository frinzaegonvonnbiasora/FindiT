import React, { useState, useMemo } from 'react';
import { useFindIt } from '../services/findItStore';
import { ItemReport, ITEM_STATUS_FLOW, ItemStatus } from '../types/models';
import { formatCampusDate } from './HomeView';
import {
  Plus,
  Edit3,
  Trash2,
  Eye,
  AlertCircle,
  MapPin,
  ShieldCheck,
  CheckCircle2,
  ArrowRight,
} from 'lucide-react';

interface MyReportsViewProps {
  onSelectItem: (item: ItemReport) => void;
  onEditItem: (item: ItemReport) => void;
  onCreateNew: () => void;
}

export function getLifecycleBadgeConfig(status: ItemStatus): {
  label: string;
  description: string;
  chipClasses: string;
  activeButtonClasses: string;
  dotClasses: string;
  stepIndex: number;
  Icon: React.FC<{ className?: string }>;
} {
  switch (status) {
    case 'lost':
      return {
        label: 'LOST',
        description: 'Searching campus',
        chipClasses:
          'bg-red-50 dark:bg-red-950/70 text-red-700 dark:text-red-300 border border-red-200 dark:border-red-800/80',
        activeButtonClasses:
          'bg-red-600 text-white border-red-600 shadow-xs',
        dotClasses: 'bg-red-600 dark:bg-red-400',
        stepIndex: 0,
        Icon: AlertCircle,
      };
    case 'found':
      return {
        label: 'FOUND',
        description: 'Located & secured',
        chipClasses:
          'bg-emerald-50 dark:bg-emerald-950/70 text-emerald-700 dark:text-emerald-300 border border-emerald-200 dark:border-emerald-800/80',
        activeButtonClasses:
          'bg-emerald-600 text-white border-emerald-600 shadow-xs',
        dotClasses: 'bg-emerald-600 dark:bg-emerald-400',
        stepIndex: 1,
        Icon: MapPin,
      };
    case 'claimed':
      return {
        label: 'CLAIMED',
        description: 'Owner verified',
        chipClasses:
          'bg-amber-50 dark:bg-amber-950/70 text-amber-800 dark:text-amber-300 border border-amber-200 dark:border-amber-800/80',
        activeButtonClasses:
          'bg-amber-500 text-slate-950 border-amber-500 shadow-xs',
        dotClasses: 'bg-amber-500 dark:bg-amber-400',
        stepIndex: 2,
        Icon: ShieldCheck,
      };
    case 'returned':
      return {
        label: 'RETURNED',
        description: 'Recovery complete',
        chipClasses:
          'bg-blue-50 dark:bg-slate-800 text-blue-700 dark:text-slate-200 border border-blue-200 dark:border-slate-700',
        activeButtonClasses:
          'bg-slate-700 dark:bg-blue-600 text-white border-slate-700 dark:border-blue-600 shadow-xs',
        dotClasses: 'bg-blue-600 dark:bg-slate-400',
        stepIndex: 3,
        Icon: CheckCircle2,
      };
  }
}

export const MyReportsView: React.FC<MyReportsViewProps> = ({
  onSelectItem,
  onEditItem,
  onCreateNew,
}) => {
  const { currentUser, myReports, updateItemStatus, deleteItem } = useFindIt();
  const [confirmDeleteId, setConfirmDeleteId] = useState<string | null>(null);
  const [filterStatus, setFilterStatus] = useState<'all' | ItemStatus>('all');
  const [brokenImages, setBrokenImages] = useState<Record<string, boolean>>({});

  const statusSummary = useMemo(() => {
    return {
      all: myReports.length,
      lost: myReports.filter((r) => r.status === 'lost').length,
      found: myReports.filter((r) => r.status === 'found').length,
      claimed: myReports.filter((r) => r.status === 'claimed').length,
      returned: myReports.filter((r) => r.status === 'returned').length,
    };
  }, [myReports]);

  const filteredReports = useMemo(() => {
    if (filterStatus === 'all') return myReports;
    return myReports.filter((r) => r.status === filterStatus);
  }, [myReports, filterStatus]);

  if (!currentUser) {
    return (
      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-12 text-center">
        <p className="text-base font-semibold text-slate-900 dark:text-white">
          Sign in required to manage your campus reports
        </p>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {/* Header & Lifecycle Summary Filters */}
      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-6 sm:p-8 transition-colors space-y-6">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <p className="text-xs font-semibold text-blue-600 dark:text-blue-400">
              Reporter Lifecycle Console
            </p>
            <h1 className="text-2xl font-bold text-slate-900 dark:text-white tracking-tight mt-1">
              My Campus Reports
            </h1>
            <p className="text-sm text-slate-600 dark:text-slate-400 mt-1">
              Track and transition the recovery lifecycle of items reported under{' '}
              <span className="font-mono text-slate-800 dark:text-slate-200">
                {currentUser.email}
              </span>
              .
            </p>
          </div>
          <button
            type="button"
            onClick={onCreateNew}
            className="py-2.5 px-4 bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 text-white text-xs font-semibold rounded-lg inline-flex items-center gap-2 whitespace-nowrap self-start sm:self-auto cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            <span>New Item Report</span>
          </button>
        </div>

        {/* Interactive Lifecycle Status Filter Bar with Color-Coded Indicators */}
        <div className="pt-5 border-t border-slate-100 dark:border-slate-800 flex flex-wrap items-center gap-2">
          <button
            type="button"
            onClick={() => setFilterStatus('all')}
            className={`px-3.5 py-2 rounded-lg text-xs font-semibold transition-colors inline-flex items-center gap-2 cursor-pointer ${
              filterStatus === 'all'
                ? 'bg-slate-900 dark:bg-white text-white dark:text-slate-900'
                : 'bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 hover:bg-slate-200 dark:hover:bg-slate-700'
            }`}
          >
            <span>All Reports</span>
            <span className="font-mono tabular-nums opacity-80">
              ({statusSummary.all})
            </span>
          </button>

          {ITEM_STATUS_FLOW.map((st) => {
            const cfg = getLifecycleBadgeConfig(st);
            const isSelected = filterStatus === st;
            const count = statusSummary[st];
            return (
              <button
                key={st}
                type="button"
                onClick={() => setFilterStatus(st)}
                className={`px-3.5 py-2 rounded-lg text-xs font-semibold transition-colors inline-flex items-center gap-2 cursor-pointer ${
                  isSelected
                    ? cfg.activeButtonClasses
                    : `${cfg.chipClasses} hover:opacity-90`
                }`}
              >
                <span
                  className={`w-2 h-2 rounded-full ${
                    isSelected ? 'bg-current' : cfg.dotClasses
                  }`}
                />
                <span>{cfg.label}</span>
                <span className="font-mono tabular-nums opacity-85">
                  ({count})
                </span>
              </button>
            );
          })}
        </div>
      </div>

      {/* Reports List */}
      {filteredReports.length === 0 ? (
        <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-12 text-center">
          <p className="text-base font-semibold text-slate-900 dark:text-white">
            {filterStatus === 'all'
              ? 'You haven’t submitted any reports yet'
              : `No reports currently in ${filterStatus.toUpperCase()} status`}
          </p>
          <p className="text-sm text-slate-500 dark:text-slate-400 mt-1 max-w-md mx-auto">
            Items you report as lost or found will appear here with color-coded status chips and full lifecycle controls.
          </p>
          <div className="mt-5 flex items-center justify-center gap-3">
            {filterStatus !== 'all' && (
              <button
                type="button"
                onClick={() => setFilterStatus('all')}
                className="py-2.5 px-4 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-800 dark:text-slate-200 text-xs font-semibold rounded-lg cursor-pointer"
              >
                Show All My Reports
              </button>
            )}
            <button
              type="button"
              onClick={onCreateNew}
              className="py-2.5 px-4 bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 text-white text-xs font-semibold rounded-lg inline-flex items-center gap-2 cursor-pointer"
            >
              <Plus className="w-4 h-4" />
              <span>Submit New Report</span>
            </button>
          </div>
        </div>
      ) : (
        <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl divide-y divide-slate-200 dark:divide-slate-800">
          {filteredReports.map((item) => {
            const badge = getLifecycleBadgeConfig(item.status);
            const StatusIcon = badge.Icon;
            const isDeleting = confirmDeleteId === item.id;
            const hasValidImage = item.imageUrl && !brokenImages[item.id];

            return (
              <div
                key={item.id}
                className="p-6 flex flex-col gap-5 transition-colors hover:bg-slate-50/60 dark:hover:bg-slate-800/30"
              >
                <div className="flex flex-col lg:flex-row lg:items-start justify-between gap-6">
                  {/* Left: Thumbnail + Item Details + Visual Status Chip */}
                  <div className="flex flex-col sm:flex-row items-start gap-4 max-w-3xl">
                    {/* Compact Item Thumbnail */}
                    <div
                      onClick={() => onSelectItem(item)}
                      className="w-full sm:w-28 h-28 rounded-lg bg-slate-100 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 overflow-hidden shrink-0 cursor-pointer"
                    >
                      {hasValidImage ? (
                        <img
                          src={item.imageUrl}
                          alt={item.title}
                          referrerPolicy="no-referrer"
                          onError={() =>
                            setBrokenImages((prev) => ({
                              ...prev,
                              [item.id]: true,
                            }))
                          }
                          className="w-full h-full object-cover"
                        />
                      ) : (
                        <div className="w-full h-full flex flex-col items-center justify-center p-2 text-center">
                          <span className="text-[10px] font-mono uppercase text-slate-400">
                            {item.category}
                          </span>
                        </div>
                      )}
                    </div>

                    <div className="space-y-2">
                      {/* Visual Color-Coded Status Chip + Item Metadata */}
                      <div className="flex flex-wrap items-center gap-2.5 text-xs">
                        <span
                          className={`inline-flex items-center gap-1.5 px-2.5 py-1 rounded-md text-xs font-bold tracking-tight ${badge.chipClasses}`}
                        >
                          <StatusIcon className="w-3.5 h-3.5 shrink-0" />
                          <span>{badge.label}</span>
                          <span className="font-normal opacity-80">
                            · {badge.description}
                          </span>
                        </span>

                        <span className="text-slate-600 dark:text-slate-300 font-medium">
                          {item.category}
                        </span>
                        <span className="text-slate-300 dark:text-slate-700">·</span>
                        <span className="text-slate-500 dark:text-slate-400 font-mono tabular-nums">
                          {formatCampusDate(item.dateLostOrFound)}
                        </span>
                      </div>

                      <h2
                        onClick={() => onSelectItem(item)}
                        className="text-base font-bold text-slate-900 dark:text-white hover:text-blue-600 dark:hover:text-blue-400 cursor-pointer transition-colors"
                      >
                        {item.title}
                      </h2>

                      <p className="text-xs text-slate-600 dark:text-slate-400 line-clamp-2 leading-relaxed">
                        {item.description}
                      </p>

                      <p className="text-xs text-slate-500 dark:text-slate-400">
                        Location:{' '}
                        <span className="font-medium text-slate-700 dark:text-slate-300">
                          {item.location}
                        </span>
                        <span className="mx-1.5 text-slate-300 dark:text-slate-700">
                          ·
                        </span>
                        Contact:{' '}
                        <span className="font-mono text-slate-700 dark:text-slate-300">
                          {item.contactInfo}
                        </span>
                      </p>
                    </div>
                  </div>

                  {/* Right: View / Edit / Delete Action Buttons */}
                  <div className="flex items-center gap-2 shrink-0 self-start">
                    <button
                      type="button"
                      onClick={() => onSelectItem(item)}
                      className="py-1.5 px-3 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 transition-colors cursor-pointer"
                    >
                      <Eye className="w-3.5 h-3.5" />
                      <span>Details</span>
                    </button>
                    <button
                      type="button"
                      onClick={() => onEditItem(item)}
                      className="py-1.5 px-3 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 transition-colors cursor-pointer"
                    >
                      <Edit3 className="w-3.5 h-3.5" />
                      <span>Edit</span>
                    </button>

                    {isDeleting ? (
                      <div className="flex items-center gap-1.5">
                        <button
                          type="button"
                          onClick={() => {
                            deleteItem(item.id);
                            setConfirmDeleteId(null);
                          }}
                          className="py-1.5 px-3 bg-red-600 hover:bg-red-500 text-white text-xs font-semibold rounded-lg cursor-pointer"
                        >
                          Confirm Delete
                        </button>
                        <button
                          type="button"
                          onClick={() => setConfirmDeleteId(null)}
                          className="py-1.5 px-2.5 bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300 text-xs font-semibold rounded-lg cursor-pointer"
                        >
                          Cancel
                        </button>
                      </div>
                    ) : (
                      <button
                        type="button"
                        onClick={() => setConfirmDeleteId(item.id)}
                        className="py-1.5 px-3 bg-red-50 dark:bg-red-950/60 hover:bg-red-100 dark:hover:bg-red-900/70 text-red-700 dark:text-red-300 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 transition-colors cursor-pointer"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                        <span>Delete</span>
                      </button>
                    )}
                  </div>
                </div>

                {/* Interactive Lifecycle Transition Pipeline (Lost -> Found -> Claimed -> Returned) */}
                <div className="pt-4 border-t border-slate-100 dark:border-slate-800/80 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                  <span className="text-[11px] font-semibold text-slate-500 dark:text-slate-400">
                    Lifecycle Stage Pipeline (Click to transition status):
                  </span>

                  <div className="flex flex-wrap items-center gap-1.5">
                    {ITEM_STATUS_FLOW.map((stage, idx) => {
                      const stageCfg = getLifecycleBadgeConfig(stage);
                      const StageIcon = stageCfg.Icon;
                      const isCurrent = item.status === stage;
                      const isCompleted = idx < badge.stepIndex;

                      return (
                        <React.Fragment key={stage}>
                          <button
                            type="button"
                            onClick={() => updateItemStatus(item.id, stage)}
                            className={`px-3 py-1.5 rounded-lg text-xs font-bold inline-flex items-center gap-1.5 transition-all cursor-pointer ${
                              isCurrent
                                ? stageCfg.activeButtonClasses
                                : isCompleted
                                ? `${stageCfg.chipClasses} opacity-90`
                                : 'bg-slate-100 dark:bg-slate-800/70 text-slate-500 dark:text-slate-400 border border-transparent hover:border-slate-300 dark:hover:border-slate-700'
                            }`}
                          >
                            <StageIcon className="w-3.5 h-3.5 shrink-0" />
                            <span>{stageCfg.label}</span>
                          </button>
                          {idx < ITEM_STATUS_FLOW.length - 1 && (
                            <ArrowRight className="w-3.5 h-3.5 text-slate-300 dark:text-slate-700 hidden sm:inline-block" />
                          )}
                        </React.Fragment>
                      );
                    })}
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};
