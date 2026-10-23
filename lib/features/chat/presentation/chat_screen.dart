import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/member_avatar.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/chat_message.dart';
import 'chat_providers.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    // Mark chat read as soon as the screen opens, so the unread dot on the
    // "Chat" row in More clears immediately.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final membership = ref.read(myMembershipProvider).valueOrNull;
      if (membership != null) {
        markChatRead(ref, membership.familyId);
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send(String familyId, String senderId) async {
    final content = _textController.text.trim();
    if (content.isEmpty) return;

    setState(() => _isSending = true);
    try {
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(familyId: familyId, senderId: senderId, content: content);
      _textController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send message: $e')),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _isSending = false);
    }

    // Activity logging is a best-effort side effect of a successful send —
    // it must never surface as a "message failed" error to the user (it
    // isn't the primary action, and the message above is already sent).
    try {
      final myMembership = ref.read(myMembershipProvider).valueOrNull;
      if (myMembership != null) {
        await ref
            .read(activityRepositoryProvider)
            .logActivity(
              familyId: familyId,
              actorMemberId: myMembership.id,
              actionType: ActivityActionType.messageSent,
              summary: '${myMembership.displayName} sent a message',
            );
      }
    } catch (_) {
      // Swallow: the message itself already sent successfully.
    }
  }

  @override
  Widget build(BuildContext context) {
    final membership = ref.watch(myMembershipProvider).valueOrNull;
    final membersAsync = ref.watch(familyMembersProvider);
    final messagesAsync = ref.watch(chatMessagesStreamProvider);

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Family chat')),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messagesAsync.when(
                data: (messages) {
                  if (messages.length != _lastMessageCount) {
                    _lastMessageCount = messages.length;
                    _scrollToBottom();
                  }

                  if (messages.isEmpty) {
                    return const EmptyStatePanel(
                      title: 'No messages yet',
                      body: 'Say hello to start the family chat.',
                      icon: PhosphorIconsRegular.chatCircleDots,
                    );
                  }

                  final members = membersAsync.valueOrNull ?? const <FamilyMember>[];

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMe = message.senderId == membership?.id;
                      FamilyMember? sender;
                      for (final m in members) {
                        if (m.id == message.senderId) {
                          sender = m;
                          break;
                        }
                      }
                      return _ChatBubble(
                        message: message,
                        sender: sender,
                        isMe: isMe,
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: EmptyStatePanel(
                    title: 'Something went wrong',
                    body: 'Please check your connection and try again.',
                    icon: PhosphorIconsRegular.warning,
                  ),
                ),
              ),
            ),
            _ChatInputBar(
              controller: _textController,
              isSending: _isSending,
              onSend: membership == null
                  ? null
                  : () => _send(membership.familyId, membership.id),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.sender,
    required this.isMe,
  });

  final ChatMessage message;
  final FamilyMember? sender;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final timeLabel = DateFormat.jm().format(message.createdAt.toLocal());

    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.72,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? kinlyGreen : kinlyMist,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(isMe ? 16 : 4),
          bottomRight: Radius.circular(isMe ? 4 : 16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message.content,
            style: TextStyle(
              color: isMe ? Colors.white : kinlyInk,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            timeLabel,
            style: TextStyle(
              color: isMe ? Colors.white70 : kinlyMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            if (sender != null)
              MemberAvatar(member: sender!, radius: 14)
            else
              const CircleAvatar(radius: 14, child: Icon(Icons.person, size: 16)),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe && sender != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Text(
                      sender!.displayName,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: kinlyMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                bubble,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _kQuickEmojis = [
  '😀',
  '😂',
  '❤️',
  '👍',
  '🙏',
  '🎉',
  '😍',
  '😢',
  '😮',
  '🔥',
  '👏',
  '🤔',
];

class _ChatInputBar extends StatefulWidget {
  const _ChatInputBar({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback? onSend;

  @override
  State<_ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<_ChatInputBar> {
  bool _showEmojiRow = false;

  void _insertEmoji(String emoji) {
    final controller = widget.controller;
    final selection = controller.selection;
    final text = controller.text;
    final insertAt = selection.start >= 0 ? selection.start : text.length;
    final newText = text.replaceRange(insertAt, selection.end < 0 ? insertAt : selection.end, emoji);
    controller.text = newText;
    controller.selection = TextSelection.collapsed(offset: insertAt + emoji.length);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: kinlyMist)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_showEmojiRow)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _kQuickEmojis.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, index) => InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _insertEmoji(_kQuickEmojis[index]),
                      child: Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: kinlyMist,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _kQuickEmojis[index],
                          style: const TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                IconButton(
                  onPressed: () =>
                      setState(() => _showEmojiRow = !_showEmojiRow),
                  icon: Icon(
                    _showEmojiRow
                        ? PhosphorIconsFill.smiley
                        : PhosphorIconsRegular.smiley,
                    color: kinlyGreenDeep,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => widget.onSend?.call(),
                    decoration: InputDecoration(
                      hintText: 'Message the family…',
                      filled: true,
                      fillColor: kinlyMist,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: widget.isSending ? null : widget.onSend,
                  icon: widget.isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(PhosphorIconsFill.paperPlaneRight),
                  style: IconButton.styleFrom(
                    backgroundColor: kinlyGreen,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
