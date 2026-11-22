import React, { useState } from 'react';
import { FLUTTER_DELIVERABLES, DeliverableFile } from '../data/flutterDeliverables';
import { Copy, Check, Download, FileCode } from 'lucide-react';

export const FlutterCodeExplorer: React.FC = () => {
  const [selectedFile, setSelectedFile] = useState<DeliverableFile>(
    FLUTTER_DELIVERABLES[0]
  );
  const [copiedId, setCopiedId] = useState<string | null>(null);

  const handleCopy = (file: DeliverableFile) => {
    navigator.clipboard?.writeText(file.content);
    setCopiedId(file.id);
    setTimeout(() => setCopiedId(null), 2000);
  };

  const handleDownloadFile = (file: DeliverableFile) => {
    const blob = new Blob([file.content], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = file.title;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  };

  const groupedLayers = Array.from(
    new Set(FLUTTER_DELIVERABLES.map((f) => f.layer))
  );

  return (
    <div className="space-y-6">
      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-6 sm:p-8 transition-colors">
        <p className="text-xs font-semibold text-blue-600 dark:text-blue-400">
          Flutter 3.x · Dart 3 · Cloud Firestore · Firebase Storage
        </p>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white tracking-tight mt-1">
          Production Flutter & Firebase Deliverables
        </h1>
        <p className="text-sm text-slate-600 dark:text-slate-400 mt-1.5 max-w-3xl leading-relaxed">
          All required Dart source files, Provider services, Firestore models, Material 3 responsive screens (with Light & Dark theme support), and hardened `firestore.rules` are stored in `/flutter_findit/` and `/firestore.rules` ready for your Antigravity / Firebase setup.
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        {/* Left Sidebar File Tree */}
        <div className="lg:col-span-4 bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-4 space-y-5 transition-colors">
          {groupedLayers.map((layer) => {
            const filesInLayer = FLUTTER_DELIVERABLES.filter(
              (f) => f.layer === layer
            );
            return (
              <div key={layer}>
                <div className="px-2.5 text-xs font-bold text-slate-900 dark:text-white mb-2">
                  {layer}
                </div>
                <div className="space-y-1">
                  {filesInLayer.map((file) => {
                    const isSelected = selectedFile.id === file.id;
                    return (
                      <button
                        key={file.id}
                        type="button"
                        onClick={() => setSelectedFile(file)}
                        className={`w-full text-left px-3 py-2 rounded-lg text-xs transition-colors flex items-center justify-between gap-2 cursor-pointer ${
                          isSelected
                            ? 'bg-slate-900 dark:bg-blue-600 text-white font-semibold'
                            : 'text-slate-700 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800'
                        }`}
                      >
                        <div className="flex items-center gap-2 truncate">
                          <FileCode className="w-3.5 h-3.5 shrink-0 opacity-75" />
                          <span className="font-mono truncate">{file.path}</span>
                        </div>
                        <span
                          className={`text-[10px] font-mono tabular-nums shrink-0 ${
                            isSelected ? 'text-slate-200' : 'text-slate-400 dark:text-slate-500'
                          }`}
                        >
                          {file.content.split('\n').length}L
                        </span>
                      </button>
                    );
                  })}
                </div>
              </div>
            );
          })}
        </div>

        {/* Right Code Viewer */}
        <div className="lg:col-span-8 bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl overflow-hidden transition-colors">
          <div className="p-5 border-b border-slate-200 dark:border-slate-800 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <div className="flex items-center gap-2 text-xs text-slate-500 dark:text-slate-400">
                <span>{selectedFile.layer}</span>
                <span>·</span>
                <span className="font-mono text-slate-800 dark:text-slate-200 font-semibold">
                  {selectedFile.path}
                </span>
              </div>
              <p className="text-xs text-slate-600 dark:text-slate-400 mt-1">
                {selectedFile.description}
              </p>
            </div>

            <div className="flex items-center gap-2 shrink-0">
              <button
                type="button"
                onClick={() => handleCopy(selectedFile)}
                className="py-1.5 px-3 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-800 dark:text-slate-200 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 transition-colors cursor-pointer"
              >
                {copiedId === selectedFile.id ? (
                  <>
                    <Check className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                    <span>Copied</span>
                  </>
                ) : (
                  <>
                    <Copy className="w-3.5 h-3.5" />
                    <span>Copy Code</span>
                  </>
                )}
              </button>

              <button
                type="button"
                onClick={() => handleDownloadFile(selectedFile)}
                className="py-1.5 px-3 bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 text-white text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 transition-colors cursor-pointer"
              >
                <Download className="w-3.5 h-3.5" />
                <span>Download {selectedFile.title}</span>
              </button>
            </div>
          </div>

          <div className="bg-slate-950 text-slate-100 p-5 overflow-x-auto max-h-[720px] overflow-y-auto">
            <pre className="text-xs font-mono leading-relaxed">
              <code>{selectedFile.content}</code>
            </pre>
          </div>
        </div>
      </div>
    </div>
  );
};
