import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/item_model.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../theme/findit_text_colors.dart';
import '../widgets/campus_item_image.dart';

class ItemDetailScreen extends StatefulWidget {
  final ItemModel item;

  const ItemDetailScreen({super.key, required this.item});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late ItemModel _item;
  bool _isUpdatingStatus = false;

  ItemModel get item => _item;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
  }

  @override
  void didUpdateWidget(covariant ItemDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item) {
      _item = widget.item;
    }
  }

  T? _maybeRead<T>(BuildContext context) {
    try {
      return Provider.of<T>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  String _currentViewerUid(BuildContext context) {
    final auth = _maybeRead<AuthService>(context);
    return auth?.firebaseUser?.uid ?? auth?.currentUserProfile?.uid ?? '';
  }

  Future<void> _autoAdvanceClaimIfEligible(BuildContext context) async {
    if (_item.status != ItemStatus.found) return;
    final db = _maybeRead<DatabaseService>(context);
    final viewerUid = _currentViewerUid(context);
    if (db == null || viewerUid.isEmpty || viewerUid == _item.reportedByUserId) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);

    try {
      await db.initiateItemClaim(_item.id, claimedByUserId: viewerUid);
      final refreshed = db.getItemById(_item.id);
      if (!mounted) return;
      setState(() {
        _item = refreshed ??
            _item.copyWith(
              status: ItemStatus.claimed,
              claimedByUserId: viewerUid,
              claimedAt: DateTime.now(),
              updatedAt: DateTime.now(),
            );
      });
      messenger.showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Claim initiated — report automatically moved to CLAIMED.'),
          duration: Duration(seconds: 3),
        ),
      );
    } catch (_) {
      // Non-blocking: never prevent user from contacting the reporter.
    }
  }

  Future<void> _runOwnerLifecycleAction(ItemStatus targetStatus) async {
    final db = _maybeRead<DatabaseService>(context);
    if (db == null || _isUpdatingStatus) return;

    setState(() => _isUpdatingStatus = true);
    try {
      if (targetStatus == ItemStatus.found) {
        await db.markItemFound(_item.id);
      } else if (targetStatus == ItemStatus.returned) {
        await db.confirmItemReturned(_item.id);
      }
      final refreshed = db.getItemById(_item.id);
      if (!mounted) return;
      setState(() {
        _item = refreshed ??
            _item.copyWith(
              status: targetStatus,
              foundAt: targetStatus == ItemStatus.found
                  ? DateTime.now()
                  : _item.foundAt,
              returnedAt: targetStatus == ItemStatus.returned
                  ? DateTime.now()
                  : _item.returnedAt,
              updatedAt: DateTime.now(),
            );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Updated "${_item.title}" to ${targetStatus.displayLabel}.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Could not update report status: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  Color _statusColor(ItemStatus status, bool isDark) {
    switch (status) {
      case ItemStatus.lost:
        return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      case ItemStatus.found:
        return isDark ? const Color(0xFF34D399) : const Color(0xFF16A34A);
      case ItemStatus.claimed:
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      case ItemStatus.returned:
        return isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    }
  }

  String get _resolvedEmail {
    final raw = item.contactInfo.trim();
    return raw.contains('@') ? raw : '';
  }

  String get _resolvedPhone {
    final explicit = item.contactPhone.trim();
    if (explicit.isNotEmpty) return explicit;
    final fallback = item.contactInfo.trim();
    if (!fallback.contains('@') && RegExp(r'[0-9]{7,}').hasMatch(fallback)) {
      return fallback;
    }
    return '';
  }

  String get _resolvedMessengerHandle => item.messengerHandle.trim();

  String get _resolvedDiscordHandle => item.discordHandle.trim();

  String get _inquiryMessage =>
      'Hi ${item.reporterName}, I\'m reaching out regarding the ${item.type.value.toUpperCase()} FindIt report '
      '"${item.title}" (${item.location}).';

  String get _discordMessage {
    final tagLine = _resolvedDiscordHandle.isNotEmpty
        ? '\nDiscord: $_resolvedDiscordHandle'
        : '';
    return '**FindIt ${item.type.value.toUpperCase()} Report:** ${item.title}\n'
        'Location: ${item.location}\n'
        'Reporter: ${item.reporterName}$tagLine';
  }

  Uri? _buildMessengerUri() {
    final handle = _resolvedMessengerHandle;
    if (handle.isEmpty) {
      return Uri.parse('https://www.messenger.com/');
    }
    if (handle.startsWith('http://') || handle.startsWith('https://')) {
      return Uri.tryParse(handle);
    }
    if (handle.startsWith('m.me/')) {
      return Uri.tryParse('https://$handle');
    }
    final clean = handle.startsWith('@') ? handle.substring(1) : handle;
    return Uri.https('m.me', '/$clean');
  }

  Uri _buildDiscordUri() {
    final handle = _resolvedDiscordHandle;
    if (handle.startsWith('http://') || handle.startsWith('https://')) {
      return Uri.tryParse(handle) ?? Uri.parse('https://discord.com/app');
    }
    if (handle.startsWith('discord.gg/') || handle.startsWith('discord.com/')) {
      return Uri.tryParse('https://$handle') ??
          Uri.parse('https://discord.com/app');
    }
    return Uri.parse('https://discord.com/app');
  }

  Future<void> _copyToClipboard(
    BuildContext context,
    String value,
    String feedback,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(feedback),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _launchExternalUri(
    BuildContext context,
    Uri uri, {
    String? fallbackCopyText,
    String? fallbackCopyMessage,
  }) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) {
        if (context.mounted) {
          await _autoAdvanceClaimIfEligible(context);
        }
        return;
      }
    } catch (_) {
      // Fall through to fallback handling
    }
    if (!context.mounted) return;
    if (fallbackCopyText != null && fallbackCopyText.isNotEmpty) {
      await _copyToClipboard(
        context,
        fallbackCopyText,
        fallbackCopyMessage ?? 'Copied contact details to clipboard.',
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open app directly. Try copying instead.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openGmailCompose(BuildContext context) async {
    final subject = 'FindIt Inquiry: ${item.title}';
    final body =
        'Hi ${item.reporterName},\n\nI saw your ${item.type.value.toUpperCase()} report for "${item.title}" at ${item.location} on FindIt.';

    final gmailWebUri = Uri.https('mail.google.com', '/mail/', {
      'view': 'cm',
      'fs': '1',
      if (_resolvedEmail.isNotEmpty) 'to': _resolvedEmail,
      'su': subject,
      'body': body,
    });

    try {
      final openedGmail = await launchUrl(
        gmailWebUri,
        mode: LaunchMode.externalApplication,
      );
      if (openedGmail) {
        if (context.mounted) {
          await _autoAdvanceClaimIfEligible(context);
        }
        return;
      }
    } catch (_) {
      // Fallback to mailto: below
    }

    if (!context.mounted) return;
    if (_resolvedEmail.isNotEmpty) {
      final mailtoUri = Uri(
        scheme: 'mailto',
        path: _resolvedEmail,
        queryParameters: {'subject': subject, 'body': body},
      );
      await _launchExternalUri(
        context,
        mailtoUri,
        fallbackCopyText: _resolvedEmail,
        fallbackCopyMessage: 'Email copied: $_resolvedEmail',
      );
    } else {
      await _copyToClipboard(
        context,
        body,
        'Draft message copied to clipboard.',
      );
    }
  }

  void _showReachOutSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final messengerUri = _buildMessengerUri();
    final discordUri = _buildDiscordUri();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF0D1526) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 560,
                maxHeight: MediaQuery.of(sheetCtx).size.height * 0.85,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0057FF)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.connect_without_contact_rounded,
                            color: FindItTextColors.accentText(sheetCtx),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Reach Out',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: FindItTextColors.primary(sheetCtx),
                                ),
                              ),
                              Text(
                                'Contact ${item.reporterName} regarding this ${item.type.value.toUpperCase()} report',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: FindItTextColors.muted(sheetCtx),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: FindItTextColors.muted(sheetCtx),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 1. Gmail
                    _buildChannelTile(
                      ctx: sheetCtx,
                      isDark: isDark,
                      icon: Icons.mail_outline_rounded,
                      iconColor: const Color(0xFFEA4335),
                      title: 'Gmail',
                      subtitle: _resolvedEmail.isNotEmpty
                          ? _resolvedEmail
                          : 'No email listed — pre-filled draft message ready',
                      actions: [
                        FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            _openGmailCompose(context);
                          },
                          icon: const Icon(Icons.open_in_new_rounded, size: 15),
                          label: const Text('Open Gmail'),
                        ),
                        if (_resolvedEmail.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _copyToClipboard(
                                context,
                                _resolvedEmail,
                                'Email copied: $_resolvedEmail',
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 15),
                            label: const Text('Copy Email'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 2. Messenger
                    _buildChannelTile(
                      ctx: sheetCtx,
                      isDark: isDark,
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: const Color(0xFF0084FF),
                      title: 'Messenger',
                      subtitle: _resolvedMessengerHandle.isNotEmpty
                          ? _resolvedMessengerHandle
                          : 'Copy recovery message to paste into Messenger',
                      actions: [
                        if (messengerUri != null)
                          FilledButton.tonalIcon(
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _launchExternalUri(
                                context,
                                messengerUri,
                                fallbackCopyText: _inquiryMessage,
                                fallbackCopyMessage:
                                    'Messenger message copied to clipboard.',
                              );
                            },
                            icon:
                                const Icon(Icons.open_in_new_rounded, size: 15),
                            label: Text(
                              _resolvedMessengerHandle.isNotEmpty
                                  ? 'Open m.me'
                                  : 'Open Messenger',
                            ),
                          ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            _copyToClipboard(
                              context,
                              _inquiryMessage,
                              'Recovery message copied for Messenger!',
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          label: const Text('Copy Message'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 3. Contact No.
                    _buildChannelTile(
                      ctx: sheetCtx,
                      isDark: isDark,
                      icon: Icons.phone_outlined,
                      iconColor: const Color(0xFF10B981),
                      title: 'Contact No.',
                      subtitle: _resolvedPhone.isNotEmpty
                          ? _resolvedPhone
                          : 'No phone number provided by poster',
                      actions: _resolvedPhone.isNotEmpty
                          ? [
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  Navigator.of(sheetCtx).pop();
                                  _launchExternalUri(
                                    context,
                                    Uri(scheme: 'tel', path: _resolvedPhone),
                                    fallbackCopyText: _resolvedPhone,
                                    fallbackCopyMessage:
                                        'Phone number copied: $_resolvedPhone',
                                  );
                                },
                                icon: const Icon(Icons.call_outlined, size: 15),
                                label: const Text('Call'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(sheetCtx).pop();
                                  _launchExternalUri(
                                    context,
                                    Uri(
                                      scheme: 'sms',
                                      path: _resolvedPhone,
                                      queryParameters: {'body': _inquiryMessage},
                                    ),
                                    fallbackCopyText: _resolvedPhone,
                                    fallbackCopyMessage:
                                        'Phone number copied: $_resolvedPhone',
                                  );
                                },
                                icon: const Icon(Icons.sms_outlined, size: 15),
                                label: const Text('SMS'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(sheetCtx).pop();
                                  _copyToClipboard(
                                    context,
                                    _resolvedPhone,
                                    'Number copied: $_resolvedPhone',
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 15),
                                label: const Text('Copy Number'),
                              ),
                            ]
                          : [
                              if (_resolvedEmail.isNotEmpty)
                                FilledButton.tonalIcon(
                                  onPressed: () {
                                    Navigator.of(sheetCtx).pop();
                                    _openGmailCompose(context);
                                  },
                                  icon: const Icon(
                                    Icons.mail_outline_rounded,
                                    size: 15,
                                  ),
                                  label: const Text('Email Poster'),
                                ),
                              if (messengerUri != null)
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(sheetCtx).pop();
                                    _launchExternalUri(
                                      context,
                                      messengerUri,
                                      fallbackCopyText: _inquiryMessage,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 15,
                                  ),
                                  label: const Text('Message on Messenger'),
                                ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(sheetCtx).pop();
                                  _copyToClipboard(
                                    context,
                                    '${item.reporterName} (${item.contactInfo})',
                                    'Contact info copied to clipboard!',
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 15),
                                label: const Text('Copy Contact Info'),
                              ),
                            ],
                    ),
                    const SizedBox(height: 10),

                    // 4. Discord
                    _buildChannelTile(
                      ctx: sheetCtx,
                      isDark: isDark,
                      icon: Icons.forum_outlined,
                      iconColor: const Color(0xFF5865F2),
                      title: 'Discord',
                      subtitle: _resolvedDiscordHandle.isNotEmpty
                          ? _resolvedDiscordHandle
                          : 'Copy formatted report inquiry for Discord DM or server',
                      actions: [
                        FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            _launchExternalUri(
                              context,
                              discordUri,
                              fallbackCopyText: _discordMessage,
                              fallbackCopyMessage:
                                  'Discord message copied to clipboard!',
                            );
                          },
                          icon:
                              const Icon(Icons.open_in_new_rounded, size: 15),
                          label: const Text('Open Discord'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            _copyToClipboard(
                              context,
                              _discordMessage,
                              'Discord message copied to clipboard!',
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          label: const Text('Copy Message'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildChannelTile({
    required BuildContext ctx,
    required bool isDark,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required List<Widget> actions,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111827) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: FindItTextColors.primary(ctx),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: FindItTextColors.secondary(ctx),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }

  void _openFullScreenPhoto(BuildContext context) {
    if (item.imageUrl.isEmpty) return;
    showDialog(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: CampusItemImage(
                  imageUrl: item.imageUrl,
                  fit: BoxFit.contain,
                  fallback: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 48,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Unable to load photo preview',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 24,
              right: 24,
              child: IconButton.filled(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = _statusColor(item.status, isDark);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF060B17)
          : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Item Report Details',
          style: TextStyle(
            color: FindItTextColors.primary(context),
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        foregroundColor: FindItTextColors.primary(context),
        iconTheme: IconThemeData(color: FindItTextColors.primary(context)),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: isDark
                ? const Color(0xFF1E293B)
                : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 14 : 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0D1526) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (item.imageUrl.trim().isNotEmpty)
                    GestureDetector(
                      onTap: () => _openFullScreenPhoto(context),
                      child: SizedBox(
                        height: isMobile ? 240 : 360,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CampusItemImage(
                              imageUrl: item.imageUrl,
                              fit: BoxFit.cover,
                              fallback: _buildDetailImageFallback(
                                context,
                                isDark,
                                height: isMobile ? 240 : 360,
                              ),
                            ),
                            Positioned(
                              bottom: 12,
                              right: 12,
                              child: ElevatedButton.icon(
                                onPressed: () => _openFullScreenPhoto(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.85),
                                  foregroundColor: Colors.white,
                                  iconColor: Colors.white,
                                  minimumSize: const Size(0, 40),
                                ),
                                icon: const Icon(Icons.fullscreen_rounded),
                                label: const Text('Inspect Photo'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    _buildDetailImageFallback(
                      context,
                      isDark,
                      height: isMobile ? 120 : 140,
                    ),
                  Padding(
                    padding: EdgeInsets.all(isMobile ? 18 : 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.status.displayLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Text(
                              item.category,
                              style: TextStyle(
                                color: FindItTextColors.secondary(context),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '· Reported ${DateFormat.yMMMd().format(item.createdAt)}',
                              style: TextStyle(
                                color: FindItTextColors.muted(context),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: isMobile ? 20 : 24,
                            fontWeight: FontWeight.w700,
                            color: FindItTextColors.primary(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.description,
                          style: TextStyle(
                            fontSize: isMobile ? 14.5 : 15,
                            height: 1.55,
                            color: FindItTextColors.body(context),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Divider(
                          color: isDark
                              ? const Color(0xFF1E293B)
                              : const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: isMobile ? 20 : 32,
                          runSpacing: 14,
                          children: [
                            _buildDetailMeta(
                              context,
                              'Campus Location',
                              item.location,
                            ),
                            _buildDetailMeta(
                              context,
                              'Date & Time (${item.type.value.toUpperCase()})',
                              DateFormat('MMM d, yyyy · h:mm a')
                                  .format(item.dateLostOrFound),
                            ),
                            _buildDetailMeta(
                              context,
                              'Reported By',
                              item.reporterName,
                            ),
                            if (_resolvedPhone.isNotEmpty)
                              _buildDetailMeta(
                                context,
                                'Contact No.',
                                _resolvedPhone,
                              ),
                          ],
                        ),
                        if (item.status.isFinalized ||
                            item.foundAt != null ||
                            item.claimedAt != null ||
                            item.returnedAt != null) ...[
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: (item.status.isFinalized
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFF2563EB))
                                  .withValues(alpha: isDark ? 0.12 : 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: (item.status.isFinalized
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF2563EB))
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Icon(
                                  item.status.isFinalized
                                      ? Icons.task_alt_rounded
                                      : Icons.timeline_rounded,
                                  size: 17,
                                  color: item.status.isFinalized
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFF3B82F6),
                                ),
                                if (item.status.isFinalized)
                                  _buildMilestoneChip(
                                    context,
                                    isDark,
                                    'Case Resolved · Reunited',
                                    const Color(0xFF10B981),
                                  ),
                                if (item.foundAt != null)
                                  _buildMilestoneChip(
                                    context,
                                    isDark,
                                    'Found ${DateFormat.MMMd().format(item.foundAt!)}',
                                    const Color(0xFF10B981),
                                  ),
                                if (item.claimedAt != null)
                                  _buildMilestoneChip(
                                    context,
                                    isDark,
                                    'Claimed ${DateFormat.MMMd().format(item.claimedAt!)}',
                                    const Color(0xFFF59E0B),
                                  ),
                                if (item.returnedAt != null)
                                  _buildMilestoneChip(
                                    context,
                                    isDark,
                                    'Returned ${DateFormat.MMMd().format(item.returnedAt!)}',
                                    const Color(0xFF3B82F6),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        SizedBox(height: isMobile ? 20 : 28),
                        // Contact / Coordination Section
                        Container(
                          padding: EdgeInsets.all(isMobile ? 16 : 20),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF111827)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final isNarrow = constraints.maxWidth < 500;
                              final copy = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Recovery & Handover Coordination',
                                    style: TextStyle(
                                      color: FindItTextColors.primary(context),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Reach out to ${item.reporterName} (${item.contactInfo}) via Gmail, Messenger, Contact No., or Discord.',
                                    style: TextStyle(
                                      color: FindItTextColors.secondary(context),
                                      fontSize: 13.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              );

                              final viewerUid = _currentViewerUid(context);
                              final dbAvailable =
                                  _maybeRead<DatabaseService>(context) != null;
                              final isOwner = dbAvailable &&
                                  viewerUid.isNotEmpty &&
                                  viewerUid == item.reportedByUserId;

                              Widget primaryCta;
                              if (isOwner && !item.status.isFinalized) {
                                final isLost = item.status == ItemStatus.lost;
                                primaryCta = ElevatedButton.icon(
                                  onPressed: _isUpdatingStatus
                                      ? null
                                      : () => _runOwnerLifecycleAction(
                                            isLost
                                                ? ItemStatus.found
                                                : ItemStatus.returned,
                                          ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isLost
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF2563EB),
                                    foregroundColor: Colors.white,
                                    iconColor: Colors.white,
                                    elevation: 0,
                                    minimumSize: const Size(0, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: Icon(
                                    isLost
                                        ? Icons.inventory_2_outlined
                                        : Icons.task_alt_rounded,
                                    size: 17,
                                  ),
                                  label: Text(
                                    isLost ? 'Mark as Found' : 'Confirm Returned',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              } else {
                                primaryCta = ElevatedButton.icon(
                                  onPressed: () => _showReachOutSheet(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isDark
                                        ? const Color(0xFF0057FF)
                                        : const Color(0xFF0F172A),
                                    foregroundColor: Colors.white,
                                    iconColor: Colors.white,
                                    elevation: 0,
                                    minimumSize: const Size(0, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: const Icon(Icons.send_rounded, size: 17),
                                  label: const Text(
                                    'Reach Out',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                );
                              }

                              if (isNarrow) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    copy,
                                    const SizedBox(height: 14),
                                    primaryCta,
                                  ],
                                );
                              }

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(child: copy),
                                  const SizedBox(width: 16),
                                  primaryCta,
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMilestoneChip(
    BuildContext context,
    bool isDark,
    String text,
    Color accentColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.75)
            : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: FindItTextColors.primary(context),
        ),
      ),
    );
  }

  Widget _buildDetailImageFallback(
    BuildContext context,
    bool isDark, {
    double height = 360,
  }) {
    return Container(
      height: height,
      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.image_outlined,
            size: 36,
            color: FindItTextColors.muted(context),
          ),
          const SizedBox(height: 8),
          Text(
            item.imageUrl.trim().isEmpty
                ? 'No photo attached to this report'
                : 'Unable to load item photo',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: FindItTextColors.muted(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailMeta(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: FindItTextColors.muted(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: FindItTextColors.primary(context),
          ),
        ),
      ],
    );
  }
}
