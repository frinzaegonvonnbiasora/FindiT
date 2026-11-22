import React, { useState } from 'react';
import { FindItProvider, useFindIt } from './services/findItStore';
import { ItemReport, ItemType } from './types/models';
import { HomeView } from './components/HomeView';
import { ReportItemView } from './components/ReportItemView';
import { MyReportsView } from './components/MyReportsView';
import { ProfileView } from './components/ProfileView';
import { AuthView } from './components/AuthView';
import { ItemDetailModal } from './components/ItemDetailModal';
import { FlutterCodeExplorer } from './components/FlutterCodeExplorer';
import { Smartphone, Monitor, Plus, Sun, Moon } from 'lucide-react';

type ActiveTab = 'feed' | 'report' | 'my_reports' | 'profile' | 'flutter_code';

const FindItShell: React.FC = () => {
  const { currentUser, myReports, isDarkMode, toggleDarkMode } = useFindIt();
  const [activeTab, setActiveTab] = useState<ActiveTab>('feed');
  const [reportInitialType, setReportInitialType] = useState<ItemType>('lost');
  const [editingItem, setEditingItem] = useState<ItemReport | null>(null);
  const [selectedItem, setSelectedItem] = useState<ItemReport | null>(null);
  const [viewportMode, setViewportMode] = useState<'web' | 'mobile'>('web');
  const [publishedBanner, setPublishedBanner] = useState<string | null>(null);

  const handleOpenReport = (type: ItemType = 'lost') => {
    setEditingItem(null);
    setReportInitialType(type);
    setActiveTab('report');
  };

  const handleEditItem = (item: ItemReport) => {
    setSelectedItem(null);
    setEditingItem(item);
    setActiveTab('report');
  };

  return (
    <div className="min-h-screen flex flex-col bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-slate-100 transition-colors duration-200">
      {/* Strict 3-Zone Top Bar Contract */}
      <header className="sticky top-0 z-30 bg-white dark:bg-slate-900 border-b border-slate-200 dark:border-slate-800 px-6 py-4 flex items-center justify-between gap-4 transition-colors duration-200">
        {/* Zone 1: Brand Title (Single text element wordmark) */}
        <a
          href="#feed"
          onClick={(e) => {
            e.preventDefault();
            setEditingItem(null);
            setActiveTab('feed');
          }}
          className="text-lg font-bold tracking-tight text-slate-900 dark:text-white whitespace-nowrap"
        >
          FindIT
        </a>

        {/* Zone 2: 5 Clean Text Navigation Links */}
        <nav className="hidden md:flex items-center gap-6 text-sm font-medium text-slate-600 dark:text-slate-400">
          <a
            href="#feed"
            onClick={(e) => {
              e.preventDefault();
              setEditingItem(null);
              setActiveTab('feed');
            }}
            className={`whitespace-nowrap transition-colors py-1 border-b-2 ${
              activeTab === 'feed'
                ? 'text-slate-900 dark:text-white border-slate-900 dark:border-white font-semibold'
                : 'border-transparent hover:text-slate-900 dark:hover:text-white hover:border-slate-300 dark:hover:border-slate-700'
            }`}
          >
            Campus Feed
          </a>
          <a
            href="#report"
            onClick={(e) => {
              e.preventDefault();
              handleOpenReport('lost');
            }}
            className={`whitespace-nowrap transition-colors py-1 border-b-2 ${
              activeTab === 'report'
                ? 'text-slate-900 dark:text-white border-slate-900 dark:border-white font-semibold'
                : 'border-transparent hover:text-slate-900 dark:hover:text-white hover:border-slate-300 dark:hover:border-slate-700'
            }`}
          >
            Report Item
          </a>
          <a
            href="#my-reports"
            onClick={(e) => {
              e.preventDefault();
              setEditingItem(null);
              setActiveTab('my_reports');
            }}
            className={`whitespace-nowrap transition-colors py-1 border-b-2 ${
              activeTab === 'my_reports'
                ? 'text-slate-900 dark:text-white border-slate-900 dark:border-white font-semibold'
                : 'border-transparent hover:text-slate-900 dark:hover:text-white hover:border-slate-300 dark:hover:border-slate-700'
            }`}
          >
            My Reports ({myReports.length})
          </a>
          <a
            href="#profile"
            onClick={(e) => {
              e.preventDefault();
              setEditingItem(null);
              setActiveTab('profile');
            }}
            className={`whitespace-nowrap transition-colors py-1 border-b-2 ${
              activeTab === 'profile'
                ? 'text-slate-900 dark:text-white border-slate-900 dark:border-white font-semibold'
                : 'border-transparent hover:text-slate-900 dark:hover:text-white hover:border-slate-300 dark:hover:border-slate-700'
            }`}
          >
            Campus Profile
          </a>
          <a
            href="#flutter-code"
            onClick={(e) => {
              e.preventDefault();
              setEditingItem(null);
              setActiveTab('flutter_code');
            }}
            className={`whitespace-nowrap transition-colors py-1 border-b-2 ${
              activeTab === 'flutter_code'
                ? 'text-blue-600 dark:text-blue-400 border-blue-600 dark:border-blue-400 font-semibold'
                : 'border-transparent hover:text-slate-900 dark:hover:text-white hover:border-slate-300 dark:hover:border-slate-700'
            }`}
          >
            Flutter & Firebase Code
          </a>
        </nav>

        {/* Zone 3: Primary Actions (Theme Toggle, Layout Toggle & Report CTA) */}
        <div className="flex items-center gap-2.5 shrink-0">
          <button
            type="button"
            onClick={toggleDarkMode}
            className="px-3 py-2 text-xs font-semibold text-slate-700 dark:text-slate-200 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 rounded-lg transition-colors inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer"
            aria-label={isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode'}
            title={isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode'}
          >
            {isDarkMode ? (
              <>
                <Sun className="w-3.5 h-3.5 text-amber-400" />
                <span>Light</span>
              </>
            ) : (
              <>
                <Moon className="w-3.5 h-3.5 text-slate-700" />
                <span>Dark</span>
              </>
            )}
          </button>

          <button
            type="button"
            onClick={() =>
              setViewportMode((prev) => (prev === 'web' ? 'mobile' : 'web'))
            }
            className="hidden sm:inline-flex px-3 py-2 text-xs font-semibold text-slate-700 dark:text-slate-200 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 rounded-lg transition-colors items-center gap-1.5 whitespace-nowrap cursor-pointer"
            title="Switch between Responsive Web and Mobile Layout Preview"
          >
            {viewportMode === 'web' ? (
              <>
                <Smartphone className="w-3.5 h-3.5" />
                <span>Mobile</span>
              </>
            ) : (
              <>
                <Monitor className="w-3.5 h-3.5" />
                <span>Web</span>
              </>
            )}
          </button>

          <button
            type="button"
            onClick={() => handleOpenReport('lost')}
            className="px-4 py-2 text-xs font-semibold text-white bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 rounded-lg transition-colors inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer"
          >
            <Plus className="w-3.5 h-3.5" />
            <span>Report Item</span>
          </button>
        </div>
      </header>

      {/* Mobile Navigation Bar for Narrow Screens */}
      <div className="md:hidden bg-white dark:bg-slate-900 border-b border-slate-200 dark:border-slate-800 px-4 py-2 flex items-center gap-4 overflow-x-auto text-xs font-medium text-slate-600 dark:text-slate-400">
        {(
          [
            { id: 'feed', label: 'Feed' },
            { id: 'report', label: 'Report' },
            { id: 'my_reports', label: `My Reports (${myReports.length})` },
            { id: 'profile', label: 'Profile' },
            { id: 'flutter_code', label: 'Flutter Code' },
          ] as const
        ).map((item) => (
          <button
            key={item.id}
            type="button"
            onClick={() => {
              setEditingItem(null);
              setActiveTab(item.id);
            }}
            className={`py-1 whitespace-nowrap ${
              activeTab === item.id
                ? 'text-slate-900 dark:text-white font-bold underline underline-offset-4'
                : 'text-slate-600 dark:text-slate-400'
            }`}
          >
            {item.label}
          </button>
        ))}
      </div>

      {/* Main Content Viewport */}
      <main className="flex-1 py-8 px-4 sm:px-6">
        <div
          className={`mx-auto transition-all duration-200 ${
            viewportMode === 'mobile'
              ? 'max-w-[430px] bg-slate-50 dark:bg-slate-950 border border-slate-300 dark:border-slate-800 rounded-3xl p-4 shadow-xs'
              : 'max-w-[1200px]'
          }`}
        >
          {!currentUser && activeTab !== 'flutter_code' ? (
            <AuthView onSuccess={() => setActiveTab('feed')} />
          ) : (
            <>
              {publishedBanner && activeTab === 'feed' && (
                <div className="mb-6 p-4 bg-emerald-50 dark:bg-emerald-950/60 border border-emerald-200 dark:border-emerald-800 rounded-xl flex items-center justify-between gap-4 text-xs font-semibold text-emerald-800 dark:text-emerald-200">
                  <span>{publishedBanner}</span>
                  <button
                    type="button"
                    onClick={() => setPublishedBanner(null)}
                    className="text-emerald-700 dark:text-emerald-300 hover:underline cursor-pointer"
                  >
                    Dismiss
                  </button>
                </div>
              )}

              {activeTab === 'feed' && (
                <HomeView
                  isMobileViewport={viewportMode === 'mobile'}
                  onSelectItem={(item) => setSelectedItem(item)}
                  onNavigateReport={(type) => handleOpenReport(type)}
                />
              )}

              {activeTab === 'report' && (
                <ReportItemView
                  initialType={reportInitialType}
                  editingItem={editingItem}
                  onComplete={(savedItem) => {
                    const wasEditing = Boolean(editingItem);
                    setEditingItem(null);
                    setActiveTab('feed');
                    if (savedItem) {
                      setPublishedBanner(
                        wasEditing
                          ? `Updated campus report: "${savedItem.title}"`
                          : `Published to Campus Directory: "${savedItem.title}"`
                      );
                      setTimeout(() => setPublishedBanner(null), 5000);
                    }
                    window.scrollTo({ top: 0, behavior: 'smooth' });
                  }}
                  onCancel={() => {
                    setEditingItem(null);
                    setActiveTab('feed');
                  }}
                />
              )}

              {activeTab === 'my_reports' && (
                <MyReportsView
                  onSelectItem={(item) => setSelectedItem(item)}
                  onEditItem={handleEditItem}
                  onCreateNew={() => handleOpenReport('lost')}
                />
              )}

              {activeTab === 'profile' && <ProfileView />}

              {activeTab === 'flutter_code' && <FlutterCodeExplorer />}
            </>
          )}
        </div>
      </main>

      {/* Quiet Footer */}
      <footer className="bg-white dark:bg-slate-900 border-t border-slate-200 dark:border-slate-800 py-5 px-6 text-xs text-slate-500 dark:text-slate-400 transition-colors duration-200">
        <div className="max-w-[1200px] mx-auto flex flex-col sm:flex-row items-center justify-between gap-3">
          <div>
            FindIT Campus Lost & Found Platform · University Student & Faculty Belongings Registry
          </div>
          <div className="flex items-center gap-4">
            <button
              type="button"
              onClick={() => setActiveTab('flutter_code')}
              className="hover:text-slate-900 dark:hover:text-white transition-colors cursor-pointer"
            >
              Inspect Flutter 3 & Firestore Deliverables
            </button>
          </div>
        </div>
      </footer>

      {/* Item Detail & Contact Modal */}
      {selectedItem && (
        <ItemDetailModal
          item={selectedItem}
          onClose={() => setSelectedItem(null)}
          onEditItem={handleEditItem}
        />
      )}
    </div>
  );
};

export default function App() {
  return (
    <FindItProvider>
      <FindItShell />
    </FindItProvider>
  );
}
