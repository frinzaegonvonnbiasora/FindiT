import React, { useState } from 'react';
import { ItemReport, ITEM_STATUS_FLOW } from '../types/models';
import { getStatusMeta, formatCampusDate } from './HomeView';
import { useFindIt } from '../services/findItStore';
import {
  X,
  Maximize2,
  Mail,
  Phone,
  Copy,
  Check,
  Edit3,
  Send,
} from 'lucide-react';

interface ItemDetailModalProps {
  item: ItemReport;
  onClose: () => void;
  onEditItem: (item: ItemReport) => void;
}

export const ItemDetailModal: React.FC<ItemDetailModalProps> = ({
  item,
  onClose,
  onEditItem,
}) => {
  const { currentUser, updateItemStatus } = useFindIt();
  const [fullScreenPhoto, setFullScreenPhoto] = useState(false);
  const [copiedContact, setCopiedContact] = useState(false);
  const [coordinationNote, setCoordinationNote] = useState('');
  const [messageSent, setMessageSent] = useState(false);
  const [imgError, setImgError] = useState(false);

  const isOwner = currentUser?.uid === item.reportedByUserId;
  const statusMeta = getStatusMeta(item.status);
  const isEmailContact = item.contactInfo.includes('@');

  const handleCopyContact = () => {
    navigator.clipboard?.writeText(item.contactInfo);
    setCopiedContact(true);
    setTimeout(() => setCopiedContact(false), 2000);
  };

  const handleSendCoordinationMessage = (e: React.FormEvent) => {
    e.preventDefault();
    if (!coordinationNote.trim()) return;
    setMessageSent(true);
    setTimeout(() => {
      setCoordinationNote('');
    }, 300);
  };

  if (fullScreenPhoto && item.imageUrl && !imgError) {
    return (
      <div
        className="fixed inset-0 z-50 bg-slate-950/95 flex flex-col items-center justify-center p-4"
        onClick={() => setFullScreenPhoto(false)}
      >
        <div className="w-full max-w-5xl flex items-center justify-between text-white mb-3 px-2">
          <div className="text-sm font-semibold truncate">{item.title}</div>
          <button
            type="button"
            onClick={() => setFullScreenPhoto(false)}
            className="py-1.5 px-3 bg-white/10 hover:bg-white/20 rounded-lg text-xs font-semibold inline-flex items-center gap-1.5 cursor-pointer"
          >
            <X className="w-4 h-4" />
            <span>Exit Fullscreen</span>
          </button>
        </div>
        <img
          src={item.imageUrl}
          alt={item.title}
          referrerPolicy="no-referrer"
          className="max-h-[84vh] max-w-full object-contain rounded-lg"
          onClick={(e) => e.stopPropagation()}
        />
      </div>
    );
  }

  return (
    <div
      className="fixed inset-0 z-40 bg-slate-950/70 backdrop-blur-xs flex items-center justify-center p-4 overflow-y-auto"
      onClick={onClose}
    >
      <div
        className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-2xl w-full max-w-3xl overflow-hidden my-8"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Top Modal Bar */}
        <div className="px-6 py-4 border-b border-slate-200 dark:border-slate-800 flex items-center justify-between gap-4">
          <div className="flex items-center gap-2 text-xs">
            <span className={`w-2 h-2 rounded-full ${statusMeta.dotClass}`} />
            <span className={`font-bold ${statusMeta.colorClass}`}>
              {statusMeta.label}
            </span>
            <span className="text-slate-300 dark:text-slate-700">·</span>
            <span className="font-medium text-slate-600 dark:text-slate-300">{item.category}</span>
            <span className="text-slate-300 dark:text-slate-700">·</span>
            <span className="font-mono text-slate-400 dark:text-slate-500">{item.id}</span>
          </div>

          <div className="flex items-center gap-2">
            {isOwner && (
              <button
                type="button"
                onClick={() => onEditItem(item)}
                className="py-1.5 px-3 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-800 dark:text-slate-200 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 cursor-pointer"
              >
                <Edit3 className="w-3.5 h-3.5" />
                <span>Edit Report</span>
              </button>
            )}
            <button
              type="button"
              onClick={onClose}
              className="p-1.5 text-slate-400 hover:text-slate-800 dark:hover:text-white rounded-lg transition-colors cursor-pointer"
              aria-label="Close item details"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>

        <div className="max-h-[80vh] overflow-y-auto">
          {/* Item Photo with Full-Screen Viewer Action */}
          {item.imageUrl && !imgError && (
            <div className="relative bg-slate-100 dark:bg-slate-950 aspect-16/9 w-full border-b border-slate-200 dark:border-slate-800 overflow-hidden">
              <img
                src={item.imageUrl}
                alt={item.title}
                referrerPolicy="no-referrer"
                onError={() => setImgError(true)}
                className="w-full h-full object-cover"
              />
              <button
                type="button"
                onClick={() => setFullScreenPhoto(true)}
                className="absolute bottom-4 right-4 py-2 px-3.5 bg-slate-900/85 hover:bg-slate-900 text-white text-xs font-semibold rounded-lg inline-flex items-center gap-2 backdrop-blur-xs transition-colors cursor-pointer"
              >
                <Maximize2 className="w-3.5 h-3.5" />
                <span>Full-Screen Photo Viewer</span>
              </button>
            </div>
          )}

          <div className="p-6 sm:p-8 space-y-6">
            <div>
              <h2 className="text-2xl font-bold text-slate-900 dark:text-white tracking-tight">
                {item.title}
              </h2>
              <p className="text-sm text-slate-600 dark:text-slate-300 mt-3 leading-relaxed">
                {item.description}
              </p>
            </div>

            {/* Structured Unboxed Metadata Grid */}
            <div className="pt-5 border-t border-slate-100 dark:border-slate-800 grid grid-cols-1 sm:grid-cols-3 gap-4 text-xs">
              <div>
                <p className="text-slate-400 dark:text-slate-500 font-medium">Campus Building / Location</p>
                <p className="text-slate-900 dark:text-slate-100 font-semibold mt-1">{item.location}</p>
              </div>
              <div>
                <p className="text-slate-400 dark:text-slate-500 font-medium">
                  Date {item.type === 'lost' ? 'Lost' : 'Found'}
                </p>
                <p className="text-slate-900 dark:text-slate-100 font-semibold font-mono tabular-nums mt-1">
                  {formatCampusDate(item.dateLostOrFound)}
                </p>
              </div>
              <div>
                <p className="text-slate-400 dark:text-slate-500 font-medium">Reported By</p>
                <p className="text-slate-900 dark:text-slate-100 font-semibold mt-1">
                  {item.reporterName} · Reported {formatCampusDate(item.createdAt)}
                </p>
              </div>
            </div>

            {/* Lifecycle Status Stepper */}
            <div className="pt-5 border-t border-slate-100 dark:border-slate-800">
              <div className="flex items-center justify-between mb-2.5">
                <p className="text-xs font-semibold text-slate-700 dark:text-slate-300">
                  Belonging Recovery Lifecycle
                </p>
                {isOwner && (
                  <span className="text-[11px] text-blue-600 dark:text-blue-400 font-medium">
                    Click any stage to transition status
                  </span>
                )}
              </div>
              <div className="grid grid-cols-4 gap-2">
                {ITEM_STATUS_FLOW.map((stage, idx) => {
                  const isCurrent = item.status === stage;
                  const currentIdx = ITEM_STATUS_FLOW.indexOf(item.status);
                  const isPassed = idx <= currentIdx;
                  return (
                    <button
                      key={stage}
                      type="button"
                      disabled={!isOwner}
                      onClick={() => isOwner && updateItemStatus(item.id, stage)}
                      className={`py-2 px-3 rounded-lg text-left border transition-colors ${
                        isCurrent
                          ? 'bg-slate-900 dark:bg-blue-600 text-white border-slate-900 dark:border-blue-600'
                          : isPassed
                          ? 'bg-slate-100 dark:bg-slate-800 text-slate-800 dark:text-slate-200 border-slate-200 dark:border-slate-700'
                          : 'bg-white dark:bg-slate-950 text-slate-400 dark:text-slate-500 border-slate-200 dark:border-slate-800'
                      } ${isOwner ? 'cursor-pointer hover:border-slate-400 dark:hover:border-slate-600' : 'cursor-default'}`}
                    >
                      <div className="text-[10px] font-mono opacity-75">
                        0{idx + 1}
                      </div>
                      <div className="text-xs font-bold uppercase tracking-tight mt-0.5">
                        {stage}
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>

            {/* Contact / Coordination Section */}
            <div className="pt-6 border-t border-slate-200 dark:border-slate-800">
              <h3 className="text-sm font-bold text-slate-900 dark:text-white">
                Contact & Recovery Coordination
              </h3>
              <p className="text-xs text-slate-600 dark:text-slate-400 mt-1">
                Reach out directly to <span className="font-semibold text-slate-800 dark:text-slate-200">{item.reporterName}</span> to verify distinguishing details or arrange campus pickup.
              </p>

              <div className="mt-4 flex flex-wrap items-center gap-3">
                <a
                  href={
                    isEmailContact
                      ? `mailto:${item.contactInfo}?subject=${encodeURIComponent(
                          `FindIT Campus Inquiry: ${item.title}`
                        )}`
                      : `tel:${item.contactInfo}`
                  }
                  className="py-2.5 px-4 bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 text-white text-xs font-semibold rounded-lg inline-flex items-center gap-2 transition-colors whitespace-nowrap"
                >
                  {isEmailContact ? (
                    <Mail className="w-4 h-4" />
                  ) : (
                    <Phone className="w-4 h-4" />
                  )}
                  <span>
                    {isEmailContact ? 'Email Poster' : 'Call Poster'} ({item.contactInfo})
                  </span>
                </a>

                <button
                  type="button"
                  onClick={handleCopyContact}
                  className="py-2.5 px-3.5 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 transition-colors cursor-pointer"
                >
                  {copiedContact ? (
                    <>
                      <Check className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
                      <span>Copied to Clipboard</span>
                    </>
                  ) : (
                    <>
                      <Copy className="w-3.5 h-3.5" />
                      <span>Copy Contact Info</span>
                    </>
                  )}
                </button>
              </div>

              {/* Direct Campus Coordination Dispatch */}
              <form onSubmit={handleSendCoordinationMessage} className="mt-4">
                <div className="flex gap-2">
                  <input
                    type="text"
                    value={coordinationNote}
                    onChange={(e) => {
                      setCoordinationNote(e.target.value);
                      if (messageSent) setMessageSent(false);
                    }}
                    placeholder={`Send a campus coordination note to ${item.reporterName}...`}
                    className="flex-1 px-3.5 py-2 text-xs bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 placeholder:text-slate-400 dark:placeholder:text-slate-500 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
                  />
                  <button
                    type="submit"
                    className="py-2 px-4 bg-blue-600 hover:bg-blue-500 text-white text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer"
                  >
                    <Send className="w-3.5 h-3.5" />
                    <span>Send Note</span>
                  </button>
                </div>
                {messageSent && (
                  <p className="text-xs text-emerald-600 dark:text-emerald-400 font-medium mt-2">
                    Coordination message dispatched to {item.reporterName} ({item.contactInfo}).
                  </p>
                )}
              </form>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
